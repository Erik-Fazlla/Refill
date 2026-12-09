import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colours from the app icon: deep navy gradient and bright cyan water.
abstract final class Brand {
  static const navyTop = Color(0xFF0A2E8A);
  static const navyBottom = Color(0xFF021036);
  static const cyan = Color(0xFF3FE0FF);
  static const deepWater = Color(0xFF1466E0);
}

/// App palette built on the icon's navy and cyan. Dark mode is navy night;
/// light mode is pale blue with navy ink.
@immutable
class RefillColors extends ThemeExtension<RefillColors> {
  const RefillColors({
    required this.water,
    required this.waterLine,
    required this.ink,
    required this.muted,
    required this.chip,
    required this.onChip,
    required this.divider,
    required this.card,
    required this.accent,
  });

  final Color water;
  final Color waterLine;
  final Color ink;
  final Color muted;
  final Color chip;
  final Color onChip;
  final Color divider;

  /// Raised surfaces: cards, sheets, the navigation bar.
  final Color card;

  /// Highlights: the next checkpoint, selected states, the goal line.
  final Color accent;

  static const light = RefillColors(
    water: Color(0xFF7FD4F5),
    waterLine: Color(0xFF0A6FD6),
    ink: Color(0xFF0A1F4D),
    muted: Color(0xFF5E6B85),
    chip: Color(0xFFE3F0FF),
    onChip: Color(0xFF0A2E8A),
    divider: Color(0xFFE3EAF5),
    card: Colors.white,
    accent: Color(0xFF0A6FD6),
  );

  static const dark = RefillColors(
    water: Color(0xFF1E8CF0),
    waterLine: Brand.cyan,
    ink: Color(0xFFEAF4FF),
    muted: Color(0xFF8FA3C7),
    chip: Color(0xFF13285A),
    onChip: Color(0xFFCFEFFF),
    divider: Color(0xFF1A2A52),
    card: Color(0xFF0B1838),
    accent: Brand.cyan,
  );

  @override
  RefillColors copyWith({
    Color? water,
    Color? waterLine,
    Color? ink,
    Color? muted,
    Color? chip,
    Color? onChip,
    Color? divider,
    Color? card,
    Color? accent,
  }) => RefillColors(
    water: water ?? this.water,
    waterLine: waterLine ?? this.waterLine,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    chip: chip ?? this.chip,
    onChip: onChip ?? this.onChip,
    divider: divider ?? this.divider,
    card: card ?? this.card,
    accent: accent ?? this.accent,
  );

  @override
  RefillColors lerp(RefillColors? other, double t) {
    if (other == null) return this;
    return RefillColors(
      water: Color.lerp(water, other.water, t)!,
      waterLine: Color.lerp(waterLine, other.waterLine, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      chip: Color.lerp(chip, other.chip, t)!,
      onChip: Color.lerp(onChip, other.onChip, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      card: Color.lerp(card, other.card, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }
}

extension RefillThemeContext on BuildContext {
  RefillColors get colors => Theme.of(this).extension<RefillColors>()!;
}

/// Transparent system bars so the app runs edge to edge, with icons that
/// read on the current background.
SystemUiOverlayStyle systemBarsFor(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
  );
}

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final c = light ? RefillColors.light : RefillColors.dark;
  final background = light ? const Color(0xFFF3F7FD) : const Color(0xFF050D24);
  final scheme = ColorScheme.fromSeed(seedColor: Brand.navyTop, brightness: brightness).copyWith(
    primary: light ? Brand.navyTop : Brand.cyan,
    onPrimary: light ? Colors.white : Brand.navyBottom,
    secondaryContainer: c.chip,
    onSecondaryContainer: c.onChip,
    surface: background,
    onSurface: c.ink,
    onSurfaceVariant: c.muted,
    surfaceContainerLow: c.card,
    surfaceContainer: c.card,
    surfaceContainerHigh: c.card,
    outline: c.divider,
    outlineVariant: c.divider,
  );
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    fontFamily: 'Inter',
    dividerColor: c.divider,
    extensions: [c],
    cardTheme: CardThemeData(
      color: c.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: c.divider),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.waterLine,
      textColor: c.ink,
      subtitleTextStyle: TextStyle(color: c.muted, fontSize: 13, fontFamily: 'Inter'),
      leadingAndTrailingTextStyle: TextStyle(color: c.muted, fontSize: 14, fontFamily: 'Inter'),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.accent.withValues(alpha: light ? 0.14 : 0.18),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? c.accent : c.muted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          color: s.contains(WidgetState.selected) ? c.ink : c.muted,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: rounded,
        minimumSize: const Size(0, 52),
        textStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: rounded,
        side: BorderSide(color: c.divider),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.chip.withValues(alpha: 0.5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c.accent, width: 1.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.chip,
      selectedColor: c.accent.withValues(alpha: 0.25),
      labelStyle: TextStyle(color: c.onChip, fontFamily: 'Inter'),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(BorderSide(color: c.divider)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent.withValues(alpha: 0.18) : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.ink : c.muted),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.primary : null),
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.onPrimary : null),
    ),
  );
}

/// Small grey label above a group of settings or a card.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(color: context.colors.muted, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.1),
    ),
  );
}

/// A rounded card holding a group of list tiles.
class TileGroup extends StatelessWidget {
  const TileGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: context.colors.divider),
          children[i],
        ],
      ],
    ),
  );
}
