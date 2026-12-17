import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';

class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;

  static const EdgeInsets page = EdgeInsets.fromLTRB(16, 12, 16, 32);
  static const EdgeInsets pageWide = EdgeInsets.fromLTRB(24, 16, 24, 40);
  static const EdgeInsets card = EdgeInsets.all(16);
  static const EdgeInsets cardCompact = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );
  static const EdgeInsets field = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 14,
  );
}

class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double pill = 999;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xxl),
  );
  static const BorderRadius dialog = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius field = BorderRadius.all(Radius.circular(md));
  static const BorderRadius button = BorderRadius.all(Radius.circular(md));
  static const BorderRadius chip = BorderRadius.all(Radius.circular(pill));
}

class AppDuration {
  AppDuration._();

  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 400);
}

class AppShadows {
  AppShadows._();

  static List<BoxShadow> card(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
        blurRadius: isDark ? 18 : 14,
        offset: const Offset(0, 6),
      ),
    ];
  }

  static List<BoxShadow> brand(BuildContext context, {double alpha = 0.24}) {
    return [
      BoxShadow(
        color: kBrand.withValues(alpha: alpha),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ];
  }
}

class AppSizes {
  AppSizes._();

  static const double minTapTarget = 48;
  static const double largeTapTarget = 56;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 32;
}

class AppGradients {
  AppGradients._();

  static const LinearGradient header = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF031B45), kGradStart, kGradMiddle, kGradEnd],
  );

  static const LinearGradient brand = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [headerPrimary, headerSecondary],
  );
}
