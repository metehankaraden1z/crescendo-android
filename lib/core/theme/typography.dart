import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

/// Two faces with a hard split, as on the web:
/// - Anton is shop signage: big headlines and album, artist, profile and track titles, always uppercase.
/// - Everything you operate or read uses the platform's UI face (Roboto on Android, SF on iOS),
///   which is what the web's `system-ui` resolves to on those phones.
abstract final class CrText {
  /// Signage. Pass text already uppercased (use [upper]).
  static TextStyle signage(double size, {Color color = CrColors.text}) =>
      GoogleFonts.anton(fontSize: size, color: color, height: 0.98, letterSpacing: 0.005 * size);

  static String upper(String s) => s.toUpperCase();

  static TextStyle ui({
    double size = 16,
    FontWeight weight = FontWeight.w400,
    Color color = CrColors.text,
    double height = 1.45,
  }) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color, height: height);

  /// Section heading under which a 2px rule runs (the shelf edge).
  static TextStyle section() => ui(size: 21, weight: FontWeight.w800, height: 1.15);

  /// Numbers that line up in columns.
  static TextStyle number({double size = 15, FontWeight weight = FontWeight.w700, Color color = CrColors.text}) =>
      ui(size: size, weight: weight, color: color, height: 1.2)
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextTheme get textTheme => TextTheme(
        titleLarge: ui(size: 20, weight: FontWeight.w700),
        titleMedium: ui(size: 17, weight: FontWeight.w700),
        bodyLarge: ui(size: 16),
        bodyMedium: ui(size: 15, color: CrColors.text2),
        bodySmall: ui(size: 13, color: CrColors.muted),
        labelLarge: ui(size: 15, weight: FontWeight.w700),
      );
}
