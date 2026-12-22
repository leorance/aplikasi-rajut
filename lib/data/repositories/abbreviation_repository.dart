import 'package:sqflite/sqflite.dart';

/// Satu entri kamus singkatan rajut jarum/hakpen.
class Abbreviation {
  const Abbreviation({
    required this.code,
    required this.meaning,
    required this.craft,
  });

  final String code;
  final String meaning;
  final String craft;

  factory Abbreviation.fromRow(Map<String, Object?> row) => Abbreviation(
        code: row['code'] as String,
        meaning: row['meaning'] as String,
        craft: row['craft'] as String,
      );
}

/// Akses baca ke tabel `abbreviation` (data bawaan, diisi lewat schema.sql).
class AbbreviationRepository {
  AbbreviationRepository(this._db);

  final Database _db;

  Future<List<Abbreviation>> all() async {
    final rows = await _db.query('abbreviation', orderBy: 'craft, code');
    return rows.map(Abbreviation.fromRow).toList();
  }
}
