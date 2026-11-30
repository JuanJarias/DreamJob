import '../../../vacancies/data/models/technology_model.dart';
import '../../../vacancies/domain/entities/technology.dart';
import '../../domain/entities/profiles.dart';

/// Maps Supabase rows to [CandidateProfile].
abstract final class CandidateProfileModel {
  static CandidateProfile fromMap(Map<String, dynamic> map) {
    var parsedTecnologias = const <Technology>[];
    if (map['usuario_tecnologias'] is List) {
      parsedTecnologias = (map['usuario_tecnologias'] as List)
          .map((item) {
            if (item is Map<String, dynamic> &&
                item['tecnologias'] is Map<String, dynamic>) {
              return TechnologyModel.fromMap(
                item['tecnologias'] as Map<String, dynamic>,
              );
            }
            return null;
          })
          .whereType<Technology>()
          .toList();
    }

    return CandidateProfile(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      email: map['email'] as String,
      ciudad: map['ciudad'] as String,
      fechaNacimiento: DateTime.parse(map['fecha_nacimiento'] as String),
      resumenPerfil: map['resumen_perfil'] as String?,
      modalidadPreferida: map['modalidad_preferida'] as String?,
      salarioMinimo: _parseOptionalInt(map['salario_minimo']),
      seniority: map['seniority'] as String?,
      tecnologias: parsedTecnologias,
    );
  }

  static int? _parseOptionalInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.round();
    if (value is String) {
      final sanitized = value.trim();
      return int.tryParse(sanitized) ?? double.tryParse(sanitized)?.round();
    }
    return null;
  }
}

extension CandidateProfileModelMapper on CandidateProfile {
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'email': email,
      'ciudad': ciudad,
      'fecha_nacimiento': _formatFechaPostgres(fechaNacimiento),
      'resumen_perfil': resumenPerfil,
    };
  }
}

/// Maps Supabase rows to [CompanyProfile].
abstract final class CompanyProfileModel {
  static CompanyProfile fromMap(Map<String, dynamic> map) {
    return CompanyProfile(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      descripcion: map['descripcion'] as String? ?? '',
      monograma: map['monograma'] as String,
    );
  }
}

/// Maps Supabase rows to [RecruiterProfile].
abstract final class RecruiterProfileModel {
  static RecruiterProfile fromMap(Map<String, dynamic> map) {
    return RecruiterProfile(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      email: map['email'] as String,
      empresa: CompanyProfileModel.fromMap(
        map['empresas'] as Map<String, dynamic>,
      ),
    );
  }
}

String _formatFechaPostgres(DateTime fecha) {
  final anio = fecha.year.toString().padLeft(4, '0');
  final mes = fecha.month.toString().padLeft(2, '0');
  final dia = fecha.day.toString().padLeft(2, '0');
  return '$anio-$mes-$dia';
}
