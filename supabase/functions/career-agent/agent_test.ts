import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1.0.13";
import {
  alignAnswers,
  buildFormPrompt,
  buildTailorPrompt,
  type CandidateContext,
  isTailoredDocuments,
  parseQuestions,
  readFormAnswers,
  type VacancyContext,
} from "./agent.ts";

const candidate: CandidateContext = {
  nombre: "Carlos Demo",
  ciudad: "Cali",
  resumen_perfil: "Desarrollador móvil",
  seniority: "Semi-Senior",
  modalidad_preferida: "Remoto",
  hoja_vida_base: "Experiencia: 2 años construyendo apps en Flutter.",
  tecnologias: ["Flutter", "Dart"],
};

const vacancy: VacancyContext = {
  titulo: "Desarrollador Flutter",
  descripcion: "Apps con Flutter y Firebase.",
  ubicacion: "Bogotá",
  modalidad: "Híbrido",
  seniority: "Semi-Senior",
  salario_min: 5000000,
  salario_max: null,
  moneda: "COP",
  empresa: "NovaTech Labs",
  empresa_descripcion: null,
  tecnologias: ["Flutter", "Firebase"],
};

Deno.test("tailor prompt carries the resume and the vacancy as tagged data", () => {
  const prompt = buildTailorPrompt(candidate, vacancy);
  assertStringIncludes(prompt, "<hoja_de_vida_base>\nExperiencia: 2 años");
  assertStringIncludes(prompt, "Empresa: NovaTech Labs");
  assertStringIncludes(prompt, "Salario: desde 5000000 COP");
  assertStringIncludes(prompt, "Tecnologías requeridas: Flutter, Firebase");
});

Deno.test("form prompt numbers the questions and includes saved answers", () => {
  const prompt = buildFormPrompt(
    candidate,
    null,
    [{ pregunta: "¿Expectativa salarial?", respuesta: "6.000.000 COP" }],
    ["¿Por qué quieres trabajar aquí?", "¿Cuál es tu disponibilidad?"],
  );
  assertStringIncludes(prompt, "0. ¿Por qué quieres trabajar aquí?");
  assertStringIncludes(prompt, "1. ¿Cuál es tu disponibilidad?");
  assertStringIncludes(prompt, "R: 6.000.000 COP");
  assertStringIncludes(prompt, "(formulario sin vacante asociada)");
});

Deno.test("questions are trimmed and limited", () => {
  assertEquals(parseQuestions([" Hola ", "", 3]), ["Hola"]);
  assertEquals(parseQuestions([]), null);
  assertEquals(parseQuestions("no"), null);
  assertEquals(parseQuestions(Array(16).fill("¿Pregunta?")), null);
  assertEquals(parseQuestions(["x".repeat(301)]), null);
});

Deno.test("answers are realigned and gaps are flagged", () => {
  assertEquals(
    alignAnswers(["a", "b", "c"], [
      { question_index: 2, answer: "tercera" },
      { question_index: 0, answer: " primera " },
    ]),
    ["primera", "[Completar: respuesta]", "tercera"],
  );
});

Deno.test("isTailoredDocuments accepts only complete documents", () => {
  assertEquals(
    isTailoredDocuments({
      resume: "CV",
      cover_letter: "Carta",
      highlighted_keywords: ["Flutter"],
    }),
    true,
  );
  assertEquals(
    isTailoredDocuments({
      resume: "CV",
      cover_letter: "",
      highlighted_keywords: [],
    }),
    false,
  );
  assertEquals(isTailoredDocuments({ resume: "CV" }), false);
  assertEquals(isTailoredDocuments(null), false);
});

Deno.test("readFormAnswers keeps well formed answers and rejects other shapes", () => {
  assertEquals(
    readFormAnswers({
      answers: [{ question_index: 0, answer: "Sí" }, {
        question_index: "1",
        answer: "x",
      }],
    }),
    [{ question_index: 0, answer: "Sí" }],
  );
  assertEquals(readFormAnswers({ respuestas: [] }), null);
  assertEquals(readFormAnswers("texto"), null);
});
