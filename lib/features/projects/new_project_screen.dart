import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/image/chart_generator.dart';
import '../../data/repositories/pattern_chart_repository.dart';
import '../../data/repositories/project_repository.dart';
import '../../data/repositories/yarn_repository.dart';

GeneratedChart? _generateChartIsolate((Uint8List, ChartOptions) args) =>
    generateChart(args.$1, args.$2);

const _widthOptions = [30, 40, 60, 80, 100];

/// "Proyek baru dari foto": upload foto motif, aplikasi mengubahnya jadi
/// chart tusukan (1 kotak = 1 tusukan) dan mencocokkan warnanya ke koleksi
/// Benang.
class NewProjectScreen extends StatefulWidget {
  const NewProjectScreen({super.key});

  @override
  State<NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends State<NewProjectScreen> {
  final _nameController = TextEditingController();
  final _colorCountController = TextEditingController(text: '3');

  Craft _craft = Craft.rajutJarum;
  int _widthStitches = 40;
  int _colorCount = 3;
  bool _cropBackground = true;
  bool _cleanSpecks = true;

  Uint8List? _photoBytes;
  String? _photoPath;
  GeneratedChart? _chart;
  List<ChartColor> _matches = [];
  bool _generating = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _colorCountController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _photoBytes = bytes;
      _photoPath = picked.path;
    });
    await _regenerate();
  }

  Future<void> _regenerate() async {
    final bytes = _photoBytes;
    if (bytes == null) return;
    setState(() => _generating = true);
    final options = ChartOptions(
      craft: _craft,
      widthStitches: _widthStitches,
      colorCount: _colorCount,
      cropBackground: _cropBackground,
      cleanSpecks: _cleanSpecks,
    );
    final chart = await compute(_generateChartIsolate, (bytes, options));
    if (!mounted) return;
    List<ChartColor> matches = [];
    if (chart != null) {
      final db = await AppDatabase.instance();
      final yarns = await YarnRepository(db).all();
      matches = matchChartColors(chart, _craft, yarns);
    }
    if (!mounted) return;
    setState(() {
      _chart = chart;
      _matches = matches;
      _generating = false;
    });
  }

  Future<void> _setColorCount(int value) async {
    final clamped = value.clamp(2, 999);
    setState(() {
      _colorCount = clamped;
      _colorCountController.text = '$clamped';
    });
    await _regenerate();
  }

  Future<void> _save() async {
    final chart = _chart;
    if (chart == null) return;
    setState(() => _saving = true);
    final db = await AppDatabase.instance();
    final yarns = await YarnRepository(db).all();
    final name = _nameController.text.trim().isEmpty
        ? 'Motif dari foto'
        : _nameController.text.trim();
    await PatternChartRepository(db).saveAsProject(
      chart: chart,
      craft: _craft,
      name: name,
      sourcePhotoPath: _photoPath ?? '',
      options: ChartOptions(
        craft: _craft,
        widthStitches: _widthStitches,
        colorCount: _colorCount,
        cropBackground: _cropBackground,
        cleanSpecks: _cleanSpecks,
      ),
      yarns: yarns,
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final missing = _matches.where((m) => !m.matched).toList();
    final short =
        _matches.where((m) => m.matched && !m.enoughStock).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Proyek baru')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const Text(
              'Upload foto motif. Aplikasi mengubahnya jadi pola: 1 kotak = '
              '1 tusukan, lengkap dengan urutan warna tiap baris.',
              style: TextStyle(
                  fontSize: 14, height: 1.5, color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama proyek',
                hintText: 'mis. Syal motif hati',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _pickPhoto,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.upload_outlined),
                label: Text(_photoBytes == null ? 'Upload foto' : 'Ganti foto'),
              ),
            ),
            const SizedBox(height: 14),
            _SettingsCard(
              craft: _craft,
              widthStitches: _widthStitches,
              colorCount: _colorCount,
              colorCountController: _colorCountController,
              cropBackground: _cropBackground,
              cleanSpecks: _cleanSpecks,
              colorNote: _chart != null && _chart!.palette.length < _colorCount
                  ? 'Gambar ini hanya punya ${_chart!.palette.length} warna berbeda.'
                  : 'Tambah terus sesuai kebutuhan motif.',
              onCraft: (c) {
                setState(() => _craft = c);
                _regenerate();
              },
              onWidth: (w) {
                setState(() => _widthStitches = w);
                _regenerate();
              },
              onColorCountDelta: (d) => _setColorCount(_colorCount + d),
              onColorCountTyped: (v) {
                final n = int.tryParse(v);
                if (n != null && n >= 2) _setColorCount(n);
              },
              onCropToggle: (v) {
                setState(() => _cropBackground = v);
                _regenerate();
              },
              onCleanToggle: (v) {
                setState(() => _cleanSpecks = v);
                _regenerate();
              },
            ),
            const SizedBox(height: 14),
            if (_generating)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_chart == null)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  border: Border.all(
                      color: AppColors.outline,
                      style: BorderStyle.solid,
                      width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Belum ada foto. Upload foto motif untuk mulai.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              )
            else ...[
              _ChartPreview(chart: _chart!, craft: _craft),
              const SizedBox(height: 14),
              _MatchCard(matches: _matches, missing: missing, short: short),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.rose,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Simpan proyek & mulai hitung',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE7F1EF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Tips biar hasil rajutan jelas: pakai gambar berlatar polos '
                'dengan sedikit warna dan garis tebal. Lebar lebih besar = '
                'detail lebih halus, tapi rajutannya lebih besar juga. '
                'Semua diolah tanpa AI.',
                style: TextStyle(
                    fontSize: 12, height: 1.5, color: Color(0xFF24413F)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.craft,
    required this.widthStitches,
    required this.colorCount,
    required this.colorCountController,
    required this.cropBackground,
    required this.cleanSpecks,
    required this.colorNote,
    required this.onCraft,
    required this.onWidth,
    required this.onColorCountDelta,
    required this.onColorCountTyped,
    required this.onCropToggle,
    required this.onCleanToggle,
  });

  final Craft craft;
  final int widthStitches;
  final int colorCount;
  final TextEditingController colorCountController;
  final bool cropBackground;
  final bool cleanSpecks;
  final String colorNote;
  final void Function(Craft) onCraft;
  final void Function(int) onWidth;
  final void Function(int) onColorCountDelta;
  final void Function(String) onColorCountTyped;
  final void Function(bool) onCropToggle;
  final void Function(bool) onCleanToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Jenis',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ToggleButton(
                  label: Craft.rajutJarum.label,
                  selected: craft == Craft.rajutJarum,
                  onTap: () => onCraft(Craft.rajutJarum),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ToggleButton(
                  label: Craft.hakpen.label,
                  selected: craft == Craft.hakpen,
                  onTap: () => onCraft(Craft.hakpen),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Lebar (jumlah tusukan)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final w in _widthOptions) ...[
                if (w != _widthOptions.first) const SizedBox(width: 8),
                Expanded(
                  child: _ToggleButton(
                    label: '$w',
                    selected: widthStitches == w,
                    onTap: () => onWidth(w),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Jumlah warna benang\n',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      TextSpan(
                        text: 'ketik atau pakai −/+',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton.outlined(
                onPressed: () => onColorCountDelta(-1),
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 56,
                child: TextField(
                  controller: colorCountController,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  onSubmitted: onColorCountTyped,
                  onChanged: onColorCountTyped,
                  decoration: const InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              IconButton.filled(
                onPressed: () => onColorCountDelta(1),
                style:
                    IconButton.styleFrom(backgroundColor: AppColors.teal),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(colorNote,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
          const SizedBox(height: 6),
          CheckboxListTile(
            value: cropBackground,
            onChanged: (v) => onCropToggle(v ?? true),
            title: const Text('Potong latar kosong',
                style: TextStyle(fontSize: 14)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
          CheckboxListTile(
            value: cleanSpecks,
            onChanged: (v) => onCleanToggle(v ?? true),
            title: const Text('Rapikan bintik kecil',
                style: TextStyle(fontSize: 14)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? AppColors.teal : Colors.white,
        foregroundColor: selected ? Colors.white : AppColors.teal,
        side: const BorderSide(color: AppColors.teal),
        minimumSize: const Size(0, 44),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }
}

class _ChartPreview extends StatelessWidget {
  const _ChartPreview({required this.chart, required this.craft});

  final GeneratedChart chart;
  final Craft craft;

  @override
  Widget build(BuildContext context) {
    final cellSize = (280 / chart.width).clamp(3.0, 16.0);
    final cellHeight = craft == Craft.rajutJarum ? cellSize * 0.8 : cellSize;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFD9D3CA),
        border: Border.all(color: AppColors.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${chart.width} tusukan × ${chart.height} baris · '
              '${chart.width * chart.height} tusukan total · '
              '${chart.palette.length} warna',
              style: const TextStyle(fontSize: 13, color: AppColors.ink),
            ),
          ),
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Cubit untuk memperbesar, geser untuk melihat bagian lain.',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 320,
            child: InteractiveViewer(
              maxScale: 8,
              minScale: 0.5,
              constrained: false,
              child: Column(
                children: [
                  for (final row in chart.grid)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final v in row)
                          Container(
                            width: cellSize,
                            height: cellHeight,
                            margin: const EdgeInsets.all(0.5),
                            color: _hexToColor(chart.palette[v]),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.matches,
    required this.missing,
    required this.short,
  });

  final List<ChartColor> matches;
  final List<ChartColor> missing;
  final List<ChartColor> short;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cocok dengan koleksi Benang',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          if (missing.isNotEmpty || short.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBEAD2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  [
                    if (missing.isNotEmpty)
                      'Peringatan: ${missing.length} warna tidak ada di '
                          'koleksi Benang (${missing.map((m) => m.label).join(', ')}). ',
                    if (short.isNotEmpty)
                      '${short.length} warna stoknya kurang '
                          '(${short.map((m) => m.label).join(', ')}).',
                  ].join(),
                  style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B3E05),
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
          for (final m in matches)
            Container(
              padding: const EdgeInsets.only(top: 8),
              margin: const EdgeInsets.only(top: 8),
              decoration: const BoxDecoration(
                border:
                    Border(top: BorderSide(color: Color(0xFFEFEAE3))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _hexToColor(m.colorHex),
                      border: Border.all(color: AppColors.outline),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${m.label} · ${m.stitchCount} tusukan · '
                          '±${m.estMeters} m',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          !m.matched
                              ? 'Tidak ada di koleksi Benang.'
                                  '${m.nearestYarn != null ? ' Terdekat: ${m.nearestYarn!.name} (${m.nearestYarn!.colorName})' : ''}'
                              : m.enoughStock
                                  ? '${m.yarn!.name} ${m.yarn!.colorName} · cukup '
                                      '(${m.yarn!.balls * m.yarn!.metersPerBall} m)'
                                  : '${m.yarn!.name} ${m.yarn!.colorName} · kurang, punya '
                                      '${m.yarn!.balls * m.yarn!.metersPerBall} m',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: !m.matched
                                ? const Color(0xFF8A4A05)
                                : m.enoughStock
                                    ? const Color(0xFF1F4D2B)
                                    : const Color(0xFF8A3651),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'Meter adalah perkiraan untuk benang ukuran medium, sudah '
            'termasuk cadangan 10%.',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

Color _hexToColor(String hex) {
  final v = int.parse(hex.substring(1), radix: 16);
  return Color(0xFF000000 | v);
}
