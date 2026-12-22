import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/tool_repository.dart';

/// Formulir tambah/edit satu jarum atau hakpen, dibuka sebagai bottom sheet.
class ToolFormSheet extends StatefulWidget {
  const ToolFormSheet({super.key, this.initial});

  final KnittingTool? initial;

  static Future<Map<String, Object?>?> show(
    BuildContext context, {
    KnittingTool? initial,
  }) {
    return showModalBottomSheet<Map<String, Object?>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ToolFormSheet(initial: initial),
    );
  }

  @override
  State<ToolFormSheet> createState() => _ToolFormSheetState();
}

class _ToolFormSheetState extends State<ToolFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late ToolKind _kind = widget.initial?.kind ?? ToolKind.jarum;
  late final _nameController =
      TextEditingController(text: widget.initial?.name ?? '');
  late final _sizeController = TextEditingController(
    text: widget.initial?.sizeMm.toString() ?? '',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _sizeController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop({
      'kind': _kind,
      'name': _nameController.text.trim(),
      'size_mm': double.parse(_sizeController.text.trim().replaceAll(',', '.')),
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initial != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isEditing ? 'Ubah alat' : 'Tambah jarum / hakpen',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<ToolKind>(
                segments: const [
                  ButtonSegment(value: ToolKind.jarum, label: Text('Jarum')),
                  ButtonSegment(value: ToolKind.hakpen, label: Text('Hakpen')),
                ],
                selected: {_kind},
                onSelectionChanged: (s) => setState(() => _kind = s.first),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nama'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _sizeController,
                decoration: const InputDecoration(labelText: 'Ukuran (mm)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = double.tryParse(
                    (v ?? '').trim().replaceAll(',', '.'),
                  );
                  return (n == null || n <= 0) ? 'Isi angka > 0' : null;
                },
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
