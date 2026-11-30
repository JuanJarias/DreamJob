// Pure helpers of the push sender, kept apart from index.ts so they can be
// unit tested with `deno test`.

export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
}

export interface NotificationRow {
  id: string;
  usuario_id: string;
  tipo: string;
  titulo: string;
  cuerpo: string;
  vacante_id: string | null;
  postulacion_id: string | null;
}

export const FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
export const DEFAULT_TOKEN_URI = "https://oauth2.googleapis.com/token";

export function parseServiceAccount(
  raw: string | undefined,
): ServiceAccount | null {
  if (!raw) return null;
  try {
    const value = JSON.parse(raw);
    if (
      typeof value?.project_id === "string" &&
      typeof value?.client_email === "string" &&
      typeof value?.private_key === "string"
    ) {
      return value as ServiceAccount;
    }
  } catch {
    // Fall through to null: a broken secret behaves as a missing one.
  }
  return null;
}

/** FCM HTTP v1 message for one device. Data values must be strings. */
export function buildFcmMessage(token: string, notification: NotificationRow) {
  const data: Record<string, string> = {
    notificacion_id: notification.id,
    tipo: notification.tipo,
  };
  if (notification.vacante_id) data.vacante_id = notification.vacante_id;
  if (notification.postulacion_id) {
    data.postulacion_id = notification.postulacion_id;
  }
  return {
    message: {
      token,
      notification: { title: notification.titulo, body: notification.cuerpo },
      data,
      android: {
        priority: "HIGH",
        notification: { tag: notification.tipo },
      },
    },
  };
}

/** FCM answers 404 UNREGISTERED or 400 INVALID_ARGUMENT for dead tokens. */
export function isStaleToken(status: number, body: string): boolean {
  if (status === 404) return true;
  return status === 400 &&
    /UNREGISTERED|registration token is not a valid/i.test(body);
}

export function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === "string"
    ? new TextEncoder().encode(input)
    : input;
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(
    /=+$/,
    "",
  );
}

/** Header and claims of the JWT exchanged for a Google OAuth token. */
export function unsignedJwt(
  account: ServiceAccount,
  nowSeconds: number,
): string {
  const header = { alg: "RS256", typ: "JWT" };
  const claims = {
    iss: account.client_email,
    scope: FCM_SCOPE,
    aud: account.token_uri ?? DEFAULT_TOKEN_URI,
    iat: nowSeconds,
    exp: nowSeconds + 3600,
  };
  return `${base64UrlEncode(JSON.stringify(header))}.${
    base64UrlEncode(JSON.stringify(claims))
  }`;
}

export function pemToPkcs8(pem: string): Uint8Array<ArrayBuffer> {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  return Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
}

/** Constant-time comparison for the shared webhook secret. */
export function safeEqual(a: string, b: string): boolean {
  const left = new TextEncoder().encode(a);
  const right = new TextEncoder().encode(b);
  let diff = left.length ^ right.length;
  for (let i = 0; i < Math.max(left.length, right.length); i++) {
    diff |= (left[i] ?? 0) ^ (right[i] ?? 0);
  }
  return diff === 0;
}
