import 'package:material_ui/material_ui.dart';

import '../../../data/seed/color_presets.dart';

/// Pemilih warna: grid 23 pilihan bawaan plus satu opsi "Warna bebas"
/// yang menerima kode hex manual.
class ColorPickerField extends StatefulWidget {
  const ColorPickerField({
    super.key,
    required this.colorName,
    required this.colorHex,
    required this.onChanged,
  });

  final String colorName;
  final String colorHex;
  final void Function(String name, String hex) onChanged;

  @override
  State<ColorPickerField> createState() => _ColorPickerFieldState();
}

class _ColorPickerFieldState extends State<ColorPickerField> {
  bool _forceCustom = false;
  late final _customNameController =
      TextEditingController(text: _isCustom ? widget.colorName : '');
  late final _customHexController =
      TextEditingController(text: _isCustom ? widget.colorHex : '');

  static bool _isPreset(String hex) => colorPresets.any((p) => p.hex == hex);

  bool get _isCustom => _forceCustom || !_isPreset(widget.colorHex);

  @override
  void didUpdateWidget(covariant ColorPickerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.colorHex == oldWidget.colorHex) return;
    if (_isPreset(widget.colorHex)) {
      _forceCustom = false;
    } else {
      // Warna custom datang dari luar (mis. tap pada foto): tampilkan di
      // kolom custom supaya terlihat, bukan cuma tersimpan diam-diam.
      _forceCustom = true;
      _customNameController.text = widget.colorName;
      _customHexController.text = widget.colorHex;
    }
  }

  @override
  void dispose() {
    _customNameController.dispose();
    _customHexController.dispose();
    super.dispose();
  }

  void _pickPreset(ColorPreset preset) {
    setState(() => _forceCustom = false);
    widget.onChanged(preset.name, preset.hex);
  }

  void _pickCustom() {
    setState(() => _forceCustom = true);
    _emitCustom();
  }

  void _emitCustom() {
    final hex = _customHexController.text.trim();
    if (RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) {
      widget.onChanged(
        _customNameController.text.trim().isEmpty
            ? 'Warna bebas'
            : _customNameController.text.trim(),
        hex.toUpperCase(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Warna', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ...colorPresets.map((preset) {
              final selected = !_isCustom && widget.colorHex == preset.hex;
              return _Swatch(
                color: _hexToColor(preset.hex),
                selected: selected,
                tooltip: preset.name,
                onTap: () => _pickPreset(preset),
              );
            }),
            _Swatch(
              color: theme.colorScheme.surfaceContainerHighest,
              selected: _isCustom,
              tooltip: 'Warna bebas',
              icon: Icons.colorize,
              onTap: _pickCustom,
            ),
          ],
        ),
        if (_isCustom) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama warna',
                    isDense: true,
                  ),
                  onChanged: (_) => _emitCustom(),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 120,
                child: TextField(
                  controller: _customHexController,
                  decoration: const InputDecoration(
                    labelText: '#RRGGBB',
                    isDense: true,
                  ),
                  onChanged: (_) => _emitCustom(),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.tooltip,
    required this.onTap,
    this.icon,
  });

  final Color color;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final needsBorder = color.computeLuminance() > 0.85;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : needsBorder
                      ? theme.colorScheme.outlineVariant
                      : Colors.transparent,
              width: selected ? 3 : 1,
            ),
          ),
          child: icon != null
              ? Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant)
              : null,
        ),
      ),
    );
  }
}

Color _hexToColor(String hex) =>
    Color(int.parse('FF${hex.substring(1)}', radix: 16));
