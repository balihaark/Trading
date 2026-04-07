import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ── Trading-specific semantic color keys ────────────────────
// Access via Theme.of(context).extension<AppColors>()
class AppColors extends ThemeExtension<AppColors> {
  final Color profit;
  final Color loss;
  final Color cardBg;
  final Color surfaceHigh;
  final Color accent;
  final Color accentSecondary;
  final Color textMuted;
  final Color border;

  const AppColors({
    required this.profit,
    required this.loss,
    required this.cardBg,
    required this.surfaceHigh,
    required this.accent,
    required this.accentSecondary,
    required this.textMuted,
    required this.border,
  });

  @override
  AppColors copyWith({
    Color? profit, Color? loss, Color? cardBg, Color? surfaceHigh,
    Color? accent, Color? accentSecondary, Color? textMuted, Color? border,
  }) {
    return AppColors(
      profit: profit ?? this.profit,
      loss: loss ?? this.loss,
      cardBg: cardBg ?? this.cardBg,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      accent: accent ?? this.accent,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      profit: Color.lerp(profit, other.profit, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

// Convenience extension on BuildContext
extension AppColorsX on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppTheme._darkColors;
}

class AppTheme {
  AppTheme._();

  // ── Shared accent seeds ──────────────────────────────────
  static const Color _kPrimary = Color(0xFF00D1FF);
  static const Color _kSecondary = Color(0xFF00FFA3);

  // ── Dark palette ─────────────────────────────────────────
  static const AppColors _darkColors = AppColors(
    profit: Color(0xFF00FFA3),
    loss: Color(0xFFFF4D4D),
    cardBg: Color(0xFF1A1A1A),
    surfaceHigh: Color(0xFF1E1E1E),
    accent: _kPrimary,
    accentSecondary: _kSecondary,
    textMuted: Color(0xFF8A8A8A),
    border: Color(0xFF2A2A2A),
  );

  // ── Light palette ────────────────────────────────────────
  static const AppColors _lightColors = AppColors(
    profit: Color(0xFF00875A),
    loss: Color(0xFFDE350B),
    cardBg: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFF0F4F8),
    accent: Color(0xFF006EBF),
    accentSecondary: Color(0xFF00875A),
    textMuted: Color(0xFF5E6C84),
    border: Color(0xFFDFE1E6),
  );

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0A0A0A),
      colorScheme: ColorScheme.fromSeed(
        seedColor: _kPrimary,
        brightness: Brightness.dark,
        primary: _kPrimary,
        secondary: _kSecondary,
        surface: const Color(0xFF121212),
        onSurface: Colors.white,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF121212),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: _darkColors.cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF121212),
        indicatorColor: _kPrimary.withOpacity(0.15),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: _kPrimary);
          }
          return const IconThemeData(color: Colors.white38);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(color: _kPrimary, fontSize: 11, fontWeight: FontWeight.bold);
          }
          return const TextStyle(color: Colors.white38, fontSize: 11);
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? _kPrimary : Colors.white38),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? _kPrimary.withOpacity(0.3) : Colors.white12),
      ),
      extensions: const [_darkColors],
    );
  }

  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF006EBF),
        brightness: Brightness.light,
        primary: const Color(0xFF006EBF),
        secondary: const Color(0xFF00875A),
        surface: Colors.white,
        onSurface: const Color(0xFF172B4D),
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF172B4D),
        elevation: 0,
        shadowColor: Color(0x1A000000),
      ),
      cardTheme: CardThemeData(
        color: _lightColors.cardBg,
        elevation: 1,
        shadowColor: const Color(0x1A000000),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF006EBF).withOpacity(0.12),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Color(0xFF006EBF));
          }
          return const IconThemeData(color: Color(0xFF5E6C84));
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(color: Color(0xFF006EBF), fontSize: 11, fontWeight: FontWeight.bold);
          }
          return const TextStyle(color: Color(0xFF5E6C84), fontSize: 11);
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? const Color(0xFF006EBF) : Colors.grey),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? const Color(0xFF006EBF).withOpacity(0.3)
                : Colors.grey.withOpacity(0.2)),
      ),
      extensions: const [_lightColors],
    );
  }
}
