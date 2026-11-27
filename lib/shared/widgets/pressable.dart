import 'package:flutter/widgets.dart';

/// Tap target that dims slightly while pressed (Crescendo's replacement for ink ripples).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress, this.semanticLabel});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (widget.onTap != null && _down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedOpacity(
        opacity: _down ? 0.72 : 1,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
    if (widget.semanticLabel == null) return child;
    return Semantics(button: true, label: widget.semanticLabel, excludeSemantics: true, child: child);
  }
}
