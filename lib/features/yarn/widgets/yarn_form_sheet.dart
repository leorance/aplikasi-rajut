import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../data/color/color_matcher.dart';
import '../../../data/repositories/yarn_repository.dart';
import '../../../data/seed/color_presets.dart';
import 'color_picker_field.dart';

/// Formulir tambah/edit satu benang, dibuka sebagai bottom sheet.
///
/// Mengembalikan data lewat [Navigator.pop] berisi map siap dipakai oleh
/// [YarnRepository.add] / [YarnRepository.update]; null kalau dibatalkan.
class YarnFormSheet extends StatefulWidget {
  const YarnFormSheet({super.key, this.initial});

  final Yarn? initial;

  static Future<Map<String, Object?>?> show(
    BuildContext context, {
    Yarn? initial,
  }) {
    return showModalBottomSheet<Map<String, Object?>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => YarnFormSheet(initial: initial),
    );
  }

  @override
  State<YarnFormSheet> createState() => _YarnFormSheetState();
}

class _YarnFormSheetState extends State<YarnFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController =
      TextEditingController(text: widget.initial?.name ?? '');
  late final _metersController = TextEditingController(
    text: widget.initial?.metersPerBall.toString() ?? '',
  );
  late int _balls = widget.initial?.balls ?? 1;
  late String _colorName =
      widget.initial?.colorName ?? colorPresets.first.name;
  late String _colorHex = widget.initial?.colorHex ?? colorPresets.first.hex;
  late String? _photoPath = widget.initial?.photoPath;
  Uint8List? _photoBytes;
  double? _photoAspectRatio;
  bool _matchingPhoto = false;
  String? _tapDebugInfo;
  Offset? _loupeLocal;
  Size? _loupeBoxSize;
  bool _pickingColor = false;

  @override
  void initState() {
    super.initState();
    if (_photoPath != null) _loadPhotoBytes(_photoPath!);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _metersController.dispose();
    super.dispose();
  }

  Future<void> _loadPhotoBytes(String path) async {
    final bytes = await File(path).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (!mounted) return;
    setState(() {
      _photoBytes = bytes;
      if (decoded != null) {
        final oriented = img.bakeOrientation(decoded);
        _photoAspectRatio = oriented.width / oriented.height;
      }
    });
  }

  Future<void> _trackColorFromPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _matchingPhoto = true);
    try {
      final bytes = await picked.readAsBytes();
      final decoded = img.decodeImage(bytes);
      final match = matchYarnColorFromPhoto(bytes);
      if (!mounted) return;
      setState(() {
        _photoPath = picked.path;
        _photoBytes = bytes;
        if (decoded != null) {
          final oriented = img.bakeOrientation(decoded);
          _photoAspectRatio = oriented.width / oriented.height;
        }
        if (match != null) {
          _colorName = match.name;
          _colorHex = match.hex;
        }
      });
    } finally {
      if (mounted) setState(() => _matchingPhoto = false);
    }
  }

  void _pickColorAtPoint(Offset localPosition, Size boxSize) {
    final bytes = _photoBytes;
    final aspect = _photoAspectRatio;
    setState(() {
      _loupeLocal = localPosition;
      _loupeBoxSize = boxSize;
    });
    if (bytes == null || aspect == null) {
      setState(() => _tapDebugInfo = 'Tap diterima, tapi foto belum siap.');
      return;
    }

    final boxAspect = boxSize.width / boxSize.height;
    double renderedWidth, renderedHeight;
    if (aspect > boxAspect) {
      renderedWidth = boxSize.width;
      renderedHeight = boxSize.width / aspect;
    } else {
      renderedHeight = boxSize.height;
      renderedWidth = boxSize.height * aspect;
    }
    final offsetX = (boxSize.width - renderedWidth) / 2;
    final offsetY = (boxSize.height - renderedHeight) / 2;

    final dx = localPosition.dx - offsetX;
    final dy = localPosition.dy - offsetY;
    if (dx < 0 || dy < 0 || dx > renderedWidth || dy > renderedHeight) {
      setState(() => _tapDebugInfo = 'Tap diterima, tapi di luar area foto.');
      return;
    }

    final fx = dx / renderedWidth;
    final fy = dy / renderedHeight;
    final match = matchYarnColorAtPoint(bytes, fx, fy);
    if (match == null) {
      setState(() => _tapDebugInfo = 'Tap diterima, tapi foto gagal dibaca.');
      return;
    }
    setState(() {
      _colorName = match.name;
      _colorHex = match.hex;
      _tapDebugInfo = 'Tap diterima di (${fx.toStringAsFixed(2)}, '
          '${fy.toStringAsFixed(2)}) -> ${match.name} (${match.hex})';
    });
  }

  void _hideLoupe() => setState(() => _loupeLocal = null);

  Widget _buildLoupe() {
    final local = _loupeLocal!;
    final boxSize = _loupeBoxSize!;
    const loupeSize = 96.0;
    const zoom = 2.5;

    final left =
        (local.dx - loupeSize / 2).clamp(0.0, boxSize.width - loupeSize);
    // Selalu nempel di atas jari (bukan kadang di atas, kadang di bawah),
    // supaya posisinya terasa stabil; kalau kehabisan ruang di atas,
    // mentok di tepi atas kotak foto daripada lompat ke sisi lain.
    final top =
        (local.dy - loupeSize - 24).clamp(0.0, boxSize.height - loupeSize);

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          width: loupeSize,
          height: loupeSize,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [
              BoxShadow(color: Colors.black38, blurRadius: 8),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: loupeSize / 2 - local.dx * zoom,
                top: loupeSize / 2 - local.dy * zoom,
                child: SizedBox(
                  width: boxSize.width * zoom,
                  height: boxSize.height * zoom,
                  child: Image.file(
                    File(_photoPath!),
                    fit: BoxFit.contain,
                    width: boxSize.width * zoom,
                    height: boxSize.height * zoom,
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _hexToColor(_colorHex),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop({
      'name': _nameController.text.trim(),
      'color_name': _colorName,
      'color_hex': _colorHex,
      'meters_per_ball': int.parse(_metersController.text.trim()),
      'balls': _balls,
      'photo_path': _photoPath,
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
        physics: _pickingColor
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isEditing ? 'Ubah benang' : 'Tambah benang',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nama benang'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _metersController,
                decoration:
                    const InputDecoration(labelText: 'Meter per gulung'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  return (n == null || n <= 0) ? 'Isi angka > 0' : null;
                },
              ),
              const SizedBox(height: 20),
              ColorPickerField(
                colorName: _colorName,
                colorHex: _colorHex,
                onChanged: (name, hex) => setState(() {
                  _colorName = name;
                  _colorHex = hex;
                }),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _matchingPhoto ? null : _trackColorFromPhoto,
                icon: _matchingPhoto
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt_outlined),
                label: Text(
                  _photoPath == null
                      ? 'Lacak warna dari foto benang'
                      : 'Ganti foto pelacak warna',
                ),
              ),
              if (_photoPath != null) ...[
                const SizedBox(height: 8),
                const Text(
                  'Ketuk bagian benang pada foto untuk ambil warnanya.',
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        // Pakai Listener (pointer mentah), bukan
                        // GestureDetector.onPan*, supaya geser jari di sini
                        // tidak kalah rebutan gesture dengan scroll di lembar
                        // form (SingleChildScrollView) yang jadi induknya.
                        return Listener(
                          onPointerDown: (event) {
                            setState(() => _pickingColor = true);
                            _pickColorAtPoint(
                              event.localPosition,
                              constraints.biggest,
                            );
                          },
                          onPointerMove: (event) => _pickColorAtPoint(
                            event.localPosition,
                            constraints.biggest,
                          ),
                          onPointerUp: (_) {
                            setState(() => _pickingColor = false);
                            _hideLoupe();
                          },
                          onPointerCancel: (_) {
                            setState(() => _pickingColor = false);
                            _hideLoupe();
                          },
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Image.file(
                                File(_photoPath!),
                                fit: BoxFit.contain,
                                width: constraints.maxWidth,
                                height: constraints.maxHeight,
                              ),
                              if (_loupeLocal != null) _buildLoupe(),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (_tapDebugInfo != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _tapDebugInfo!,
                    style: const TextStyle(fontSize: 11, color: AppColors.teal),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Text('Jumlah gulung', style: Theme.of(context).textTheme.labelLarge),
                  const Spacer(),
                  IconButton.outlined(
                    onPressed: _balls > 0
                        ? () => setState(() => _balls--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '$_balls',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: () => setState(() => _balls++),
                    icon: const Icon(Icons.add),
                  ),
                ],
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

Color _hexToColor(String hex) =>
    Color(int.parse('FF${hex.substring(1)}', radix: 16));
