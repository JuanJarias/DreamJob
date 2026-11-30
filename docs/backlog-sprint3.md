# Backlog del Sprint 3 — DreamJob (Cierre del MVP)

## 1. Objetivo del Sprint 3

> **Objetivo del Sprint 3:** Cerrar el flujo principal del MVP conectando ambos lados del proceso de selección: permitir que los reclutadores evalúen a los candidatos interesados para concretar el match mutuo, dar visibilidad real al estado de cada postulación, coordinar la agenda de entrevistas y ofrecer al candidato un espacio práctico de preparación con el Coach.

- **Fecha límite del sprint:** 29 de noviembre de 2026
- **Milestone en GitHub:** `Sprint 3 — Cierre del MVP` (`#47` a `#50`)
- **Estado de cierre (`v3.0.0`):** Completado (`#47`, `#48` y `#49`); el módulo Coach (`#50` / `HU-S3-04`: `HU-07` y `HU-08`) se canceló por tiempo y se pospone para un sprint posterior.

---

## 2. Correspondencia con Issues de GitHub

| Issue GitHub | Historias detalladas | Estado | Alcance principal |
|---|---|---|---|
| **#47** `[HU-S3-01]` | `HU-01` y `HU-02` | Completado | Revisión de candidatos postulados por vacante, match bidireccional y bandeja de conexiones |
| **#48** `[HU-S3-02]` | `HU-03` y `HU-04` | Completado | Seguimiento de postulaciones por etapa, filtros, línea temporal y notas del reclutador |
| **#49** `[HU-S3-03]` | `HU-05` y `HU-06` | Completado | Programación y agenda de entrevistas con retroalimentación posterior |
| **#50** `[HU-S3-04]` | `HU-07` y `HU-08` | Cancelado por tiempo | Módulo de preparación guiada STAR e historial de sesiones con Coach (diferido a un sprint posterior) |

---

## 3. Historias de Usuario y Criterios de Aceptación

### HU-01 — Revisión de candidatos postulados por vacante
- **Rol:** Reclutador
- **Historia:** Como reclutador, quiero consultar los perfiles de los candidatos que deslizaron a la derecha en mis vacantes y decidir si los apruebo o los descarto, para enfocar el proceso únicamente en las personas que se ajustan a lo que busca mi empresa.
- **Criterios de aceptación:**
  1. Desde cada vacante publicada en el panel de la empresa, el reclutador puede abrir el listado de candidatos pendientes por revisar que manifestaron interés en esa oferta.
  2. Cada ficha de candidato muestra su nombre, ciudad, edad, nivel de experiencia, expectativa salarial mínima, resumen profesional y las tecnologías que domina (resaltando las que coinciden con los requisitos del cargo).
  3. El reclutador cuenta con acciones claras para aprobar o descartar al postulante; una vez tomada la decisión, el candidato sale de la bandeja de pendientes de esa vacante.
  4. Cuando una vacante aún no tiene postulantes nuevos o ya fueron evaluados todos, la pantalla muestra un mensaje claro en español informando que no hay perfiles pendientes por revisar.

### HU-02 — Confirmación de match bidireccional y bandeja de conexiones
- **Rol:** Candidato y Reclutador
- **Historia:** Como usuario de la aplicación, quiero que se genere un match cuando el candidato y la empresa coincidan en su interés sobre una vacante y poder consultar mis conexiones confirmadas en un solo lugar, para dar el siguiente paso hacia el contacto y la entrevista.
- **Criterios de aceptación:**
  1. Al aprobar el reclutador a un candidato que previamente se había postulado a la vacante, el sistema registra el match mutuo de forma inmediata sin duplicar conexiones existentes para el mismo par candidato-oferta.
  2. Al concretarse el match, se muestra al reclutador una confirmación visual en pantalla con la opción directa de agendar entrevista o continuar revisando perfiles.
  3. Tanto el candidato como el reclutador disponen de una vista de matches activos ordenada del más reciente al más antiguo, mostrando empresa, cargo, fecha de conexión y correo de contacto de la contraparte.
  4. Cada usuario visualiza únicamente los matches que pertenecen a su cuenta o a las vacantes de su propia empresa.

### HU-03 — Seguimiento del estado de las postulaciones
- **Rol:** Candidato
- **Historia:** Como candidato, quiero ver en qué etapa se encuentra cada vacante a la que me postulé (en revisión, match confirmado, en entrevista o proceso cerrado), para llevar control real de mis procesos sin quedarme esperando sin respuesta.
- **Criterios de aceptación:**
  1. En la sección Mis Postulaciones, cada oferta muestra una etiqueta diferenciada según su etapa actual: `En revisión`, `Match confirmado`, `En entrevista` o `Proceso cerrado`.
  2. Incluye filtros rápidos en la parte superior para ver todas las postulaciones o consultar únicamente las de una etapa específica.
  3. Cada tarjeta presenta el nombre y monograma de la empresa, el cargo, la modalidad, la fecha de la última actualización y, si existe, la nota informativa registrada por el reclutador.
  4. Al tocar cualquiera de las tarjetas, el candidato accede al detalle de la vacante junto con el resumen cronológico de su avance en el proceso.

### HU-04 — Actualización de etapa y comentarios sobre postulantes
- **Rol:** Reclutador
- **Historia:** Como reclutador, quiero actualizar la etapa de un candidato dentro de mis vacantes y dejarle una nota breve cuando avance o finalice su proceso, para mantener ordenados mis procesos de selección y dar retroalimentación oportuna.
- **Criterios de aceptación:**
  1. Desde el detalle de un match o postulante evaluado, el reclutador puede actualizar el estado del proceso (por ejemplo, pasar a `En entrevista` o marcar como `Proceso cerrado`).
  2. Permite escribir una observación opcional de hasta 280 caracteres (como instrucciones generales o motivo de cierre) que queda visible para el candidato en su bandeja de postulaciones.
  3. Al guardar el cambio, la nueva etapa se refleja de inmediato tanto en la vista del reclutador como en el seguimiento del candidato.

### HU-05 — Programación de entrevistas asociadas a un match
- **Rol:** Reclutador
- **Historia:** Como reclutador, quiero programar entrevistas para los candidatos con los que ya tengo match indicando etapa, fecha, hora, modalidad y detalles de acceso, para formalizar los encuentros sin depender de herramientas externas.
- **Criterios de aceptación:**
  1. Desde un match activo, el reclutador accede a un formulario para agendar entrevista definiendo: etapa (`Llamada inicial`, `Entrevista técnica` o `Entrevista final`), fecha, hora, modalidad (`Virtual` o `Presencial`), enlace o dirección del encuentro y notas de preparación opcionales.
  2. Valida en español que los campos obligatorios estén completos y que la fecha y hora seleccionadas sean posteriores al momento actual antes de permitir guardar.
  3. Al registrar la entrevista, la postulación asociada pasa automáticamente al estado `En entrevista` y la cita queda disponible en la agenda de ambas partes.
  4. El reclutador puede reprogramar la fecha, actualizar el enlace/ubicación o cancelar una entrevista pendiente indicando el motivo.

### HU-06 — Agenda de entrevistas y registro de retroalimentación
- **Rol:** Candidato y Reclutador
- **Historia:** Como candidato o reclutador, quiero consultar mi agenda de entrevistas próximas y pasadas y registrar apuntes tras cada encuentro, para tener claras mis citas pendientes y conservar un balance de cómo avanzó cada etapa.
- **Criterios de aceptación:**
  1. La sección Entrevistas organiza las citas en dos grupos claros: próximas (ordenadas por la fecha más cercana) y realizadas o canceladas.
  2. Cada tarjeta muestra empresa o nombre del candidato según el rol, cargo, etapa de entrevista, fecha y hora, modalidad, enlace o lugar y estado actual (`Programada`, `Realizada` o `Cancelada`).
  3. Cuando una entrevista ya se llevó a cabo, el reclutador puede marcarla como `Realizada` y el candidato puede guardar una nota personal de balance sobre cómo le fue y qué puntos desea reforzar.
  4. Si el usuario aún no tiene entrevistas agendadas, se presenta un estado vacío comprensible en español explicando cómo se habilitan a partir de un match.

### HU-07 — Práctica guiada con el Coach de entrevistas *(Cancelada por tiempo)*
- **Rol:** Candidato
- **Estado:** Cancelada por tiempo al cierre del Sprint 3 (`#50` / `HU-S3-04`); se puede retomar en un sprint posterior.
- **Historia:** Como candidato, quiero realizar sesiones simuladas de preparación respondiendo preguntas frecuentes de entrevista con guía basada en el método STAR, para llegar más seguro y estructurar mejor mis respuestas antes de hablar con la empresa.
- **Criterios de aceptación:**
  1. Desde la sección Coach (o desde el detalle de una entrevista próxima), el candidato puede iniciar una sesión de práctica eligiendo el tipo de entrenamiento: entrevista conductual, técnica junior o preparación asociada a una vacante específica.
  2. Durante la sesión se presenta una secuencia corta de preguntas prácticas acompañadas de recordatorios breves sobre cómo estructurar la respuesta bajo el esquema Situación, Tarea, Acción y Resultado (STAR).
  3. Al completar las respuestas, el módulo calcula un puntaje orientativo de 1 a 10 (evaluando extensión, claridad y cobertura de los pasos STAR) y entrega consejos concretos en español sobre qué aspectos fortalecer.
  4. El candidato puede abandonar una práctica en curso en cualquier momento con confirmación previa sin guardar registros incompletos.

### HU-08 — Historial de sesiones y consejos del Coach *(Cancelada por tiempo)*
- **Rol:** Candidato
- **Estado:** Cancelada por tiempo al cierre del Sprint 3 (`#50` / `HU-S3-04`); se puede retomar en un sprint posterior.
- **Historia:** Como candidato, quiero revisar el historial de mis prácticas anteriores en el Coach junto con el puntaje y los consejos recibidos en cada una, para repasar mis puntos de mejora antes de asistir a una entrevista real.
- **Criterios de aceptación:**
  1. En la pantalla principal del Coach se lista el historial de sesiones completadas por el candidato autenticado, ordenadas de la más reciente a la más antigua.
  2. Cada registro muestra el tipo de práctica o empresa relacionada, la fecha, la duración aproximada, el puntaje obtenido y un resumen del consejo principal, destacando visualmente la sesión más reciente.
  3. Al tocar una sesión del historial, el candidato puede abrir el detalle completo con las respuestas que redactó y las recomendaciones recibidas en esa práctica.
