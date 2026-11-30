import { assertEquals } from "jsr:@std/assert@1.0.13";
import {
  base64UrlEncode,
  buildFcmMessage,
  isStaleToken,
  parseServiceAccount,
  safeEqual,
  unsignedJwt,
} from "./push.ts";

const notification = {
  id: "n-1",
  usuario_id: "u-1",
  tipo: "match_nuevo",
  titulo: "¡Tienes un nuevo match!",
  cuerpo: "NovaTech quiere avanzar contigo",
  vacante_id: "v-1",
  postulacion_id: null,
};

Deno.test("buildFcmMessage keeps only string data and a high priority Android push", () => {
  const { message } = buildFcmMessage("device-token", notification);
  assertEquals(message.token, "device-token");
  assertEquals(message.notification.title, "¡Tienes un nuevo match!");
  assertEquals(message.data, {
    notificacion_id: "n-1",
    tipo: "match_nuevo",
    vacante_id: "v-1",
  });
  assertEquals(message.android.priority, "HIGH");
});

Deno.test("isStaleToken detects tokens FCM no longer accepts", () => {
  assertEquals(isStaleToken(404, ""), true);
  assertEquals(
    isStaleToken(400, '{"error":{"details":[{"errorCode":"UNREGISTERED"}]}}'),
    true,
  );
  assertEquals(
    isStaleToken(400, '{"error":{"message":"Invalid JSON payload"}}'),
    false,
  );
  assertEquals(isStaleToken(500, ""), false);
});

Deno.test("parseServiceAccount accepts only complete service accounts", () => {
  assertEquals(parseServiceAccount(undefined), null);
  assertEquals(parseServiceAccount("{not json"), null);
  assertEquals(parseServiceAccount('{"project_id":"p"}'), null);
  const account = parseServiceAccount(
    '{"project_id":"p","client_email":"bot@p.iam.gserviceaccount.com","private_key":"k"}',
  );
  assertEquals(account?.project_id, "p");
});

Deno.test("unsignedJwt asks for the FCM scope with a one hour lifetime", () => {
  const jwt = unsignedJwt(
    {
      project_id: "p",
      client_email: "bot@p.iam.gserviceaccount.com",
      private_key: "k",
    },
    1000,
  );
  const [header, claims] = jwt.split(".").map((part) =>
    JSON.parse(atob(part.replace(/-/g, "+").replace(/_/g, "/")))
  );
  assertEquals(header.alg, "RS256");
  assertEquals(
    claims.scope,
    "https://www.googleapis.com/auth/firebase.messaging",
  );
  assertEquals(claims.exp - claims.iat, 3600);
});

Deno.test("base64UrlEncode and safeEqual", () => {
  assertEquals(base64UrlEncode(new Uint8Array([251, 255])), "-_8");
  assertEquals(safeEqual("secret", "secret"), true);
  assertEquals(safeEqual("secret", "secreto"), false);
});
