import 'package:flutter/material.dart';

class ThinkGreenScreenColors {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color pageSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF0F1725) : const Color(0xFFF8F9FA);

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1A2235) : Colors.white;

  static Color inputSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF202B3D) : const Color(0xFFF9FAFB);

  static Color border(BuildContext context) =>
      isDark(context) ? const Color(0xFF364356) : const Color(0xFFE5E7EB);

  static Color primaryText(BuildContext context) =>
      isDark(context) ? const Color(0xFFF3F4F6) : const Color(0xFF1F2937);

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? const Color(0xFFB8C2D1) : const Color(0xFF6B7280);
}

class ThinkGreenScreenStyle extends StatelessWidget {
  final Widget child;

  const ThinkGreenScreenStyle({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark
        ? const Color(0xFF343A46)
        : const Color(0xFFE3E9F1);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: borderColor),
    );
    final mediaQuery = MediaQuery.of(context);

    return Theme(
      data: theme.copyWith(
        cardTheme: theme.cardTheme.copyWith(
          elevation: isDark ? 0 : 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: borderColor),
          ),
        ),
        dialogTheme: theme.dialogTheme.copyWith(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          border: fieldBorder,
          enabledBorder: fieldBorder,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: theme.colorScheme.primary,
              width: 1.5,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: theme.colorScheme.error),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: theme.colorScheme.error, width: 1.5),
          ),
        ),
        snackBarTheme: theme.snackBarTheme.copyWith(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      child: MediaQuery(
        data: mediaQuery.copyWith(
          textScaler: _ThinkGreenTextScaler(mediaQuery.textScaler, 0.96),
        ),
        child: child,
      ),
    );
  }
}

@immutable
class _ThinkGreenTextScaler extends TextScaler {
  final TextScaler _base;
  final double _factor;

  const _ThinkGreenTextScaler(this._base, this._factor);

  @override
  double scale(double fontSize) => _base.scale(fontSize) * _factor;

  // ignore: deprecated_member_use
  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _ThinkGreenTextScaler &&
      other._base == _base &&
      other._factor == _factor;

  @override
  int get hashCode => Object.hash(_base, _factor);
}
