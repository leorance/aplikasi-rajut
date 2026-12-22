import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/tool_repository.dart';
import '../../data/repositories/yarn_repository.dart';
import '../../shared/empty_state.dart';
import 'widgets/tool_form_sheet.dart';
import 'widgets/yarn_form_sheet.dart';

/// Tab Benang: koleksi benang, jarum dan hakpen.
class YarnScreen extends StatefulWidget {
  const YarnScreen({super.key});

  @override
  State<YarnScreen> createState() => _YarnScreenState();
}

class _YarnScreenState extends State<YarnScreen> {
  YarnRepository? _yarnRepo;
  ToolRepository? _toolRepo;
  List<Yarn> _yarns = [];
  List<KnittingTool> _tools = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await AppDatabase.instance();
    _yarnRepo ??= YarnRepository(db);
    _toolRepo ??= ToolRepository(db);
    final yarns = await _yarnRepo!.all();
    final tools = await _toolRepo!.all();
    if (!mounted) return;
    setState(() {
      _yarns = yarns;
      _tools = tools;
      _loading = false;
    });
  }

  Future<void> _addYarn() async {
    final data = await YarnFormSheet.show(context);
    if (data == null) return;
    await _yarnRepo!.add(
      name: data['name'] as String,
      colorName: data['color_name'] as String,
      colorHex: data['color_hex'] as String,
      metersPerBall: data['meters_per_ball'] as int,
      balls: data['balls'] as int,
      photoPath: data['photo_path'] as String?,
    );
    await _load();
  }

  Future<void> _editYarn(Yarn yarn) async {
    final data = await YarnFormSheet.show(context, initial: yarn);
    if (data == null) return;
    await _yarnRepo!.update(Yarn(
      id: yarn.id,
      name: data['name'] as String,
      colorName: data['color_name'] as String,
      colorHex: data['color_hex'] as String,
      metersPerBall: data['meters_per_ball'] as int,
      balls: data['balls'] as int,
      photoPath: data['photo_path'] as String?,
    ));
    await _load();
  }

  Future<void> _adjustYarnBalls(Yarn yarn, int delta) async {
    await _yarnRepo!.adjustBalls(yarn.id, delta);
    await _load();
  }

  Future<void> _deleteYarn(Yarn yarn) async {
    final confirmed = await _confirmDelete(
      title: 'Hapus benang?',
      message: 'Benang "${yarn.name}" akan dihapus dari koleksi.',
    );
    if (confirmed != true) return;
    await _yarnRepo!.delete(yarn.id);
    await _load();
  }

  Future<void> _addTool() async {
    final data = await ToolFormSheet.show(context);
    if (data == null) return;
    await _toolRepo!.add(
      kind: data['kind'] as ToolKind,
      name: data['name'] as String,
      sizeMm: data['size_mm'] as double,
    );
    await _load();
  }

  Future<void> _editTool(KnittingTool tool) async {
    final data = await ToolFormSheet.show(context, initial: tool);
    if (data == null) return;
    await _toolRepo!.update(KnittingTool(
      id: tool.id,
      kind: data['kind'] as ToolKind,
      name: data['name'] as String,
      sizeMm: data['size_mm'] as double,
    ));
    await _load();
  }

  Future<void> _deleteTool(KnittingTool tool) async {
    final confirmed = await _confirmDelete(
      title: 'Hapus alat?',
      message: '"${tool.name}" akan dihapus dari daftar.',
    );
    if (confirmed != true) return;
    await _toolRepo!.delete(tool.id);
    await _load();
  }

  Future<bool?> _confirmDelete({
    required String title,
    required String message,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Benang'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Benang'),
              Tab(text: 'Jarum & hakpen'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _YarnTab(
                    yarns: _yarns,
                    onEdit: _editYarn,
                    onAdjustBalls: _adjustYarnBalls,
                    onDelete: _deleteYarn,
                  ),
                  _ToolTab(
                    tools: _tools,
                    onEdit: _editTool,
                    onDelete: _deleteTool,
                  ),
                ],
              ),
        floatingActionButton: Builder(
          builder: (context) {
            final tabIndex = DefaultTabController.of(context).index;
            return FloatingActionButton(
              onPressed: tabIndex == 0 ? _addYarn : _addTool,
              child: const Icon(Icons.add),
            );
          },
        ),
      ),
    );
  }
}

class _YarnTab extends StatelessWidget {
  const _YarnTab({
    required this.yarns,
    required this.onEdit,
    required this.onAdjustBalls,
    required this.onDelete,
  });

  final List<Yarn> yarns;
  final void Function(Yarn) onEdit;
  final void Function(Yarn, int) onAdjustBalls;
  final void Function(Yarn) onDelete;

  @override
  Widget build(BuildContext context) {
    if (yarns.isEmpty) {
      return const EmptyState(
        icon: Icons.texture,
        title: 'Koleksi benang kosong',
        message: 'Tambahkan benang agar warna chart bisa dicocokkan.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: yarns.length,
      separatorBuilder: (context, i) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final yarn = yarns[i];
        final lowStock = yarn.balls == 0;
        return Dismissible(
          key: ValueKey(yarn.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) async {
            onDelete(yarn);
            return false; // _load() yang mengatur ulang daftar
          },
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.delete_outline,
                color: Theme.of(context).colorScheme.onErrorContainer),
          ),
          child: Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              onTap: () => onEdit(yarn),
              leading: CircleAvatar(
                backgroundColor: _hexToColor(yarn.colorHex),
                child: lowStock
                    ? Icon(Icons.warning_amber,
                        color: Theme.of(context).colorScheme.error, size: 18)
                    : null,
              ),
              title: Text(yarn.name),
              subtitle: Text(
                '${yarn.colorName} · ${yarn.metersPerBall} m/gulung'
                '${lowStock ? ' · Stok habis' : ''}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => onAdjustBalls(yarn, -1),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('${yarn.balls}'),
                  IconButton(
                    onPressed: () => onAdjustBalls(yarn, 1),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ToolTab extends StatelessWidget {
  const _ToolTab({
    required this.tools,
    required this.onEdit,
    required this.onDelete,
  });

  final List<KnittingTool> tools;
  final void Function(KnittingTool) onEdit;
  final void Function(KnittingTool) onDelete;

  @override
  Widget build(BuildContext context) {
    if (tools.isEmpty) {
      return const EmptyState(
        icon: Icons.straighten,
        title: 'Belum ada jarum atau hakpen',
        message: 'Catat ukuran jarum dan hakpen yang kamu punya.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: tools.length,
      separatorBuilder: (context, i) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final tool = tools[i];
        return Dismissible(
          key: ValueKey(tool.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) async {
            onDelete(tool);
            return false;
          },
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.delete_outline,
                color: Theme.of(context).colorScheme.onErrorContainer),
          ),
          child: Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              onTap: () => onEdit(tool),
              leading: Icon(
                tool.kind == ToolKind.jarum
                    ? Icons.linear_scale
                    : Icons.change_history,
              ),
              title: Text(tool.name),
              subtitle: Text(
                '${tool.kind == ToolKind.jarum ? 'Jarum' : 'Hakpen'} · '
                '${tool.sizeMm} mm',
              ),
            ),
          ),
        );
      },
    );
  }
}

Color _hexToColor(String hex) =>
    Color(int.parse('FF${hex.substring(1)}', radix: 16));
