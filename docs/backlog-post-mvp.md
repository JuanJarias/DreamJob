# Backlog Post-MVP: implementación y configuración

Este documento resume cómo quedaron implementadas las historias `HU-POST-01` a `HU-POST-05` (#51 a #55), qué decisiones se tomaron y qué hay que configurar en Supabase y Google para que funcionen fuera de las pruebas.

## Resumen por historia

| Historia | Qué hace | Dónde está |
|---|---|---|
| #55 Bloqueo de empresas y filtro salarial | El candidato bloquea una empresa desde el detalle de la vacante y deja de verla en el mazo. El filtro salarial estricto solo muestra vacantes con rango salarial completo (mínimo y máximo publicados) cuyo tope alcanza su salario mínimo. | `app/lib/features/deck_filters/`, tabla `empresas_bloqueadas`, columna `usuarios.filtro_salarial_estricto` |
| #54 Notificaciones en tiempo real | Triggers en `postulaciones` crean notificaciones cuando hay un nuevo postulante (reclutador), un match, una entrevista agendada o un cambio de estado (candidato). La app las recibe por Supabase Realtime, muestra una alerta dentro de la app y una campana con contador. | `app/lib/features/notifications/`, tabla `notificaciones`, función `notificar_cambio_postulacion` |
| #51 Google y códigos OTP de Gmail | Botón "Continuar con Google" en el login. Una cuenta nueva completa ciudad y fecha de nacimiento antes de crear su perfil de candidato. Con el permiso `gmail.readonly` la app lee los correos del último día y extrae los códigos de verificación. | `app/lib/features/auth/`, `app/lib/features/gmail/` |
| #52 Agente de IA para CV y carta | El candidato sube su hoja de vida en PDF o Word (.docx) o la pega como texto. Desde el detalle de una vacante, el agente reescribe la hoja de vida base con las palabras clave de la vacante y redacta la carta. La app calcula el puntaje ATS antes y después. | `supabase/functions/career-agent/`, `app/lib/features/career_agent/`, tabla `documentos_adaptados` |
| #53 Formularios externos y bitácora ATS | El candidato pega el enlace del formulario de la empresa. Un navegador real (Playwright en Cloudflare) lee las preguntas, se usan primero sus respuestas frecuentes y el agente redacta el resto. Después Playwright escribe las respuestas en el portal y devuelve una captura, sin enviar nada. Cada acción queda en una bitácora que no se puede editar ni borrar. | `app/lib/features/career_agent/`, `workers/form-filler/`, tablas `respuestas_frecuentes` y `bitacora_ats` |

## Decisiones de diseño

- **Notificaciones dentro de la app, no push del sistema operativo.** Las notificaciones push nativas requieren Firebase Cloud Messaging y archivos de configuración por plataforma que el proyecto no tiene. Supabase Realtime entrega los avisos al instante mientras la app está abierta, y la tabla `notificaciones` queda lista para conectarle FCM después.
- **La bitácora ATS es append-only.** `bitacora_ats` solo admite `select` e `insert` para usuarios autenticados. Ni el dueño puede editar o borrar una entrada, así que sirve como registro auditable.
- **El agente nunca "envía" formularios por el candidato.** Playwright llena los campos en el portal y devuelve una captura de cómo quedó, pero nunca presiona Enviar. El candidato revisa, envía él mismo y marca el envío, que queda registrado con todas las respuestas.
- **Playwright corre en un Cloudflare Worker con Browser Run** (`workers/form-filler`), porque las Edge Functions de Supabase no traen navegador. El worker solo atiende a usuarios con sesión de DreamJob (valida el JWT contra Supabase Auth), solo abre páginas públicas y sirve en `/demo` un formulario de una empresa ficticia para las demostraciones, ya que los portales reales piden login y captchas.
- **El puntaje ATS se calcula en la app, no con IA.** Es determinista: el porcentaje de palabras clave de la vacante (tecnologías requeridas y términos más repetidos de la descripción) que aparecen en la hoja de vida. Así el antes y el después se pueden comparar y probar.
- **La API key del modelo nunca llega a la app.** La Edge Function `career-agent` llama a DeepSeek (`deepseek-flash`, el modelo rápido) en modo JSON, valida la forma de la respuesta y usa el JWT del usuario, de modo que lee los datos con las mismas políticas RLS de la app.

## Configuración necesaria

### 1. Base de datos

Ejecutar `supabase/schema.sql` completo en el SQL Editor. Es idempotente. Si el proyecto usa Realtime, el bloque final agrega `notificaciones` a la publicación `supabase_realtime`.

### 2. Google OAuth (#51)

1. En Google Cloud Console, crear un cliente OAuth de tipo "Aplicación web" y habilitar la **Gmail API**.
2. En la pantalla de consentimiento agregar el scope `https://www.googleapis.com/auth/gmail.readonly`. Es un scope restringido: mientras la app no pase la verificación de Google, solo funciona para los usuarios agregados como **usuarios de prueba**.
3. En Supabase, en Authentication > Sign In / Providers > Google, pegar el Client ID y el Client Secret.
4. En Authentication > URL Configuration, agregar `co.dreamjob.app://login-callback` a las Redirect URLs.
5. Para conectar Gmail desde una cuenta creada con correo y contraseña, activar **Manual Linking** en Authentication > Sign In / Providers.

El deep link ya está declarado en `AndroidManifest.xml` y en `Info.plist`.

### 3. Agente de IA (#52 y #53)

```bash
supabase secrets set DEEPSEEK_API_KEY=<clave>
supabase functions deploy career-agent
```

Si la función no está desplegada o falta la clave, la app muestra un mensaje en español y el resto de flujos sigue funcionando.

### 4. Llenado de formularios con Playwright (#53)

El worker ya está desplegado en `https://dreamjob-form-filler.santiagoespinosagiraldo1.workers.dev`. Para desplegarlo en otra cuenta:

```bash
cd workers/form-filler
npm ci
npx wrangler deploy
npx wrangler secret put SUPABASE_URL
npx wrangler secret put SUPABASE_ANON_KEY
```

La app usa esa URL por defecto; se cambia con `--dart-define=FORM_FILLER_URL=<url>`.

## Cómo probarlo

- Flutter: `cd app && flutter analyze && flutter test`.
- RLS: el workflow de CI corre `supabase/tests/rls.sql`, que ahora cubre las tablas nuevas.
- Edge Function: `cd supabase/functions/career-agent && deno test agent_test.ts`.
- Worker de Playwright: `cd workers/form-filler && npm test`.

### Recorrido de demostración (cuenta `carlos.demo@dreamjob.co`)

1. **#55:** abrir una vacante del mazo, tocar el ícono de bloqueo y confirmar. La empresa desaparece del mazo. En Perfil > Filtros del mazo se puede desbloquear y activar el filtro salarial estricto.
2. **#54:** con la reclutadora (`laura.demo@dreamjob.co`) aprobar a Carlos en una vacante. En la sesión de Carlos aparece la alerta "¡Tienes un nuevo match!" y la campana suma uno.
3. **#52:** en el detalle de una vacante, "Adaptar CV y carta". Tocar "Subir PDF o Word (.docx)" (o pegar el texto), revisar, guardar y tocar "Adaptar con IA".
4. **#53:** en el detalle, "Diligenciar formulario externo". Tocar "Usar formulario de prueba" y "Leer preguntas desde el enlace": Playwright abre la página y el agente redacta las respuestas. Revisarlas, tocar "Llenar el formulario en el portal" y ver la captura de cómo quedó. Tocar "Ya envié el formulario" y ver los registros en Perfil > Bitácora ATS.
5. **#51:** en el login, "Continuar con Google". Después, en Perfil > Códigos de verificación, ver los códigos recibidos en Gmail.
