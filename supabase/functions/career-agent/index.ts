// Career agent for candidates (#52 and #53). Runs with the caller's JWT, so
// every read goes through the same RLS policies as the app.
import { createClient } from "npm:@supabase/supabase-js@2.119.2";
import {
  alignAnswers,
  buildFormPrompt,
  buildTailorPrompt,
  type CandidateContext,
  FORM_FORMAT,
  type FrequentAnswer,
  isTailoredDocuments,
  MODEL,
  parseQuestions,
  readFormAnswers,
  SYSTEM_PROMPT,
  TAILOR_FORMAT,
  type VacancyContext,
} from "./agent.ts";
import { extractResumeText, MAX_RESUME_BYTES, ResumeError } from "./resume.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

class AgentError extends Error {
  constructor(readonly status: number, readonly code: string, message: string) {
    super(message);
  }
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

type TechRow = { tecnologias: { nombre: string } | null };

function techNames(rows: TechRow[] | null | undefined): string[] {
  return (rows ?? [])
    .map((row) => row.tecnologias?.nombre)
    .filter((name): name is string => typeof name === "string");
}

// deno-lint-ignore no-explicit-any
type Supabase = any;

async function loadCandidate(
  supabase: Supabase,
  userId: string,
): Promise<CandidateContext> {
  const { data, error } = await supabase
    .from("usuarios")
    .select(
      "nombre, ciudad, resumen_perfil, seniority, modalidad_preferida, hoja_vida_base, usuario_tecnologias(tecnologias(nombre))",
    )
    .eq("id", userId)
    .maybeSingle();
  if (error) throw new AgentError(500, "database_error", error.message);
  if (!data) {
    throw new AgentError(
      403,
      "not_a_candidate",
      "Solo los candidatos pueden usar el agente",
    );
  }
  return { ...data, tecnologias: techNames(data.usuario_tecnologias) };
}

async function loadVacancy(
  supabase: Supabase,
  vacancyId: string,
): Promise<VacancyContext> {
  const { data, error } = await supabase
    .from("vacantes")
    .select(
      "titulo, descripcion, ubicacion, modalidad, seniority, salario_min, salario_max, moneda, empresas(nombre, descripcion), vacante_tecnologias(tecnologias(nombre))",
    )
    .eq("id", vacancyId)
    .maybeSingle();
  if (error) throw new AgentError(500, "database_error", error.message);
  if (!data) {
    throw new AgentError(
      404,
      "vacancy_not_found",
      "La vacante no existe o ya no está disponible",
    );
  }
  return {
    ...data,
    empresa: data.empresas?.nombre ?? "la empresa",
    empresa_descripcion: data.empresas?.descripcion ?? null,
    tecnologias: techNames(data.vacante_tecnologias),
  };
}

const DEEPSEEK_URL = "https://api.deepseek.com/chat/completions";

async function askModel(
  apiKey: string,
  prompt: string,
  format: string,
): Promise<unknown> {
  let response: Response;
  try {
    response = await fetch(DEEPSEEK_URL, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: MODEL,
        max_tokens: 8000,
        response_format: { type: "json_object" },
        messages: [
          { role: "system", content: `${SYSTEM_PROMPT} ${format}` },
          { role: "user", content: prompt },
        ],
      }),
      signal: AbortSignal.timeout(110_000),
    });
  } catch (error) {
    console.error("DeepSeek request failed", error);
    throw new AgentError(
      502,
      "agent_unavailable",
      "El agente no está disponible, intenta de nuevo",
    );
  }
  if (response.status === 429) {
    throw new AgentError(
      429,
      "rate_limited",
      "El agente está ocupado, intenta en un momento",
    );
  }
  if (!response.ok) {
    console.error("DeepSeek API error", response.status, await response.text());
    throw new AgentError(
      502,
      "agent_unavailable",
      "El agente no está disponible, intenta de nuevo",
    );
  }
  const data = await response.json();
  const choice = data?.choices?.[0];
  if (choice?.finish_reason === "length") {
    throw new AgentError(
      502,
      "truncated",
      "La respuesta del agente quedó incompleta, intenta de nuevo",
    );
  }
  const content = choice?.message?.content;
  if (typeof content !== "string" || !content.trim()) {
    throw new AgentError(
      502,
      "empty_response",
      "El agente no devolvió contenido",
    );
  }
  try {
    return JSON.parse(content);
  } catch {
    throw new AgentError(
      502,
      "invalid_response",
      "El agente devolvió una respuesta inválida, intenta de nuevo",
    );
  }
}

async function handle(req: Request): Promise<Response> {
  const authorization = req.headers.get("Authorization");
  if (!authorization) {
    throw new AgentError(401, "unauthenticated", "Debes iniciar sesión");
  }

  const apiKey = Deno.env.get("DEEPSEEK_API_KEY");
  if (!apiKey) {
    throw new AgentError(
      503,
      "agent_not_configured",
      "El agente de IA no está configurado en el servidor",
    );
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: authorization } } },
  );
  const { data: auth } = await supabase.auth.getUser();
  const user = auth?.user;
  if (!user) {
    throw new AgentError(401, "unauthenticated", "Debes iniciar sesión");
  }

  const body = await req.json().catch(() => null);
  if (!body || typeof body.action !== "string") {
    throw new AgentError(400, "bad_request", "Solicitud inválida");
  }

  const candidate = await loadCandidate(supabase, user.id);

  if (body.action === "extract_resume") {
    return json({ text: await readUploadedResume(body.file_base64) });
  }

  if (body.action === "tailor_documents") {
    if (typeof body.vacancy_id !== "string") {
      throw new AgentError(400, "bad_request", "Falta la vacante");
    }
    if (!candidate.hoja_vida_base?.trim()) {
      throw new AgentError(
        422,
        "missing_resume",
        "Guarda primero tu hoja de vida base",
      );
    }
    const vacancy = await loadVacancy(supabase, body.vacancy_id);
    const result = await askModel(
      apiKey,
      buildTailorPrompt(candidate, vacancy),
      TAILOR_FORMAT,
    );
    if (!isTailoredDocuments(result)) {
      throw new AgentError(
        502,
        "invalid_response",
        "El agente devolvió una respuesta inválida, intenta de nuevo",
      );
    }
    return json(result);
  }

  if (body.action === "answer_form") {
    const questions = parseQuestions(body.questions);
    if (!questions) {
      throw new AgentError(
        400,
        "bad_questions",
        "Envía entre 1 y 15 preguntas de máximo 300 caracteres",
      );
    }
    const vacancy = typeof body.vacancy_id === "string"
      ? await loadVacancy(supabase, body.vacancy_id)
      : null;
    const { data: faq, error } = await supabase
      .from("respuestas_frecuentes")
      .select("pregunta, respuesta")
      .eq("usuario_id", user.id);
    if (error) throw new AgentError(500, "database_error", error.message);

    const result = await askModel(
      apiKey,
      buildFormPrompt(
        candidate,
        vacancy,
        (faq ?? []) as FrequentAnswer[],
        questions,
      ),
      FORM_FORMAT,
    );
    const answers = readFormAnswers(result);
    if (!answers) {
      throw new AgentError(
        502,
        "invalid_response",
        "El agente devolvió una respuesta inválida, intenta de nuevo",
      );
    }
    return json({ answers: alignAnswers(questions, answers) });
  }

  throw new AgentError(400, "bad_request", "Acción no soportada");
}

async function readUploadedResume(fileBase64: unknown): Promise<string> {
  if (typeof fileBase64 !== "string" || !fileBase64) {
    throw new AgentError(400, "bad_request", "Falta el archivo");
  }
  // base64 grows the payload by 4/3, so check the decoded size up front.
  if (fileBase64.length * 3 / 4 > MAX_RESUME_BYTES) {
    throw new AgentError(
      413,
      "file_too_large",
      "El archivo supera los 5 MB",
    );
  }
  let bytes: Uint8Array;
  try {
    bytes = Uint8Array.from(atob(fileBase64), (c) => c.charCodeAt(0));
  } catch {
    throw new AgentError(400, "bad_request", "El archivo llegó dañado");
  }
  try {
    return await extractResumeText(bytes);
  } catch (error) {
    if (!(error instanceof ResumeError)) throw error;
    const messages: Record<string, string> = {
      unsupported_format: "Sube tu hoja de vida en PDF o Word (.docx)",
      empty:
        "No encontramos texto en el archivo. Si es un PDF escaneado, pega el texto a mano",
    };
    throw new AgentError(
      422,
      "unreadable_resume",
      messages[error.message] ?? "No pudimos leer el archivo, intenta con otro",
    );
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  try {
    return await handle(req);
  } catch (error) {
    if (error instanceof AgentError) {
      return json({ error: error.code, message: error.message }, error.status);
    }
    console.error("Unexpected career-agent error", error);
    return json({
      error: "internal_error",
      message: "Ocurrió un error inesperado, intenta de nuevo",
    }, 500);
  }
});
