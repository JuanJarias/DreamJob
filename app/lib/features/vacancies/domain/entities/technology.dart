class Technology {
  final String id;
  final String nombre;
  final String categoria;

  const Technology({
    required this.id,
    required this.nombre,
    this.categoria = 'General',
  });

  Technology copyWith({String? id, String? nombre, String? categoria}) {
    return Technology(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      categoria: categoria ?? this.categoria,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Technology && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Technology(id: $id, nombre: $nombre, categoria: $categoria)';
}
