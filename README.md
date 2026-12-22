# Aplikasi Rajut

Aplikasi rajut jarum dan hakpen untuk iPhone dan Android. Offline-first,
tanpa AI, data disimpan di SQLite lewat `sqflite`.

## Struktur

```
assets/db/schema.sql          skema SQLite (12 tabel), dijalankan saat DB pertama dibuat
lib/main.dart                 membuka database lalu menjalankan aplikasi
lib/app.dart                  MaterialApp
lib/core/                     tema dan hal umum
lib/data/database/            AppDatabase (buka, buat skema, migrasi) dan pemecah SQL
lib/features/projects/        tab Proyek
lib/features/tools/           tab Alat (kalkulator benang, kamus singkatan)
lib/features/yarn/            tab Benang (koleksi benang, jarum & hakpen)
lib/shared/                   HomeShell (menu bawah tiga tab) dan widget bersama
test/                         tes skema, pemecah SQL, dan navigasi
```

## Menjalankan

```bash
flutter pub get
flutter test
flutter run
```

## Mengubah skema

Ubah `assets/db/schema.sql` untuk instalasi baru, naikkan
`AppDatabase.schemaVersion`, lalu tambahkan langkah migrasi di
`AppDatabase._onUpgrade` untuk pengguna yang sudah memasang versi lama.
