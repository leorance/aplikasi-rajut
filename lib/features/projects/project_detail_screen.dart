import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/project_repository.dart';

/// Detail proyek: penghitung baris/tusukan, dan pola dengan langkah yang
/// aktif disorot otomatis mengikuti baris sekarang.
class ProjectDetailScreen extends StatefulWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final int projectId;

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  ProjectRepository? _repo;
  Project? _project;
  List<PatternRow> _pattern = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await AppDatabase.instance();
    _repo ??= ProjectRepository(db);
    final project = await _repo!.byId(widget.projectId);
    final pattern = await _repo!.pattern(widget.projectId);
    if (!mounted) return;
    setState(() {
      _project = project;
      _pattern = pattern;
      _loading = false;
    });
  }

  Future<void> _adjustRow(int delta) async {
    await _repo!.adjustRow(widget.projectId, delta);
    await _load();
  }

  Future<void> _adjustStitch(int delta) async {
    await _repo!.adjustStitch(widget.projectId, delta);
    await _load();
  }

  Future<void> _resetStitch() async {
    await _repo!.resetStitch(widget.projectId);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _project == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final project = _project!;
    final pct = (project.progress * 100).round();
    // Langkah yang disorot ikut baris sekarang; kalau pola lebih pendek dari
    // target, berputar lagi dari awal.
    final activeIndex =
        _pattern.isEmpty ? -1 : project.currentRow % _pattern.length;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => Navigator.of(context).pop()),
        title: Text(project.name),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              [
                project.craft.label,
                if (project.toolName != null) project.toolName!,
                project.yarnSummary,
              ].join(' · '),
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.teal,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text('${project.craft.rowUnitLabel} sekarang',
                      style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 4),
                  Text(
                    '${project.currentRow}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 72,
                        fontWeight: FontWeight.bold,
                        height: 1),
                  ),
                  const SizedBox(height: 4),
                  Text('dari ${project.targetRows} · $pct% selesai',
                      style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _adjustRow(-1),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(60),
                            side: const BorderSide(color: Colors.white54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('−',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () => _adjustRow(1),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.teal,
                            minimumSize: const Size.fromHeight(60),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('+1',
                              style: TextStyle(
                                  fontSize: 28, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.outline),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Tusukan: ${project.currentStitch}',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  IconButton.outlined(
                    onPressed: () => _adjustStitch(-1),
                    icon: const Icon(Icons.remove),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    onPressed: () => _adjustStitch(1),
                    style: IconButton.styleFrom(
                        backgroundColor: AppColors.rose),
                    icon: const Icon(Icons.add),
                  ),
                  TextButton(
                    onPressed: _resetStitch,
                    child: const Text('Nol-kan'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_pattern.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.outline),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pola',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    for (var i = 0; i < _pattern.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: i == activeIndex
                                ? AppColors.rose
                                : const Color(0xFFF5F3EF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            i == activeIndex
                                ? '▶ ${_pattern[i].instruction}'
                                : _pattern[i].instruction,
                            style: TextStyle(
                              fontSize: 14,
                              color: i == activeIndex
                                  ? Colors.white
                                  : AppColors.ink,
                              fontWeight: i == activeIndex
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    const Text(
                      'Langkah yang disorot ikut otomatis saat kamu tekan +1.',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
