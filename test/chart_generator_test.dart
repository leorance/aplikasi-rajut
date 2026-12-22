import 'dart:typed_data';

import 'package:aplikasi_rajut/data/image/chart_generator.dart';
import 'package:aplikasi_rajut/data/repositories/project_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  // Gambar sintetis dua warna: separuh kiri merah, separuh kanan biru, di
  // atas latar putih polos dengan sedikit jarak dari tepi.
  late Uint8List photo;

  setUp(() {
    final image = img.Image(width: 80, height: 80);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(image,
        x1: 10, y1: 10, x2: 44, y2: 70, color: img.ColorRgb8(200, 20, 20));
    img.fillRect(image,
        x1: 45, y1: 10, x2: 79, y2: 70, color: img.ColorRgb8(20, 20, 200));
    photo = Uint8List.fromList(img.encodePng(image));
  });

  test('menghasilkan chart dengan ukuran dan jumlah warna yang diminta', () {
    final chart = generateChart(
      photo,
      const ChartOptions(
          craft: Craft.rajutJarum, widthStitches: 30, colorCount: 3),
    );
    expect(chart, isNotNull);
    expect(chart!.width, 30);
    expect(chart.grid, hasLength(chart.height));
    for (final row in chart.grid) {
      expect(row, hasLength(30));
    }
    expect(chart.palette.length, lessThanOrEqualTo(3));
    // Tiap indeks di grid harus menunjuk ke warna yang ada di palet.
    for (final row in chart.grid) {
      for (final v in row) {
        expect(v, inInclusiveRange(0, chart.palette.length - 1));
      }
    }
  });

  test('colorCounts menjumlahkan semua tusukan tiap warna', () {
    final chart = generateChart(
      photo,
      const ChartOptions(
          craft: Craft.hakpen, widthStitches: 20, colorCount: 2),
    );
    expect(chart, isNotNull);
    final counts = chart!.colorCounts;
    expect(counts.length, chart.palette.length);
    expect(counts.reduce((a, b) => a + b), chart.width * chart.height);
  });

  test('null untuk bytes yang bukan gambar', () {
    final chart = generateChart(
      Uint8List.fromList([1, 2, 3]),
      const ChartOptions(craft: Craft.rajutJarum),
    );
    expect(chart, isNull);
  });

  test('colorLabel menghasilkan huruf A, B, ... lalu W27, W28', () {
    expect(colorLabel(0), 'A');
    expect(colorLabel(25), 'Z');
    expect(colorLabel(26), 'W27');
  });
}
