import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/deck_filters.dart';
import '../models/deck_filters_model.dart';

abstract class DeckFiltersRemoteDataSource {
  Future<List<BlockedCompany>> fetchBlockedCompanies(String userId);

  Future<BlockedCompany> blockCompany({
    required String userId,
    required BlockedCompany company,
  });

  Future<void> unblockCompany({
    required String userId,
    required String companyId,
  });

  Future<bool> fetchStrictSalaryFilter(String userId);

  Future<void> updateStrictSalaryFilter({
    required String userId,
    required bool enabled,
  });
}

class DeckFiltersRemoteDataSourceImpl implements DeckFiltersRemoteDataSource {
  DeckFiltersRemoteDataSourceImpl({SupabaseClient? client})
    : _providedClient = client;

  final SupabaseClient? _providedClient;

  SupabaseClient get _client => _providedClient ?? Supabase.instance.client;

  @override
  Future<List<BlockedCompany>> fetchBlockedCompanies(String userId) async {
    final response = await _client
        .from('empresas_bloqueadas')
        .select()
        .eq('usuario_id', userId)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((item) => BlockedCompanyModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<BlockedCompany> blockCompany({
    required String userId,
    required BlockedCompany company,
  }) async {
    final response = await _client
        .from('empresas_bloqueadas')
        .upsert(company.toInsertMap(userId))
        .select()
        .single();
    return BlockedCompanyModel.fromMap(response);
  }

  @override
  Future<void> unblockCompany({
    required String userId,
    required String companyId,
  }) async {
    await _client
        .from('empresas_bloqueadas')
        .delete()
        .eq('usuario_id', userId)
        .eq('empresa_id', companyId);
  }

  @override
  Future<bool> fetchStrictSalaryFilter(String userId) async {
    final response = await _client
        .from('usuarios')
        .select('filtro_salarial_estricto')
        .eq('id', userId)
        .single();
    return response['filtro_salarial_estricto'] as bool? ?? false;
  }

  @override
  Future<void> updateStrictSalaryFilter({
    required String userId,
    required bool enabled,
  }) async {
    await _client
        .from('usuarios')
        .update({'filtro_salarial_estricto': enabled})
        .eq('id', userId);
  }
}
