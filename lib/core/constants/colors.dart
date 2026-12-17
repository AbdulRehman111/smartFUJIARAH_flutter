import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';

// Single source of truth for Smart Fujairah brand colors.
// Do not change these values. Screens should consume these tokens
// or Theme/ColorScheme instead of hardcoded colors.

// ── Brand — government navy ───────────────────────────────────────────────
const Color kBrand = Color(0xFF0A3161);
const Color kBrandMid = Color(0xFF1565A0);
const Color kBrandDark = Color(0xFF062040);
const Color kBrandLight = Color(0xFFE8EFF8);
const Color kBrandFade = Color(0xFFD6E4F5);
const Color textColor = Color(0xFF0A3161);

const Color kGold = Color(0xFFC9A84C);
const Color kGoldLight = Color(0xFFFFF8E7);

const Color defaultPrimaryColor = Color(0xFF062040);
const Color defaultMidColor = Color(0xFF094A88);
const Color defaultSecondaryColor = Color(0xFF0D3B6E);

const Color kGradStart = defaultMidColor;
const Color kGradMiddle = defaultPrimaryColor;
const Color kGradEnd = defaultSecondaryColor;

const Color headerPrimary = kGradStart;
const Color headerDark = kGradMiddle;
const Color headerSecondary = kGradEnd;

const Color kFlagRed = Color(0xFFBE1E2D);
const Color kFlagGreen = Color(0xFF007A3D);

// ── Surfaces ──────────────────────────────────────────────────────────────
const Color kPageBg = Color(0xFFF4F7FB);
const Color kSurface = Color(0xFFF4F7FC);
const Color kCard = Colors.white;
const Color kBorder = Color(0xFFE4EAF4);
const Color kDivider = Color(0xFFEEF2F8);

const Color kText1 = Color(0xFF0D1B2E);
const Color kText2 = Color(0xFF4A6080);
const Color kText3 = Color(0xFF8FA3BE);

const Color kDarkCard = Color(0xFF1A1F2E);
const Color kDarkBorder = Color(0xFF252A38);
const Color kDarkText1 = Color(0xFFF0F4F8);
const Color kDarkText2 = Color(0xFF8FA3BE);
const Color kDarkArrow = Color(0xFF5A7A9A);

const Color kAccents0 = Color(0xFF93C5FD);
const Color kAccents1 = Color(0xFF6EE7B7);
const Color kAccents2 = Color(0xFFFBD38D);
const Color kAccents3 = Color(0xFFA78BFA);
const Color kAccents4 = Color(0xFFF9A8D4);
const Color kAccents5 = Color(0xFF67E8F9);
const Color kAccents6 = Color(0xFFBEF264);
const Color kAccents7 = Color(0xFFFCA5A5);

const List<Color> kAccents = [
  kAccents0,
  kAccents1,
  kAccents2,
  kAccents3,
  kAccents4,
  kAccents5,
  kAccents6,
  kAccents7,
];

// ── Legacy aliases (keep for backward compatibility) ──────────────────────
const Color primaryColortheme = kBrand;
const Color secondaryColortheme = kBrandMid;
const Color primaryLightColor = kBrandLight;
var secondaryColor = defaultSecondaryColor;
const Color secondaryLightColor = Color(0xFFEAF4FB);
const Color scaffoldLightColor = Color(0xFFFFFFFF);
const Color surfaceLightColor = Color(0xFFF4F7FA);
const Color models = kBrand;
const Color errorColor = Color(0xFFC1271B);
var primaryColor = secondaryColortheme;
const Color secondaryPrimaryColor = Color(0xFFF3F4FA);
const Color appTextPrimaryColor = Color(0xFF1C1F34);
const Color appTextSecondaryColor = Color(0xFF6C757D);
const Color cardColor = Color(0xFFF6F7F9);
const Color borderColor = Color(0xFFEBEBEB);
const Color scaffoldColorDark = Color(0xFF0E1116);
const Color scaffoldSecondaryDark = Color(0xFF1C1F26);
const Color appButtonColorDark = Color(0xFF282828);
const Color ratingBarColor = Color(0xFFF5C609);
const Color verifyAcColor = Colors.blue;
const Color favouriteColor = Colors.red;
const Color unFavouriteColor = Colors.grey;

const Color pending = Color(0xFFEA2F2F);
const Color accept = Color(0xFF00968A);
const Color on_going = Color(0xFFFD6922);
const Color in_progress = Color(0xFFFD6922);
const Color hold = Color(0xFFFFBD49);
const Color cancelled = Color(0xFFFF0303);
const Color rejected = Color(0xFF8D0E06);
const Color failed = Color(0xFFC41520);
const Color completed = Color(0xFF3CAE5C);
const Color defaultStatus = Color(0xFF3CAE5C);
const Color extraChargesColor = Color(0xFFFD6922);
const Color defaultActivityStatus = Color(0xFF3CAE5C);

List<Color> packageOfferColors = [
  mistyRose,
  whiteSmoke,
  linen,
  const Color(0xFFCFFADA),
  const Color(0xFFF0EFEB),
  const Color(0xFFD4DFFA),
  const Color(0xFFFCDCE1),
  const Color(0xFFE2F8D8),
  const Color(0xFFFDF2E8),
  const Color(0xFFECE8FD),
];

Color statusColorFor(String? status) {
  final value = (status ?? '').toLowerCase();
  if (value.contains('complete') ||
      value.contains('success') ||
      value.contains('paid')) {
    return completed;
  }
  if (value.contains('reject') ||
      value.contains('cancel') ||
      value.contains('fail')) {
    return rejected;
  }
  if (value.contains('pending') || value.contains('await')) {
    return pending;
  }
  if (value.contains('progress') ||
      value.contains('ongoing') ||
      value.contains('on going')) {
    return in_progress;
  }
  if (value.contains('hold')) {
    return hold;
  }
  return defaultStatus;
}
