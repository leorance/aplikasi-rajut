import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/project_repository.dart';
import '../../shared/empty_state.dart';
import 'new_project_screen.dart';
import 'project_detail_screen.dart';

/// Tab Proyek: daftar proyek, filter jenis, dan jalan masuk ke
/// "Proyek baru dari foto".
class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  ProjectRepository? _repo;
  List<Project> _projects = [];
  Craft? _filter;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await AppDatabase.instance();
    _repo ??= ProjectRepository(db);
    final projects = await _repo!.all();
    if (!mounted) return;
    setState(() {
      _projects = projects;
      _loading = false;
    });
  }

  Future<void> _openNewFromPhoto() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const NewProjectScreen()),
    );
    if (created == true) await _load();
  }

  Future<void> _openProject(Project project) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProjectDetailScreen(projectId: project.id),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filter == null
        ? _projects
        : _projects.where((p) => p.craft == _filter).toList();

    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Halo, perajut',
                              style: TextStyle(
                                  fontSize: 14, color: AppColors.muted)),
                          const SizedBox(height: 4),
                          const Text('Proyek kamu',
                              style: TextStyle(
                                  fontSize: 30, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 8,
                            children: [
                              _FilterChip(
                                label: 'Semua',
                                selected: _filter == null,
                                onTap: () => setState(() => _filter = null),
                              ),
                              _FilterChip(
                                label: Craft.rajutJarum.label,
                                selected: _filter == Craft.rajutJarum,
                                onTap: () => setState(
                                    () => _filter = Craft.rajutJarum),
                              ),
                              _FilterChip(
                                label: Craft.hakpen.label,
                                selected: _filter == Craft.hakpen,
                                onTap: () =>
                                    setState(() => _filter = Craft.hakpen),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  if (filtered.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.grid_on_outlined,
                        title: 'Belum ada proyek',
                        message:
                            'Buat proyek baru dari foto untuk mendapatkan chart tusukan.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverList.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (context, i) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final p = filtered[i];
                          return _ProjectCard(
                            project: p,
                            onTap: () => _openProject(p),
                          );
                        },
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    sliver: SliverToBoxAdapter(
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _openNewFromPhoto,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.rose,
                            minimumSize: const Size.fromHeight(56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('+ Proyek baru dari foto',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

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
        minimumSize: const Size(0, 40),
        shape: const StadiumBorder(),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.onTap});

  final Project project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final crochet = project.craft == Craft.hakpen;
    final pct = (project.progress * 100).round();
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(project.name,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: crochet
                        ? const Color(0xFFF6E3EA)
                        : const Color(0xFFE7F1EF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    project.craft.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: crochet
                          ? const Color(0xFF8A3651)
                          : const Color(0xFF0A4F4C),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              [
                if (project.toolName != null) project.toolName,
                project.yarnSummary,
              ].join(' · '),
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: project.progress,
                minHeight: 8,
                backgroundColor: const Color(0xFFECE7E0),
                color: AppColors.teal,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${project.rowUnit == 'putaran' ? 'Putaran' : 'Baris'} '
              '${project.currentRow} dari ${project.targetRows} · $pct% selesai',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
