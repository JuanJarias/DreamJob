import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../domain/entities/interview.dart';
import '../models/interview_model.dart';

abstract class InterviewsRemoteDataSource {
  Future<List<InterviewRecord>> obtenerEntrevistasUsuario({
    required String userId,
    required UserRole role,
    String? empresaId,
  });

  Future<InterviewRecord> programarEntrevista({
    required String matchId,
    String? postulacionId,
    required String etapa,
    required DateTime fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  });

  Future<InterviewRecord> reprogramarEntrevista({
    required String entrevistaId,
    required String etapa,
    required DateTime fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  });

  Future<InterviewRecord> cancelarEntrevista({
    required String entrevistaId,
    required String motivo,
  });

  Future<InterviewRecord> marcarEntrevistaRealizada({
    required String entrevistaId,
  });

  Future<InterviewRecord> guardarNotaCandidato({
    required String entrevistaId,
    required String nota,
  });
}

class InterviewsRemoteDataSourceImpl implements InterviewsRemoteDataSource {
  InterviewsRemoteDataSourceImpl({SupabaseClient? client})
      : _providedClient = client;

  final SupabaseClient? _providedClient;

  SupabaseClient get _client => _providedClient ?? Supabase.instance.client;

  static const String _vacancySelect =
      'vacantes(*, empresas(id, nombre, descripcion, monograma), vacante_tecnologias(tecnologias(*)))';

  static const String _candidateSelect =
      'usuarios(*, usuario_tecnologias(tecnologias(*)))';

  @override
  Future<List<InterviewRecord>> obtenerEntrevistasUsuario({
    required String userId,
    required UserRole role,
    String? empresaId,
  }) async {
    final List<dynamic> rows;
    if (role == UserRole.candidato) {
      final response = await _client
          .from('entrevistas')
          .select('*, $_vacancySelect, reclutadores(id, nombre, email)')
          .eq('usuario_id', userId)
          .order('fecha_hora', ascending: true);
      rows = response as List<dynamic>;
    } else {
      final selectClause =
          '*, vacantes!inner(*, empresas(id, nombre, descripcion, monograma), vacante_tecnologias(tecnologias(*))), $_candidateSelect';
      var query = _client.from('entrevistas').select(selectClause);
      if (empresaId != null && empresaId.isNotEmpty) {
        query = query.eq('vacantes.empresa_id', empresaId);
      } else {
        query = query.eq('reclutador_id', userId);
      }
      final response = await query.order('fecha_hora', ascending: true);
      rows = response as List<dynamic>;
    }

    return rows
        .map((raw) => InterviewRecordModel.fromMap(raw as Map<String, dynamic>))
        .toList();
  }

  Future<InterviewRecord> _obtenerEntrevistaPorId(String id) async {
    final response = await _client
        .from('entrevistas')
        .select(
          '*, $_vacancySelect, $_candidateSelect, reclutadores(id, nombre, email)',
        )
        .eq('id', id)
        .single();

    return InterviewRecordModel.fromMap(response);
  }

  @override
  Future<InterviewRecord> programarEntrevista({
    required String matchId,
    String? postulacionId,
    required String etapa,
    required DateTime fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  }) async {
    final response = await _client.rpc(
      'programar_entrevista',
      params: {
        'p_match_id': matchId,
        'p_etapa': etapa,
        'p_fecha_hora': fechaHora.toUtc().toIso8601String(),
        'p_modalidad': modalidad,
        'p_detalle_acceso': detalleAcceso,
        'p_notas_preparacion': notasPreparacion,
        'p_postulacion_id': postulacionId,
      },
    );

    final id = response as String;
    return _obtenerEntrevistaPorId(id);
  }

  @override
  Future<InterviewRecord> reprogramarEntrevista({
    required String entrevistaId,
    required String etapa,
    required DateTime fechaHora,
    required String modalidad,
    required String detalleAcceso,
    String? notasPreparacion,
  }) async {
    final response = await _client.rpc(
      'reprogramar_entrevista',
      params: {
        'p_entrevista_id': entrevistaId,
        'p_etapa': etapa,
        'p_fecha_hora': fechaHora.toUtc().toIso8601String(),
        'p_modalidad': modalidad,
        'p_detalle_acceso': detalleAcceso,
        'p_notas_preparacion': notasPreparacion,
      },
    );

    final id = response as String;
    return _obtenerEntrevistaPorId(id);
  }

  @override
  Future<InterviewRecord> cancelarEntrevista({
    required String entrevistaId,
    required String motivo,
  }) async {
    final response = await _client.rpc(
      'cancelar_entrevista',
      params: {
        'p_entrevista_id': entrevistaId,
        'p_motivo': motivo,
      },
    );

    final id = response as String;
    return _obtenerEntrevistaPorId(id);
  }

  @override
  Future<InterviewRecord> marcarEntrevistaRealizada({
    required String entrevistaId,
  }) async {
    final response = await _client.rpc(
      'marcar_entrevista_realizada',
      params: {'p_entrevista_id': entrevistaId},
    );

    final id = response as String;
    return _obtenerEntrevistaPorId(id);
  }

  @override
  Future<InterviewRecord> guardarNotaCandidato({
    required String entrevistaId,
    required String nota,
  }) async {
    final response = await _client.rpc(
      'guardar_nota_entrevista_candidato',
      params: {
        'p_entrevista_id': entrevistaId,
        'p_nota': nota,
      },
    );

    final id = response as String;
    return _obtenerEntrevistaPorId(id);
  }
}
