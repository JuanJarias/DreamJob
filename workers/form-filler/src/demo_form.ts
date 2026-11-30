/**
 * Application form of a fictional company, served by the worker itself so the
 * demo does not depend on a real job portal (captchas, logins, rate limits).
 */
export const DEMO_FORM_HTML = `<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Nubeluz Software · Postulación</title>
<style>
  :root { --ink: #10213f; --muted: #5d6b82; --line: #d9e0ea; --accent: #1f4fd8; }
  * { box-sizing: border-box; }
  body { margin: 0; font-family: system-ui, -apple-system, Segoe UI, Roboto, sans-serif; background: #f4f6fa; color: var(--ink); }
  header { background: var(--ink); color: #fff; padding: 20px 16px; }
  header h1 { margin: 0; font-size: 20px; }
  header p { margin: 4px 0 0; opacity: .8; font-size: 14px; }
  form { max-width: 560px; margin: 16px auto; background: #fff; border-radius: 16px; padding: 20px 16px; border: 1px solid var(--line); }
  label, legend { display: block; font-weight: 600; font-size: 14px; margin: 14px 0 6px; }
  input[type=text], input[type=email], input[type=tel], input[type=url], input[type=number], textarea, select {
    width: 100%; padding: 10px 12px; border: 1px solid var(--line); border-radius: 10px; font: inherit; background: #fbfcfe;
  }
  textarea { min-height: 96px; resize: vertical; }
  fieldset { border: 0; padding: 0; margin: 0; }
  .radio { display: inline-flex; gap: 6px; align-items: center; font-weight: 400; margin-right: 16px; }
  button { margin-top: 20px; width: 100%; padding: 12px; border: 0; border-radius: 999px; background: var(--accent); color: #fff; font-weight: 700; font-size: 15px; }
  .note { color: var(--muted); font-size: 12px; margin-top: 12px; text-align: center; }
  #done { display: none; text-align: center; padding: 24px; }
</style>
</head>
<body>
<header>
  <h1>Nubeluz Software</h1>
  <p>Desarrollador(a) Flutter · Formulario de postulación</p>
</header>
<form id="application" onsubmit="event.preventDefault(); this.style.display='none'; document.getElementById('done').style.display='block';">
  <label for="full_name">Nombre completo *</label>
  <input id="full_name" name="full_name" type="text" required>

  <label for="email">Correo electrónico *</label>
  <input id="email" name="email" type="email" required>

  <label for="city">Ciudad de residencia</label>
  <input id="city" name="city" type="text">

  <label for="salary">¿Cuál es tu expectativa salarial mensual en COP?</label>
  <input id="salary" name="salary" type="text">

  <label for="flutter_years">Años de experiencia con Flutter</label>
  <select id="flutter_years" name="flutter_years">
    <option value="">Selecciona una opción</option>
    <option>Menos de 1 año</option>
    <option>Entre 1 y 3 años</option>
    <option>Más de 3 años</option>
  </select>

  <fieldset>
    <legend>¿Tienes disponibilidad inmediata?</legend>
    <label class="radio"><input type="radio" name="availability" value="yes"> Sí</label>
    <label class="radio"><input type="radio" name="availability" value="no"> No</label>
  </fieldset>

  <label for="motivation">¿Por qué quieres trabajar con nosotros? *</label>
  <textarea id="motivation" name="motivation" required></textarea>

  <label for="portfolio">Enlace a tu portafolio o GitHub</label>
  <input id="portfolio" name="portfolio" type="url">

  <button type="submit">Enviar postulación</button>
  <p class="note">Empresa ficticia para la demostración de DreamJob.</p>
</form>
<div id="done"><h2>¡Postulación recibida!</h2><p>Gracias por postularte.</p></div>
</body>
</html>`;
