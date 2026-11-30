import '../../../vacancies/data/models/vacancy_model.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../domain/entities/swipe.dart';

/// Maps Supabase rows to [SwipeRecord].
abstract final class SwipeRecordModel {
  static SwipeRecord fromMap(Map<String, dynamic> map) {
    Vacancy? parsedVacante;
    if (map['vacantes'] is Map<String, dynamic>) {
      parsedVacante = VacancyModel.fromMap(map['vacantes'] as Map<String, dynamic>);
    }

    return SwipeRecord(
      id: map['id'] as String,
      usuarioId: map['usuario_id'] as String,
      vacanteId: map['vacante_id'] as String,
      direccion: map['direccion'] as String,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.tryParse(map['created_at'] as String),
      vacante: parsedVacante,
    );
  }
}
