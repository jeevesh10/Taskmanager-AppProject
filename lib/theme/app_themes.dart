import 'package:flutter/material.dart';

class AppThemeSeed {
  const AppThemeSeed({
    required this.label,
    required this.seedColor,
    required this.icon,
  });

  final String label;
  final Color seedColor;
  final IconData icon;
}

class AppThemes {
  static const List<AppThemeSeed> seeds = <AppThemeSeed>[
    AppThemeSeed(
      label: 'Indigo',
      seedColor: Color(0xFF4F46E5),
      icon: Icons.auto_awesome_motion_outlined,
    ),
    AppThemeSeed(
      label: 'Teal',
      seedColor: Color(0xFF14B8A6),
      icon: Icons.water_drop_outlined,
    ),
    AppThemeSeed(
      label: 'Rose',
      seedColor: Color(0xFFF43F5E),
      icon: Icons.favorite_border_outlined,
    ),
    AppThemeSeed(
      label: 'Amber',
      seedColor: Color(0xFFF59E0B),
      icon: Icons.wb_sunny_outlined,
    ),
    AppThemeSeed(
      label: 'Slate',
      seedColor: Color(0xFF64748B),
      icon: Icons.spa_outlined,
    ),
  ];

  static ColorScheme _schemeFor(
    int seedIndex, {
    required Brightness brightness,
  }) {
    final seed = seeds[seedIndex.clamp(0, seeds.length - 1)];
    return ColorScheme.fromSeed(
      seedColor: seed.seedColor,
      brightness: brightness,
    );
  }

  static ThemeData light(int seedIndex) {
    final scheme = _schemeFor(seedIndex, brightness: Brightness.light);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 1,
        margin: EdgeInsets.zero,
        shadowColor: scheme.shadow.withOpacity(0.15),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withOpacity(0.55),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static ThemeData dark(int seedIndex) {
    final scheme = _schemeFor(seedIndex, brightness: Brightness.dark);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 1,
        margin: EdgeInsets.zero,
        shadowColor: scheme.shadow.withOpacity(0.35),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withOpacity(0.28),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
