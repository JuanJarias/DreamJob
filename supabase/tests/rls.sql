-- Ejecutar con psql como administrador en una base de pruebas con schema.sql aplicado.
-- Todas las filas de prueba se revierten al terminar.
\set ON_ERROR_STOP on
begin;

insert into auth.users (id, email) values
  ('10000000-0000-0000-0000-000000000001', 'rls-a@example.com'),
  ('10000000-0000-0000-0000-000000000002', 'rls-b@example.com');
insert into public.usuarios (id, nombre, email, ciudad, fecha_nacimiento) values
  ('10000000-0000-0000-0000-000000000001', 'A', 'rls-a@example.com', 'Cali', '2000-01-01'),
  ('10000000-0000-0000-0000-000000000002', 'B', 'rls-b@example.com', 'Bogotá', '2000-01-01');
insert into public.empresas (id, nombre, monograma) values
  ('20000000-0000-0000-0000-000000000001', 'Empresa A', 'A'),
  ('20000000-0000-0000-0000-000000000002', 'Empresa B', 'B');
insert into public.reclutadores (id, nombre, email, empresa_id) values
  ('10000000-0000-0000-0000-000000000001', 'A', 'rls-a@example.com', '20000000-0000-0000-0000-000000000001'),
  ('10000000-0000-0000-0000-000000000002', 'B', 'rls-b@example.com', '20000000-0000-0000-0000-000000000002');

set local role authenticated;
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';

do $$
declare
  v_count integer;
begin
  assert (select count(*) from public.usuarios) = 1, 'Un candidato puede leer otra cuenta';
  assert (select count(*) from public.reclutadores) = 1, 'Un reclutador puede leer otra cuenta';
  assert (select count(*) from public.empresas) = 1, 'Un reclutador puede leer otra empresa';

  update public.usuarios set nombre = 'Intruso'
    where id = '10000000-0000-0000-0000-000000000002';
  get diagnostics v_count = row_count;
  assert v_count = 0, 'Un candidato puede editar otra cuenta';

  update public.reclutadores set nombre = 'Intruso'
    where id = '10000000-0000-0000-0000-000000000002';
  get diagnostics v_count = row_count;
  assert v_count = 0, 'Un reclutador puede editar otra cuenta';

  update public.reclutadores set nombre = 'Nombre actualizado' where id = auth.uid();
  get diagnostics v_count = row_count;
  assert v_count = 1, 'El reclutador debe poder editar su nombre';

  begin
    update public.reclutadores
      set empresa_id = '20000000-0000-0000-0000-000000000002'
      where id = auth.uid();
    raise exception 'El reclutador puede cambiar su empresa y leer datos ajenos';
  exception when insufficient_privilege then
    null;
  end;

  assert not exists (select 1 from public.empresas where nombre = 'Empresa B'),
    'La empresa ajena debe seguir oculta';

  update public.empresas
    set nombre = 'Empresa A Actualizada',
        descripcion = 'Nueva descripción de prueba',
        monograma = 'EAA'
    where id = '20000000-0000-0000-0000-000000000001';
  get diagnostics v_count = row_count;
  assert v_count = 1, 'El reclutador debe poder actualizar su propia empresa';

  update public.empresas
    set nombre = 'Empresa B Manipulada'
    where id = '20000000-0000-0000-0000-000000000002';
  get diagnostics v_count = row_count;
  assert v_count = 0, 'El reclutador no debe poder actualizar empresas ajenas';

  -- Sprint 2: pruebas RLS de vacantes, tecnologías y swipes
  assert (select count(*) from public.tecnologias) >= 12,
    'El catálogo inicial de tecnologías debe estar disponible';

  insert into public.vacantes (
    id, empresa_id, reclutador_id, titulo, descripcion, ubicacion, modalidad
  ) values (
    '30000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000001',
    'Desarrollador Flutter Jr',
    'Desarrollo de funcionalidades móviles',
    'Cali',
    'Híbrido'
  );

  begin
    update public.vacantes
      set empresa_id = '20000000-0000-0000-0000-000000000002'
      where id = '30000000-0000-0000-0000-000000000001';
    raise exception 'El reclutador no debe poder reasignar empresa_id de una vacante';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

-- Cambiar a usuario B para verificar visibilidad de vacante activa, aislamiento de edición y swipes
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000002';

do $$
declare
  v_count integer;
begin
  assert (select count(*) from public.vacantes) = 1,
    'Un usuario autenticado debe poder ver vacantes activas';
  assert exists (
    select 1 from public.empresas
    where id = '20000000-0000-0000-0000-000000000001'
      and nombre = 'Empresa A Actualizada'
  ),
    'La empresa con vacante activa debe ser visible para candidatos';

  update public.vacantes set titulo = 'Intruso'
    where id = '30000000-0000-0000-0000-000000000001';
  get diagnostics v_count = row_count;
  assert v_count = 0, 'Otro reclutador no debe poder editar vacante ajena';

  begin
    insert into public.vacantes (
      empresa_id, reclutador_id, titulo, descripcion, ubicacion, modalidad
    ) values (
      '20000000-0000-0000-0000-000000000001',
      '10000000-0000-0000-0000-000000000002',
      'Vacante intrusa',
      'Intento no autorizado',
      'Bogotá',
      'Remoto'
    );
    raise exception 'No debe permitir crear vacantes para otra empresa';
  exception when insufficient_privilege then
    null;
  end;

  insert into public.swipes (usuario_id, vacante_id, direccion)
  values (
    '10000000-0000-0000-0000-000000000002',
    '30000000-0000-0000-0000-000000000001',
    'derecha'
  );
  assert (select count(*) from public.swipes) = 1,
    'El candidato debe poder registrar y consultar su propio swipe';

  begin
    insert into public.swipes (usuario_id, vacante_id, direccion)
    values (
      '10000000-0000-0000-0000-000000000001',
      '30000000-0000-0000-0000-000000000001',
      'izquierda'
    );
    raise exception 'No debe permitir insertar swipes a nombre de otro usuario';
  exception when insufficient_privilege then
    null;
  end;

  -- Sprint 3 (#47 y #48): verificación de postulación automática y aislamiento
  assert exists (
    select 1 from public.postulaciones
    where usuario_id = '10000000-0000-0000-0000-000000000002'
      and vacante_id = '30000000-0000-0000-0000-000000000001'
      and estado = 'en_revision'
  ), 'El swipe positivo debe crear la postulación inicial en revisión';

  -- Antes del match, el candidato B NO debe ver al reclutador A ni poder aprobarse a sí mismo
  assert (select count(*) from public.reclutadores) = 1,
    'Sin match activo, el candidato B no debe ver al reclutador A';

  begin
    perform public.evaluar_postulante(
      '30000000-0000-0000-0000-000000000001',
      '10000000-0000-0000-0000-000000000002',
      true
    );
    raise exception 'Un reclutador de otra empresa no debe poder aprobar postulantes ajenos';
  exception when others then
    null;
  end;

  begin
    insert into public.matches (usuario_id, vacante_id, reclutador_id)
    values (
      '10000000-0000-0000-0000-000000000002',
      '30000000-0000-0000-0000-000000000001',
      '10000000-0000-0000-0000-000000000001'
    );
    raise exception 'No se debe permitir inserción directa en matches';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

-- Cambiar a reclutador A para evaluar al postulante B, crear match y actualizar etapa
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';

do $$
declare
  v_res jsonb;
  v_post_id uuid;
begin
  -- Con swipe derecho en su vacante, el reclutador A puede leer perfil y tecnologías de B
  assert (select count(*) from public.usuarios) = 2,
    'El reclutador debe poder ver el perfil de quien se postuló a su vacante';

  v_res := public.evaluar_postulante(
    '30000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000002',
    true
  );
  assert (v_res->>'estado') = 'match_confirmado',
    'Aprobar un postulante debe confirmar el match';

  -- Repetir evaluación positiva no debe duplicar matches
  perform public.evaluar_postulante(
    '30000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000002',
    true
  );
  assert (select count(*) from public.matches) = 1,
    'No deben duplicarse matches para el mismo candidato y vacante';

  v_post_id := (v_res->>'postulacion_id')::uuid;
  perform public.actualizar_estado_postulacion(
    v_post_id,
    'en_entrevista',
    'Te contactaremos pronto por correo para coordinar la entrevista técnica.'
  );
  assert exists (
    select 1 from public.postulaciones
    where id = v_post_id
      and estado = 'en_entrevista'
      and en_entrevista_en is not null
  ), 'La postulación debe avanzar a en_entrevista con marca temporal';
end;
$$;

-- Volver a candidato B para verificar visibilidad de contacto tras el match y restricción de edición
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000002';

do $$
declare
  v_post_id uuid;
begin
  assert (select count(*) from public.matches) = 1,
    'El candidato debe ver su match activo';
  assert exists (
    select 1 from public.reclutadores
    where id = '10000000-0000-0000-0000-000000000001'
      and email = 'rls-a@example.com'
  ), 'Con match activo, el candidato puede ver el correo de contacto del reclutador';

  select id into v_post_id
  from public.postulaciones
  where usuario_id = auth.uid()
  limit 1;

  begin
    perform public.actualizar_estado_postulacion(v_post_id, 'cerrada', 'Intento no autorizado');
    raise exception 'El candidato no debe poder cambiar el estado de su postulación';
  exception when others then
    null;
  end;

  -- El candidato no debe poder insertar directamente ni programar entrevistas
  begin
    insert into public.entrevistas (
      match_id, vacante_id, usuario_id, reclutador_id,
      etapa, fecha_hora, modalidad, detalle_acceso
    )
    select id, vacante_id, usuario_id, reclutador_id,
           'Llamada inicial', now() + interval '2 days', 'Virtual', 'https://meet.test/abc'
    from public.matches
    limit 1;
    raise exception 'No debe permitir inserción directa en entrevistas';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

-- Volver a reclutador A para programar, reprogramar, marcar realizada y cancelar entrevistas (#49)
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';

do $$
declare
  v_match_id uuid;
  v_ent_1 uuid;
  v_ent_2 uuid;
begin
  select id into v_match_id from public.matches where activo = true limit 1;

  -- No debe permitir fecha en el pasado
  begin
    perform public.programar_entrevista(
      v_match_id,
      'Entrevista técnica',
      now() - interval '1 hour',
      'Virtual',
      'https://meet.google.com/abc-defg'
    );
    raise exception 'Debe rechazar entrevistas con fecha pasada';
  exception when others then
    null;
  end;

  -- Programar entrevista válida
  v_ent_1 := public.programar_entrevista(
    v_match_id,
    'Llamada inicial',
    now() + interval '1 day',
    'Virtual',
    'https://meet.google.com/abc-defg',
    'Ten listo tu portafolio.'
  );
  assert v_ent_1 is not null, 'Debe retornar el ID de la entrevista creada';

  -- Reprogramar entrevista válida
  perform public.reprogramar_entrevista(
    v_ent_1,
    'Entrevista técnica',
    now() + interval '2 days',
    'Presencial',
    'Calle 5 # 10-20, Oficina 301',
    'Traer documento de identidad.'
  );
  assert exists (
    select 1 from public.entrevistas
    where id = v_ent_1
      and etapa = 'Entrevista técnica'
      and modalidad = 'Presencial'
      and estado = 'programada'
  ), 'La entrevista debe reflejar los datos reprogramados';

  -- Marcar como realizada
  perform public.marcar_entrevista_realizada(v_ent_1);
  assert exists (
    select 1 from public.entrevistas where id = v_ent_1 and estado = 'realizada'
  ), 'El reclutador debe poder marcar la entrevista como realizada';

  -- Programar una segunda entrevista y cancelarla indicando motivo
  v_ent_2 := public.programar_entrevista(
    v_match_id,
    'Entrevista final',
    now() + interval '3 days',
    'Virtual',
    'https://meet.google.com/final-123'
  );

  begin
    perform public.cancelar_entrevista(v_ent_2, '   ');
    raise exception 'Debe exigir motivo al cancelar una entrevista';
  exception when others then
    null;
  end;

  perform public.cancelar_entrevista(v_ent_2, 'Vacante reajustada por agenda del equipo');
  assert exists (
    select 1 from public.entrevistas
    where id = v_ent_2
      and estado = 'cancelada'
      and motivo_cancelacion = 'Vacante reajustada por agenda del equipo'
  ), 'La entrevista cancelada debe guardar su motivo';
end;
$$;

-- Volver a candidato B para verificar visibilidad en agenda y registro de nota personal
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000002';

do $$
declare
  v_ent_realizada uuid;
  v_ent_cancelada uuid;
begin
  assert (select count(*) from public.entrevistas) = 2,
    'El candidato debe ver sus entrevistas programadas, realizadas o canceladas';

  select id into v_ent_realizada from public.entrevistas where estado = 'realizada' limit 1;
  select id into v_ent_cancelada from public.entrevistas where estado = 'cancelada' limit 1;

  -- No puede guardar balance sobre entrevista cancelada o pendiente
  begin
    perform public.guardar_nota_entrevista_candidato(v_ent_cancelada, 'No aplica');
    raise exception 'No debe permitir nota personal en entrevistas no realizadas';
  exception when others then
    null;
  end;

  -- Sí puede guardar balance personal sobre entrevista realizada
  perform public.guardar_nota_entrevista_candidato(
    v_ent_realizada,
    'Me sentí cómodo explicando arquitectura; reforzar pruebas de integración.'
  );
  assert exists (
    select 1 from public.entrevistas
    where id = v_ent_realizada
      and nota_candidato = 'Me sentí cómodo explicando arquitectura; reforzar pruebas de integración.'
  ), 'El candidato debe poder guardar su nota personal tras una entrevista realizada';
end;
$$;

-- Post-MVP #55: each candidate only manages their own blocked companies
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';

do $$
declare
  v_count integer;
begin
  insert into public.empresas_bloqueadas (usuario_id, empresa_id, empresa_nombre, empresa_monograma)
  values (auth.uid(), '20000000-0000-0000-0000-000000000002', 'Empresa B', 'B');

  begin
    insert into public.empresas_bloqueadas (usuario_id, empresa_id, empresa_nombre, empresa_monograma)
    values ('10000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000001', 'Empresa A', 'A');
    raise exception 'A candidate can block companies on behalf of another account';
  exception when insufficient_privilege then
    null;
  end;

  update public.usuarios set filtro_salarial_estricto = true where id = auth.uid();
  get diagnostics v_count = row_count;
  assert v_count = 1, 'The candidate must be able to enable the strict salary filter';
end;
$$;

set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000002';

do $$
declare
  v_count integer;
begin
  assert (select count(*) from public.empresas_bloqueadas) = 0,
    'A candidate can read the blocked companies of another account';

  delete from public.empresas_bloqueadas
    where usuario_id = '10000000-0000-0000-0000-000000000001';
  get diagnostics v_count = row_count;
  assert v_count = 0, 'A candidate can unblock companies for another account';
end;
$$;

-- Post-MVP #54: triggers create notifications and each user only reads their own
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000002';

do $$
declare
  v_count integer;
begin
  assert (select count(*) from public.notificaciones where tipo = 'match_nuevo') = 1,
    'Approving an applicant must notify the candidate about the new match';
  assert (select count(*) from public.notificaciones where tipo = 'entrevista_agendada') = 1,
    'Moving an application to en_entrevista must notify the candidate';
  assert not exists (select 1 from public.notificaciones where usuario_id <> auth.uid()),
    'A user can read notifications of another account';

  update public.notificaciones set leida = true where usuario_id = auth.uid();
  get diagnostics v_count = row_count;
  assert v_count = 2, 'The candidate must be able to mark notifications as read';

  begin
    update public.notificaciones set titulo = 'Manipulada' where usuario_id = auth.uid();
    raise exception 'A user can rewrite the content of a notification';
  exception when insufficient_privilege then
    null;
  end;

  begin
    insert into public.notificaciones (usuario_id, tipo, titulo, cuerpo)
    values (auth.uid(), 'match_nuevo', 'Falsa', 'Falsa');
    raise exception 'A user can forge notifications';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';

do $$
begin
  assert (select count(*) from public.notificaciones) = 1,
    'The recruiter must only see their own notifications';
  assert exists (select 1 from public.notificaciones where tipo = 'nuevo_postulante'),
    'A new applicant must notify the recruiter that owns the vacancy';
end;
$$;

-- Post-MVP #54: push devices are private and written only through the RPCs
do $$
declare
  v_count integer;
begin
  perform public.registrar_dispositivo_push('token-del-telefono-compartido-123', 'android');
  assert (select count(*) from public.dispositivos_push) = 1,
    'The recruiter must see the device they just registered';

  begin
    insert into public.dispositivos_push (token, usuario_id)
    values ('token-insertado-a-mano-0000000000', auth.uid());
    raise exception 'A user can insert devices without the RPC';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000002';

do $$
begin
  assert (select count(*) from public.dispositivos_push) = 0,
    'A user can read push devices of another account';

  perform public.eliminar_dispositivo_push('token-del-telefono-compartido-123');

  -- Signing in on the same phone moves the token to the new account.
  perform public.registrar_dispositivo_push('token-del-telefono-compartido-123', 'android');
  assert (select count(*) from public.dispositivos_push) = 1,
    'The candidate must own the shared phone after signing in on it';
end;
$$;

set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';

do $$
begin
  assert (select count(*) from public.dispositivos_push) = 0,
    'The previous owner must stop receiving pushes on the shared phone';
end;
$$;

-- Post-MVP #52 and #53: agent documents, frequent answers and the append-only ATS log
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000002';

do $$
declare
  v_count integer;
  v_log_id uuid;
begin
  update public.usuarios set hoja_vida_base = 'Desarrollador Flutter con 2 años de experiencia'
    where id = auth.uid();
  get diagnostics v_count = row_count;
  assert v_count = 1, 'The candidate must be able to save their base resume';

  insert into public.documentos_adaptados (
    usuario_id, vacante_id, hoja_vida, carta, puntaje_ats_inicial, puntaje_ats
  ) values (
    auth.uid(), '30000000-0000-0000-0000-000000000001', 'CV adaptado', 'Carta', 40, 85
  );

  insert into public.respuestas_frecuentes (usuario_id, pregunta, respuesta)
  values (auth.uid(), '¿Cuál es tu expectativa salarial?', '5.000.000 COP');

  insert into public.bitacora_ats (usuario_id, vacante_id, accion, detalle)
  values (auth.uid(), '30000000-0000-0000-0000-000000000001', 'formulario_enviado', '{"respuestas": 3}')
  returning id into v_log_id;

  begin
    update public.bitacora_ats set detalle = '{}'::jsonb where id = v_log_id;
    raise exception 'The ATS log can be edited';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

do $$
declare
  v_count integer;
begin
  begin
    delete from public.bitacora_ats where usuario_id = auth.uid();
    raise exception 'The ATS log can be deleted';
  exception when insufficient_privilege then
    null;
  end;

  begin
    insert into public.bitacora_ats (usuario_id, accion)
    values ('10000000-0000-0000-0000-000000000001', 'formulario_enviado');
    raise exception 'A candidate can write log entries for another account';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';

do $$
begin
  set local role postgres;
  assert (select count(*) from public.bitacora_ats) = 1,
    'The ATS log entry must survive the edit and delete attempts';
  assert (select count(*) from public.documentos_adaptados) = 1,
    'The tailored documents must be stored';
  set local role authenticated;

  assert (select count(*) from public.documentos_adaptados) = 0,
    'A user can read tailored documents of another account';
  assert (select count(*) from public.respuestas_frecuentes) = 0,
    'A user can read frequent answers of another account';
  assert (select count(*) from public.bitacora_ats) = 0,
    'A user can read the ATS log of another account';
end;
$$;

rollback;
