import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/vacancy.dart';
import '../models/vacancy_model.dart';
import '../models/technology_model.dart';

abstract class VacanciesRemoteDataSource {
  Future<List<Technology>> obtenerCatalogoTecnologias();

  Future<Vacancy> crearVacante({
    required Vacancy vacante,
    required List<String> tecnologiaIds,
  });

  Future<Vacancy> actualizarVacante({
    required Vacancy vacante,
    required List<String> tecnologiaIds,
  });

  Future<List<Vacancy>> obtenerVacantesEmpresa(String empresaId);

  Future<List<Vacancy>> obtenerVacantesActivas();

  Future<Vacancy?> obtenerVacantePorId(String id);

  Future<Vacancy> cambiarEstadoVacante({
    required String vacanteId,
    required String nuevoEstado,
  });
}

class VacanciesRemoteDataSourceImpl implements VacanciesRemoteDataSource {
  VacanciesRemoteDataSourceImpl({SupabaseClient? client})
      : _providedClient = client;

  final SupabaseClient? _providedClient;

  SupabaseClient get _client => _providedClient ?? Supabase.instance.client;

  @override
  Future<List<Technology>> obtenerCatalogoTecnologias() async {
    final response = await _client
        .from('tecnologias')
        .select()
        .order('nombre', ascending: true);

    final list = response as List<dynamic>;
    return list
        .map((item) => TechnologyModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Vacancy> crearVacante({
    required Vacancy vacante,
    required List<String> tecnologiaIds,
  }) async {
    final insertData = vacante.toMap(includeId: false);
    final response = await _client
        .from('vacantes')
        .insert(insertData)
        .select()
        .single();

    final createdId = response['id'] as String;

    if (tecnologiaIds.isNotEmpty) {
      final relaciones = tecnologiaIds
          .map((tid) => {'vacante_id': createdId, 'tecnologia_id': tid})
          .toList();
      await _client.from('vacante_tecnologias').insert(relaciones);
    }

    final full = await obtenerVacantePorId(createdId);
    return full ?? VacancyModel.fromMap(response);
  }

  @override
  Future<Vacancy> actualizarVacante({
    required Vacancy vacante,
    required List<String> tecnologiaIds,
  }) async {
    final id = vacante.id;
    if (id == null || id.isEmpty) {
      throw ArgumentError('La vacante debe tener un ID para actualizarse');
    }

    await _client.from('vacantes').update({
      'titulo': vacante.titulo,
      'descripcion': vacante.descripcion,
      'ubicacion': vacante.ubicacion,
      'modalidad': vacante.modalidad,
      'salario_min': vacante.salarioMin,
      'salario_max': vacante.salarioMax,
      'moneda': vacante.moneda,
      'seniority': vacante.seniority,
      'estado': vacante.estado,
    }).eq('id', id);

    // Sincronizar tecnologías
    await _client.from('vacante_tecnologias').delete().eq('vacante_id', id);
    if (tecnologiaIds.isNotEmpty) {
      final relaciones = tecnologiaIds
          .map((tid) => {'vacante_id': id, 'tecnologia_id': tid})
          .toList();
      await _client.from('vacante_tecnologias').insert(relaciones);
    }

    final full = await obtenerVacantePorId(id);
    return full ?? vacante;
  }

  @override
  Future<List<Vacancy>> obtenerVacantesEmpresa(String empresaId) async {
    final response = await _client
        .from('vacantes')
        .select(
          '*, empresas(id, nombre, descripcion, monograma), vacante_tecnologias(tecnologias(*)), swipes(id, direccion)',
        )
        .eq('empresa_id', empresaId)
        .order('created_at', ascending: false);

    final list = response as List<dynamic>;
    return list
        .map((item) => VacancyModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Vacancy>> obtenerVacantesActivas() async {
    final response = await _client
        .from('vacantes')
        .select(
          '*, empresas(id, nombre, descripcion, monograma), vacante_tecnologias(tecnologias(*))',
        )
        .eq('estado', VacancyStatuses.activa)
        .order('created_at', ascending: false);

    final list = response as List<dynamic>;
    return list
        .map((item) => VacancyModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Vacancy?> obtenerVacantePorId(String id) async {
    final response = await _client
        .from('vacantes')
        .select(
          '*, empresas(id, nombre, descripcion, monograma), vacante_tecnologias(tecnologias(*)), swipes(id, direccion)',
        )
        .eq('id', id)
        .maybeSingle();

    if (response == null) return null;
    return VacancyModel.fromMap(response);
  }

  @override
  Future<Vacancy> cambiarEstadoVacante({
    required String vacanteId,
    required String nuevoEstado,
  }) async {
    await _client
        .from('vacantes')
        .update({'estado': nuevoEstado})
        .eq('id', vacanteId);

    final updated = await obtenerVacantePorId(vacanteId);
    if (updated == null) {
      throw Exception('No se encontró la vacante luego de actualizar su estado');
    }
    return updated;
  }
}
