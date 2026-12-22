import 'dart:io';

import 'package:aplikasi_rajut/data/database/app_database.dart';
import 'package:aplikasi_rajut/data/repositories/tool_repository.dart';
import 'package:aplikasi_rajut/data/repositories/yarn_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final schema = File('assets/db/schema.sql').readAsStringSync();

  Future<Database> openMemory() =>
      AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath,
          schemaSql: schema);

  test('YarnRepository menambah, plus-minus gulung, lalu menghapus', () async {
    final db = await openMemory();
    final repo = YarnRepository(db);

    final id = await repo.add(
      name: 'Katun susu',
      colorName: 'Hijau sage',
      colorHex: '#8A9A5B',
      metersPerBall: 150,
      balls: 2,
    );

    var yarns = await repo.all();
    expect(yarns.single.balls, 2);

    await repo.adjustBalls(id, 3);
    yarns = await repo.all();
    expect(yarns.single.balls, 5);

    await repo.adjustBalls(id, -100);
    yarns = await repo.all();
    expect(yarns.single.balls, 0); // tidak pernah di bawah 0

    await repo.delete(id);
    expect(await repo.all(), isEmpty);
    await db.close();
  });

  test('ToolRepository menambah dan mengurutkan jarum & hakpen', () async {
    final db = await openMemory();
    final repo = ToolRepository(db);

    await repo.add(kind: ToolKind.hakpen, name: 'Hakpen aluminium', sizeMm: 4);
    await repo.add(kind: ToolKind.jarum, name: 'Jarum bambu', sizeMm: 3.5);

    final tools = await repo.all();
    expect(tools, hasLength(2));
    expect(tools.first.kind, ToolKind.hakpen); // 'hakpen' < 'jarum' alfabetis

    await repo.delete(tools.first.id);
    expect(await repo.all(), hasLength(1));
    await db.close();
  });
}
