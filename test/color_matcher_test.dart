import 'dart:typed_data';

import 'package:aplikasi_rajut/data/color/color_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nearestPreset memilih hijau sage untuk RGB mendekatinya', () {
    final match = nearestPreset(0x8A, 0x9A, 0x5B);
    expect(match.name, 'Hijau sage');
  });

  test('nearestPreset memilih hitam untuk warna sangat gelap', () {
    final match = nearestPreset(5, 5, 5);
    expect(match.name, 'Hitam');
  });

  test('matchYarnColorFromPhoto mengembalikan null untuk bytes bukan gambar',
      () {
    final result = matchYarnColorFromPhoto(Uint8List.fromList([1, 2, 3, 4]));
    expect(result, isNull);
  });
}
