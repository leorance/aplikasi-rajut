-- Skema SQLite aplikasi rajut (offline, tanpa AI)
-- Jalankan sekali saat aplikasi pertama kali dibuka.
PRAGMA foreign_keys = ON;

-- ============ BENANG & ALAT ============
-- Koleksi benang milik pengguna (menu "Benang")
CREATE TABLE yarn (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  name             TEXT    NOT NULL,                 -- mis. "Katun susu"
  color_name       TEXT    NOT NULL,                 -- mis. "Hijau sage" (otomatis dari hex)
  color_hex        TEXT    NOT NULL CHECK (color_hex GLOB '#[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]'),
  meters_per_ball  INTEGER NOT NULL CHECK (meters_per_ball > 0),
  balls            INTEGER NOT NULL DEFAULT 0 CHECK (balls >= 0),
  photo_path       TEXT,                             -- foto benang untuk pelacak warna
  created_at       TEXT    NOT NULL DEFAULT (datetime('now')),
  updated_at       TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- Jarum & hakpen
CREATE TABLE tool (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  kind       TEXT    NOT NULL CHECK (kind IN ('jarum', 'hakpen')),
  name       TEXT    NOT NULL,                       -- mis. "Jarum bambu"
  size_mm    REAL    NOT NULL CHECK (size_mm > 0),
  created_at TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- ============ PROYEK ============
CREATE TABLE project (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  name            TEXT    NOT NULL,
  craft           TEXT    NOT NULL CHECK (craft IN ('rajut_jarum', 'hakpen')),
  row_unit        TEXT    NOT NULL DEFAULT 'baris' CHECK (row_unit IN ('baris', 'putaran')),
  tool_id         INTEGER REFERENCES tool(id) ON DELETE SET NULL,
  target_rows     INTEGER NOT NULL CHECK (target_rows > 0),
  current_row     INTEGER NOT NULL DEFAULT 0 CHECK (current_row >= 0),   -- penghitung baris
  current_stitch  INTEGER NOT NULL DEFAULT 0 CHECK (current_stitch >= 0),-- penghitung tusukan
  status          TEXT    NOT NULL DEFAULT 'berjalan' CHECK (status IN ('berjalan', 'selesai', 'arsip')),
  created_at      TEXT    NOT NULL DEFAULT (datetime('now')),
  updated_at      TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- Pola hasil "Proyek baru dari foto" (1 proyek = 1 chart)
CREATE TABLE pattern_chart (
  id                INTEGER PRIMARY KEY AUTOINCREMENT,
  project_id        INTEGER NOT NULL UNIQUE REFERENCES project(id) ON DELETE CASCADE,
  source_photo_path TEXT    NOT NULL,
  width_stitches    INTEGER NOT NULL CHECK (width_stitches > 0),
  height_rows       INTEGER NOT NULL CHECK (height_rows > 0),
  color_count       INTEGER NOT NULL CHECK (color_count >= 2),
  crop_background   INTEGER NOT NULL DEFAULT 1 CHECK (crop_background IN (0, 1)),
  clean_specks      INTEGER NOT NULL DEFAULT 1 CHECK (clean_specks IN (0, 1)),
  grid              BLOB    NOT NULL,   -- indeks warna per tusukan, baris demi baris (width x height byte)
  created_at        TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- Warna di chart (A, B, C, ...) dan benang yang dicocokkan
CREATE TABLE chart_color (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  chart_id      INTEGER NOT NULL REFERENCES pattern_chart(id) ON DELETE CASCADE,
  color_index   INTEGER NOT NULL CHECK (color_index >= 0),  -- 0 = A, 1 = B, ...
  label         TEXT    NOT NULL,                          -- "A", "B", ...
  color_hex     TEXT    NOT NULL,
  stitch_count  INTEGER NOT NULL DEFAULT 0,
  est_meters    INTEGER NOT NULL DEFAULT 0,                -- perkiraan + cadangan 10%
  yarn_id       INTEGER REFERENCES yarn(id) ON DELETE SET NULL, -- NULL = tidak ada di koleksi (peringatan)
  UNIQUE (chart_id, color_index)
);

-- Instruksi per baris (diturunkan dari chart, atau ditulis manual)
CREATE TABLE pattern_row (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  project_id   INTEGER NOT NULL REFERENCES project(id) ON DELETE CASCADE,
  row_number   INTEGER NOT NULL CHECK (row_number > 0),
  direction    TEXT    NOT NULL CHECK (direction IN ('kanan_ke_kiri', 'kiri_ke_kanan')),
  instruction  TEXT    NOT NULL,                           -- mis. "8 A, 6 B, 8 A"
  UNIQUE (project_id, row_number)
);

-- Foto progres & catatan
CREATE TABLE progress_photo (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  project_id  INTEGER NOT NULL REFERENCES project(id) ON DELETE CASCADE,
  file_path   TEXT    NOT NULL,
  at_row      INTEGER,
  taken_at    TEXT    NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE project_note (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  project_id  INTEGER NOT NULL REFERENCES project(id) ON DELETE CASCADE,
  body        TEXT    NOT NULL,
  created_at  TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- ============ KALKULATOR & PEMAKAIAN ============
-- Baris "kebutuhan benang per warna" di kalkulator
CREATE TABLE yarn_requirement (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  project_id       INTEGER REFERENCES project(id) ON DELETE CASCADE, -- NULL = hitungan bebas
  yarn_id          INTEGER REFERENCES yarn(id) ON DELETE SET NULL,   -- NULL = benang belum ada di koleksi
  custom_yarn_name TEXT,                                             -- diisi kalau yarn_id NULL
  meters_needed    INTEGER NOT NULL CHECK (meters_needed > 0),
  meters_per_ball  INTEGER NOT NULL CHECK (meters_per_ball > 0),
  created_at       TEXT    NOT NULL DEFAULT (datetime('now')),
  CHECK (yarn_id IS NOT NULL OR custom_yarn_name IS NOT NULL)
);

-- Riwayat stok terpakai ("Ambil yang ada dari koleksi Benang")
CREATE TABLE yarn_usage (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  yarn_id     INTEGER NOT NULL REFERENCES yarn(id) ON DELETE CASCADE,
  project_id  INTEGER REFERENCES project(id) ON DELETE SET NULL,
  balls_used  INTEGER NOT NULL CHECK (balls_used > 0),
  used_at     TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- ============ REFERENSI (data bawaan, read-only) ============
CREATE TABLE abbreviation (
  id       INTEGER PRIMARY KEY AUTOINCREMENT,
  code     TEXT NOT NULL,          -- "K2tog", "sc", ...
  meaning  TEXT NOT NULL,
  craft    TEXT NOT NULL CHECK (craft IN ('rajut_jarum', 'hakpen')),
  UNIQUE (code, craft)
);

CREATE TABLE color_name (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  name       TEXT NOT NULL UNIQUE, -- "Hijau sage"
  color_hex  TEXT NOT NULL
);

-- ============ INDEKS ============
CREATE INDEX idx_pattern_row_project   ON pattern_row(project_id, row_number);
CREATE INDEX idx_chart_color_yarn      ON chart_color(yarn_id);
CREATE INDEX idx_progress_photo_proj   ON progress_photo(project_id);
CREATE INDEX idx_project_note_proj     ON project_note(project_id);
CREATE INDEX idx_requirement_project   ON yarn_requirement(project_id);
CREATE INDEX idx_usage_yarn            ON yarn_usage(yarn_id);
CREATE INDEX idx_project_status        ON project(status, updated_at);

-- Pengurangan stok otomatis saat pemakaian dicatat
CREATE TRIGGER trg_yarn_usage_deduct AFTER INSERT ON yarn_usage
BEGIN
  UPDATE yarn SET balls = MAX(0, balls - NEW.balls_used), updated_at = datetime('now') WHERE id = NEW.yarn_id;
END;

-- ============ DATA BAWAAN ============
INSERT INTO abbreviation (code, meaning, craft) VALUES
  ('K',      'Knit, tusukan rajut biasa',                       'rajut_jarum'),
  ('P',      'Purl, tusukan balik',                              'rajut_jarum'),
  ('K2tog',  'Rajut 2 tusukan jadi satu (mengurangi)',           'rajut_jarum'),
  ('SSK',    'Slip, slip, knit: mengurangi miring kiri',         'rajut_jarum'),
  ('YO',     'Lilit benang di jarum (menambah, membuat lubang)', 'rajut_jarum'),
  ('ch',     'Chain, tusuk rantai',                              'hakpen'),
  ('sc',     'Single crochet, tusuk tunggal',                    'hakpen'),
  ('dc',     'Double crochet, tusuk ganda (versi AS)',           'hakpen'),
  ('sl st',  'Slip stitch, tusuk sisip untuk menyambung',        'hakpen');
