import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';

/// Complete curated palette swatches + full interactive HSV color picker
/// with live hex input and readability preview.
Future<Color?> showColorPickerDialog({
  required BuildContext context,
  required String componentName,
  required Color initialColor,
}) {
  return showDialog<Color>(
    context: context,
    builder: (dialogContext) => _ColorPickerDialog(
      componentName: componentName,
      initialColor: initialColor,
    ),
  );
}

class _ColorPickerDialog extends StatefulWidget {
  final String componentName;
  final Color initialColor;

  const _ColorPickerDialog({
    required this.componentName,
    required this.initialColor,
  });

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late HSVColor _hsv;
  late TextEditingController _hexController;

  static const List<Color> _paletteSwatches = [
    // Deep & Accent tones
    Color(0xFF193B66),
    Color(0xFF2563EB),
    Color(0xFF0EA5E9),
    Color(0xFF0D9488),
    Color(0xFF176B55),
    Color(0xFF10B981),
    Color(0xFF6846A5),
    Color(0xFF7C3AED),
    Color(0xFFEC4899),
    Color(0xFFB34B63),
    Color(0xFFE11D48),
    Color(0xFFF97316),
    Color(0xFFB36A24),
    Color(0xFFF59E0B),
    Color(0xFF287F91),
    Color(0xFF3D78B8),
    Color(0xFF63A5F5),
    Color(0xFF8DB7F0),
    Color(0xFF20A477),
    Color(0xFF9875D1),
    // Light & Pastel surfaces
    Colors.white,
    Color(0xFFF8FAFC),
    Color(0xFFF3F6FA),
    Color(0xFFF2F7F4),
    Color(0xFFF6F3FA),
    Color(0xFFFFF7ED),
    Color(0xFFFDF2F8),
    Color(0xFFE9EEF5),
    // Dark & Graphite surfaces
    Color(0xFF0B1120),
    Color(0xFF101A2A),
    Color(0xFF161B22),
    Color(0xFF1B2A40),
    Color(0xFF1E293B),
    Color(0xFF252B36),
    Color(0xFF2B3545),
    Color(0xFF111827),
  ];

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
    _hexController = TextEditingController(
      text: _formatHex(widget.initialColor),
    );
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  String _formatHex(Color c) {
    final argb = c.toARGB32() & 0x00FFFFFF;
    return '#${argb.toRadixString(16).toUpperCase().padLeft(6, '0')}';
  }

  void _updateHsv(HSVColor next) {
    setState(() {
      _hsv = next;
      _hexController.text = _formatHex(next.toColor());
    });
  }

  void _onHexSubmitted(String raw) {
    final cleaned = raw.trim().replaceFirst('#', '').toUpperCase();
    if (cleaned.length == 6) {
      final parsed = int.tryParse(cleaned, radix: 16);
      if (parsed != null) {
        final color = Color(0xFF000000 | parsed);
        setState(() {
          _hsv = HSVColor.fromColor(color);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final selected = _hsv.toColor();
    final onSelected = selected.computeLuminance() > 0.45
        ? const Color(0xFF0F172A)
        : Colors.white;

    return AlertDialog(
      title: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: selected,
              shape: BoxShape.circle,
              border: Border.all(color: theme.colorScheme.outline),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.themeColorPickerTitle(widget.componentName),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 390,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 2D Saturation / Value Picker Canvas
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 165,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (ctx, box) {
                      void pick(Offset pos) {
                        final sat = (pos.dx / box.maxWidth).clamp(0.0, 1.0);
                        final val =
                            1.0 - (pos.dy / box.maxHeight).clamp(0.0, 1.0);
                        _updateHsv(_hsv.withSaturation(sat).withValue(val));
                      }

                      return GestureDetector(
                        onPanDown: (d) => pick(d.localPosition),
                        onPanUpdate: (d) => pick(d.localPosition),
                        child: CustomPaint(
                          painter: _SvSpectrumPainter(hsv: _hsv),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Hue Slider Bar
              SizedBox(
                height: 26,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (ctx, box) {
                    void pickHue(Offset pos) {
                      final hue =
                          ((pos.dx / box.maxWidth).clamp(0.0, 1.0)) * 360.0;
                      _updateHsv(_hsv.withHue(hue));
                    }

                    return GestureDetector(
                      onPanDown: (d) => pickHue(d.localPosition),
                      onPanUpdate: (d) => pickHue(d.localPosition),
                      child: CustomPaint(
                        painter: _HueSliderPainter(hue: _hsv.hue),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Hex Input + Live Contrast Badge
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _hexController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: l10n.themeColorPickerHexLabel,
                        hintText: '#193B66',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: _onHexSubmitted,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: selected,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: Text(
                      l10n.themeColorPickerSample,
                      style: TextStyle(
                        color: onSelected,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                l10n.themeColorPickerQuickPalette,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _paletteSwatches.map((swatch) {
                  final isMatch = swatch.toARGB32() == selected.toARGB32();
                  return InkWell(
                    onTap: () => _updateHsv(HSVColor.fromColor(swatch)),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: swatch,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isMatch
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline.withValues(
                                  alpha: 0.55,
                                ),
                          width: isMatch ? 2.6 : 1,
                        ),
                      ),
                      child: isMatch
                          ? Icon(
                              Icons.check,
                              size: 14,
                              color: swatch.computeLuminance() > 0.5
                                  ? Colors.black
                                  : Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, selected),
          child: Text(l10n.themeColorPickerApply),
        ),
      ],
    );
  }
}

class _SvSpectrumPainter extends CustomPainter {
  final HSVColor hsv;

  const _SvSpectrumPainter({required this.hsv});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final hueColor = HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor();

    final satGrad = LinearGradient(colors: [Colors.white, hueColor])
        .createShader(rect);
    canvas.drawRect(rect, Paint()..shader = satGrad);

    const valGradColors = [Colors.transparent, Colors.black];
    final valGrad = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: valGradColors,
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = valGrad);

    final thumbPos = Offset(
      hsv.saturation * size.width,
      (1.0 - hsv.value) * size.height,
    );
    canvas.drawCircle(
      thumbPos,
      8,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawCircle(
      thumbPos,
      6,
      Paint()
        ..color = Colors.black54
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _SvSpectrumPainter oldDelegate) =>
      oldDelegate.hsv != hsv;
}

class _HueSliderPainter extends CustomPainter {
  final double hue;

  const _HueSliderPainter({required this.hue});

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(13),
    );
    final colors = [
      for (var i = 0; i <= 6; i++)
        HSVColor.fromAHSV(1, (i * 60.0) % 360.0, 1, 1).toColor(),
    ];
    final shader = LinearGradient(colors: colors)
        .createShader(Offset.zero & size);
    canvas.drawRRect(rrect, Paint()..shader = shader);

    final x = (hue / 360.0).clamp(0.0, 1.0) * size.width;
    final thumbCenter = Offset(x, size.height / 2);
    canvas.drawCircle(thumbCenter, 10, Paint()..color = Colors.white);
    canvas.drawCircle(
      thumbCenter,
      7,
      Paint()..color = HSVColor.fromAHSV(1, hue, 1, 1).toColor(),
    );
  }

  @override
  bool shouldRepaint(covariant _HueSliderPainter oldDelegate) =>
      oldDelegate.hue != hue;
}
