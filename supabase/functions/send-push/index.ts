// Sends every new row of public.notificaciones as a push notification through
// Firebase Cloud Messaging (#54). It is called by a database trigger with a
// shared secret, not by the app, so it runs without a user JWT.
import { createClient } from "npm:@supabase/supabase-js@2.119.2";
import {
  base64UrlEncode,
  buildFcmMessage,
  DEFAULT_TOKEN_URI,
  isStaleToken,
  type NotificationRow,
  parseServiceAccount,
  pemToPkcs8,
  safeEqual,
  type ServiceAccount,
  unsignedJwt,
} from "./push.ts";

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

let cachedToken: { value: string; expiresAt: number } | null = null;

async function googleAccessToken(account: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.expiresAt - 60 > now) return cachedToken.value;

  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToPkcs8(account.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const unsigned = unsignedJwt(account, now);
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      key,
      new TextEncoder().encode(unsigned),
    ),
  );
  const response = await fetch(account.token_uri ?? DEFAULT_TOKEN_URI, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${base64UrlEncode(signature)}`,
    }),
  });
  if (!response.ok) {
    throw new Error(
      `Google OAuth failed: ${response.status} ${await response.text()}`,
    );
  }
  const data = await response.json();
  cachedToken = {
    value: data.access_token,
    expiresAt: now + (data.expires_in ?? 3600),
  };
  return cachedToken.value;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const expected = Deno.env.get("PUSH_WEBHOOK_SECRET");
  const received = req.headers.get("x-push-secret") ?? "";
  if (!expected || !safeEqual(received, expected)) {
    return json({ error: "unauthorized" }, 401);
  }

  const account = parseServiceAccount(Deno.env.get("FCM_SERVICE_ACCOUNT"));
  if (!account) return json({ error: "push_not_configured" }, 503);

  const body = await req.json().catch(() => null);
  if (typeof body?.notification_id !== "string") {
    return json({ error: "bad_request" }, 400);
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const { data: notification, error } = await admin
    .from("notificaciones")
    .select("id, usuario_id, tipo, titulo, cuerpo, vacante_id, postulacion_id")
    .eq("id", body.notification_id)
    .maybeSingle();
  if (error) {
    return json({ error: "database_error", message: error.message }, 500);
  }
  if (!notification) return json({ sent: 0, reason: "notification_not_found" });

  const { data: devices, error: devicesError } = await admin
    .from("dispositivos_push")
    .select("token")
    .eq("usuario_id", notification.usuario_id);
  if (devicesError) {
    return json(
      { error: "database_error", message: devicesError.message },
      500,
    );
  }
  if (!devices?.length) return json({ sent: 0, reason: "no_devices" });

  const accessToken = await googleAccessToken(account);
  const endpoint =
    `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`;
  let sent = 0;
  const stale: string[] = [];

  for (const { token } of devices) {
    const response = await fetch(endpoint, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(
        buildFcmMessage(token, notification as NotificationRow),
      ),
    });
    if (response.ok) {
      sent++;
      continue;
    }
    const text = await response.text();
    if (isStaleToken(response.status, text)) {
      stale.push(token);
    } else {
      console.error("FCM send failed", response.status, text);
    }
  }

  if (stale.length) {
    await admin.from("dispositivos_push").delete().in("token", stale);
  }
  return json({ sent, removed: stale.length });
});
