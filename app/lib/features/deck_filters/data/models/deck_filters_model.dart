import '../../domain/entities/deck_filters.dart';

/// Maps Supabase rows to [BlockedCompany].
abstract final class BlockedCompanyModel {
  static BlockedCompany fromMap(Map<String, dynamic> map) {
    return BlockedCompany(
      companyId: map['empresa_id'] as String,
      companyName: map['empresa_nombre'] as String,
      companyMonogram: map['empresa_monograma'] as String,
      blockedAt: map['created_at'] == null
          ? null
          : DateTime.tryParse(map['created_at'] as String),
    );
  }
}

extension BlockedCompanyModelMapper on BlockedCompany {
  Map<String, dynamic> toInsertMap(String userId) {
    return {
      'usuario_id': userId,
      'empresa_id': companyId,
      'empresa_nombre': companyName,
      'empresa_monograma': companyMonogram,
    };
  }
}
