import 'dart:math' as math;
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../image/chart_generator.dart';
import 'project_repository.dart';
import 'yarn_repository.dart';

/// Satu warna di chart (A, B, C, ...), dengan benang yang dicocokkan dari
/// koleksi Benang kalau ada yang cukup dekat.
class ChartColor {
  const ChartColor({
    required this.label,
    required this.colorHex,
    required this.stitchCount,
    required this.estMeters,
    required this.yarn,
    required this.nearestYarn,
  });

  final String label;
  final String colorHex;
  final int stitchCount;
  final int estMeters;

  /// Benang di koleksi yang cukup dekat untuk dipakai (null = tidak ada).
  final Yarn? yarn;

  /// Benang terdekat di koleksi, dipakai sekadar keterangan saat [yarn]
  /// null (warnanya kejauhan untuk dianggap cocok).
  final Yarn? nearestYarn;

  bool get matched => yarn != null;
  bool get enoughStock =>
      matched && yarn!.balls * yarn!.metersPerBall >= estMeters;
}

/// Jarak persepsi dua warna (redmean) dan pencocokan warna chart ke koleksi
/// Benang. Fungsi murni: dipakai untuk pratinjau dan untuk [PatternChartRepository.saveAsProject].
double colorDistance(String hexA, String hexB) {
  final a = _rgb(hexA), b = _rgb(hexB);
  final rm = (a[0] + b[0]) / 2;
  final dr = a[0] - b[0], dg = a[1] - b[1], db = a[2] - b[2];
  return math.sqrt(
    (2 + rm / 256) * dr * dr + 4 * dg * dg + (2 + (255 - rm) / 256) * db * db,
  );
}

List<int> _rgb(String hex) {
  final n = int.parse(hex.substring(1), radix: 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}

/// Cocokkan tiap warna di [chart] ke benang terdekat di [yarns]; warna yang
/// jaraknya lebih dari 80 dianggap tidak ada padanannya di koleksi.
List<ChartColor> matchChartColors(
  GeneratedChart chart,
  Craft craft,
  List<Yarn> yarns,
) {
  final counts = chart.colorCounts;
  final metersPerStitch = craft == Craft.hakpen ? 0.035 : 0.025;

  return [
    for (var i = 0; i < chart.palette.length; i++)
      _matchOne(chart.palette[i], counts[i], metersPerStitch, yarns, i),
  ];
}

ChartColor _matchOne(
  String hex,
  int count,
  double metersPerStitch,
  List<Yarn> yarns,
  int index,
) {
  final meters = (count * metersPerStitch * 1.1).ceil();
  Yarn? best;
  var bestDist = double.infinity;
  for (final y in yarns) {
    final d = colorDistance(hex, y.colorHex);
    if (d < bestDist) {
      bestDist = d;
      best = y;
    }
  }
  return ChartColor(
    label: colorLabel(index),
    colorHex: hex,
    stitchCount: count,
    estMeters: meters,
    yarn: bestDist <= 80 ? best : null,
    nearestYarn: best,
  );
}

/// Akses ke `pattern_chart`, `chart_color` dan pembuatan proyek darinya.
class PatternChartRepository {
  PatternChartRepository(this._db);

  final Database _db;

  /// Simpan proyek baru dari chart yang dihasilkan [generateChart], sudah
  /// dicocokkan ke [yarns] di koleksi Benang.
  Future<int> saveAsProject({
    required GeneratedChart chart,
    required Craft craft,
    required String name,
    required String sourcePhotoPath,
    required ChartOptions options,
    required List<Yarn> yarns,
  }) async {
    final matches = matchChartColors(chart, craft, yarns);

    final projectId = await _db.insert('project', {
      'name': name,
      'craft': craft.dbValue,
      'row_unit': craft.rowUnit,
      'target_rows': chart.height,
    });

    final gridBytes =
        Uint8List.fromList([for (final row in chart.grid) ...row]);
    final chartId = await _db.insert('pattern_chart', {
      'project_id': projectId,
      'source_photo_path': sourcePhotoPath,
      'width_stitches': chart.width,
      'height_rows': chart.height,
      'color_count': chart.palette.length,
      'crop_background': options.cropBackground ? 1 : 0,
      'clean_specks': options.cleanSpecks ? 1 : 0,
      'grid': gridBytes,
    });

    final batch = _db.batch();
    for (var i = 0; i < matches.length; i++) {
      final m = matches[i];
      batch.insert('chart_color', {
        'chart_id': chartId,
        'color_index': i,
        'label': m.label,
        'color_hex': m.colorHex,
        'stitch_count': m.stitchCount,
        'est_meters': m.estMeters,
        'yarn_id': m.yarn?.id,
      });
    }
    for (var r = 1; r <= chart.height; r++) {
      final runs = _runsOfRow(chart, r);
      final instruction =
          runs.map((run) => '${run.$2} ${colorLabel(run.$1)}').join(', ');
      batch.insert('pattern_row', {
        'project_id': projectId,
        'row_number': r,
        'direction': r.isOdd ? 'kanan_ke_kiri' : 'kiri_ke_kanan',
        'instruction': 'Baris $r: $instruction',
      });
    }
    await batch.commit(noResult: true);
    return projectId;
  }

  /// Rangkaian warna baris ke-[r] (dihitung dari bawah gambar, seperti
  /// merajut), dipadatkan jadi (indeksWarna, jumlahTusukan) berurutan.
  List<(int, int)> _runsOfRow(GeneratedChart chart, int r) {
    final cells = chart.grid[chart.height - r];
    final ordered = r.isOdd ? cells.reversed.toList() : cells;
    final runs = <(int, int)>[];
    for (final v in ordered) {
      if (runs.isNotEmpty && runs.last.$1 == v) {
        runs[runs.length - 1] = (v, runs.last.$2 + 1);
      } else {
        runs.add((v, 1));
      }
    }
    return runs;
  }
}
