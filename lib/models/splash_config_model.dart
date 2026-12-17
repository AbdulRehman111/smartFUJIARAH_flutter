import 'dart:ui';

class SplashConfig {
  final String bgColor;
  final bool gradient;
  final String logoUrl; // primary image — URL or local asset (auto-detected)
  final String logoAsset; // fallback local asset if logoUrl is empty
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;
  final String taglineEn;
  final String taglineAr;
  final int durationMs;
  final bool showProgress;

  const SplashConfig({
    this.bgColor = '#062040',
    this.gradient = true,
    this.logoUrl = '',
    this.logoAsset = 'assets/icons/fujmun.png',
    this.titleEn = 'Smart Fujairah',
    this.titleAr = 'سمارت الفجيرة',
    this.subtitleEn = 'Government Services Portal',
    this.subtitleAr = 'بوابة الخدمات الحكومية',
    this.taglineEn = 'Fujairah Municipality',
    this.taglineAr = 'بلدية الفجيرة',
    this.durationMs = 3000,
    this.showProgress = true,
  });

  factory SplashConfig.fromJson(Map<String, dynamic> j) => SplashConfig(
    bgColor: j['bg_color'] as String? ?? '#062040',
    gradient: j['gradient'] as bool? ?? true,
    logoUrl: j['logo_url'] as String? ?? '',
    logoAsset: j['logo_asset'] as String? ?? 'assets/icons/fujmun.png',
    titleEn: j['title_en'] as String? ?? 'Smart Fujairah',
    titleAr: j['title_ar'] as String? ?? 'سمارت الفجيرة',
    subtitleEn: j['subtitle_en'] as String? ?? 'Government Services Portal',
    subtitleAr: j['subtitle_ar'] as String? ?? 'بوابة الخدمات الحكومية',
    taglineEn: j['tagline_en'] as String? ?? 'Fujairah Municipality',
    taglineAr: j['tagline_ar'] as String? ?? 'بلدية الفجيرة',
    durationMs: (j['duration_ms'] as num?)?.toInt() ?? 3000,
    showProgress: j['show_progress'] as bool? ?? true,
  );

  /// Resolved image source: prefers logo_url, falls back to logo_asset
  String get resolvedImage => logoUrl.isNotEmpty ? logoUrl : logoAsset;

  /// true if resolved image is a network URL
  bool get isNetworkImage =>
      resolvedImage.startsWith('http://') ||
      resolvedImage.startsWith('https://');

  Color get backgroundColor {
    try {
      final hex = bgColor.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return const Color(0xFF062040);
    }
  }
}
