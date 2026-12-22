import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// Dinaikkan tiap kali data benang berubah (tambah/ubah/hapus/pakai),
/// supaya layar lain yang menyimpan daftar benang sendiri (mis. tab Alat)
/// tahu kapan harus memuat ulang, walau statenya tetap hidup lewat
/// [IndexedStack] di menu bawah.
final yarnChanges = ValueNotifier<int>(0);

/// Satu baris koleksi benang.
class Yarn {
  const Yarn({
    required this.id,
    required this.name,
    required this.colorName,
    required this.colorHex,
    required this.metersPerBall,
    required this.balls,
    this.photoPath,
  });

  final int id;
  final String name;
  final String colorName;
  final String colorHex;
  final int metersPerBall;
  final int balls;
  final String? photoPath;

  factory Yarn.fromRow(Map<String, Object?> row) => Yarn(
        id: row['id'] as int,
        name: row['name'] as String,
        colorName: row['color_name'] as String,
        colorHex: row['color_hex'] as String,
        metersPerBall: row['meters_per_ball'] as int,
        balls: row['balls'] as int,
        photoPath: row['photo_path'] as String?,
      );
}

/// Akses CRUD ke tabel `yarn`.
class YarnRepository {
  YarnRepository(this._db);

  final Database _db;

  Future<List<Yarn>> all() async {
    final rows = await _db.query('yarn', orderBy: 'name COLLATE NOCASE');
    return rows.map(Yarn.fromRow).toList();
  }

  Future<int> add({
    required String name,
    required String colorName,
    required String colorHex,
    required int metersPerBall,
    required int balls,
    String? photoPath,
  }) async {
    final id = await _db.insert('yarn', {
      'name': name,
      'color_name': colorName,
      'color_hex': colorHex,
      'meters_per_ball': metersPerBall,
      'balls': balls,
      'photo_path': photoPath,
    });
    yarnChanges.value++;
    return id;
  }

  Future<void> update(Yarn yarn) async {
    await _db.update(
      'yarn',
      {
        'name': yarn.name,
        'color_name': yarn.colorName,
        'color_hex': yarn.colorHex,
        'meters_per_ball': yarn.metersPerBall,
        'balls': yarn.balls,
        'photo_path': yarn.photoPath,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [yarn.id],
    );
    yarnChanges.value++;
  }

  /// Menambah atau mengurangi jumlah gulung; tidak pernah turun di bawah 0.
  Future<void> adjustBalls(int id, int delta) async {
    await _db.rawUpdate(
      'UPDATE yarn SET balls = MAX(0, balls + ?), updated_at = ? WHERE id = ?',
      [delta, DateTime.now().toIso8601String(), id],
    );
    yarnChanges.value++;
  }

  Future<void> delete(int id) async {
    await _db.delete('yarn', where: 'id = ?', whereArgs: [id]);
    yarnChanges.value++;
  }
}
