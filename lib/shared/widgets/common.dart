import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import 'buttons.dart';

/// A neutral round initial (colour is kept for scores).
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.size = 36});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: CrColors.surface3, shape: BoxShape.circle),
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: CrText.ui(size: size * 0.42, weight: FontWeight.w800, height: 1),
        ),
      ),
    );
  }
}

/// A plain section heading with the shelf edge (2px card-stock rule) under it; no eyebrow labels.
class SectionHead extends StatelessWidget {
  const SectionHead(this.title, {super.key, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: CrColors.text, width: 2))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Semantics(header: true, child: Text(title, style: CrText.section()))),
          if (trailing != null) Text(trailing!, style: CrText.ui(size: 14, color: CrColors.muted)),
        ],
      ),
    );
  }
}

/// Page section with the web's vertical rhythm.
class Section extends StatelessWidget {
  const Section({super.key, required this.child, this.top = CrSpace.section, this.bottom = 0});

  final Widget child;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(CrSpace.page, top, CrSpace.page, bottom),
        child: child,
      );
}

/// Small shelf-coloured label (genres).
class Chip2 extends StatelessWidget {
  const Chip2(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: CrColors.surface2, borderRadius: BorderRadius.circular(CrRadius.control)),
      child: Align(
        widthFactor: 1,
        child: Text(label, style: CrText.ui(size: 13, weight: FontWeight.w600, color: CrColors.text2, height: 1.2)),
      ),
    );
  }
}

/// Grey box for "nothing here yet".
class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(CrSpace.xl),
      decoration: BoxDecoration(color: CrColors.surface, borderRadius: BorderRadius.circular(CrRadius.control)),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center, style: CrText.ui(size: 15, color: CrColors.text2)),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

/// Orange equaliser bars: the loading indicator (steady under reduced motion).
class EqLoader extends StatefulWidget {
  const EqLoader({super.key, this.label, this.small = false});

  final String? label;
  final bool small;

  @override
  State<EqLoader> createState() => _EqLoaderState();
}

class _EqLoaderState extends State<EqLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 0.3;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.small ? 14.0 : 32.0;
    final bars = AnimatedBuilder(
      animation: _c,
      builder: (context, _) => SizedBox(
        height: h,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < (widget.small ? 3 : 5); i++)
              Container(
                width: widget.small ? 3 : 6,
                height: h * (0.2 + 0.8 * (0.5 + 0.5 * math.sin(_c.value * 2 * math.pi - i * 1.25))),
                margin: EdgeInsets.symmetric(horizontal: widget.small ? 1.5 : 2.5),
                decoration: BoxDecoration(color: CrColors.sticker, borderRadius: BorderRadius.circular(2)),
              ),
          ],
        ),
      ),
    );
    if (widget.small) return ExcludeSemantics(child: bars);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 100, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: bars),
            const SizedBox(height: 18),
            Text(widget.label ?? 'Loading…', textAlign: TextAlign.center, style: CrText.ui(size: 15, color: CrColors.text2)),
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 100, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Hit a wrong note.', textAlign: TextAlign.center, style: CrText.ui(size: 24, weight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center, style: CrText.ui(size: 15, color: CrColors.muted)),
            const SizedBox(height: 18),
            CrButton.ghost(label: 'Try again', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

/// Brief message at the bottom; with [actionLabel] it carries a button (Undo) and stays 6 seconds.
void showToast(BuildContext context, String message, {bool error = false, String? actionLabel, VoidCallback? onAction}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message, style: CrText.ui(size: 14, weight: FontWeight.w600, color: error ? const Color(0xFFFFD4CC) : CrColors.text)),
      backgroundColor: CrColors.surface3,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CrRadius.control),
        side: BorderSide(color: error ? CrColors.danger : CrColors.line2),
      ),
      action: actionLabel == null
          ? null
          : SnackBarAction(label: actionLabel, textColor: CrColors.sticker, onPressed: onAction ?? () {}),
      duration: Duration(seconds: actionLabel == null ? 3 : 6),
    ));
}

/// Thin progress bar (rated / total).
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: CrColors.surface3),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fraction.clamp(0, 1),
              child: const ColoredBox(color: CrColors.sticker),
            ),
          ],
        ),
      ),
    );
  }
}

/// The record mark: a card-stock disc with an orange centre label (the web's logo).
class RecordMark extends StatelessWidget {
  const RecordMark({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _RecordPainter()));
}

class _RecordPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final u = size.width / 26;
    canvas.drawCircle(c, 12 * u, Paint()..color = CrColors.text);
    canvas.drawCircle(c, 8.5 * u, Paint()..color = const Color(0x2E121110)..style = PaintingStyle.stroke..strokeWidth = u);
    canvas.drawCircle(c, 4.6 * u, Paint()..color = CrColors.sticker);
    canvas.drawCircle(c, 1.3 * u, Paint()..color = CrColors.onSticker);
  }

  @override
  bool shouldRepaint(_RecordPainter oldDelegate) => false;
}

/// The wordmark: record + CRESCENDO in signage.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Crescendo',
      header: true,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RecordMark(size: size * 1.1),
            const SizedBox(width: 10),
            Text('CRESCENDO', style: CrText.signage(size, color: CrColors.text).copyWith(letterSpacing: size * 0.02)),
          ],
        ),
      ),
    );
  }
}
