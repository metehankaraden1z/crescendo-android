import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import 'pressable.dart';

enum CrButtonKind { primary, ghost, quiet, danger }

/// The web's .btn family: primary (sticker orange), ghost (outlined), quiet (filled shelf), danger.
/// At least 44px tall; [large] is 52px.
class CrButton extends StatelessWidget {
  const CrButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = CrButtonKind.primary,
    this.icon,
    this.large = false,
    this.expand = false,
    this.busy = false,
    this.selected = false,
  });

  const CrButton.ghost({super.key, required this.label, required this.onPressed, this.icon, this.large = false, this.expand = false, this.busy = false, this.selected = false})
      : kind = CrButtonKind.ghost;

  const CrButton.quiet({super.key, required this.label, required this.onPressed, this.icon, this.large = false, this.expand = false, this.busy = false, this.selected = false})
      : kind = CrButtonKind.quiet;

  final String label;
  final VoidCallback? onPressed;
  final CrButtonKind kind;
  final IconData? icon;
  final bool large;
  final bool expand;
  final bool busy;

  /// Ghost buttons that are switched on (Listen later, Following): orange outline.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final (Color bg, Color fg, Color border) = switch (kind) {
      CrButtonKind.primary => (CrColors.sticker, CrColors.onSticker, CrColors.sticker),
      CrButtonKind.ghost => (selected ? CrColors.surface2 : Colors.transparent, CrColors.text, selected ? CrColors.sticker : CrColors.line2),
      CrButtonKind.quiet => (CrColors.surface2, CrColors.text, CrColors.surface2),
      CrButtonKind.danger => (Colors.transparent, CrColors.danger, CrColors.danger),
    };
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        else if (icon != null)
          Icon(icon, size: 18, color: fg),
        if (busy || icon != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: CrText.ui(size: large ? 16 : 15, weight: FontWeight.w700, color: fg, height: 1.2),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: Opacity(
        opacity: enabled || busy ? 1 : 0.5,
        child: Pressable(
          onTap: enabled ? onPressed : null,
          child: Container(
            constraints: BoxConstraints(minHeight: large ? 52 : CrSpace.target),
            padding: EdgeInsets.symmetric(horizontal: large ? 22 : 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(CrRadius.control),
              border: Border.all(color: border),
            ),
            child: ExcludeSemantics(child: content),
          ),
        ),
      ),
    );
  }
}

/// Underlined text action (the web's .my-stats links and "Try Blonde" suggestions).
class TextLink extends StatelessWidget {
  const TextLink({super.key, required this.label, required this.onTap, this.size = 15, this.accent = false});

  final String label;
  final VoidCallback onTap;
  final double size;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: CrSpace.target),
        child: Align(
          widthFactor: 1,
          child: Text(
            label,
            style: CrText.ui(size: size, weight: FontWeight.w600, color: CrColors.text).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: accent ? CrColors.sticker : CrColors.line3,
              decorationThickness: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// A square 44px icon button with an outline (close, back).
class CrIconButton extends StatelessWidget {
  const CrIconButton({super.key, required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onPressed,
      semanticLabel: label,
      child: Container(
        width: CrSpace.target,
        height: CrSpace.target,
        decoration: BoxDecoration(
          color: CrColors.surface,
          borderRadius: BorderRadius.circular(CrRadius.control),
          border: Border.all(color: CrColors.line2),
        ),
        child: Icon(icon, size: 20, color: CrColors.text),
      ),
    );
  }
}
