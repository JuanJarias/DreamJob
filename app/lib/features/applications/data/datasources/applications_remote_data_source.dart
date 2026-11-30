import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../auth/domain/entities/profiles.dart';
import '../../../swipes/domain/entities/swipe.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../domain/entities/application.dart';
import '../../../auth/data/models/profiles_model.dart';
import '../../../swipes/data/models/swipe_model.dart';
import '../models/application_model.dart';

abstract class ApplicationsRemoteDataSource {
  Future<List<CandidateApplicationRecord>> obtenerPostulacionesCandidato(
    String usuarioId,
  );

  Future<List<VacancyApplicantRecord>> obtenerPostulantesVacante(
    String vacanteId, {
    Vacancy? vacante,
  });

  Future<EvaluationResult> evaluarPostulante({
    required String vacanteId,
    required String usuarioId,
    required bool aprobado,
    String? nota,
  });

  Future<void> actualizarEstadoPostulacion({
    required String postulacionId,
    required String estado,
    String? nota,
  });

  Future<List<MatchRecord>> obtenerMatchesUsuario({
    required String userId,
    required UserRole role,
    String? empresaId,
  });
}

class ApplicationsRemoteDataSourceImpl implements ApplicationsRemoteDataSource {
  ApplicationsRemoteDataSourceImpl({SupabaseClient? client})
      : _providedClient = client;

  final SupabaseClient? _providedClient;

  SupabaseClient get _client => _providedClient ?? Supabase.instance.client;

  static const String _vacancySelect =
      'vacantes(*, empresas(id, nombre, descripcion, monograma), vacante_tecnologias(tecnologias(*)))';

  @override
  Future<List<CandidateApplicationRecord>> obtenerPostulacionesCandidato(
    String usuarioId,
  ) async {
    final results = await Future.wait([
      _client
          .from('postulaciones')
          .select(
            '*, $_vacancySelect, matches(id, activo, created_at, reclutadores(id, nombre, email))',
          )
          .eq('usuario_id', usuarioId)
          .order('updated_at', ascending: false),
      _client
          .from('swipes')
          .select('*, $_vacancySelect')
          .eq('usuario_id', usuarioId)
          .eq('direccion', SwipeDirections.derecha)
          .order('created_at', ascending: false),
    ]);

    final postRows = results[0] as List<dynamic>;
    final swipeRows = results[1] as List<dynamic>;

    final swipeIdByVacancy = <String, String>{};
    final fallbackByVacancy = <String, SwipeRecord>{};
    for (final raw in swipeRows) {
      final swipe = SwipeRecordModel.fromMap(raw as Map<String, dynamic>);
      swipeIdByVacancy[swipe.vacanteId] = swipe.id;
      fallbackByVacancy[swipe.vacanteId] = swipe;
    }

    final merged = <CandidateApplicationRecord>[];
    final seenVacancies = <String>{};

    for (final raw in postRows) {
      final record = CandidateApplicationRecordModel.fromPostulacionMap(
        raw as Map<String, dynamic>,
      );
      seenVacancies.add(record.vacanteId);
      merged.add(
        record.copyWith(swipeId: swipeIdByVacancy[record.vacanteId]),
      );
    }

    for (final entry in fallbackByVacancy.entries) {
      if (!seenVacancies.contains(entry.key)) {
        merged.add(CandidateApplicationRecord.fromSwipeFallback(entry.value));
      }
    }

    merged.sort((a, b) {
      final da = a.updatedAt ?? a.createdAt;
      final db = b.updatedAt ?? b.createdAt;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
    return merged;
  }

  @override
  Future<List<VacancyApplicantRecord>> obtenerPostulantesVacante(
    String vacanteId, {
    Vacancy? vacante,
  }) async {
    final results = await Future.wait([
      _client
          .from('swipes')
          .select(
            'id, usuario_id, vacante_id, created_at, usuarios(*, usuario_tecnologias(tecnologias(*)))',
          )
          .eq('vacante_id', vacanteId)
          .eq('direccion', SwipeDirections.derecha)
          .order('created_at', ascending: false),
      _client
          .from('postulaciones')
          .select('*, matches(id, activo, created_at)')
          .eq('vacante_id', vacanteId),
    ]);

    final swipeRows = results[0] as List<dynamic>;
    final postRows = results[1] as List<dynamic>;

    final postByUser = <String, Map<String, dynamic>>{};
    for (final raw in postRows) {
      final map = raw as Map<String, dynamic>;
      final uid = map['usuario_id'] as String?;
      if (uid != null) {
        postByUser[uid] = map;
      }
    }

    final applicants = <VacancyApplicantRecord>[];
    for (final raw in swipeRows) {
      final map = raw as Map<String, dynamic>;
      final userMap = map['usuarios'];
      if (userMap is! Map<String, dynamic>) continue;

      final candidate = CandidateProfileModel.fromMap(userMap);
      final post = postByUser[candidate.id];
      final matchMap = post?['matches'] is Map<String, dynamic>
          ? post!['matches'] as Map<String, dynamic>
          : null;

      applicants.add(
        VacancyApplicantRecord(
          swipeId: map['id'] as String,
          vacanteId: vacanteId,
          vacante: vacante,
          candidate: candidate,
          appliedAt: map['created_at'] == null
              ? null
              : DateTime.tryParse(map['created_at'] as String),
          postulacionId: post?['id'] as String?,
          matchId: post?['match_id'] as String? ?? matchMap?['id'] as String?,
          matchActivo: matchMap?['activo'] as bool? ?? false,
          revisadoPor: post?['revisado_por'] as String?,
          estado: post?['estado'] as String? ?? ApplicationStages.enRevision,
          notaEstado: post?['nota_estado'] as String?,
          updatedAt: post?['updated_at'] == null
              ? null
              : DateTime.tryParse(post!['updated_at'] as String),
        ),
      );
    }

    return applicants;
  }

  @override
  Future<EvaluationResult> evaluarPostulante({
    required String vacanteId,
    required String usuarioId,
    required bool aprobado,
    String? nota,
  }) async {
    final response = await _client.rpc(
      'evaluar_postulante',
      params: {
        'p_vacante_id': vacanteId,
        'p_usuario_id': usuarioId,
        'p_aprobado': aprobado,
        'p_nota': nota,
      },
    );

    if (response is Map<String, dynamic>) {
      return EvaluationResultModel.fromMap(response);
    }
    return EvaluationResultModel.fromMap(
      Map<String, dynamic>.from(response as Map),
    );
  }

  @override
  Future<void> actualizarEstadoPostulacion({
    required String postulacionId,
    required String estado,
    String? nota,
  }) async {
    await _client.rpc(
      'actualizar_estado_postulacion',
      params: {
        'p_postulacion_id': postulacionId,
        'p_estado': estado,
        'p_nota': nota,
      },
    );
  }

  @override
  Future<List<MatchRecord>> obtenerMatchesUsuario({
    required String userId,
    required UserRole role,
    String? empresaId,
  }) async {
    final List<dynamic> rows;
    if (role == UserRole.candidato) {
      final response = await _client
          .from('matches')
          .select(
            '*, $_vacancySelect, reclutadores(id, nombre, email), postulaciones(id, estado, nota_estado, updated_at)',
          )
          .eq('usuario_id', userId)
          .eq('activo', true)
          .order('created_at', ascending: false);
      rows = response as List<dynamic>;
    } else {
      final selectClause =
          '*, vacantes!inner(*, empresas(id, nombre, descripcion, monograma), vacante_tecnologias(tecnologias(*))), usuarios(*, usuario_tecnologias(tecnologias(*))), postulaciones(id, estado, nota_estado, updated_at)';
      var query = _client.from('matches').select(selectClause).eq('activo', true);
      if (empresaId != null && empresaId.isNotEmpty) {
        query = query.eq('vacantes.empresa_id', empresaId);
      }
      final response = await query.order('created_at', ascending: false);
      rows = response as List<dynamic>;
    }

    return rows
        .map((raw) => MatchRecordModel.fromMap(raw as Map<String, dynamic>))
        .toList();
  }
}
