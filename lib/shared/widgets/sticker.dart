import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../format.dart';

/// The price sticker: a round orange label with a black score, slightly rotated.
/// [mine] marks a profile owner's own score with a black inner ring (still orange: one score colour).
/// [slap] plays the 180ms scale-in used when you have just given the score.
class ScoreSticker extends StatelessWidget {
  const ScoreSticker({
    super.key,
    required this.value,
    this.size = 44,
    this.mine = false,
    this.slap = false,
    this.rotate = true,
    this.semanticLabel,
  });

  final num value; // 1–10
  final double size;
  final bool mine;
  final bool slap;
  final bool rotate;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final label = semanticLabel ?? (mine ? 'Their score ${fmtScore(value)} of 5' : 'Average ${fmtScore(value)} of 5');
    Widget disc = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: CrColors.sticker,
        shape: BoxShape.circle,
        border: mine ? Border.all(color: CrColors.onSticker, width: 2) : null,
      ),
      child: Text(
        fmtScore(value),
        style: CrText.number(size: size * 0.32, weight: FontWeight.w800, color: CrColors.onSticker)
            .copyWith(letterSpacing: -0.3),
      ),
    );
    if (rotate) disc = Transform.rotate(angle: -9 * math.pi / 180, child: disc);
    if (slap) {
      disc = TweenAnimationBuilder<double>(
        key: ValueKey('slap-$value'),
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180),
        curve: const Cubic(0.2, 0.9, 0.3, 1.2),
        builder: (context, t, child) =>
            Opacity(opacity: t.clamp(0, 1), child: Transform.scale(scale: 1.35 - 0.35 * t, child: child)),
        child: disc,
      );
    }
    return Semantics(label: label, image: true, child: ExcludeSemantics(child: disc));
  }
}
