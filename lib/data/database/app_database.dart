import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'sql_script.dart';

/// Akses tunggal ke database SQLite lokal (offline-first).
///
/// Skema dibuat dari `assets/db/schema.sql` saat database pertama kali dibuka.
/// Kalau skema berubah, naikkan [schemaVersion] dan tambahkan langkah migrasi
/// di [_onUpgrade].
class AppDatabase {
  AppDatabase._();

  static const fileName = 'rajut.db';
  static const schemaVersion = 1;
  static const schemaAsset = 'assets/db/schema.sql';

  static Database? _db;

  /// Membuka database (sekali saja) dan mengembalikannya.
  static Future<Database> instance() async {
    final existing = _db;
    if (existing != null) return existing;
    final dir = await getDatabasesPath();
    final schema = await rootBundle.loadString(schemaAsset);
    return _db = await open(
      databaseFactory,
      p.join(dir, fileName),
      schemaSql: schema,
    );
  }

  /// Membuka database di [path] dengan [factory] tertentu.
  /// Dipisah agar bisa diuji dengan `sqflite_common_ffi` dan `:memory:`.
  static Future<Database> open(
    DatabaseFactory factory,
    String path, {
    required String schemaSql,
  }) {
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        // PRAGMA foreign_keys berlaku per koneksi, jadi diset setiap dibuka.
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _createSchema(db, schemaSql),
        onUpgrade: _onUpgrade,
      ),
    );
  }

  static Future<void> _createSchema(Database db, String schemaSql) async {
    final batch = db.batch();
    for (final statement in splitSqlScript(schemaSql)) {
      // PRAGMA sudah diurus onConfigure dan tidak berlaku di dalam transaksi.
      if (statement.toUpperCase().startsWith('PRAGMA')) continue;
      batch.execute(statement);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> _onUpgrade(Database db, int from, int to) async {
    // Belum ada migrasi. Contoh nanti:
    // if (from < 2) await db.execute('ALTER TABLE ...');
  }

  static Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
