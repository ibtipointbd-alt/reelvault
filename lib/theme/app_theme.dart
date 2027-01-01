import 'package:material_ui/material_ui.dart';

enum BrandPreset {
  forestGreen,
  wineMaroon,
  minimalObsidian,
}

extension BrandPresetMeta on BrandPreset {
  String get label {
    switch (this) {
      case BrandPreset.forestGreen:
        return 'Forest Green';
      case BrandPreset.wineMaroon:
        return 'Wine Maroon';
      case BrandPreset.minimalObsidian:
        return 'Minimal Obsidian';
    }
  }

  Color get seed {
    switch (this) {
      case BrandPreset.forestGreen:
        return const Color(0xFF1F4E3D);
      case BrandPreset.wineMaroon:
        return const Color(0xFF7A1C24);
      case BrandPreset.minimalObsidian:
        return const Color(0xFF18181B);
    }
  }

  static BrandPreset fromName(String? value) {
    for (final preset in BrandPreset.values) {
      if (preset.name == value) {
        return preset;
      }
    }
    return BrandPreset.forestGreen;
  }
}

class AppTheme {
  static ThemeData build({
    required BrandPreset preset,
    required Brightness brightness,
    double roundness = 18,
  }) {
    final isLight = brightness == Brightness.light;
    final seed = preset.seed;
    final generated = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );

    final scheme = generated.copyWith(
      primary: isLight ? seed : generated.primary,
      onPrimary: isLight ? Colors.white : generated.onPrimary,
      surface: isLight ? Colors.white : const Color(0xFF181A1F),
      surfaceContainerHighest:
          isLight ? const Color(0xFFEFECE6) : const Color(0xFF22252C),
      onSurface: isLight ? const Color(0xFF18181B) : const Color(0xFFF4F4F5),
      onSurfaceVariant:
          isLight ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isLight ? const Color(0xFFF7F5F2) : const Color(0xFF0E0F11),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(roundness),
          side: BorderSide(
            color: isLight
                ? const Color(0x1418181B)
                : const Color(0x1AFFFFFF),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(roundness),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(roundness),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(roundness),
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(roundness.clamp(12, 26)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
