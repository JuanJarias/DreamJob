/** A fillable control found in an external application form. */
export interface FormField {
  /** Position among the fillable controls, stable between page loads. */
  index: number;
  label: string;
  type: 'text' | 'textarea' | 'select' | 'radio';
  required: boolean;
  options: string[];
}

export interface FieldAnswer {
  index: number;
  value: string;
}

export interface FillResult {
  index: number;
  label: string;
  value: string;
  status: 'filled' | 'skipped';
  reason?: string;
}

const MAX_FIELDS = 15;
const MAX_LABEL = 300;
const MAX_VALUE = 2000;

export function normalize(text: string): string {
  return text
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9ñ ]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

/** Picks the option a free text answer refers to, or null when none fits. */
export function matchOption(options: string[], answer: string): string | null {
  const wanted = normalize(answer);
  if (!wanted) return null;
  const exact = options.find((o) => normalize(o) === wanted);
  if (exact) return exact;
  const contained = options.find((o) => {
    const option = normalize(o);
    return option.length > 0 && (wanted.startsWith(option) || option.startsWith(wanted));
  });
  if (contained) return contained;
  const affirmative = /^(si|yes|claro|afirmativo)\b/.test(wanted);
  const negative = /^(no|negativo)\b/.test(wanted);
  if (affirmative) return options.find((o) => normalize(o) === 'si') ?? null;
  if (negative) return options.find((o) => normalize(o) === 'no') ?? null;
  return null;
}

/** Keeps the field list small and its labels readable for the agent. */
export function cleanFields(raw: FormField[]): FormField[] {
  return raw
    .filter((f) => f.label.trim().length > 0)
    .slice(0, MAX_FIELDS)
    .map((f) => ({
      ...f,
      label: f.label.replace(/\s+/g, ' ').replace(/\s*\*\s*$/, '').trim().slice(0, MAX_LABEL),
      options: f.options.map((o) => o.trim()).filter(Boolean).slice(0, 30),
    }));
}

/** Validates the answers sent by the app before touching the page. */
export function parseAnswers(input: unknown): FieldAnswer[] {
  if (!Array.isArray(input) || input.length === 0) {
    throw new RequestError('invalid_answers', 'No hay respuestas para llenar el formulario');
  }
  if (input.length > MAX_FIELDS) {
    throw new RequestError('invalid_answers', `Máximo ${MAX_FIELDS} respuestas por formulario`);
  }
  return input.map((item) => {
    const index = (item as FieldAnswer)?.index;
    const value = (item as FieldAnswer)?.value;
    if (!Number.isInteger(index) || index < 0 || typeof value !== 'string') {
      throw new RequestError('invalid_answers', 'Las respuestas no tienen el formato esperado');
    }
    return { index, value: value.slice(0, MAX_VALUE) };
  });
}

/** Only public http(s) pages can be opened by the browser. */
export function parseFormUrl(input: unknown): URL {
  if (typeof input !== 'string') {
    throw new RequestError('invalid_url', 'Falta el enlace del formulario');
  }
  let url: URL;
  try {
    url = new URL(input.trim());
  } catch {
    throw new RequestError('invalid_url', 'El enlace del formulario no es válido');
  }
  if (url.protocol !== 'https:' && url.protocol !== 'http:') {
    throw new RequestError('invalid_url', 'El enlace debe empezar por https://');
  }
  const host = url.hostname.toLowerCase();
  const privateHost =
    host === 'localhost' ||
    host.endsWith('.local') ||
    host.endsWith('.internal') ||
    /^(127\.|10\.|192\.168\.|169\.254\.|0\.)/.test(host) ||
    /^172\.(1[6-9]|2\d|3[01])\./.test(host) ||
    host.startsWith('[');
  if (privateHost) {
    throw new RequestError('invalid_url', 'Solo se pueden abrir formularios públicos');
  }
  return url;
}

export class RequestError extends Error {
  readonly code: string;
  readonly status: number;

  constructor(code: string, message: string, status = 400) {
    super(message);
    this.code = code;
    this.status = status;
  }
}
