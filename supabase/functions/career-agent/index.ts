// Career agent for candidates (#52 and #53). Runs with the caller's JWT, so
// every read goes through the same RLS policies as the app.
import Anthropic from "npm:@anthropic-ai/sdk@1.14.0";
import { createClient } from "npm:@supabase/supabase-js@2.119.2";
import {
  alignAnswers,
  buildFormPrompt,
  buildTailorPrompt,
  type CandidateContext,
  FORM_SCHEMA,
  type FormAnswer,
  type FrequentAnswer,
  MODEL,
  parseQuestions,
  SYSTEM_PROMPT,
  TAILOR_SCHEMA,
  type TailoredDocuments,
  type VacancyContext,
} from "./agent.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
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

async function loadCandidate(supabase: Supabase, userId: string): Promise<CandidateContext> {
  const { data, error } = await supabase
    .from("usuarios")
    .select(
      "nombre, ciudad, resumen_perfil, seniority, modalidad_preferida, hoja_vida_base, usuario_tecnologias(tecnologias(nombre))",
    )
    .eq("id", userId)
    .maybeSingle();
  if (error) throw new AgentError(500, "database_error", error.message);
  if (!data) throw new AgentError(403, "not_a_candidate", "Solo los candidatos pueden usar el agente");
  return { ...data, tecnologias: techNames(data.usuario_tecnologias) };
}

async function loadVacancy(supabase: Supabase, vacancyId: string): Promise<VacancyContext> {
  const { data, error } = await supabase
    .from("vacantes")
    .select(
      "titulo, descripcion, ubicacion, modalidad, seniority, salario_min, salario_max, moneda, empresas(nombre, descripcion), vacante_tecnologias(tecnologias(nombre))",
    )
    .eq("id", vacancyId)
    .maybeSingle();
  if (error) throw new AgentError(500, "database_error", error.message);
  if (!data) throw new AgentError(404, "vacancy_not_found", "La vacante no existe o ya no está disponible");
  return {
    ...data,
    empresa: data.empresas?.nombre ?? "la empresa",
    empresa_descripcion: data.empresas?.descripcion ?? null,
    tecnologias: techNames(data.vacante_tecnologias),
  };
}

async function askClaude<T>(
  anthropic: Anthropic,
  prompt: string,
  schema: Record<string, unknown>,
): Promise<T> {
  const response = await anthropic.beta.messages.create({
    model: MODEL,
    max_tokens: 16000,
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    output_config: {
      effort: "medium",
      format: { type: "json_schema", schema },
    },
    system: SYSTEM_PROMPT,
    messages: [{ role: "user", content: prompt }],
  });

  if (response.stop_reason === "refusal") {
    throw new AgentError(422, "refused", "El agente no pudo procesar esta solicitud");
  }
  if (response.stop_reason === "max_tokens") {
    throw new AgentError(502, "truncated", "La respuesta del agente quedó incompleta, intenta de nuevo");
  }
  const text = response.content.find((block) => block.type === "text");
  if (!text || text.type !== "text") {
    throw new AgentError(502, "empty_response", "El agente no devolvió contenido");
  }
  return JSON.parse(text.text) as T;
}

async function handle(req: Request): Promise<Response> {
  const authorization = req.headers.get("Authorization");
  if (!authorization) throw new AgentError(401, "unauthenticated", "Debes iniciar sesión");

  const apiKey = Deno.env.get("ANTHROPIC_API_KEY");
  if (!apiKey) {
    throw new AgentError(503, "agent_not_configured", "El agente de IA no está configurado en el servidor");
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: authorization } } },
  );
  const { data: auth } = await supabase.auth.getUser();
  const user = auth?.user;
  if (!user) throw new AgentError(401, "unauthenticated", "Debes iniciar sesión");

  const body = await req.json().catch(() => null);
  if (!body || typeof body.action !== "string") {
    throw new AgentError(400, "bad_request", "Solicitud inválida");
  }

  const anthropic = new Anthropic({ apiKey });
  const candidate = await loadCandidate(supabase, user.id);

  if (body.action === "tailor_documents") {
    if (typeof body.vacancy_id !== "string") {
      throw new AgentError(400, "bad_request", "Falta la vacante");
    }
    if (!candidate.hoja_vida_base?.trim()) {
      throw new AgentError(422, "missing_resume", "Guarda primero tu hoja de vida base");
    }
    const vacancy = await loadVacancy(supabase, body.vacancy_id);
    const result = await askClaude<TailoredDocuments>(
      anthropic,
      buildTailorPrompt(candidate, vacancy),
      TAILOR_SCHEMA,
    );
    return json(result);
  }

  if (body.action === "answer_form") {
    const questions = parseQuestions(body.questions);
    if (!questions) {
      throw new AgentError(400, "bad_questions", "Envía entre 1 y 15 preguntas de máximo 300 caracteres");
    }
    const vacancy = typeof body.vacancy_id === "string"
      ? await loadVacancy(supabase, body.vacancy_id)
      : null;
    const { data: faq, error } = await supabase
      .from("respuestas_frecuentes")
      .select("pregunta, respuesta")
      .eq("usuario_id", user.id);
    if (error) throw new AgentError(500, "database_error", error.message);

    const result = await askClaude<{ answers: FormAnswer[] }>(
      anthropic,
      buildFormPrompt(candidate, vacancy, (faq ?? []) as FrequentAnswer[], questions),
      FORM_SCHEMA,
    );
    return json({ answers: alignAnswers(questions, result.answers) });
  }

  throw new AgentError(400, "bad_request", "Acción no soportada");
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  try {
    return await handle(req);
  } catch (error) {
    if (error instanceof AgentError) {
      return json({ error: error.code, message: error.message }, error.status);
    }
    if (error instanceof Anthropic.RateLimitError) {
      return json({ error: "rate_limited", message: "El agente está ocupado, intenta en un momento" }, 429);
    }
    if (error instanceof Anthropic.APIError) {
      console.error("Anthropic API error", error.status, error.message);
      return json({ error: "agent_unavailable", message: "El agente no está disponible, intenta de nuevo" }, 502);
    }
    console.error("Unexpected career-agent error", error);
    return json({ error: "internal_error", message: "Ocurrió un error inesperado, intenta de nuevo" }, 500);
  }
});
