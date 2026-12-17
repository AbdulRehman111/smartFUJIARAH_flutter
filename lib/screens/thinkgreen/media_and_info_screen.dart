import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:animate_do/animate_do.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class MediaAndInfoScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const MediaAndInfoScreen({super.key, this.onBack});

  @override
  ConsumerState<MediaAndInfoScreen> createState() => _MediaAndInfoScreenState();
}

class _MediaAndInfoScreenState extends ConsumerState<MediaAndInfoScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _scaleController;

  // Video data
  final Map<String, dynamic> _videoData = {
    'id': 1,
    'titleEn': 'Fujairah Municipality Services',
    'titleAr': 'خدمات بلدية الفجيرة',
    'descriptionEn': 'Overview of our comprehensive municipal services and digital platform. Learn how to access various services including building permits, waste management, environmental initiatives, and community programs through our Smart Fujairah application.',
    'descriptionAr': 'نظرة عامة على خدماتنا البلدية الشاملة والمنصة الرقمية. تعرف على كيفية الوصول إلى الخدمات المختلفة بما في ذلك رخص البناء وإدارة النفايات والمبادرات البيئية والبرامج المجتمعية من خلال تطبيق الفجيرة الذكية.',
    'videoId': '1cC-aGKSOdA',
    'youtubeUrl': 'https://www.youtube.com/watch?v=1cC-aGKSOdA',
    'thumbnail': 'https://img.youtube.com/vi/1cC-aGKSOdA/maxresdefault.jpg',
    'duration': '3:45',
    'views': '12K',
    'category': 'Services',
    'categoryAr': 'الخدمات',
  };

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  Future<void> _openVideo(bool isArabic) async {
    try {
      final url = Uri.parse(_videoData['youtubeUrl']);

      // Try to launch YouTube app first, then browser
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        debugPrint("✅ Opened video in YouTube app");
      } else {
        _showErrorSnackbar(
          Translations.get('media.cannotOpen', isArabic ? 'ar' : 'en'),
        );
        debugPrint("❌ Cannot launch URL: ${_videoData['youtubeUrl']}");
      }
    } catch (e) {
      debugPrint("❌ Error opening video: $e");
      _showErrorSnackbar(
        Translations.get('media.openError', isArabic ? 'ar' : 'en'),
      );
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: headerDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);

    final isArabic = languageState.isRTL;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [headerDark, headerPrimary, headerSecondary],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildModernHeader(languageNotifier, isArabic),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: ThinkGreenScreenColors.pageSurface(context),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(25),
                        topRight: Radius.circular(25),
                      ),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          _buildVideoThumbnailSection(isArabic),
                          _buildVideoInfoSection(isArabic),
                          _buildHowToWatchSection(isArabic),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernHeader(LanguageNotifier languageNotifier, bool isArabic) {
    return ExecutiveHeader(
      title: languageNotifier.t('media.infoTitle'),
      subtitle: languageNotifier.t('media.officialVideo'),
      category: languageNotifier.t('thinkgreen.title'),
      icon: Icons.ondemand_video_rounded,
      isArabic: isArabic,
      useSafeArea: false,
      bottomWaveColor: Theme.of(context).colorScheme.surface,
      onBack: widget.onBack ?? () => Navigator.pop(context),
    );
  }

  Widget _buildVideoThumbnailSection(bool isArabic) {
    final languageNotifier = ref.read(languageProvider.notifier);
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 100),
      child: GestureDetector(
        onTapDown: (_) => _scaleController.forward(),
        onTapUp: (_) {
          _scaleController.reverse();
          _openVideo(isArabic);
        },
        onTapCancel: () => _scaleController.reverse(),
        child: ScaleTransition(
          scale: Tween<double>(begin: 1.0, end: 0.95).animate(
            CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
          ),
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: headerDark.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // YouTube thumbnail placeholder
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [headerDark, headerPrimary, headerSecondary],
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.movie_outlined,
                          size: 80,
                          color: Colors.white24,
                        ),
                      ),
                    ),

                    // Gradient overlay
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.3),
                            Colors.black.withValues(alpha: 0.6),
                          ],
                        ),
                      ),
                    ),

                    // Play button
                    Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Pulsing ring
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              return Container(
                                width: 100 + (_pulseController.value * 20),
                                height: 100 + (_pulseController.value * 20),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(
                                      alpha:
                                          0.3 - (_pulseController.value * 0.2),
                                    ),
                                    width: 2,
                                  ),
                                ),
                              );
                            },
                          ),

                          // Play button
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  headerDark,
                                  headerPrimary,
                                  headerSecondary,
                                ],
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFEF4444)
                                      .withValues(alpha: 0.5),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.play_arrow,
                              color: Colors.white,
                              size: 48,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // YouTube logo badge
                    Positioned(
                      top: 14,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.play_circle_filled,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'YouTube',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Tap to watch hint
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.touch_app,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                languageNotifier.t('media.tapToWatch'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoInfoSection(bool isArabic) {
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 200),
      child: Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: ThinkGreenScreenColors.cardSurface(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [headerDark, headerPrimary, headerSecondary],
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isArabic
                        ? _videoData['categoryAr']
                        : _videoData['category'],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Spacer(),
                _buildInfoChip(
                  icon: Icons.visibility_outlined,
                  text: _videoData['views'],
                ),
                const SizedBox(width: 8),
                _buildInfoChip(
                  icon: Icons.access_time,
                  text: _videoData['duration'],
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Title
            Text(
              isArabic ? _videoData['titleAr'] : _videoData['titleEn'],
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: ThinkGreenScreenColors.primaryText(context),
                height: 1.3,
              ),
            ),
            const SizedBox(height: 10),

            // Description
            Text(
              isArabic
                  ? _videoData['descriptionAr']
                  : _videoData['descriptionEn'],
              style: TextStyle(
                fontSize: 14,
                color: ThinkGreenScreenColors.secondaryText(context),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),

            // Watch button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openVideo(isArabic),
                icon: const Icon(Icons.play_circle_filled, size: 22),
                label: Text(
                  Translations.get(
                    'media.watchYoutube',
                    isArabic ? 'ar' : 'en',
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  shadowColor: const Color(0xFFEF4444).withValues(alpha: 0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHowToWatchSection(bool isArabic) {
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              ThinkGreenScreenColors.inputSurface(context),
              ThinkGreenScreenColors.border(context),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: ThinkGreenScreenColors.border(context),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.info_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    Translations.get(
                      'media.howToWatch',
                      isArabic ? 'ar' : 'en',
                    ),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: ThinkGreenScreenColors.primaryText(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildHowToStep(
              number: '1',
              text: Translations.get(
                'media.howToStep1',
                isArabic ? 'ar' : 'en',
              ),
              isArabic: isArabic,
            ),
            const SizedBox(height: 10),
            _buildHowToStep(
              number: '2',
              text: Translations.get(
                'media.howToStep2',
                isArabic ? 'ar' : 'en',
              ),
              isArabic: isArabic,
            ),
            const SizedBox(height: 10),
            _buildHowToStep(
              number: '3',
              text: Translations.get(
                'media.howToStep3',
                isArabic ? 'ar' : 'en',
              ),
              isArabic: isArabic,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHowToStep({
    required String number,
    required String text,
    required bool isArabic,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [headerDark, headerPrimary, headerSecondary],
            ),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ThinkGreenScreenColors.secondaryText(context),
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChip({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ThinkGreenScreenColors.inputSurface(context),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: ThinkGreenScreenColors.secondaryText(context),
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: ThinkGreenScreenColors.secondaryText(context),
            ),
          ),
        ],
      ),
    );
  }
}
