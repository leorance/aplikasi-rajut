import 'package:sqflite/sqflite.dart';

enum ToolKind { jarum, hakpen }

extension ToolKindDb on ToolKind {
  String get dbValue => name;

  static ToolKind fromDb(String value) =>
      ToolKind.values.firstWhere((k) => k.dbValue == value);
}

/// Satu baris jarum atau hakpen.
class KnittingTool {
  const KnittingTool({
    required this.id,
    required this.kind,
    required this.name,
    required this.sizeMm,
  });

  final int id;
  final ToolKind kind;
  final String name;
  final double sizeMm;

  factory KnittingTool.fromRow(Map<String, Object?> row) => KnittingTool(
        id: row['id'] as int,
        kind: ToolKindDb.fromDb(row['kind'] as String),
        name: row['name'] as String,
        sizeMm: (row['size_mm'] as num).toDouble(),
      );
}

/// Akses CRUD ke tabel `tool` (jarum & hakpen).
class ToolRepository {
  ToolRepository(this._db);

  final Database _db;

  Future<List<KnittingTool>> all() async {
    final rows = await _db.query('tool', orderBy: 'kind, size_mm');
    return rows.map(KnittingTool.fromRow).toList();
  }

  Future<int> add({
    required ToolKind kind,
    required String name,
    required double sizeMm,
  }) {
    return _db.insert('tool', {
      'kind': kind.dbValue,
      'name': name,
      'size_mm': sizeMm,
    });
  }

  Future<void> update(KnittingTool tool) {
    return _db.update(
      'tool',
      {
        'kind': tool.kind.dbValue,
        'name': tool.name,
        'size_mm': tool.sizeMm,
      },
      where: 'id = ?',
      whereArgs: [tool.id],
    );
  }

  Future<void> delete(int id) {
    return _db.delete('tool', where: 'id = ?', whereArgs: [id]);
  }
}
