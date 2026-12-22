import 'package:aplikasi_rajut/data/database/sql_script.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('memisah pernyataan, membuang komentar, menjaga badan trigger', () {
    const sql = '''
-- komentar
CREATE TABLE a (x TEXT DEFAULT 'a;b'); -- ekor
CREATE TRIGGER t AFTER INSERT ON a
BEGIN
  UPDATE a SET x = 'y';
  UPDATE a SET x = 'z';
END;
''';
    final parts = splitSqlScript(sql);
    expect(parts, hasLength(2));
    expect(parts[0], "CREATE TABLE a (x TEXT DEFAULT 'a;b')");
    expect(parts[1], startsWith('CREATE TRIGGER t'));
    expect(parts[1], endsWith('END'));
  });
}
