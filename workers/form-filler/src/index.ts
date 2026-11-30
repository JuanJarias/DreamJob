import { launch, type Page } from '@cloudflare/playwright';
import { cleanFields, matchOption, parseAnswers, parseFormUrl, RequestError, type FillResult, type FormField } from './fields.ts';
import { collectFields } from './page.ts';
import { DEMO_FORM_HTML } from './demo_form.ts';

interface Env {
  BROWSER: Fetcher;
  SUPABASE_URL: string;
  SUPABASE_ANON_KEY: string;
}

type RawField = ReturnType<typeof collectFields>[number];

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, content-type',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', ...CORS },
  });
}

/** Only signed-in DreamJob users can drive the browser. */
async function requireUser(request: Request, env: Env): Promise<void> {
  const auth = request.headers.get('Authorization') ?? '';
  if (!auth.startsWith('Bearer ')) {
    throw new RequestError('unauthorized', 'Debes iniciar sesión para usar el llenado automático', 401);
  }
  const response = await fetch(`${env.SUPABASE_URL}/auth/v1/user`, {
    headers: { Authorization: auth, apikey: env.SUPABASE_ANON_KEY },
  });
  if (!response.ok) {
    throw new RequestError('unauthorized', 'Tu sesión expiró, vuelve a iniciar sesión', 401);
  }
}

async function openForm(env: Env, url: URL) {
  const browser = await launch(env.BROWSER);
  const page = await browser.newPage();
  await page.setViewportSize({ width: 430, height: 900 });
  try {
    await page.goto(url.toString(), { waitUntil: 'networkidle', timeout: 20000 });
  } catch {
    await browser.close();
    throw new RequestError('page_unreachable', 'No pudimos abrir el formulario. Revisa el enlace.', 502);
  }
  return { browser, page };
}

async function readFields(page: Page): Promise<{ fields: FormField[]; raw: RawField[] }> {
  const raw = await page.evaluate(collectFields);
  const fields = cleanFields(raw.map((f, index) => ({ index, label: f.label, type: f.type as FormField['type'], required: f.required, options: f.options })));
  return { fields, raw };
}

async function fillField(page: Page, raw: RawField, field: FormField, value: string): Promise<FillResult> {
  const result = { index: field.index, label: field.label, value };
  if (!value.trim()) return { ...result, status: 'skipped', reason: 'Sin respuesta' };
  if (raw.key.startsWith('radio:')) {
    const option = matchOption(field.options, value);
    if (!option) return { ...result, status: 'skipped', reason: 'Ninguna opción coincide' };
    const name = raw.key.slice('radio:'.length);
    const radios = page.locator(`input[type="radio"][name="${name.replace(/"/g, '\\"')}"]`);
    await radios.nth(field.options.indexOf(option)).check();
    return { ...result, value: option, status: 'filled' };
  }
  const control = page.locator('input, textarea, select').nth(Number(raw.key.slice('control:'.length)));
  if (raw.type === 'select') {
    const option = matchOption(field.options, value);
    if (!option) return { ...result, status: 'skipped', reason: 'Ninguna opción coincide' };
    await control.selectOption({ label: option });
    return { ...result, value: option, status: 'filled' };
  }
  await control.fill(value);
  return { ...result, status: 'filled' };
}

async function handleExtract(request: Request, env: Env): Promise<Response> {
  const body = (await request.json().catch(() => ({}))) as { url?: unknown };
  const url = parseFormUrl(body.url);
  const { browser, page } = await openForm(env, url);
  try {
    const { fields } = await readFields(page);
    if (fields.length === 0) {
      throw new RequestError('no_fields', 'No encontramos campos para llenar en esa página', 422);
    }
    return json({ url: url.toString(), title: await page.title(), fields });
  } finally {
    await browser.close();
  }
}

async function handleFill(request: Request, env: Env): Promise<Response> {
  const body = (await request.json().catch(() => ({}))) as { url?: unknown; answers?: unknown };
  const url = parseFormUrl(body.url);
  const answers = parseAnswers(body.answers);
  const { browser, page } = await openForm(env, url);
  try {
    const { fields, raw } = await readFields(page);
    const results: FillResult[] = [];
    for (const answer of answers) {
      const field = fields.find((f) => f.index === answer.index);
      if (!field) {
        results.push({ index: answer.index, label: '', value: answer.value, status: 'skipped', reason: 'El campo ya no existe en la página' });
        continue;
      }
      try {
        results.push(await fillField(page, raw[field.index], field, answer.value));
      } catch {
        results.push({ index: field.index, label: field.label, value: answer.value, status: 'skipped', reason: 'No se pudo escribir en el campo' });
      }
    }
    // The candidate reviews the screenshot and submits by hand; the worker
    // never presses the submit button.
    const screenshot = await page.screenshot({ fullPage: true, type: 'jpeg', quality: 60 });
    return json({
      url: url.toString(),
      results,
      screenshot: `data:image/jpeg;base64,${toBase64(screenshot)}`,
    });
  } finally {
    await browser.close();
  }
}

function toBase64(bytes: Uint8Array): string {
  let binary = '';
  for (let i = 0; i < bytes.length; i += 0x8000) {
    binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  }
  return btoa(binary);
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const { pathname } = new URL(request.url);
    if (request.method === 'OPTIONS') return new Response(null, { headers: CORS });
    if (request.method === 'GET' && pathname === '/demo') {
      return new Response(DEMO_FORM_HTML, { headers: { 'Content-Type': 'text/html; charset=utf-8' } });
    }
    try {
      if (request.method === 'POST' && pathname === '/extract') {
        await requireUser(request, env);
        return await handleExtract(request, env);
      }
      if (request.method === 'POST' && pathname === '/fill') {
        await requireUser(request, env);
        return await handleFill(request, env);
      }
      return json({ error: 'not_found', message: 'Ruta no encontrada' }, 404);
    } catch (error) {
      if (error instanceof RequestError) {
        return json({ error: error.code, message: error.message }, error.status);
      }
      console.error('form-filler failed', error);
      return json({ error: 'internal', message: 'El llenado automático falló, intenta de nuevo' }, 500);
    }
  },
};
