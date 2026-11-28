import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'tokens.dart';
import 'typography.dart';

abstract final class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: CrColors.sticker,
      onPrimary: CrColors.onSticker,
      secondary: CrColors.sticker2,
      onSecondary: CrColors.onSticker,
      surface: CrColors.surface,
      onSurface: CrColors.text,
      error: CrColors.danger,
      onError: CrColors.onSticker,
      outline: CrColors.line3,
      outlineVariant: CrColors.line,
    );

    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(CrRadius.control),
          borderSide: BorderSide(color: color),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: CrColors.bg,
      canvasColor: CrColors.bg,
      dividerColor: CrColors.line,
      textTheme: CrText.textTheme,
      // No ink ripples: each Crescendo control styles its own pressed state.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: CrColors.sticker,
        selectionColor: Color(0x66FF6A2B),
        selectionHandleColor: CrColors.sticker,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CrColors.surface,
        hintStyle: CrText.ui(color: CrColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        enabledBorder: border(CrColors.line3),
        border: border(CrColors.line3),
        focusedBorder: border(CrColors.sticker),
        errorBorder: border(CrColors.danger),
        focusedErrorBorder: border(CrColors.danger),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: CrColors.surface,
        modalBackgroundColor: CrColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CrescendoPageTransitionsBuilder(),
        TargetPlatform.iOS: CrescendoPageTransitionsBuilder(),
      }),
    );
  }
}
