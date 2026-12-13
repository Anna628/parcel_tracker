import 'package:flutter/material.dart';

/// Кольори з макета Figma. Світла палітра відповідає дизайну один в один,
/// темна — адаптація для перемикача «Dark theme» у профілі.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.text,
    required this.textStrong,
    required this.textSecondary,
    required this.muted,
    required this.hint,
    required this.border,
    required this.borderLight,
    required this.fieldBorder,
    required this.filledField,
    required this.iconBackground,
    required this.greenIconBackground,
    required this.avatarBackground,
    required this.disabled,
  });

  final Color background;
  final Color surface;
  final Color text;
  final Color textStrong;
  final Color textSecondary;
  final Color muted;
  final Color hint;
  final Color border;
  final Color borderLight;
  final Color fieldBorder;
  final Color filledField;
  final Color iconBackground;
  final Color greenIconBackground;
  final Color avatarBackground;
  final Color disabled;

  static const green = Color(0xFF20AA00);
  static const greenDark = Color(0xFF0B5607);
  static const chipBorder = Color(0xFF7BCB8A);
  static const danger = Color(0xFFE02020);
  static const dangerSoft = Color(0xFFEF4444);

  /// Чіпи статусу, кнопки «Add Parcel», «Send code».
  static const primaryGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF30980E), Color(0xFF0B5607)],
  );

  /// Кнопки «Login» / «Sign Up».
  static const authButtonGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.51, 0.98],
    colors: [Color(0xFF05AC02), Color(0xFF048A02), Color(0xFF014700)],
  );

  /// Нижня навігація.
  static const navGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF28A10A), Color(0xFF095707)],
  );

  /// Кругла кнопка «+».
  static const fabGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF20AA00), Color(0xFF025F01)],
  );

  static const light = AppPalette(
    background: Color(0xFFFDFDFD),
    surface: Colors.white,
    text: Color(0xFF0F1112),
    textStrong: Color(0xFF12141B),
    textSecondary: Color(0xFF36404E),
    muted: Color(0xFF848794),
    hint: Color(0xFF9A9BA3),
    border: Color(0xFFB7BAC1),
    borderLight: Color(0xFFE5E6E9),
    fieldBorder: Color(0x660F1112),
    filledField: Color(0xFFF5F5F5),
    iconBackground: Color(0xFFE8E9EB),
    greenIconBackground: Color(0xFFE9F7E8),
    avatarBackground: Color(0xFFE3F6E2),
    disabled: Color(0xFFE5E6E8),
  );

  static const dark = AppPalette(
    background: Color(0xFF111312),
    surface: Color(0xFF1B1D1F),
    text: Color(0xFFF1F2F4),
    textStrong: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFC3C7CF),
    muted: Color(0xFFA0A3AD),
    hint: Color(0xFF7D808A),
    border: Color(0xFF3A3D44),
    borderLight: Color(0xFF2C2F35),
    fieldBorder: Color(0x66FFFFFF),
    filledField: Color(0xFF232629),
    iconBackground: Color(0xFF2E3136),
    greenIconBackground: Color(0xFF1E3A1C),
    avatarBackground: Color(0xFF1E3A1C),
    disabled: Color(0xFF2C2F35),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      t < 0.5 || other is! AppPalette ? this : other;
}

extension AppPaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
