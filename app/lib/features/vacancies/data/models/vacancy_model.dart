import '../../../auth/data/models/profiles_model.dart';
import '../../../auth/domain/entities/profiles.dart';
import 'technology_model.dart';
import '../../domain/entities/vacancy.dart';

/// Maps Supabase rows to [Vacancy].
abstract final class VacancyModel {
  static Vacancy fromMap(
    Map<String, dynamic> map, {
    List<Technology>? tecnologias,
  }) {
    List<Technology> parsedTecnologias = tecnologias ?? const [];
    if (tecnologias == null) {
      if (map['tecnologias'] is List) {
        parsedTecnologias = (map['tecnologias'] as List)
            .map((item) {
              if (item is Map<String, dynamic>) {
                if (item.containsKey('tecnologias') &&
                    item['tecnologias'] is Map<String, dynamic>) {
                  return TechnologyModel.fromMap(
                    item['tecnologias'] as Map<String, dynamic>,
                  );
                }
                return TechnologyModel.fromMap(item);
              }
              return null;
            })
            .whereType<Technology>()
            .toList();
      } else if (map['vacante_tecnologias'] is List) {
        parsedTecnologias = (map['vacante_tecnologias'] as List)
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
    }

    int parsedInteresados = 0;
    if (map['candidatos_interesados'] is num) {
      parsedInteresados = (map['candidatos_interesados'] as num).round();
    } else if (map['swipes'] is List) {
      parsedInteresados = (map['swipes'] as List)
          .where((s) => s is Map && s['direccion'] == 'derecha')
          .length;
    }

    CompanyProfile? parsedEmpresa;
    if (map['empresas'] is Map<String, dynamic>) {
      parsedEmpresa = CompanyProfileModel.fromMap(
        map['empresas'] as Map<String, dynamic>,
      );
    }

    return Vacancy(
      id: map['id'] as String?,
      empresaId: map['empresa_id'] as String,
      reclutadorId: map['reclutador_id'] as String,
      titulo: map['titulo'] as String,
      descripcion: map['descripcion'] as String,
      ubicacion: map['ubicacion'] as String,
      modalidad: map['modalidad'] as String? ?? JobModalities.remoto,
      salarioMin: _parseNumber(map['salario_min']),
      salarioMax: _parseNumber(map['salario_max']),
      moneda: map['moneda'] as String? ?? 'COP',
      seniority: map['seniority'] as String? ?? JobSeniorities.junior,
      estado: map['estado'] as String? ?? VacancyStatuses.activa,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.tryParse(map['created_at'] as String),
      tecnologias: parsedTecnologias,
      candidatosInteresados: parsedInteresados,
      empresa: parsedEmpresa,
    );
  }

  static int? _parseNumber(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.round();
    if (value is String) {
      final sanitized = value.trim();
      return int.tryParse(sanitized) ?? double.tryParse(sanitized)?.round();
    }
    return null;
  }
}

extension VacancyModelMapper on Vacancy {
  Map<String, dynamic> toMap({bool includeId = true}) {
    final data = <String, dynamic>{
      'empresa_id': empresaId,
      'reclutador_id': reclutadorId,
      'titulo': titulo,
      'descripcion': descripcion,
      'ubicacion': ubicacion,
      'modalidad': modalidad,
      'salario_min': salarioMin,
      'salario_max': salarioMax,
      'moneda': moneda,
      'seniority': seniority,
      'estado': estado,
    };
    if (candidatosInteresados > 0) {
      data['candidatos_interesados'] = candidatosInteresados;
    }
    if (includeId && id != null) {
      data['id'] = id;
    }
    if (createdAt != null) {
      data['created_at'] = createdAt!.toIso8601String();
    }
    return data;
  }
}
