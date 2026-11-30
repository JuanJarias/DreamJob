create extension if not exists pgcrypto;

create table if not exists public.empresas (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  descripcion text,
  monograma text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.usuarios (
  id uuid primary key references auth.users(id) on delete cascade,
  nombre text not null,
  email text not null,
  ciudad text not null,
  fecha_nacimiento date not null,
  resumen_perfil text,
  created_at timestamptz not null default now()
);

create table if not exists public.reclutadores (
  id uuid primary key references auth.users(id) on delete cascade,
  nombre text not null,
  email text not null,
  empresa_id uuid not null references public.empresas(id),
  created_at timestamptz not null default now()
);

alter table public.empresas enable row level security;
alter table public.usuarios enable row level security;
alter table public.reclutadores enable row level security;

drop policy if exists "usuarios_select_propio" on public.usuarios;
create policy "usuarios_select_propio" on public.usuarios
  for select using (id = auth.uid());

drop policy if exists "usuarios_insert_propio" on public.usuarios;
create policy "usuarios_insert_propio" on public.usuarios
  for insert with check (id = auth.uid());

drop policy if exists "usuarios_update_propio" on public.usuarios;
create policy "usuarios_update_propio" on public.usuarios
  for update using (id = auth.uid());

drop policy if exists "reclutadores_select_propio" on public.reclutadores;
create policy "reclutadores_select_propio" on public.reclutadores
  for select using (id = auth.uid());

drop policy if exists "reclutadores_update_propio" on public.reclutadores;
create policy "reclutadores_update_propio" on public.reclutadores
  for update using (id = auth.uid());

-- RLS protege la fila, pero cambiar empresa_id permitiría leer otra empresa.
revoke update on public.reclutadores from authenticated;
grant update (nombre, email) on public.reclutadores to authenticated;

drop policy if exists "empresas_select_de_mi_reclutador" on public.empresas;
create policy "empresas_select_de_mi_reclutador" on public.empresas
  for select using (
    id in (select empresa_id from public.reclutadores where id = auth.uid())
  );

drop policy if exists "empresas_update_de_mi_reclutador" on public.empresas;
create policy "empresas_update_de_mi_reclutador" on public.empresas
  for update using (
    id in (select empresa_id from public.reclutadores where id = auth.uid())
  )
  with check (
    id in (select empresa_id from public.reclutadores where id = auth.uid())
  );

create or replace function public.registrar_reclutador(
  p_nombre text,
  p_email text,
  p_empresa_nombre text,
  p_empresa_descripcion text,
  p_empresa_monograma text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_empresa_id uuid;
begin
  if v_uid is null then
    raise exception 'No autenticado';
  end if;

  insert into public.empresas (nombre, descripcion, monograma)
  values (p_empresa_nombre, p_empresa_descripcion, p_empresa_monograma)
  returning id into v_empresa_id;

  insert into public.reclutadores (id, nombre, email, empresa_id)
  values (v_uid, p_nombre, p_email, v_empresa_id);
end;
$$;

revoke all on function public.registrar_reclutador(text, text, text, text, text) from public;
grant execute on function public.registrar_reclutador(text, text, text, text, text) to authenticated;

-- ============================================================================
-- Sprint 2: Preferencias de candidato, tecnologías, vacantes y swipes
-- ============================================================================

alter table public.usuarios
  add column if not exists modalidad_preferida text;

alter table public.usuarios
  add column if not exists salario_minimo numeric;

alter table public.usuarios
  add column if not exists seniority text;

create table if not exists public.tecnologias (
  id uuid primary key default gen_random_uuid(),
  nombre text not null unique,
  categoria text not null default 'General',
  created_at timestamptz not null default now()
);

insert into public.tecnologias (nombre, categoria) values
  ('Flutter', 'Móvil'),
  ('Dart', 'Móvil'),
  ('Kotlin', 'Móvil'),
  ('Python', 'Backend / Datos'),
  ('Go', 'Backend'),
  ('Node.js', 'Backend'),
  ('Java', 'Backend'),
  ('React', 'Frontend'),
  ('TypeScript', 'Frontend'),
  ('PostgreSQL', 'Bases de datos'),
  ('SQL', 'Bases de datos'),
  ('AWS', 'Cloud / DevOps'),
  ('Docker', 'Cloud / DevOps'),
  ('Git', 'Herramientas')
on conflict (nombre) do nothing;

create table if not exists public.usuario_tecnologias (
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  tecnologia_id uuid not null references public.tecnologias(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (usuario_id, tecnologia_id)
);

create table if not exists public.vacantes (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references public.empresas(id) on delete cascade,
  reclutador_id uuid not null references public.reclutadores(id) on delete cascade,
  titulo text not null,
  descripcion text not null,
  ubicacion text not null,
  modalidad text not null check (modalidad in ('Remoto', 'Híbrido', 'Presencial')),
  salario_min numeric,
  salario_max numeric,
  moneda text not null default 'COP',
  seniority text not null default 'Practicante / Junior'
    check (seniority in ('Practicante / Junior', 'Semi-Senior', 'Senior')),
  estado text not null default 'activa'
    check (estado in ('activa', 'pausada', 'cerrada')),
  created_at timestamptz not null default now(),
  check (salario_max is null or salario_min is null or salario_max >= salario_min)
);

create table if not exists public.vacante_tecnologias (
  vacante_id uuid not null references public.vacantes(id) on delete cascade,
  tecnologia_id uuid not null references public.tecnologias(id) on delete cascade,
  primary key (vacante_id, tecnologia_id)
);

create table if not exists public.swipes (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  vacante_id uuid not null references public.vacantes(id) on delete cascade,
  direccion text not null check (direccion in ('derecha', 'izquierda')),
  created_at timestamptz not null default now(),
  unique (usuario_id, vacante_id)
);

alter table public.tecnologias enable row level security;
alter table public.usuario_tecnologias enable row level security;
alter table public.vacantes enable row level security;
alter table public.vacante_tecnologias enable row level security;
alter table public.swipes enable row level security;

-- Catálogo de tecnologías: lectura para autenticados
drop policy if exists "tecnologias_select_autenticados" on public.tecnologias;
create policy "tecnologias_select_autenticados" on public.tecnologias
  for select to authenticated using (true);

-- Tecnologías del candidato: gestión solo para el dueño
drop policy if exists "usuario_tecnologias_select_propio" on public.usuario_tecnologias;
create policy "usuario_tecnologias_select_propio" on public.usuario_tecnologias
  for select using (usuario_id = auth.uid());

drop policy if exists "usuario_tecnologias_insert_propio" on public.usuario_tecnologias;
create policy "usuario_tecnologias_insert_propio" on public.usuario_tecnologias
  for insert with check (usuario_id = auth.uid());

drop policy if exists "usuario_tecnologias_delete_propio" on public.usuario_tecnologias;
create policy "usuario_tecnologias_delete_propio" on public.usuario_tecnologias
  for delete using (usuario_id = auth.uid());

-- Empresas con vacantes activas visibles para usuarios autenticados
drop policy if exists "empresas_select_con_vacante_activa" on public.empresas;
create policy "empresas_select_con_vacante_activa" on public.empresas
  for select to authenticated using (
    exists (
      select 1 from public.vacantes v
      where v.empresa_id = empresas.id and v.estado = 'activa'
    )
  );

-- Vacantes: activas visibles para autenticados, propias visibles y editables para reclutadores de la empresa
drop policy if exists "vacantes_select_activas_o_propias" on public.vacantes;
create policy "vacantes_select_activas_o_propias" on public.vacantes
  for select to authenticated using (
    estado = 'activa'
    or empresa_id in (select empresa_id from public.reclutadores where id = auth.uid())
  );

drop policy if exists "vacantes_insert_propia_empresa" on public.vacantes;
create policy "vacantes_insert_propia_empresa" on public.vacantes
  for insert with check (
    reclutador_id = auth.uid()
    and empresa_id in (select empresa_id from public.reclutadores where id = auth.uid())
  );

drop policy if exists "vacantes_update_propia_empresa" on public.vacantes;
create policy "vacantes_update_propia_empresa" on public.vacantes
  for update using (
    empresa_id in (select empresa_id from public.reclutadores where id = auth.uid())
  )
  with check (
    empresa_id in (select empresa_id from public.reclutadores where id = auth.uid())
  );

revoke update on public.vacantes from authenticated;
grant update (
  titulo,
  descripcion,
  ubicacion,
  modalidad,
  salario_min,
  salario_max,
  moneda,
  seniority,
  estado
) on public.vacantes to authenticated;

-- Tecnologías por vacante
drop policy if exists "vacante_tecnologias_select" on public.vacante_tecnologias;
create policy "vacante_tecnologias_select" on public.vacante_tecnologias
  for select to authenticated using (
    exists (
      select 1 from public.vacantes v
      where v.id = vacante_id
        and (
          v.estado = 'activa'
          or v.empresa_id in (select empresa_id from public.reclutadores where id = auth.uid())
        )
    )
  );

drop policy if exists "vacante_tecnologias_insert" on public.vacante_tecnologias;
create policy "vacante_tecnologias_insert" on public.vacante_tecnologias
  for insert with check (
    exists (
      select 1 from public.vacantes v
      where v.id = vacante_id
        and v.empresa_id in (select empresa_id from public.reclutadores where id = auth.uid())
    )
  );

drop policy if exists "vacante_tecnologias_delete" on public.vacante_tecnologias;
create policy "vacante_tecnologias_delete" on public.vacante_tecnologias
  for delete using (
    exists (
      select 1 from public.vacantes v
      where v.id = vacante_id
        and v.empresa_id in (select empresa_id from public.reclutadores where id = auth.uid())
    )
  );

-- Swipes: el candidato administra sus propios swipes; el reclutador ve los de su empresa
drop policy if exists "swipes_select_propio_o_reclutador" on public.swipes;
create policy "swipes_select_propio_o_reclutador" on public.swipes
  for select using (
    usuario_id = auth.uid()
    or exists (
      select 1 from public.vacantes v
      where v.id = vacante_id
        and v.empresa_id in (select empresa_id from public.reclutadores where id = auth.uid())
    )
  );

drop policy if exists "swipes_insert_propio" on public.swipes;
create policy "swipes_insert_propio" on public.swipes
  for insert with check (
    usuario_id = auth.uid()
    and exists (
      select 1 from public.vacantes v
      where v.id = vacante_id and v.estado = 'activa'
    )
  );

drop policy if exists "swipes_delete_propio" on public.swipes;
create policy "swipes_delete_propio" on public.swipes
  for delete using (usuario_id = auth.uid());

-- ============================================================================
-- Sprint 3 (#47 y #48): Revisión de postulantes, matches y seguimiento
-- ============================================================================

create or replace function public.mi_empresa_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select empresa_id
  from public.reclutadores
  where id = auth.uid()
  limit 1;
$$;

revoke all on function public.mi_empresa_id() from public;
grant execute on function public.mi_empresa_id() to authenticated;

create or replace function public.usuario_postulo_a_vacante(p_vacante_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.swipes s
    where s.vacante_id = p_vacante_id
      and s.usuario_id = auth.uid()
      and s.direccion = 'derecha'
  );
$$;

revoke all on function public.usuario_postulo_a_vacante(uuid) from public;
grant execute on function public.usuario_postulo_a_vacante(uuid) to authenticated;

create or replace function public.usuario_postulo_a_empresa(p_empresa_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.swipes s
    join public.vacantes v on v.id = s.vacante_id
    where v.empresa_id = p_empresa_id
      and s.usuario_id = auth.uid()
      and s.direccion = 'derecha'
  );
$$;

revoke all on function public.usuario_postulo_a_empresa(uuid) from public;
grant execute on function public.usuario_postulo_a_empresa(uuid) to authenticated;

create or replace function public.reclutador_puede_ver_candidato(p_usuario_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.swipes s
    join public.vacantes v on v.id = s.vacante_id
    join public.reclutadores r on r.empresa_id = v.empresa_id
    where r.id = auth.uid()
      and s.usuario_id = p_usuario_id
      and s.direccion = 'derecha'
  );
$$;

revoke all on function public.reclutador_puede_ver_candidato(uuid) from public;
grant execute on function public.reclutador_puede_ver_candidato(uuid) to authenticated;

create table if not exists public.matches (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  vacante_id uuid not null references public.vacantes(id) on delete cascade,
  reclutador_id uuid not null references public.reclutadores(id) on delete cascade,
  activo boolean not null default true,
  created_at timestamptz not null default now(),
  unique (usuario_id, vacante_id)
);

create table if not exists public.postulaciones (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  vacante_id uuid not null references public.vacantes(id) on delete cascade,
  match_id uuid references public.matches(id) on delete set null,
  revisado_por uuid references public.reclutadores(id) on delete set null,
  estado text not null default 'en_revision'
    check (estado in ('en_revision', 'match_confirmado', 'en_entrevista', 'cerrada')),
  nota_estado text check (nota_estado is null or char_length(nota_estado) <= 280),
  match_confirmado_en timestamptz,
  en_entrevista_en timestamptz,
  cerrada_en timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (usuario_id, vacante_id)
);

create or replace function public.usuario_tiene_match_con_reclutador(p_reclutador_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.matches m
    join public.vacantes v on v.id = m.vacante_id
    where m.usuario_id = auth.uid()
      and m.activo = true
      and (m.reclutador_id = p_reclutador_id or v.reclutador_id = p_reclutador_id)
  );
$$;

revoke all on function public.usuario_tiene_match_con_reclutador(uuid) from public;
grant execute on function public.usuario_tiene_match_con_reclutador(uuid) to authenticated;

alter table public.matches enable row level security;
alter table public.postulaciones enable row level security;

-- Bloquear mutaciones directas fuera de RPC/triggers controlados
revoke insert, update, delete on public.matches from authenticated;
revoke insert, update, delete on public.postulaciones from authenticated;

-- Políticas de lectura para matches y postulaciones
drop policy if exists "matches_select_participantes" on public.matches;
create policy "matches_select_participantes" on public.matches
  for select to authenticated using (
    usuario_id = auth.uid()
    or exists (
      select 1 from public.vacantes v
      where v.id = vacante_id and v.empresa_id = public.mi_empresa_id()
    )
  );

drop policy if exists "postulaciones_select_participantes" on public.postulaciones;
create policy "postulaciones_select_participantes" on public.postulaciones
  for select to authenticated using (
    usuario_id = auth.uid()
    or exists (
      select 1 from public.vacantes v
      where v.id = vacante_id and v.empresa_id = public.mi_empresa_id()
    )
  );

-- Visibilidad controlada de perfiles/tecnologías de postulantes hacia reclutadores de la empresa
drop policy if exists "usuarios_select_postulante_de_mi_empresa" on public.usuarios;
create policy "usuarios_select_postulante_de_mi_empresa" on public.usuarios
  for select to authenticated using (
    public.reclutador_puede_ver_candidato(id)
  );

drop policy if exists "usuario_tecnologias_select_postulante_de_mi_empresa" on public.usuario_tecnologias;
create policy "usuario_tecnologias_select_postulante_de_mi_empresa" on public.usuario_tecnologias
  for select to authenticated using (
    public.reclutador_puede_ver_candidato(usuario_id)
  );

-- Visibilidad del contacto del reclutador únicamente para candidatos con match activo
drop policy if exists "reclutadores_select_con_match" on public.reclutadores;
create policy "reclutadores_select_con_match" on public.reclutadores
  for select to authenticated using (
    public.usuario_tiene_match_con_reclutador(id)
  );

-- Conservar acceso del candidato a vacantes/empresas ya postuladas aunque se pausen o cierren
drop policy if exists "empresas_select_con_vacante_activa" on public.empresas;
create policy "empresas_select_con_vacante_activa" on public.empresas
  for select to authenticated using (
    exists (
      select 1 from public.vacantes v
      where v.empresa_id = empresas.id and v.estado = 'activa'
    )
    or public.usuario_postulo_a_empresa(empresas.id)
  );

drop policy if exists "vacantes_select_activas_o_propias" on public.vacantes;
create policy "vacantes_select_activas_o_propias" on public.vacantes
  for select to authenticated using (
    estado = 'activa'
    or empresa_id = public.mi_empresa_id()
    or public.usuario_postulo_a_vacante(id)
  );

drop policy if exists "vacante_tecnologias_select" on public.vacante_tecnologias;
create policy "vacante_tecnologias_select" on public.vacante_tecnologias
  for select to authenticated using (
    exists (
      select 1 from public.vacantes v
      where v.id = vacante_id
        and (
          v.estado = 'activa'
          or v.empresa_id = public.mi_empresa_id()
          or public.usuario_postulo_a_vacante(v.id)
        )
    )
  );

-- Sincronizar creación automática de postulación en estado 'en_revision' al dar swipe positivo
create or replace function public.sync_postulacion_on_swipe()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.direccion = 'derecha' then
    insert into public.postulaciones (usuario_id, vacante_id, estado, created_at, updated_at)
    values (new.usuario_id, new.vacante_id, 'en_revision', new.created_at, new.created_at)
    on conflict (usuario_id, vacante_id) do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_swipes_sync_postulacion on public.swipes;
create trigger trg_swipes_sync_postulacion
  after insert on public.swipes
  for each row
  execute function public.sync_postulacion_on_swipe();

-- Backfill idempotente de postulaciones existentes desde Sprint 2
insert into public.postulaciones (usuario_id, vacante_id, estado, created_at, updated_at)
select s.usuario_id, s.vacante_id, 'en_revision', s.created_at, s.created_at
from public.swipes s
where s.direccion = 'derecha'
on conflict (usuario_id, vacante_id) do nothing;

-- RPC atómica para aprobar o descartar postulantes y generar match bidireccional sin duplicados
create or replace function public.evaluar_postulante(
  p_vacante_id uuid,
  p_usuario_id uuid,
  p_aprobado boolean,
  p_nota text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_empresa_reclutador uuid;
  v_empresa_vacante uuid;
  v_nota_limpia text;
  v_match_id uuid;
  v_postulacion_id uuid;
  v_estado_final text;
  v_now timestamptz := now();
begin
  if v_uid is null then
    raise exception 'No autenticado';
  end if;

  select empresa_id into v_empresa_reclutador
  from public.reclutadores
  where id = v_uid;

  if v_empresa_reclutador is null then
    raise exception 'No autorizado: solo reclutadores pueden evaluar postulantes';
  end if;

  select empresa_id into v_empresa_vacante
  from public.vacantes
  where id = p_vacante_id;

  if v_empresa_vacante is null then
    raise exception 'La vacante no existe';
  end if;

  if v_empresa_vacante <> v_empresa_reclutador then
    raise exception 'No autorizado para evaluar postulantes de otra empresa';
  end if;

  if not exists (
    select 1
    from public.swipes s
    where s.vacante_id = p_vacante_id
      and s.usuario_id = p_usuario_id
      and s.direccion = 'derecha'
  ) then
    raise exception 'El candidato no tiene una postulación activa en esta vacante';
  end if;

  v_nota_limpia := nullif(trim(coalesce(p_nota, '')), '');
  if v_nota_limpia is not null and char_length(v_nota_limpia) > 280 then
    raise exception 'La observación no puede superar los 280 caracteres';
  end if;

  if p_aprobado then
    insert into public.matches (usuario_id, vacante_id, reclutador_id, activo, created_at)
    values (p_usuario_id, p_vacante_id, v_uid, true, v_now)
    on conflict (usuario_id, vacante_id) do update
      set activo = true,
          reclutador_id = excluded.reclutador_id
    returning id into v_match_id;

    v_estado_final := 'match_confirmado';

    insert into public.postulaciones (
      usuario_id, vacante_id, match_id, revisado_por, estado,
      nota_estado, match_confirmado_en, created_at, updated_at
    ) values (
      p_usuario_id, p_vacante_id, v_match_id, v_uid, v_estado_final,
      v_nota_limpia, v_now, v_now, v_now
    )
    on conflict (usuario_id, vacante_id) do update
      set match_id = excluded.match_id,
          revisado_por = v_uid,
          estado = v_estado_final,
          nota_estado = coalesce(excluded.nota_estado, public.postulaciones.nota_estado),
          match_confirmado_en = coalesce(public.postulaciones.match_confirmado_en, v_now),
          updated_at = v_now
    returning id into v_postulacion_id;
  else
    update public.matches
    set activo = false
    where usuario_id = p_usuario_id and vacante_id = p_vacante_id;

    v_match_id := null;
    v_estado_final := 'cerrada';

    insert into public.postulaciones (
      usuario_id, vacante_id, match_id, revisado_por, estado,
      nota_estado, cerrada_en, created_at, updated_at
    ) values (
      p_usuario_id, p_vacante_id, null, v_uid, v_estado_final,
      v_nota_limpia, v_now, v_now, v_now
    )
    on conflict (usuario_id, vacante_id) do update
      set revisado_por = v_uid,
          estado = v_estado_final,
          nota_estado = coalesce(excluded.nota_estado, public.postulaciones.nota_estado),
          cerrada_en = coalesce(public.postulaciones.cerrada_en, v_now),
          updated_at = v_now
    returning id into v_postulacion_id;
  end if;

  return jsonb_build_object(
    'match_id', v_match_id,
    'postulacion_id', v_postulacion_id,
    'estado', v_estado_final,
    'aprobado', p_aprobado
  );
end;
$$;

revoke all on function public.evaluar_postulante(uuid, uuid, boolean, text) from public;
grant execute on function public.evaluar_postulante(uuid, uuid, boolean, text) to authenticated;

-- RPC atómica para actualizar etapa y nota informativa de una postulación
create or replace function public.actualizar_estado_postulacion(
  p_postulacion_id uuid,
  p_estado text,
  p_nota text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_empresa_reclutador uuid;
  v_post public.postulaciones%rowtype;
  v_empresa_vacante uuid;
  v_nota_limpia text;
  v_match_id uuid;
  v_now timestamptz := now();
begin
  if v_uid is null then
    raise exception 'No autenticado';
  end if;

  if p_estado not in ('en_revision', 'match_confirmado', 'en_entrevista', 'cerrada') then
    raise exception 'Estado de postulación inválido';
  end if;

  v_nota_limpia := nullif(trim(coalesce(p_nota, '')), '');
  if v_nota_limpia is not null and char_length(v_nota_limpia) > 280 then
    raise exception 'La observación no puede superar los 280 caracteres';
  end if;

  select empresa_id into v_empresa_reclutador
  from public.reclutadores
  where id = v_uid;

  if v_empresa_reclutador is null then
    raise exception 'No autorizado: solo reclutadores pueden actualizar postulaciones';
  end if;

  select * into v_post
  from public.postulaciones
  where id = p_postulacion_id;

  if v_post.id is null then
    raise exception 'La postulación no existe';
  end if;

  select empresa_id into v_empresa_vacante
  from public.vacantes
  where id = v_post.vacante_id;

  if v_empresa_vacante <> v_empresa_reclutador then
    raise exception 'No autorizado para modificar postulaciones de otra empresa';
  end if;

  v_match_id := v_post.match_id;

  if p_estado in ('match_confirmado', 'en_entrevista') then
    insert into public.matches (usuario_id, vacante_id, reclutador_id, activo, created_at)
    values (v_post.usuario_id, v_post.vacante_id, v_uid, true, v_now)
    on conflict (usuario_id, vacante_id) do update
      set activo = true,
          reclutador_id = excluded.reclutador_id
    returning id into v_match_id;
  elsif p_estado = 'cerrada' and v_match_id is not null then
    update public.matches set activo = false where id = v_match_id;
  end if;

  update public.postulaciones
  set estado = p_estado,
      nota_estado = v_nota_limpia,
      match_id = v_match_id,
      revisado_por = v_uid,
      match_confirmado_en = case
        when p_estado in ('match_confirmado', 'en_entrevista')
          then coalesce(match_confirmado_en, v_now)
        else match_confirmado_en
      end,
      en_entrevista_en = case
        when p_estado = 'en_entrevista'
          then coalesce(en_entrevista_en, v_now)
        else en_entrevista_en
      end,
      cerrada_en = case
        when p_estado = 'cerrada'
          then coalesce(cerrada_en, v_now)
        else cerrada_en
      end,
      updated_at = v_now
  where id = p_postulacion_id;

  return jsonb_build_object(
    'postulacion_id', p_postulacion_id,
    'match_id', v_match_id,
    'estado', p_estado,
    'nota_estado', v_nota_limpia,
    'updated_at', v_now
  );
end;
$$;

revoke all on function public.actualizar_estado_postulacion(uuid, text, text) from public;
grant execute on function public.actualizar_estado_postulacion(uuid, text, text) to authenticated;

-- ============================================================================
-- Post-MVP #55: Company blocking and strict salary filter for the deck
-- ============================================================================

alter table public.usuarios
  add column if not exists filtro_salarial_estricto boolean not null default false;

-- The company name is stored as a snapshot because a candidate can no longer
-- read a company row once it has no active vacancies left.
create table if not exists public.empresas_bloqueadas (
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  empresa_id uuid not null references public.empresas(id) on delete cascade,
  empresa_nombre text not null,
  empresa_monograma text not null,
  created_at timestamptz not null default now(),
  primary key (usuario_id, empresa_id)
);

alter table public.empresas_bloqueadas enable row level security;

drop policy if exists "empresas_bloqueadas_select_propio" on public.empresas_bloqueadas;
create policy "empresas_bloqueadas_select_propio" on public.empresas_bloqueadas
  for select to authenticated using (usuario_id = auth.uid());

drop policy if exists "empresas_bloqueadas_insert_propio" on public.empresas_bloqueadas;
create policy "empresas_bloqueadas_insert_propio" on public.empresas_bloqueadas
  for insert to authenticated with check (usuario_id = auth.uid());

drop policy if exists "empresas_bloqueadas_delete_propio" on public.empresas_bloqueadas;
create policy "empresas_bloqueadas_delete_propio" on public.empresas_bloqueadas
  for delete to authenticated using (usuario_id = auth.uid());

revoke update on public.empresas_bloqueadas from authenticated;

-- ============================================================================
-- Post-MVP #54: Real-time notifications
-- ============================================================================

create table if not exists public.notificaciones (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references auth.users(id) on delete cascade,
  tipo text not null
    check (tipo in ('nuevo_postulante', 'match_nuevo', 'estado_postulacion', 'entrevista_agendada')),
  titulo text not null,
  cuerpo text not null,
  vacante_id uuid references public.vacantes(id) on delete cascade,
  postulacion_id uuid references public.postulaciones(id) on delete cascade,
  leida boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists notificaciones_usuario_fecha_idx
  on public.notificaciones (usuario_id, created_at desc);

alter table public.notificaciones enable row level security;

drop policy if exists "notificaciones_select_propio" on public.notificaciones;
create policy "notificaciones_select_propio" on public.notificaciones
  for select to authenticated using (usuario_id = auth.uid());

drop policy if exists "notificaciones_update_propio" on public.notificaciones;
create policy "notificaciones_update_propio" on public.notificaciones
  for update to authenticated
  using (usuario_id = auth.uid())
  with check (usuario_id = auth.uid());

-- Only the triggers below create notifications; users can only mark them as read.
revoke insert, update, delete on public.notificaciones from authenticated;
grant update (leida) on public.notificaciones to authenticated;

create or replace function public.notificar_cambio_postulacion()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_titulo_vacante text;
  v_reclutador_id uuid;
  v_empresa text;
begin
  select v.titulo, v.reclutador_id, e.nombre
    into v_titulo_vacante, v_reclutador_id, v_empresa
  from public.vacantes v
  join public.empresas e on e.id = v.empresa_id
  where v.id = new.vacante_id;

  if tg_op = 'INSERT' then
    insert into public.notificaciones (usuario_id, tipo, titulo, cuerpo, vacante_id, postulacion_id)
    values (
      v_reclutador_id,
      'nuevo_postulante',
      'Nuevo postulante',
      'Un candidato se postuló a ' || v_titulo_vacante || '.',
      new.vacante_id,
      new.id
    );
    return new;
  end if;

  if new.estado is not distinct from old.estado then
    return new;
  end if;

  if new.estado = 'match_confirmado' then
    insert into public.notificaciones (usuario_id, tipo, titulo, cuerpo, vacante_id, postulacion_id)
    values (
      new.usuario_id,
      'match_nuevo',
      '¡Tienes un nuevo match!',
      v_empresa || ' aprobó tu postulación a ' || v_titulo_vacante || '.',
      new.vacante_id,
      new.id
    );
  elsif new.estado = 'en_entrevista' then
    insert into public.notificaciones (usuario_id, tipo, titulo, cuerpo, vacante_id, postulacion_id)
    values (
      new.usuario_id,
      'entrevista_agendada',
      'Entrevista agendada',
      v_empresa || ' agendó una entrevista para ' || v_titulo_vacante || '.',
      new.vacante_id,
      new.id
    );
  else
    insert into public.notificaciones (usuario_id, tipo, titulo, cuerpo, vacante_id, postulacion_id)
    values (
      new.usuario_id,
      'estado_postulacion',
      'Tu postulación cambió de estado',
      v_titulo_vacante || ' en ' || v_empresa || ' ahora está ' ||
        case new.estado
          when 'cerrada' then 'cerrada'
          else 'en revisión'
        end || '.',
      new.vacante_id,
      new.id
    );
  end if;

  return new;
end;
$$;

drop trigger if exists trg_postulaciones_notificar on public.postulaciones;
create trigger trg_postulaciones_notificar
  after insert or update of estado on public.postulaciones
  for each row
  execute function public.notificar_cambio_postulacion();

-- Supabase Realtime streams new rows to the app. The publication only exists
-- on Supabase, so plain PostgreSQL (CI) skips this step.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
    and not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'notificaciones'
    )
  then
    alter publication supabase_realtime add table public.notificaciones;
  end if;
end;
$$;

-- ============================================================================
-- Post-MVP #54: Push notifications through Firebase Cloud Messaging
-- ============================================================================

-- One row per device. The token is the key, so a phone that signs in with
-- another account moves to that account instead of receiving both.
create table if not exists public.dispositivos_push (
  token text primary key check (char_length(token) between 20 and 4096),
  usuario_id uuid not null references auth.users(id) on delete cascade,
  plataforma text not null default 'android'
    check (plataforma in ('android', 'ios', 'web')),
  updated_at timestamptz not null default now()
);

create index if not exists dispositivos_push_usuario_idx
  on public.dispositivos_push (usuario_id);

alter table public.dispositivos_push enable row level security;

-- Devices are written only through the functions below.
revoke insert, update, delete on public.dispositivos_push from authenticated;

drop policy if exists "dispositivos_push_select_propio" on public.dispositivos_push;
create policy "dispositivos_push_select_propio" on public.dispositivos_push
  for select to authenticated using (usuario_id = auth.uid());

create or replace function public.registrar_dispositivo_push(
  p_token text,
  p_plataforma text default 'android'
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'No autenticado';
  end if;
  insert into public.dispositivos_push (token, usuario_id, plataforma, updated_at)
  values (p_token, auth.uid(), coalesce(p_plataforma, 'android'), now())
  on conflict (token) do update
    set usuario_id = excluded.usuario_id,
        plataforma = excluded.plataforma,
        updated_at = now();
end;
$$;

create or replace function public.eliminar_dispositivo_push(p_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.dispositivos_push
  where token = p_token and usuario_id = auth.uid();
end;
$$;

revoke all on function public.registrar_dispositivo_push(text, text) from public;
revoke all on function public.eliminar_dispositivo_push(text) from public;
grant execute on function public.registrar_dispositivo_push(text, text) to authenticated;
grant execute on function public.eliminar_dispositivo_push(text) to authenticated;

-- Each new notification is also sent as a push by the send-push Edge
-- Function. Its URL and shared secret live in Supabase Vault
-- (push_function_url and push_webhook_secret); without them nothing is sent
-- and the in-app notification still works.
create or replace function public.enviar_push_notificacion()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_url text;
  v_secret text;
begin
  select decrypted_secret into v_url
  from vault.decrypted_secrets where name = 'push_function_url';
  select decrypted_secret into v_secret
  from vault.decrypted_secrets where name = 'push_webhook_secret';
  if v_url is null or v_secret is null then
    return new;
  end if;
  perform net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-push-secret', v_secret
    ),
    body := jsonb_build_object('notification_id', new.id)
  );
  return new;
exception when others then
  raise warning 'Push not sent for notification %: %', new.id, sqlerrm;
  return new;
end;
$$;

revoke all on function public.enviar_push_notificacion() from public;

-- pg_net and Vault only exist on Supabase, so plain Postgres (CI) skips it.
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_net')
     and exists (select 1 from pg_namespace where nspname = 'vault') then
    create extension if not exists pg_net;
    drop trigger if exists trg_notificaciones_push on public.notificaciones;
    create trigger trg_notificaciones_push
      after insert on public.notificaciones
      for each row execute function public.enviar_push_notificacion();
  end if;
end;
$$;

-- ============================================================================
-- Post-MVP #52 and #53: AI career agent (tailored documents, form answers and
-- auditable ATS log)
-- ============================================================================

alter table public.usuarios
  add column if not exists hoja_vida_base text;

alter table public.usuarios
  drop constraint if exists usuarios_hoja_vida_base_longitud;
alter table public.usuarios
  add constraint usuarios_hoja_vida_base_longitud
  check (hoja_vida_base is null or char_length(hoja_vida_base) <= 12000);

create table if not exists public.documentos_adaptados (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  vacante_id uuid not null references public.vacantes(id) on delete cascade,
  hoja_vida text not null,
  carta text not null,
  puntaje_ats_inicial integer not null check (puntaje_ats_inicial between 0 and 100),
  puntaje_ats integer not null check (puntaje_ats between 0 and 100),
  palabras_cubiertas text[] not null default '{}',
  palabras_faltantes text[] not null default '{}',
  created_at timestamptz not null default now()
);

create index if not exists documentos_adaptados_usuario_idx
  on public.documentos_adaptados (usuario_id, created_at desc);

create table if not exists public.respuestas_frecuentes (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  pregunta text not null check (char_length(pregunta) between 3 and 300),
  respuesta text not null check (char_length(respuesta) between 1 and 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.bitacora_ats (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  vacante_id uuid references public.vacantes(id) on delete set null,
  accion text not null check (accion in (
    'documentos_adaptados',
    'formulario_diligenciado',
    'respuesta_copiada',
    'formulario_enviado',
    'formulario_autollenado'
  )),
  detalle jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists bitacora_ats_usuario_idx
  on public.bitacora_ats (usuario_id, created_at desc);

alter table public.documentos_adaptados enable row level security;
alter table public.respuestas_frecuentes enable row level security;
-- Databases created before the browser autofill (#53) need the new action.
alter table public.bitacora_ats drop constraint if exists bitacora_ats_accion_check;
alter table public.bitacora_ats add constraint bitacora_ats_accion_check check (accion in (
  'documentos_adaptados',
  'formulario_diligenciado',
  'respuesta_copiada',
  'formulario_enviado',
  'formulario_autollenado'
));

alter table public.bitacora_ats enable row level security;

drop policy if exists "documentos_adaptados_select_propio" on public.documentos_adaptados;
create policy "documentos_adaptados_select_propio" on public.documentos_adaptados
  for select to authenticated using (usuario_id = auth.uid());

drop policy if exists "documentos_adaptados_insert_propio" on public.documentos_adaptados;
create policy "documentos_adaptados_insert_propio" on public.documentos_adaptados
  for insert to authenticated with check (usuario_id = auth.uid());

drop policy if exists "documentos_adaptados_delete_propio" on public.documentos_adaptados;
create policy "documentos_adaptados_delete_propio" on public.documentos_adaptados
  for delete to authenticated using (usuario_id = auth.uid());

revoke update on public.documentos_adaptados from authenticated;

drop policy if exists "respuestas_frecuentes_select_propio" on public.respuestas_frecuentes;
create policy "respuestas_frecuentes_select_propio" on public.respuestas_frecuentes
  for select to authenticated using (usuario_id = auth.uid());

drop policy if exists "respuestas_frecuentes_insert_propio" on public.respuestas_frecuentes;
create policy "respuestas_frecuentes_insert_propio" on public.respuestas_frecuentes
  for insert to authenticated with check (usuario_id = auth.uid());

drop policy if exists "respuestas_frecuentes_update_propio" on public.respuestas_frecuentes;
create policy "respuestas_frecuentes_update_propio" on public.respuestas_frecuentes
  for update to authenticated
  using (usuario_id = auth.uid())
  with check (usuario_id = auth.uid());

drop policy if exists "respuestas_frecuentes_delete_propio" on public.respuestas_frecuentes;
create policy "respuestas_frecuentes_delete_propio" on public.respuestas_frecuentes
  for delete to authenticated using (usuario_id = auth.uid());

-- The ATS log is append-only so it stays auditable: no one edits or deletes
-- an entry once it is written.
drop policy if exists "bitacora_ats_select_propio" on public.bitacora_ats;
create policy "bitacora_ats_select_propio" on public.bitacora_ats
  for select to authenticated using (usuario_id = auth.uid());

drop policy if exists "bitacora_ats_insert_propio" on public.bitacora_ats;
create policy "bitacora_ats_insert_propio" on public.bitacora_ats
  for insert to authenticated with check (usuario_id = auth.uid());

revoke update, delete on public.bitacora_ats from authenticated;

-- ============================================================================
-- Sprint 3 (#49 / HU-S3-03): Agenda y gestión de entrevistas (HU-05 y HU-06)
-- ============================================================================

create table if not exists public.entrevistas (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null references public.matches(id) on delete cascade,
  postulacion_id uuid references public.postulaciones(id) on delete set null,
  vacante_id uuid not null references public.vacantes(id) on delete cascade,
  usuario_id uuid not null references public.usuarios(id) on delete cascade,
  reclutador_id uuid not null references public.reclutadores(id) on delete cascade,
  etapa text not null
    check (etapa in ('Llamada inicial', 'Entrevista técnica', 'Entrevista final')),
  fecha_hora timestamptz not null,
  modalidad text not null check (modalidad in ('Virtual', 'Presencial')),
  detalle_acceso text not null,
  notas_preparacion text
    check (notas_preparacion is null or char_length(notas_preparacion) <= 500),
  estado text not null default 'programada'
    check (estado in ('programada', 'realizada', 'cancelada')),
  motivo_cancelacion text
    check (motivo_cancelacion is null or char_length(motivo_cancelacion) <= 280),
  nota_candidato text
    check (nota_candidato is null or char_length(nota_candidato) <= 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.entrevistas enable row level security;

-- Bloquear mutaciones directas fuera de las RPCs validadas
revoke insert, update, delete on public.entrevistas from authenticated;

drop policy if exists "entrevistas_select_participantes" on public.entrevistas;
create policy "entrevistas_select_participantes" on public.entrevistas
  for select to authenticated using (
    usuario_id = auth.uid()
    or exists (
      select 1 from public.vacantes v
      where v.id = vacante_id and v.empresa_id = public.mi_empresa_id()
    )
  );

-- RPC para programar una entrevista desde un match activo y mover postulación a 'en_entrevista'
create or replace function public.programar_entrevista(
  p_match_id uuid,
  p_etapa text,
  p_fecha_hora timestamptz,
  p_modalidad text,
  p_detalle_acceso text,
  p_notas_preparacion text default null,
  p_postulacion_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_empresa_reclutador uuid;
  v_match public.matches%rowtype;
  v_empresa_vacante uuid;
  v_detalle_limpio text;
  v_notas_limpias text;
  v_postulacion_id uuid;
  v_entrevista_id uuid;
  v_now timestamptz := now();
begin
  if v_uid is null then
    raise exception 'No autenticado';
  end if;

  select empresa_id into v_empresa_reclutador
  from public.reclutadores
  where id = v_uid;

  if v_empresa_reclutador is null then
    raise exception 'No autorizado: solo reclutadores pueden programar entrevistas';
  end if;

  select * into v_match
  from public.matches
  where id = p_match_id;

  if v_match.id is null or not v_match.activo then
    raise exception 'El match no existe o no está activo';
  end if;

  select empresa_id into v_empresa_vacante
  from public.vacantes
  where id = v_match.vacante_id;

  if v_empresa_vacante <> v_empresa_reclutador then
    raise exception 'No autorizado para programar entrevistas de otra empresa';
  end if;

  if p_etapa not in ('Llamada inicial', 'Entrevista técnica', 'Entrevista final') then
    raise exception 'Etapa de entrevista inválida';
  end if;

  if p_modalidad not in ('Virtual', 'Presencial') then
    raise exception 'Modalidad de entrevista inválida';
  end if;

  if p_fecha_hora is null or p_fecha_hora <= v_now then
    raise exception 'La fecha y hora de la entrevista deben ser posteriores al momento actual';
  end if;

  v_detalle_limpio := nullif(trim(coalesce(p_detalle_acceso, '')), '');
  if v_detalle_limpio is null then
    raise exception 'El enlace o dirección del encuentro es obligatorio';
  end if;

  v_notas_limpias := nullif(trim(coalesce(p_notas_preparacion, '')), '');
  if v_notas_limpias is not null and char_length(v_notas_limpias) > 500 then
    raise exception 'Las notas de preparación no pueden superar los 500 caracteres';
  end if;

  v_postulacion_id := p_postulacion_id;
  if v_postulacion_id is null then
    select id into v_postulacion_id
    from public.postulaciones
    where usuario_id = v_match.usuario_id
      and vacante_id = v_match.vacante_id
    limit 1;
  end if;

  if v_postulacion_id is not null then
    update public.postulaciones
    set estado = 'en_entrevista',
        en_entrevista_en = coalesce(en_entrevista_en, v_now),
        revisado_por = v_uid,
        updated_at = v_now
    where id = v_postulacion_id;
  else
    insert into public.postulaciones (
      usuario_id, vacante_id, match_id, revisado_por, estado,
      match_confirmado_en, en_entrevista_en, created_at, updated_at
    ) values (
      v_match.usuario_id, v_match.vacante_id, v_match.id, v_uid, 'en_entrevista',
      v_match.created_at, v_now, v_now, v_now
    )
    on conflict (usuario_id, vacante_id) do update
      set estado = 'en_entrevista',
          match_id = excluded.match_id,
          revisado_por = v_uid,
          en_entrevista_en = coalesce(public.postulaciones.en_entrevista_en, v_now),
          updated_at = v_now
    returning id into v_postulacion_id;
  end if;

  insert into public.entrevistas (
    match_id, postulacion_id, vacante_id, usuario_id, reclutador_id,
    etapa, fecha_hora, modalidad, detalle_acceso, notas_preparacion,
    estado, created_at, updated_at
  ) values (
    v_match.id, v_postulacion_id, v_match.vacante_id, v_match.usuario_id, v_uid,
    p_etapa, p_fecha_hora, p_modalidad, v_detalle_limpio, v_notas_limpias,
    'programada', v_now, v_now
  )
  returning id into v_entrevista_id;

  return v_entrevista_id;
end;
$$;

revoke all on function public.programar_entrevista(uuid, text, timestamptz, text, text, text, uuid) from public;
grant execute on function public.programar_entrevista(uuid, text, timestamptz, text, text, text, uuid) to authenticated;

-- RPC para reprogramar o actualizar enlace/ubicación de una entrevista pendiente
create or replace function public.reprogramar_entrevista(
  p_entrevista_id uuid,
  p_etapa text,
  p_fecha_hora timestamptz,
  p_modalidad text,
  p_detalle_acceso text,
  p_notas_preparacion text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_empresa_reclutador uuid;
  v_ent public.entrevistas%rowtype;
  v_empresa_vacante uuid;
  v_detalle_limpio text;
  v_notas_limpias text;
  v_now timestamptz := now();
begin
  if v_uid is null then
    raise exception 'No autenticado';
  end if;

  select empresa_id into v_empresa_reclutador
  from public.reclutadores
  where id = v_uid;

  if v_empresa_reclutador is null then
    raise exception 'No autorizado: solo reclutadores pueden reprogramar entrevistas';
  end if;

  select * into v_ent
  from public.entrevistas
  where id = p_entrevista_id;

  if v_ent.id is null then
    raise exception 'La entrevista no existe';
  end if;

  select empresa_id into v_empresa_vacante
  from public.vacantes
  where id = v_ent.vacante_id;

  if v_empresa_vacante <> v_empresa_reclutador then
    raise exception 'No autorizado para modificar entrevistas de otra empresa';
  end if;

  if v_ent.estado <> 'programada' then
    raise exception 'Solo se pueden reprogramar entrevistas en estado programada';
  end if;

  if p_etapa not in ('Llamada inicial', 'Entrevista técnica', 'Entrevista final') then
    raise exception 'Etapa de entrevista inválida';
  end if;

  if p_modalidad not in ('Virtual', 'Presencial') then
    raise exception 'Modalidad de entrevista inválida';
  end if;

  if p_fecha_hora is null or p_fecha_hora <= v_now then
    raise exception 'La fecha y hora de la entrevista deben ser posteriores al momento actual';
  end if;

  v_detalle_limpio := nullif(trim(coalesce(p_detalle_acceso, '')), '');
  if v_detalle_limpio is null then
    raise exception 'El enlace o dirección del encuentro es obligatorio';
  end if;

  v_notas_limpias := nullif(trim(coalesce(p_notas_preparacion, '')), '');
  if v_notas_limpias is not null and char_length(v_notas_limpias) > 500 then
    raise exception 'Las notas de preparación no pueden superar los 500 caracteres';
  end if;

  update public.entrevistas
  set etapa = p_etapa,
      fecha_hora = p_fecha_hora,
      modalidad = p_modalidad,
      detalle_acceso = v_detalle_limpio,
      notas_preparacion = v_notas_limpias,
      updated_at = v_now
  where id = p_entrevista_id;

  return p_entrevista_id;
end;
$$;

revoke all on function public.reprogramar_entrevista(uuid, text, timestamptz, text, text, text) from public;
grant execute on function public.reprogramar_entrevista(uuid, text, timestamptz, text, text, text) to authenticated;

-- RPC para cancelar una entrevista pendiente indicando el motivo obligatorio
create or replace function public.cancelar_entrevista(
  p_entrevista_id uuid,
  p_motivo text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_empresa_reclutador uuid;
  v_ent public.entrevistas%rowtype;
  v_empresa_vacante uuid;
  v_motivo_limpio text;
  v_now timestamptz := now();
begin
  if v_uid is null then
    raise exception 'No autenticado';
  end if;

  select empresa_id into v_empresa_reclutador
  from public.reclutadores
  where id = v_uid;

  if v_empresa_reclutador is null then
    raise exception 'No autorizado: solo reclutadores pueden cancelar entrevistas';
  end if;

  select * into v_ent
  from public.entrevistas
  where id = p_entrevista_id;

  if v_ent.id is null then
    raise exception 'La entrevista no existe';
  end if;

  select empresa_id into v_empresa_vacante
  from public.vacantes
  where id = v_ent.vacante_id;

  if v_empresa_vacante <> v_empresa_reclutador then
    raise exception 'No autorizado para cancelar entrevistas de otra empresa';
  end if;

  if v_ent.estado <> 'programada' then
    raise exception 'Solo se pueden cancelar entrevistas pendientes';
  end if;

  v_motivo_limpio := nullif(trim(coalesce(p_motivo, '')), '');
  if v_motivo_limpio is null then
    raise exception 'Debes indicar el motivo de la cancelación';
  end if;

  if char_length(v_motivo_limpio) > 280 then
    raise exception 'El motivo de cancelación no puede superar los 280 caracteres';
  end if;

  update public.entrevistas
  set estado = 'cancelada',
      motivo_cancelacion = v_motivo_limpio,
      updated_at = v_now
  where id = p_entrevista_id;

  return p_entrevista_id;
end;
$$;

revoke all on function public.cancelar_entrevista(uuid, text) from public;
grant execute on function public.cancelar_entrevista(uuid, text) to authenticated;

-- RPC para que el reclutador marque una entrevista programada como realizada
create or replace function public.marcar_entrevista_realizada(
  p_entrevista_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_empresa_reclutador uuid;
  v_ent public.entrevistas%rowtype;
  v_empresa_vacante uuid;
  v_now timestamptz := now();
begin
  if v_uid is null then
    raise exception 'No autenticado';
  end if;

  select empresa_id into v_empresa_reclutador
  from public.reclutadores
  where id = v_uid;

  if v_empresa_reclutador is null then
    raise exception 'No autorizado: solo reclutadores pueden marcar entrevistas como realizadas';
  end if;

  select * into v_ent
  from public.entrevistas
  where id = p_entrevista_id;

  if v_ent.id is null then
    raise exception 'La entrevista no existe';
  end if;

  select empresa_id into v_empresa_vacante
  from public.vacantes
  where id = v_ent.vacante_id;

  if v_empresa_vacante <> v_empresa_reclutador then
    raise exception 'No autorizado para modificar entrevistas de otra empresa';
  end if;

  if v_ent.estado <> 'programada' then
    raise exception 'Solo se pueden marcar como realizadas entrevistas en estado programada';
  end if;

  update public.entrevistas
  set estado = 'realizada',
      updated_at = v_now
  where id = p_entrevista_id;

  return p_entrevista_id;
end;
$$;

revoke all on function public.marcar_entrevista_realizada(uuid) from public;
grant execute on function public.marcar_entrevista_realizada(uuid) to authenticated;

-- RPC para que el candidato guarde su nota personal de balance tras una entrevista realizada
create or replace function public.guardar_nota_entrevista_candidato(
  p_entrevista_id uuid,
  p_nota text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_ent public.entrevistas%rowtype;
  v_nota_limpia text;
  v_now timestamptz := now();
begin
  if v_uid is null then
    raise exception 'No autenticado';
  end if;

  select * into v_ent
  from public.entrevistas
  where id = p_entrevista_id;

  if v_ent.id is null then
    raise exception 'La entrevista no existe';
  end if;

  if v_ent.usuario_id <> v_uid then
    raise exception 'No autorizado para editar notas de otra persona';
  end if;

  if v_ent.estado <> 'realizada' then
    raise exception 'Solo puedes guardar un balance personal cuando la entrevista haya sido realizada';
  end if;

  v_nota_limpia := nullif(trim(coalesce(p_nota, '')), '');
  if v_nota_limpia is null then
    raise exception 'Escribe una nota personal antes de guardar';
  end if;

  if char_length(v_nota_limpia) > 500 then
    raise exception 'La nota personal no puede superar los 500 caracteres';
  end if;

  update public.entrevistas
  set nota_candidato = v_nota_limpia,
      updated_at = v_now
  where id = p_entrevista_id;

  return p_entrevista_id;
end;
$$;

revoke all on function public.guardar_nota_entrevista_candidato(uuid, text) from public;
grant execute on function public.guardar_nota_entrevista_candidato(uuid, text) to authenticated;
