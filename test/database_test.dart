import 'dart:io';

import 'package:aplikasi_rajut/data/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final schema = File('assets/db/schema.sql').readAsStringSync();

  Future<Database> openMemory() =>
      AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath,
          schemaSql: schema);

  test('schema.sql membuat 12 tabel dan trigger stok', () async {
    final db = await openMemory();
    final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' "
        "AND name NOT LIKE 'sqlite_%'");
    expect(tables, hasLength(12));
    final triggers = await db
        .rawQuery("SELECT name FROM sqlite_master WHERE type='trigger'");
    expect(triggers.single['name'], 'trg_yarn_usage_deduct');
    await db.close();
  });

  test('foreign key aktif dan pemakaian mengurangi stok', () async {
    final db = await openMemory();
    final yarnId = await db.insert('yarn', {
      'name': 'Katun susu',
      'color_name': 'Hijau sage',
      'color_hex': '#8A9A5B',
      'meters_per_ball': 150,
      'balls': 5,
    });
    await db.insert('yarn_usage', {'yarn_id': yarnId, 'balls_used': 2});
    final row = await db.query('yarn', where: 'id = ?', whereArgs: [yarnId]);
    expect(row.single['balls'], 3);

    expect(
      () => db.insert('yarn_usage', {'yarn_id': 999, 'balls_used': 1}),
      throwsA(isA<DatabaseException>()),
    );
    await db.close();
  });
}
