import 'package:flutter/widgets.dart';

/// Crescendo's record-store palette. Same values as the custom properties in the web app's app.css
/// (see DESIGN.md in crescendo-web): vinyl-black ground, warm shelf surfaces, card-stock text and one
/// sticker orange that is only used for scores, filled stars, the primary action and the current selection.
abstract final class CrColors {
  static const bg = Color(0xFF121110);
  static const bg2 = Color(0xFF171614);
  static const surface = Color(0xFF1C1A17);
  static const surface2 = Color(0xFF26231F);
  static const surface3 = Color(0xFF312D28);
  static const line = Color(0xFF2C2924); // rules
  static const line2 = Color(0xFF403B34); // rules, button outlines
  static const line3 = Color(0xFF6B645B); // input borders (3:1)
  static const text = Color(0xFFF2EFE8);
  static const text2 = Color(0xFFCFC9BE);
  static const muted = Color(0xFFA39C90);
  static const sticker = Color(0xFFFF6A2B);
  static const sticker2 = Color(0xFFFF8A57); // pressed / preview
  static const onSticker = Color(0xFF121110);
  static const starEmpty = Color(0xFF77706A);
  static const danger = Color(0xFFFF7A66);
}

abstract final class CrRadius {
  static const control = 6.0; // buttons, inputs, chips
}

abstract final class CrSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const section = 40.0;

  /// Page side padding on phones (web: 16px under 640px).
  static const page = 16.0;

  /// Minimum touch target.
  static const target = 44.0;
}
