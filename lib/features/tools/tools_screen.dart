import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/abbreviation_repository.dart';
import '../../data/repositories/yarn_repository.dart';

/// Tab Alat: kalkulator kebutuhan benang per warna + tusukan awal, dan
/// kamus singkatan rajut jarum/hakpen.
class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _CalcLine {
  int? yarnId;
  String meter = '';
  String perBall = '200';
}

class _ToolsScreenState extends State<ToolsScreen> {
  YarnRepository? _yarnRepo;
  List<Yarn> _yarns = [];
  List<Abbreviation> _dict = [];
  bool _loading = true;

  final _calcLines = <_CalcLine>[_CalcLine()];
  final _gaugeController = TextEditingController();
  final _widthController = TextEditingController();
  String? _stashMessage;

  @override
  void initState() {
    super.initState();
    _load();
    yarnChanges.addListener(_load);
  }

  Future<void> _load() async {
    final db = await AppDatabase.instance();
    _yarnRepo ??= YarnRepository(db);
    final yarns = await _yarnRepo!.all();
    final dict = await AbbreviationRepository(db).all();
    if (!mounted) return;
    setState(() {
      _yarns = yarns;
      _dict = dict;
      _loading = false;
    });
  }

  @override
  void dispose() {
    yarnChanges.removeListener(_load);
    _gaugeController.dispose();
    _widthController.dispose();
    super.dispose();
  }

  Yarn? _yarnById(int? id) {
    if (id == null) return null;
    for (final y in _yarns) {
      if (y.id == id) return y;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Alat'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Kalkulator'), Tab(text: 'Kamus singkatan')],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [_buildCalculator(), _buildDictionary()],
              ),
      ),
    );
  }

  Widget _buildCalculator() {
    final lines = _calcLines.map((l) {
      final yarn = _yarnById(l.yarnId);
      final meter = double.tryParse(l.meter.replaceAll(',', '.')) ?? 0;
      final perBall = double.tryParse(l.perBall.replaceAll(',', '.')) ?? 0;
      final need = meter > 0 && perBall > 0 ? (meter * 1.1 / perBall).ceil() : 0;
      final have = yarn?.balls ?? 0;
      return (line: l, yarn: yarn, need: need, have: have);
    }).toList();

    final totalNeed = lines.fold<int>(0, (a, l) => a + l.need);
    final buyLines = lines.where((l) => l.need > 0 && l.have < l.need).toList();
    final buyBalls = buyLines.fold<int>(0, (a, l) => a + (l.need - l.have));
    final usable = lines
        .where((l) => l.yarn != null && l.need > 0 && l.have > 0)
        .toList();

    final g = double.tryParse(_gaugeController.text.replaceAll(',', '.')) ?? 0;
    final w = double.tryParse(_widthController.text.replaceAll(',', '.')) ?? 0;
    final cast = ((g * w) / 10).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.outline),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Kebutuhan benang per warna',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                'Ketik atau pilih benang dari koleksi Benang. Tiap warna '
                'dihitung terpisah.',
                style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < lines.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildCalcLine(lines[i], i),
                ),
              OutlinedButton(
                onPressed: () => setState(() => _calcLines.add(_CalcLine())),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  foregroundColor: AppColors.teal,
                  side: const BorderSide(color: AppColors.teal, style: BorderStyle.solid),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('+ Tambah warna',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: buyLines.isEmpty
                      ? const Color(0xFFE3F0E6)
                      : const Color(0xFFF6E3EA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      totalNeed == 0
                          ? 'Belum ada hitungan'
                          : buyLines.isNotEmpty
                              ? 'Total $totalNeed gulung · perlu beli $buyBalls'
                              : 'Total $totalNeed gulung · semua ada di koleksi',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: buyLines.isEmpty
                            ? const Color(0xFF1F4D2B)
                            : const Color(0xFF6E2A40),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      totalNeed == 0
                          ? 'Pilih benang dan isi meter tiap warna.'
                          : '${lines.length} warna. ${buyLines.isNotEmpty ? 'Daftar belanja: ${buyLines.map((l) => '${l.need - l.have} gulung ${l.yarn?.colorName ?? 'benang lain'}').join(', ')}.' : 'Tidak perlu beli benang.'}',
                      style: TextStyle(
                        fontSize: 13,
                        color: buyLines.isEmpty
                            ? const Color(0xFF1F4D2B)
                            : const Color(0xFF6E2A40),
                      ),
                    ),
                    if (usable.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => _useFromStash(usable),
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.teal),
                          child: const Text(
                              'Ambil yang ada dari koleksi Benang'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_stashMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_stashMessage!,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0A4F4C))),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.outline),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Berapa tusukan awal?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _gaugeController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Tusukan per 10 cm',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _widthController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Lebar jadi (cm)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F1EF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  g > 0 && w > 0
                      ? 'Buat $cast tusukan awal'
                      : 'Isi kedua angka dulu',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0A4F4C)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Semua hitungan pakai rumus biasa, langsung di HP, tanpa internet.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }

  Widget _buildCalcLine(
      ({_CalcLine line, Yarn? yarn, int need, int have}) l, int index) {
    final status = l.need == 0
        ? null
        : l.yarn == null
            ? 'Butuh ${l.need} gulung (belum ada di koleksi)'
            : l.have >= l.need
                ? 'Butuh ${l.need} gulung · stok cukup, sisa ${l.have - l.need}'
                : 'Butuh ${l.need} gulung · stok ${l.have}, beli ${l.need - l.have} lagi';
    final statusColor = l.need == 0
        ? null
        : l.yarn == null
            ? const Color(0xFF0A4F4C)
            : l.have >= l.need
                ? const Color(0xFF1F4D2B)
                : const Color(0xFF6E2A40);
    final statusBg = l.need == 0
        ? const Color(0xFFF5F3EF)
        : l.yarn == null
            ? const Color(0xFFE7F1EF)
            : l.have >= l.need
                ? const Color(0xFFE3F0E6)
                : const Color(0xFFF6E3EA);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: l.yarn != null
                      ? _hexToColorTools(l.yarn!.colorHex)
                      : Colors.white,
                  border: Border.all(color: AppColors.outline),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Autocomplete<Yarn>(
                  key: ValueKey('yarn-$index'),
                  initialValue: TextEditingValue(
                    text: l.yarn == null
                        ? ''
                        : '${l.yarn!.name} · ${l.yarn!.colorName}',
                  ),
                  displayStringForOption: (y) => '${y.name} · ${y.colorName}',
                  optionsBuilder: (value) {
                    final q = value.text.trim().toLowerCase();
                    if (q.isEmpty) return _yarns;
                    return _yarns.where((y) =>
                        y.name.toLowerCase().contains(q) ||
                        y.colorName.toLowerCase().contains(q));
                  },
                  onSelected: (y) => setState(() {
                    l.line.yarnId = y.id;
                    l.line.perBall = '${y.metersPerBall}';
                  }),
                  fieldViewBuilder: (context, controller, focusNode, onSubmit) {
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(),
                        hintText: 'Ketik nama benang...',
                      ),
                      onChanged: (text) {
                        if (text.trim().isEmpty) {
                          setState(() => l.line.yarnId = null);
                        }
                      },
                    );
                  },
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _calcLines.removeAt(index)),
                icon: const Icon(Icons.close, color: Color(0xFF8A3651)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: ValueKey('meter-$index'),
                  controller: TextEditingController(text: l.line.meter)
                    ..selection = TextSelection.collapsed(
                        offset: l.line.meter.length),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => setState(() => l.line.meter = v),
                  decoration: const InputDecoration(
                    labelText: 'Meter dibutuhkan',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  key: ValueKey('perball-$index'),
                  controller: TextEditingController(text: l.line.perBall)
                    ..selection = TextSelection.collapsed(
                        offset: l.line.perBall.length),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => setState(() => l.line.perBall = v),
                  decoration: const InputDecoration(
                    labelText: 'Meter per gulung',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (status != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(status,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: statusColor)),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _useFromStash(
      List<({_CalcLine line, Yarn? yarn, int need, int have})> usable) async {
    final taken = <int, int>{};
    for (final l in usable) {
      final take = l.need < l.have ? l.need : l.have;
      taken[l.yarn!.id] = (taken[l.yarn!.id] ?? 0) + take;
    }
    for (final entry in taken.entries) {
      await _yarnRepo!.adjustBalls(entry.key, -entry.value);
    }
    final yarns = await _yarnRepo!.all();
    if (!mounted) return;
    setState(() {
      _yarns = yarns;
      _stashMessage = 'Stok di koleksi Benang sudah dikurangi: '
          '${taken.entries.map((e) => '${e.value} gulung ${_yarnById(e.key)?.colorName ?? ''}').join(', ')}.';
    });
  }

  Widget _buildDictionary() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      itemCount: _dict.length,
      separatorBuilder: (context, i) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final d = _dict[i];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.outline),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(
                width: 64,
                child: Text(d.code,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.teal)),
              ),
              Expanded(
                child: Text(d.meaning, style: const TextStyle(fontSize: 14)),
              ),
              Text(
                d.craft == 'hakpen' ? 'Hakpen' : 'Jarum',
                style:
                    const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
        );
      },
    );
  }
}

Color _hexToColorTools(String hex) {
  final v = int.parse(hex.substring(1), radix: 16);
  return Color(0xFF000000 | v);
}
