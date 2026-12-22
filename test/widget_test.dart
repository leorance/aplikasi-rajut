import 'package:aplikasi_rajut/app.dart';
import 'package:aplikasi_rajut/data/database/app_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    // databaseFactoryFfi dipakai isolate terpisah dan macet di dalam test
    // binding; databaseFactoryFfiNoIsolate aman untuk testWidgets.
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  tearDown(AppDatabase.close);

  testWidgets(
    'menu bawah berpindah antara Proyek, Alat, Benang',
    (tester) async {
      // pumpAndSettle tidak dipakai: IndexedStack di HomeShell membangun
      // ketiga layar sekaligus, dan YarnScreen menampilkan spinner yang
      // terus berputar selama proses load, sehingga tidak pernah "settle".
      //
      // Seluruh interaksi dibungkus runAsync karena YarnScreen membuka
      // database asli (lewat getDatabasesPath()) di initState; testWidgets
      // berjalan di zona fake-async, jadi IO nyata itu tidak akan pernah
      // selesai tanpa runAsync.
      await tester.runAsync(() async {
        await tester.pumpWidget(const RajutApp());
        // Future.delayed (waktu nyata) dipakai, bukan tester.pump(duration),
        // supaya IO database yang berjalan di zona nyata (lewat runAsync)
        // benar-benar sempat selesai sebelum frame berikutnya di-pump.
        await Future<void>.delayed(const Duration(seconds: 1));
        await tester.pump();
        expect(find.text('Belum ada proyek'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.handyman_outlined));
        await Future<void>.delayed(const Duration(milliseconds: 300));
        await tester.pump();
        expect(find.text('Kebutuhan benang per warna'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.texture_outlined));
        for (var i = 0; i < 10; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          await tester.pump();
        }
        expect(find.text('Koleksi benang kosong'), findsOneWidget);
      });
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
}
