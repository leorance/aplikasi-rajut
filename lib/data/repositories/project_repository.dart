import 'package:sqflite/sqflite.dart';

enum Craft { rajutJarum, hakpen }

extension CraftDb on Craft {
  String get dbValue => this == Craft.rajutJarum ? 'rajut_jarum' : 'hakpen';
  String get label => this == Craft.rajutJarum ? 'Rajut jarum' : 'Hakpen';
  String get rowUnit => this == Craft.rajutJarum ? 'baris' : 'putaran';
  String get rowUnitLabel => this == Craft.rajutJarum ? 'Baris' : 'Putaran';

  static Craft fromDb(String value) =>
      value == 'hakpen' ? Craft.hakpen : Craft.rajutJarum;
}

/// Satu proyek rajut/hakpen, dengan penghitung baris dan tusukan.
class Project {
  const Project({
    required this.id,
    required this.name,
    required this.craft,
    required this.rowUnit,
    required this.targetRows,
    required this.currentRow,
    required this.currentStitch,
    required this.toolName,
    required this.yarnSummary,
  });

  final int id;
  final String name;
  final Craft craft;
  final String rowUnit;
  final int targetRows;
  final int currentRow;
  final int currentStitch;
  final String? toolName;
  final String yarnSummary;

  double get progress =>
      targetRows == 0 ? 0 : (currentRow / targetRows).clamp(0, 1).toDouble();

  factory Project.fromRow(Map<String, Object?> row) => Project(
        id: row['id'] as int,
        name: row['name'] as String,
        craft: CraftDb.fromDb(row['craft'] as String),
        rowUnit: row['row_unit'] as String,
        targetRows: row['target_rows'] as int,
        currentRow: row['current_row'] as int,
        currentStitch: row['current_stitch'] as int,
        toolName: row['tool_name'] as String?,
        yarnSummary: row['yarn_summary'] as String? ?? 'Benang belum dipilih',
      );
}

/// Satu baris instruksi pola (diturunkan dari chart atau ditulis manual).
class PatternRow {
  const PatternRow({
    required this.rowNumber,
    required this.direction,
    required this.instruction,
  });

  final int rowNumber;
  final String direction;
  final String instruction;

  factory PatternRow.fromRow(Map<String, Object?> row) => PatternRow(
        rowNumber: row['row_number'] as int,
        direction: row['direction'] as String,
        instruction: row['instruction'] as String,
      );
}

/// Akses CRUD ke tabel `project` beserta `pattern_row`.
class ProjectRepository {
  ProjectRepository(this._db);

  final Database _db;

  static const _withToolAndYarn = '''
    SELECT project.*, tool.name AS tool_name,
      (SELECT GROUP_CONCAT(label, ', ') FROM chart_color WHERE chart_id = (
        SELECT id FROM pattern_chart WHERE project_id = project.id
      )) AS yarn_summary
    FROM project
    LEFT JOIN tool ON tool.id = project.tool_id
  ''';

  Future<List<Project>> all() async {
    final rows = await _db
        .rawQuery('$_withToolAndYarn ORDER BY project.updated_at DESC');
    return rows.map(Project.fromRow).toList();
  }

  Future<Project?> byId(int id) async {
    final rows =
        await _db.rawQuery('$_withToolAndYarn WHERE project.id = ?', [id]);
    if (rows.isEmpty) return null;
    return Project.fromRow(rows.single);
  }

  Future<int> add({
    required String name,
    required Craft craft,
    required int targetRows,
    int? toolId,
    List<String> pattern = const [],
  }) async {
    final id = await _db.insert('project', {
      'name': name,
      'craft': craft.dbValue,
      'row_unit': craft.rowUnit,
      'tool_id': toolId,
      'target_rows': targetRows,
    });
    await _insertPattern(id, pattern);
    return id;
  }

  Future<void> _insertPattern(int projectId, List<String> pattern) async {
    final batch = _db.batch();
    for (var i = 0; i < pattern.length; i++) {
      batch.insert('pattern_row', {
        'project_id': projectId,
        'row_number': i + 1,
        'direction': i % 2 == 0 ? 'kanan_ke_kiri' : 'kiri_ke_kanan',
        'instruction': pattern[i],
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<PatternRow>> pattern(int projectId) async {
    final rows = await _db.query(
      'pattern_row',
      where: 'project_id = ?',
      whereArgs: [projectId],
      orderBy: 'row_number',
    );
    return rows.map(PatternRow.fromRow).toList();
  }

  Future<void> adjustRow(int id, int delta) async {
    await _db.rawUpdate(
      'UPDATE project SET current_row = MAX(0, current_row + ?), '
      'current_stitch = 0, updated_at = ? WHERE id = ?',
      [delta, DateTime.now().toIso8601String(), id],
    );
  }

  Future<void> adjustStitch(int id, int delta) async {
    await _db.rawUpdate(
      'UPDATE project SET current_stitch = MAX(0, current_stitch + ?), '
      'updated_at = ? WHERE id = ?',
      [delta, DateTime.now().toIso8601String(), id],
    );
  }

  Future<void> resetStitch(int id) async {
    await _db.update(
      'project',
      {'current_stitch': 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) {
    return _db.delete('project', where: 'id = ?', whereArgs: [id]);
  }
}
