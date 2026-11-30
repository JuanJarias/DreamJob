import '../../../vacancies/domain/entities/technology.dart';

enum UserRole { candidato, reclutador }

class CandidateProfile {
  final String id;
  final String nombre;
  final String email;
  final String ciudad;
  final DateTime fechaNacimiento;
  final String? resumenPerfil;
  final String? modalidadPreferida;
  final int? salarioMinimo;
  final String? seniority;
  final List<Technology> tecnologias;

  const CandidateProfile({
    required this.id,
    required this.nombre,
    required this.email,
    required this.ciudad,
    required this.fechaNacimiento,
    this.resumenPerfil,
    this.modalidadPreferida,
    this.salarioMinimo,
    this.seniority,
    this.tecnologias = const [],
  });

  CandidateProfile copyWith({
    String? id,
    String? nombre,
    String? email,
    String? ciudad,
    DateTime? fechaNacimiento,
    String? resumenPerfil,
    String? modalidadPreferida,
    int? salarioMinimo,
    bool clearSalarioMinimo = false,
    String? seniority,
    List<Technology>? tecnologias,
  }) {
    return CandidateProfile(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      email: email ?? this.email,
      ciudad: ciudad ?? this.ciudad,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      resumenPerfil: resumenPerfil ?? this.resumenPerfil,
      modalidadPreferida: modalidadPreferida ?? this.modalidadPreferida,
      salarioMinimo: clearSalarioMinimo
          ? null
          : (salarioMinimo ?? this.salarioMinimo),
      seniority: seniority ?? this.seniority,
      tecnologias: tecnologias ?? this.tecnologias,
    );
  }
}

class CompanyProfile {
  final String id;
  final String nombre;
  final String descripcion;
  final String monograma;

  const CompanyProfile({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.monograma,
  });

  CompanyProfile copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    String? monograma,
  }) {
    return CompanyProfile(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      monograma: monograma ?? this.monograma,
    );
  }
}

class RecruiterProfile {
  final String id;
  final String nombre;
  final String email;
  final CompanyProfile empresa;

  const RecruiterProfile({
    required this.id,
    required this.nombre,
    required this.email,
    required this.empresa,
  });

  RecruiterProfile copyWith({
    String? id,
    String? nombre,
    String? email,
    CompanyProfile? empresa,
  }) {
    return RecruiterProfile(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      email: email ?? this.email,
      empresa: empresa ?? this.empresa,
    );
  }
}
