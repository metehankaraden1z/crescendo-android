import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../format.dart';
import 'pressable.dart';

/// Five stars with half-star steps. [value] is 1–10 (null = not rated). Empty stars are outlines in
/// `starEmpty` (visible at 3.6:1), filled stars are sticker orange.
///
/// Interactive when [onChanged] is set: tap or drag across to pick a score (the preview is a lighter
/// orange). The hit area is always at least 44px tall.
class Stars extends StatefulWidget {
  const Stars({super.key, required this.value, this.size = 22, this.onChanged, this.label = 'Your rating'});

  final num? value;
  final double size;
  final ValueChanged<int>? onChanged;
  final String label;

  @override
  State<Stars> createState() => _StarsState();
}

class _StarsState extends State<Stars> {
  int? _preview;

  double get _width => widget.size * 5;

  int _valueAt(double dx) => ((dx / _width) * 10).ceil().clamp(1, 10);

  void _setPreview(double dx) {
    final value = _valueAt(dx);
    if (value != _preview) {
      HapticFeedback.selectionClick();
      setState(() => _preview = value);
    }
  }

  void _commit() {
    final value = _preview;
    setState(() => _preview = null);
    if (value != null) widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final shown = (_preview ?? widget.value ?? 0).toDouble();
    final stars = CustomPaint(
      size: Size(_width, widget.size),
      painter: _StarsPainter(fraction: shown / 10, preview: _preview != null),
    );
    if (widget.onChanged == null) {
      return Semantics(
        label: widget.value == null ? 'No rating' : '${fmtScore(widget.value)} out of 5 stars',
        child: ExcludeSemantics(child: stars),
      );
    }

    final current = widget.value?.round() ?? 0;
    final pad = math.max(0.0, (CrSpace.target - widget.size) / 2);
    return Semantics(
      slider: true,
      label: widget.label,
      value: current == 0 ? 'Not rated' : '${fmtScore(current)} out of 5 stars',
      increasedValue: '${fmtScore(math.min(10, current + 1))} out of 5 stars',
      decreasedValue: '${fmtScore(math.max(1, current - 1))} out of 5 stars',
      onIncrease: () => widget.onChanged!(math.min(10, current + 1)),
      onDecrease: () => widget.onChanged!(math.max(1, current - 1)),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _setPreview(d.localPosition.dx),
          onTapUp: (_) => _commit(),
          onTapCancel: () => setState(() => _preview = null),
          onHorizontalDragStart: (d) => _setPreview(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => _setPreview(d.localPosition.dx),
          onHorizontalDragEnd: (_) => _commit(),
          child: Padding(padding: EdgeInsets.symmetric(vertical: pad), child: stars),
        ),
      ),
    );
  }
}

class _StarsPainter extends CustomPainter {
  const _StarsPainter({required this.fraction, required this.preview});

  final double fraction;
  final bool preview;

  Path _star(Offset c, double r) {
    final path = Path();
    for (var k = 0; k < 10; k++) {
      final radius = k.isEven ? r : r * 0.47;
      final a = -math.pi / 2 + k * math.pi / 5;
      final p = c + Offset(math.cos(a) * radius, math.sin(a) * radius);
      k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 5;
    final all = Path();
    for (var i = 0; i < 5; i++) {
      all.addPath(_star(Offset(cell * i + cell / 2, size.height / 2 + cell * 0.03), cell * 0.46), Offset.zero);
    }
    canvas.drawPath(
      all,
      Paint()
        ..color = CrColors.starEmpty
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, size.height * 0.07)
        ..strokeJoin = StrokeJoin.round,
    );
    if (fraction <= 0) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * fraction, size.height));
    canvas.drawPath(all, Paint()..color = preview ? CrColors.sticker2 : CrColors.sticker);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StarsPainter old) => old.fraction != fraction || old.preview != preview;
}

/// Stars + the score as a number + a clear button (the web's .rating-line).
class RatingLine extends StatelessWidget {
  const RatingLine({super.key, required this.value, required this.onChanged, this.size = 22, this.label = 'Your rating'});

  final int? value;
  final ValueChanged<int?> onChanged; // null clears
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stars(value: value, size: size, onChanged: onChanged, label: label),
        const SizedBox(width: 8),
        SizedBox(
          width: 34,
          child: Text(
            value == null ? '—' : fmtScore(value),
            style: value == null
                ? CrText.ui(size: 15, color: CrColors.muted)
                : CrText.number(size: 15, weight: FontWeight.w800),
          ),
        ),
        if (value != null)
          Pressable(
            onTap: () => onChanged(null),
            semanticLabel: 'Clear rating',
            child: const SizedBox(
              width: CrSpace.target,
              height: CrSpace.target,
              child: Icon(Icons.close_rounded, size: 18, color: CrColors.muted),
            ),
          )
        else
          const SizedBox(width: CrSpace.target),
      ],
    );
  }
}

/// Read-only small stars with the score beside them (feeds, reviews, top songs).
class ScoreLine extends StatelessWidget {
  const ScoreLine({super.key, required this.value, this.size = 14, this.precise});

  final num value; // 1–10, rounded for the stars
  final double size;
  final num? precise; // shown as the number when set (e.g. an average)

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stars(value: value.round(), size: size),
        const SizedBox(width: 6),
        Text(fmtScore(precise ?? value), style: CrText.number(size: 14, weight: FontWeight.w800)),
      ],
    );
  }
}
