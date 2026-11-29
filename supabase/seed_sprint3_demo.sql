-- Script idempotente de sincronización de datos de demostración para Sprint 3 (#47 y #48).
-- Ejecutar en el SQL Editor de Supabase DESPUÉS de haber aplicado supabase/schema.sql.
-- Garantiza que todas las postulaciones positivas existentes queden listas para revisar.

insert into public.postulaciones (usuario_id, vacante_id, estado, created_at, updated_at)
select s.usuario_id, s.vacante_id, 'en_revision', s.created_at, s.created_at
from public.swipes s
where s.direccion = 'derecha'
on conflict (usuario_id, vacante_id) do nothing;
