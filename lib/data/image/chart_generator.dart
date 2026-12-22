import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../repositories/project_repository.dart';

/// Hasil "Proyek baru dari foto": grid tusukan + warna per tusukan.
///
/// [grid] disimpan baris demi baris, dari atas ke bawah pada gambar asli
/// (baris 0 = atas). [palette] berisi kode hex tiap indeks warna, diurutkan
/// dari yang paling banyak dipakai (indeks 0 = "A").
class GeneratedChart {
  const GeneratedChart({
    required this.width,
    required this.height,
    required this.grid,
    required this.palette,
  });

  final int width;
  final int height;
  final List<List<int>> grid;
  final List<String> palette;

  /// Berapa tusukan dipakai tiap warna.
  List<int> get colorCounts {
    final counts = List<int>.filled(palette.length, 0);
    for (final row in grid) {
      for (final v in row) {
        counts[v]++;
      }
    }
    return counts;
  }
}

/// Pengaturan "Pola dari gambar": lebar tusukan, jumlah warna, jenis
/// kerajinan, dan dua sakelar pembersih gambar.
class ChartOptions {
  const ChartOptions({
    required this.craft,
    this.widthStitches = 40,
    this.colorCount = 3,
    this.cropBackground = true,
    this.cleanSpecks = true,
  });

  final Craft craft;
  final int widthStitches;
  final int colorCount;
  final bool cropBackground;
  final bool cleanSpecks;

  ChartOptions copyWith({
    Craft? craft,
    int? widthStitches,
    int? colorCount,
    bool? cropBackground,
    bool? cleanSpecks,
  }) {
    return ChartOptions(
      craft: craft ?? this.craft,
      widthStitches: widthStitches ?? this.widthStitches,
      colorCount: colorCount ?? this.colorCount,
      cropBackground: cropBackground ?? this.cropBackground,
      cleanSpecks: cleanSpecks ?? this.cleanSpecks,
    );
  }
}

/// Mengubah foto motif jadi chart tusukan, tanpa AI: cuma pengolahan piksel
/// biasa (potong latar, perbesar kontras, kelompokkan warna dengan k-means
/// sederhana, lalu voting warna per kotak).
GeneratedChart? generateChart(Uint8List bytes, ChartOptions opts) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  final source = opts.cropBackground ? _cropBackground(decoded) : decoded;

  // Tusukan rajut jarum lebih lebar daripada tingginya; disesuaikan di sini.
  final ratio = opts.craft == Craft.rajutJarum ? 1.25 : 1.0;
  final w = opts.widthStitches;
  final h = ((w * source.height / source.width) * ratio)
      .round()
      .clamp(4, 140);

  // Buat raster berresolusi tinggi dulu (supersample) supaya tepi motif
  // tidak buram sebelum dikelompokkan jadi warna & kotak.
  const supersample = 4;
  final superW = w * supersample;
  final superH = h * supersample;
  final big = img.copyResize(
    source,
    width: superW,
    height: superH,
    interpolation: img.Interpolation.average,
  );

  final pixels = _stretchContrast(big);

  final k = opts.colorCount.clamp(2, 32);
  final centroids = _kMeansCentroids(pixels, k);

  // Tiap kotak = warna terbanyak di antara titik-titik sampel kotak itu,
  // bukan rata-rata, supaya tepi motif tetap tegas.
  var grid = List.generate(h, (cy) {
    return List.generate(w, (cx) {
      final votes = List<int>.filled(centroids.length, 0);
      for (var sy = 1; sy < supersample; sy += 2) {
        for (var sx = 1; sx < supersample; sx += 2) {
          final px = cx * supersample + sx;
          final py = cy * supersample + sy;
          final c = pixels[py * superW + px];
          votes[_nearestCentroid(centroids, c)]++;
        }
      }
      var best = 0;
      for (var i = 1; i < votes.length; i++) {
        if (votes[i] > votes[best]) best = i;
      }
      return best;
    });
  });

  if (opts.cleanSpecks) {
    grid = _cleanSpecks(grid, passes: 2);
  }

  // Warna yang ditampilkan = rata-rata warna ASLI tiap kelompok (bukan versi
  // yang kontrasnya sudah diregangkan), supaya mendekati warna foto.
  final shown = _averageOriginalColors(big, grid, centroids.length, supersample);

  final (orderedGrid, orderedPalette) = _orderByUsage(grid, shown);
  return GeneratedChart(
    width: w,
    height: h,
    grid: orderedGrid,
    palette: orderedPalette.map(_toHex).toList(),
  );
}

/// Memotong latar polos: cari kotak pembatas area yang warnanya beda dari
/// rata-rata warna keempat pojok, lalu beri sedikit jarak di sekelilingnya.
img.Image _cropBackground(img.Image src) {
  const tw = 160;
  final th = (tw * src.height / src.width).round().clamp(1, 100000);
  final thumb = img.copyResize(src, width: tw, height: th);

  img.Color at(int x, int y) => thumb.getPixel(x, y);
  final corners = [
    at(0, 0),
    at(tw - 1, 0),
    at(0, th - 1),
    at(tw - 1, th - 1),
  ];
  final bgR = corners.map((c) => c.r).reduce((a, b) => a + b) / 4;
  final bgG = corners.map((c) => c.g).reduce((a, b) => a + b) / 4;
  final bgB = corners.map((c) => c.b).reduce((a, b) => a + b) / 4;

  var x0 = tw, y0 = th, x1 = -1, y1 = -1;
  for (var y = 0; y < th; y++) {
    for (var x = 0; x < tw; x++) {
      final p = at(x, y);
      final d = (p.r - bgR) * (p.r - bgR) +
          (p.g - bgG) * (p.g - bgG) +
          (p.b - bgB) * (p.b - bgB);
      if (d > 1600) {
        if (x < x0) x0 = x;
        if (x > x1) x1 = x;
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
      }
    }
  }
  if (x1 <= x0 || y1 <= y0) return src;

  const margin = 0.06;
  final fx = src.width / tw, fy = src.height / th;
  final bw = x1 - x0 + 1, bh = y1 - y0 + 1;
  final sx = ((x0 - bw * margin) * fx).clamp(0, src.width - 1).round();
  final sy = ((y0 - bh * margin) * fy).clamp(0, src.height - 1).round();
  final sw = ((bw * (1 + 2 * margin)) * fx).round().clamp(1, src.width - sx);
  final sh = ((bh * (1 + 2 * margin)) * fy).round().clamp(1, src.height - sy);
  return img.copyCrop(src, x: sx, y: sy, width: sw, height: sh);
}

class _Rgb {
  const _Rgb(this.r, this.g, this.b);
  final double r, g, b;

  double distanceTo(_Rgb o) {
    final dr = r - o.r, dg = g - o.g, db = b - o.b;
    return dr * dr + dg * dg + db * db;
  }
}

/// Meregangkan kontras: titik tergelap jadi hitam, titik paling terang jadi
/// putih, berdasarkan luminansi gambar.
List<_Rgb> _stretchContrast(img.Image image) {
  var lo = 255.0, hi = 0.0;
  for (final p in image) {
    final l = 0.3 * p.r + 0.59 * p.g + 0.11 * p.b;
    if (l < lo) lo = l.toDouble();
    if (l > hi) hi = l.toDouble();
  }
  final span = (hi - lo).clamp(1, 255);
  double stretch(num v) => ((v - lo) * 255 / span).clamp(0, 255).toDouble();
  return [for (final p in image) _Rgb(stretch(p.r), stretch(p.g), stretch(p.b))];
}

/// Pilih [k] pusat warna awal dari warna yang paling sering muncul dan
/// saling berbeda, lalu sempurnakan lewat beberapa putaran k-means.
List<_Rgb> _kMeansCentroids(List<_Rgb> pixels, int k) {
  final hist = <int, _Bucket>{};
  for (var i = 0; i < pixels.length; i += 3) {
    final p = pixels[i];
    final key = (p.r.toInt() >> 4) * 256 + (p.g.toInt() >> 4) * 16 + (p.b.toInt() >> 4);
    hist.putIfAbsent(key, () => _Bucket()).add(p);
  }
  final buckets = hist.values.toList()..sort((a, b) => b.n.compareTo(a.n));
  final averaged = buckets.map((b) => b.average()).toList();

  final centroids = <_Rgb>[];
  for (final minD in [3600.0, 1600.0, 400.0, 0.0]) {
    for (final c in averaged) {
      if (centroids.length >= k) break;
      if (centroids.every((q) => q.distanceTo(c) > minD)) centroids.add(c);
    }
    if (centroids.length >= k) break;
  }
  while (centroids.length < k && averaged.isNotEmpty) {
    centroids.add(averaged[centroids.length % averaged.length]);
  }

  final sample = [for (var i = 0; i < pixels.length; i += 5) pixels[i]];
  var current = centroids;
  for (var iter = 0; iter < 8; iter++) {
    final sums = List.generate(current.length, (_) => _Bucket());
    for (final p in sample) {
      sums[_nearestCentroid(current, p)].add(p);
    }
    current = [
      for (var i = 0; i < current.length; i++)
        sums[i].n > 0 ? sums[i].average() : current[i],
    ];
  }
  return current;
}

int _nearestCentroid(List<_Rgb> centroids, _Rgb p) {
  var best = 0;
  var bestDist = centroids[0].distanceTo(p);
  for (var i = 1; i < centroids.length; i++) {
    final d = centroids[i].distanceTo(p);
    if (d < bestDist) {
      bestDist = d;
      best = i;
    }
  }
  return best;
}

class _Bucket {
  double r = 0, g = 0, b = 0;
  int n = 0;

  void add(_Rgb p) {
    r += p.r;
    g += p.g;
    b += p.b;
    n++;
  }

  _Rgb average() => n == 0 ? const _Rgb(0, 0, 0) : _Rgb(r / n, g / n, b / n);
}

/// Bintik sendirian yang beda dari semua tetangganya ikut warna tetangga
/// yang paling umum, supaya tepi motif tetap rapi.
List<List<int>> _cleanSpecks(List<List<int>> grid, {required int passes}) {
  var current = grid;
  for (var pass = 0; pass < passes; pass++) {
    final h = current.length, w = current[0].length;
    current = List.generate(h, (y) {
      return List.generate(w, (x) {
        final v = current[y][x];
        final neighbors = <int>[];
        if (y > 0) neighbors.add(current[y - 1][x]);
        if (y < h - 1) neighbors.add(current[y + 1][x]);
        if (x > 0) neighbors.add(current[y][x - 1]);
        if (x < w - 1) neighbors.add(current[y][x + 1]);
        if (neighbors.contains(v)) return v;
        final counts = <int, int>{};
        for (final n in neighbors) {
          counts[n] = (counts[n] ?? 0) + 1;
        }
        return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
      });
    });
  }
  return current;
}

List<_Rgb> _averageOriginalColors(
  img.Image big,
  List<List<int>> grid,
  int colorCount,
  int supersample,
) {
  final sums = List.generate(colorCount, (_) => _Bucket());
  final h = grid.length, w = grid[0].length;
  for (var cy = 0; cy < h; cy++) {
    for (var cx = 0; cx < w; cx++) {
      final v = grid[cy][cx];
      final px = cx * supersample + supersample ~/ 2;
      final py = cy * supersample + supersample ~/ 2;
      final p = big.getPixel(px, py);
      sums[v].add(_Rgb(p.r.toDouble(), p.g.toDouble(), p.b.toDouble()));
    }
  }
  return [for (var i = 0; i < colorCount; i++) sums[i].average()];
}

(List<List<int>>, List<_Rgb>) _orderByUsage(
  List<List<int>> grid,
  List<_Rgb> colors,
) {
  final used = List<int>.filled(colors.length, 0);
  for (final row in grid) {
    for (final v in row) {
      used[v]++;
    }
  }
  final order = [
    for (var i = 0; i < colors.length; i++)
      if (used[i] > 0) i,
  ]..sort((a, b) => used[b].compareTo(used[a]));
  final remap = {for (var i = 0; i < order.length; i++) order[i]: i};
  final newGrid = [
    for (final row in grid) [for (final v in row) remap[v]!],
  ];
  final newColors = [for (final i in order) colors[i]];
  return (newGrid, newColors);
}

String _toHex(_Rgb c) {
  String h(double v) => v.round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  return '#${h(c.r)}${h(c.g)}${h(c.b)}'.toUpperCase();
}

/// Label huruf tiap warna: A, B, ... Z, W27, W28, ...
String colorLabel(int index) {
  if (index < 26) return String.fromCharCode(65 + index);
  return 'W${index + 1}';
}
