import '../../domain/entities/technology.dart';

/// Maps Supabase rows to [Technology].
abstract final class TechnologyModel {
  static Technology fromMap(Map<String, dynamic> map) {
    return Technology(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      categoria: map['categoria'] as String? ?? 'General',
    );
  }
}

extension TechnologyModelMapper on Technology {
  Map<String, dynamic> toMap() {
    return {'id': id, 'nombre': nombre, 'categoria': categoria};
  }
}
