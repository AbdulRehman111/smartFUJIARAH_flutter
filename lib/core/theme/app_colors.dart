import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';

class AppColors {
  AppColors._();

  static Color scaffoldBackground(BuildContext context) {
    return Theme.of(context).scaffoldBackgroundColor;
  }

  static Color cardBackground(BuildContext context) {
    return Theme.of(context).cardColor;
  }

  static Color secondaryBackground(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? kDarkCard : kBrandLight;
  }

  static Color primaryText(BuildContext context) {
    return Theme.of(context).textTheme.bodyLarge?.color ?? kText1;
  }

  static Color secondaryText(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? kDarkText2 : kText2;
  }

  static Color tertiaryText(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? kText2 : kText3;
  }

  static Color onPrimaryText(BuildContext context) {
    return Theme.of(context).colorScheme.onPrimary;
  }

  static Color dividerColor(BuildContext context) {
    return Theme.of(context).dividerColor;
  }

  static Color iconOnCard(BuildContext context) {
    return secondaryText(context);
  }

  static Color iconOnPrimary(BuildContext context) {
    return Theme.of(context).colorScheme.onPrimary;
  }

  static Color primary(BuildContext context) {
    return headerDark;
  }

  static Color secondary(BuildContext context) {
    return completed;
  }

  static Color success(BuildContext context) {
    return completed;
  }

  static Color warning(BuildContext context) {
    return extraChargesColor;
  }

  static Color error(BuildContext context) {
    return errorColor;
  }

  static Color info(BuildContext context) {
    return kBrandMid;
  }

  static Color inputBackground(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? kDarkCard : kCard;
  }

  static Color inputHint(BuildContext context) {
    return tertiaryText(context);
  }

  static Color bottomNavBackground(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? scaffoldColorDark : kCard;
  }

  static Color bottomNavActive(BuildContext context) {
    return headerDark;
  }

  static Color bottomNavInactive(BuildContext context) {
    return tertiaryText(context);
  }

  static Color surface(BuildContext context) {
    return Theme.of(context).colorScheme.surface;
  }

  static Color onSurface(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  static Color a(Color color, double opacity) {
    return color.withValues(alpha: opacity.clamp(0.0, 1.0));
  }

  static Color bgCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return isDark ? scheme.onSurface.withValues(alpha: 0.05) : scheme.surface;
  }

  static ColorScheme scheme(BuildContext context) {
    return Theme.of(context).colorScheme;
  }

  static Color softBg(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? a(Colors.white, 0.04) : kPageBg;
  }

  static Color borderColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return isDark
        ? a(Colors.white, 0.06)
        : scheme.outline.withValues(alpha: 0.1);
  }

  static Color shadowColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return a(Colors.black, isDark ? 0.35 : 0.08);
  }
}
