import 'package:flutter/material.dart';

/// Colours from the app icon: deep navy gradient and bright cyan water.
abstract final class Brand {
  static const navyTop = Color(0xFF0A2E8A);
  static const navyBottom = Color(0xFF021036);
  static const cyan = Color(0xFF3FE0FF);
}

/// Palette "Fresh" (approved 2026-12-08): white, clean blue water, Inter.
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
  });

  final Color water;
  final Color waterLine;
  final Color ink;
  final Color muted;
  final Color chip;
  final Color onChip;
  final Color divider;

  static const light = RefillColors(
    water: Color(0xFFB5D4F4),
    waterLine: Color(0xFF378ADD),
    ink: Color(0xFF042C53),
    muted: Color(0xFF6E6D66),
    chip: Color(0xFFE6F1FB),
    onChip: Color(0xFF0C447C),
    divider: Color(0xFFF1EFE8),
  );

  static const dark = RefillColors(
    water: Color(0xFF2A78C4),
    waterLine: Color(0xFFB5D4F4),
    ink: Color(0xFFE6F1FB),
    muted: Color(0xFF9A988F),
    chip: Color(0xFF1B4F86),
    onChip: Color(0xFFE6F1FB),
    divider: Color(0xFF1F2B38),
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
  }) =>
      RefillColors(
        water: water ?? this.water,
        waterLine: waterLine ?? this.waterLine,
        ink: ink ?? this.ink,
        muted: muted ?? this.muted,
        chip: chip ?? this.chip,
        onChip: onChip ?? this.onChip,
        divider: divider ?? this.divider,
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
    );
  }
}

extension RefillThemeContext on BuildContext {
  RefillColors get colors => Theme.of(this).extension<RefillColors>()!;
}

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final c = light ? RefillColors.light : RefillColors.dark;
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF185FA5), brightness: brightness).copyWith(
    primary: light ? const Color(0xFF185FA5) : const Color(0xFF85B7EB),
    surface: light ? Colors.white : const Color(0xFF0E1621),
    onSurface: c.ink,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Inter',
    dividerColor: c.divider,
    extensions: [c],
  );
}
