import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../seed/color_presets.dart';

/// Menghitung warna rata-rata bagian tengah sebuah foto benang, lalu
/// mencocokkannya ke pilihan warna terdekat (lihat [colorPresets])
/// berdasarkan jarak RGB.
///
/// Hanya memakai kotak di tengah foto (setengah lebar/tinggi asli) supaya
/// latar belakang di pinggir foto (meja, tangan, dll.) tidak ikut
/// mempengaruhi warna yang terdeteksi.
///
/// Mengembalikan null kalau [bytes] tidak bisa dibaca sebagai gambar.
ColorPreset? matchYarnColorFromPhoto(Uint8List bytes) {
  final raw = img.decodeImage(bytes);
  if (raw == null) return null;
  final decoded = img.bakeOrientation(raw);

  final cropWidth = decoded.width ~/ 2;
  final cropHeight = decoded.height ~/ 2;
  final cropped = img.copyCrop(
    decoded,
    x: (decoded.width - cropWidth) ~/ 2,
    y: (decoded.height - cropHeight) ~/ 2,
    width: cropWidth,
    height: cropHeight,
  );

  final resized = img.copyResize(cropped, width: 32, height: 32);
  int sumR = 0, sumG = 0, sumB = 0;
  final pixelCount = resized.width * resized.height;
  for (final pixel in resized) {
    sumR += pixel.r.toInt();
    sumG += pixel.g.toInt();
    sumB += pixel.b.toInt();
  }
  final avgR = sumR ~/ pixelCount;
  final avgG = sumG ~/ pixelCount;
  final avgB = sumB ~/ pixelCount;

  return nearestPreset(avgR, avgG, avgB);
}

/// Mengambil warna persis di sekitar titik (fx, fy) pada foto, dengan fx dan
/// fy berupa pecahan 0..1 relatif terhadap lebar/tinggi foto (0,0 = pojok
/// kiri atas). Berbeda dari [matchYarnColorFromPhoto], hasilnya TIDAK
/// dibulatkan ke preset terdekat, supaya mirip color picker/eyedropper asli
/// dan tidak melompat ke preset yang salah karena corak cahaya foto.
///
/// Memakai kotak kecil (10% lebar/tinggi foto) di sekitar titik supaya noise
/// satu piksel tidak mendominasi hasil. Dipakai saat pengguna menunjuk
/// langsung bagian benang pada foto.
///
/// Mengembalikan null kalau [bytes] tidak bisa dibaca sebagai gambar.
ColorPreset? matchYarnColorAtPoint(Uint8List bytes, double fx, double fy) {
  final raw = img.decodeImage(bytes);
  if (raw == null) return null;
  final decoded = img.bakeOrientation(raw);

  final boxWidth = (decoded.width * 0.1).toInt().clamp(4, decoded.width);
  final boxHeight = (decoded.height * 0.1).toInt().clamp(4, decoded.height);
  final centerX = (fx.clamp(0.0, 1.0) * decoded.width).toInt();
  final centerY = (fy.clamp(0.0, 1.0) * decoded.height).toInt();
  final x = (centerX - boxWidth ~/ 2).clamp(0, decoded.width - boxWidth);
  final y = (centerY - boxHeight ~/ 2).clamp(0, decoded.height - boxHeight);

  final cropped = img.copyCrop(
    decoded,
    x: x,
    y: y,
    width: boxWidth,
    height: boxHeight,
  );

  int sumR = 0, sumG = 0, sumB = 0;
  final pixelCount = cropped.width * cropped.height;
  for (final pixel in cropped) {
    sumR += pixel.r.toInt();
    sumG += pixel.g.toInt();
    sumB += pixel.b.toInt();
  }
  final avgR = sumR ~/ pixelCount;
  final avgG = sumG ~/ pixelCount;
  final avgB = sumB ~/ pixelCount;

  // Nama dari preset terdekat (biar mudah dibaca), tapi kode warnanya tetap
  // persis hasil sampel, tidak dibulatkan ke preset itu.
  final closest = nearestPreset(avgR, avgG, avgB);
  return ColorPreset(closest.name, _rgbToHex(avgR, avgG, avgB));
}

String _rgbToHex(int r, int g, int b) =>
    '#${r.toRadixString(16).padLeft(2, '0')}'
    '${g.toRadixString(16).padLeft(2, '0')}'
    '${b.toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();

/// Preset dengan jarak RGB terdekat ke (r, g, b).
ColorPreset nearestPreset(int r, int g, int b) {
  var best = colorPresets.first;
  var bestDistance = _distance(best, r, g, b);
  for (final preset in colorPresets.skip(1)) {
    final distance = _distance(preset, r, g, b);
    if (distance < bestDistance) {
      best = preset;
      bestDistance = distance;
    }
  }
  return best;
}

num _distance(ColorPreset preset, int r, int g, int b) {
  final dr = preset.red - r;
  final dg = preset.green - g;
  final db = preset.blue - b;
  return dr * dr + dg * dg + db * db;
}
