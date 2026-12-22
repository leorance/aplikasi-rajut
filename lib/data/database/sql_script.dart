/// Memecah skrip SQL (seperti `assets/db/schema.sql`) menjadi pernyataan
/// tunggal agar bisa dijalankan satu per satu oleh sqflite.
///
/// Menangani komentar `--`, string berkutip tunggal, dan blok
/// `BEGIN ... END;` di dalam `CREATE TRIGGER`.
List<String> splitSqlScript(String script) {
  final statements = <String>[];
  final buf = StringBuffer();
  var inString = false;
  var i = 0;

  void flush() {
    final s = buf.toString().trim();
    if (s.isNotEmpty) statements.add(s);
    buf.clear();
  }

  while (i < script.length) {
    final c = script[i];

    if (inString) {
      buf.write(c);
      if (c == "'") inString = false;
      i++;
      continue;
    }

    if (c == "'") {
      inString = true;
      buf.write(c);
      i++;
      continue;
    }

    // Komentar satu baris: lewati sampai akhir baris.
    if (c == '-' && i + 1 < script.length && script[i + 1] == '-') {
      while (i < script.length && script[i] != '\n') {
        i++;
      }
      continue;
    }

    if (c == ';') {
      final current = buf.toString();
      final isTrigger = RegExp(r'^\s*CREATE\s+(TEMP\s+|TEMPORARY\s+)?TRIGGER\b',
              caseSensitive: false)
          .hasMatch(current);
      if (isTrigger &&
          !RegExp(r'\bEND\s*$', caseSensitive: false).hasMatch(current)) {
        // Masih di dalam badan trigger.
        buf.write(c);
        i++;
        continue;
      }
      flush();
      i++;
      continue;
    }

    buf.write(c);
    i++;
  }
  flush();
  return statements;
}
