import '../../../vacancies/domain/entities/vacancy.dart';

class SwipeDirections {
  const SwipeDirections._();

  static const String derecha = 'derecha';
  static const String izquierda = 'izquierda';
}

class SwipeRecord {
  final String id;
  final String usuarioId;
  final String vacanteId;
  final String direccion;
  final DateTime? createdAt;
  final Vacancy? vacante;

  const SwipeRecord({
    required this.id,
    required this.usuarioId,
    required this.vacanteId,
    required this.direccion,
    this.createdAt,
    this.vacante,
  });

  SwipeRecord copyWith({
    String? id,
    String? usuarioId,
    String? vacanteId,
    String? direccion,
    DateTime? createdAt,
    Vacancy? vacante,
  }) {
    return SwipeRecord(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      vacanteId: vacanteId ?? this.vacanteId,
      direccion: direccion ?? this.direccion,
      createdAt: createdAt ?? this.createdAt,
      vacante: vacante ?? this.vacante,
    );
  }
}
