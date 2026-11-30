import '../../../auth/domain/entities/profiles.dart';
import 'technology.dart';

export 'technology.dart';

class JobModalities {
  const JobModalities._();
  static const String remoto = 'Remoto';
  static const String hibrido = 'Híbrido';
  static const String presencial = 'Presencial';

  static const List<String> values = [remoto, hibrido, presencial];
}

class JobSeniorities {
  const JobSeniorities._();
  static const String junior = 'Practicante / Junior';
  static const String semiSenior = 'Semi-Senior';
  static const String senior = 'Senior';

  static const List<String> values = [junior, semiSenior, senior];
}

class VacancyStatuses {
  const VacancyStatuses._();
  static const String activa = 'activa';
  static const String pausada = 'pausada';
  static const String cerrada = 'cerrada';

  static const List<String> values = [activa, pausada, cerrada];
}

class Vacancy {
  final String? id;
  final String empresaId;
  final String reclutadorId;
  final String titulo;
  final String descripcion;
  final String ubicacion;
  final String modalidad;
  final int? salarioMin;
  final int? salarioMax;
  final String moneda;
  final String seniority;
  final String estado;
  final DateTime? createdAt;
  final List<Technology> tecnologias;
  final int candidatosInteresados;
  final CompanyProfile? empresa;

  const Vacancy({
    this.id,
    required this.empresaId,
    required this.reclutadorId,
    required this.titulo,
    required this.descripcion,
    required this.ubicacion,
    this.modalidad = JobModalities.remoto,
    this.salarioMin,
    this.salarioMax,
    this.moneda = 'COP',
    this.seniority = JobSeniorities.junior,
    this.estado = VacancyStatuses.activa,
    this.createdAt,
    this.tecnologias = const [],
    this.candidatosInteresados = 0,
    this.empresa,
  });

  Vacancy copyWith({
    String? id,
    String? empresaId,
    String? reclutadorId,
    String? titulo,
    String? descripcion,
    String? ubicacion,
    String? modalidad,
    int? salarioMin,
    int? salarioMax,
    bool clearSalarioMin = false,
    bool clearSalarioMax = false,
    String? moneda,
    String? seniority,
    String? estado,
    DateTime? createdAt,
    List<Technology>? tecnologias,
    int? candidatosInteresados,
    CompanyProfile? empresa,
  }) {
    return Vacancy(
      id: id ?? this.id,
      empresaId: empresaId ?? this.empresaId,
      reclutadorId: reclutadorId ?? this.reclutadorId,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      ubicacion: ubicacion ?? this.ubicacion,
      modalidad: modalidad ?? this.modalidad,
      salarioMin: clearSalarioMin ? null : (salarioMin ?? this.salarioMin),
      salarioMax: clearSalarioMax ? null : (salarioMax ?? this.salarioMax),
      moneda: moneda ?? this.moneda,
      seniority: seniority ?? this.seniority,
      estado: estado ?? this.estado,
      createdAt: createdAt ?? this.createdAt,
      tecnologias: tecnologias ?? this.tecnologias,
      candidatosInteresados:
          candidatosInteresados ?? this.candidatosInteresados,
      empresa: empresa ?? this.empresa,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Vacancy &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          titulo == other.titulo &&
          empresaId == other.empresaId;

  @override
  int get hashCode => id.hashCode ^ titulo.hashCode ^ empresaId.hashCode;

  @override
  String toString() =>
      'Vacancy(id: $id, titulo: $titulo, modalidad: $modalidad, seniority: $seniority, estado: $estado)';
}
