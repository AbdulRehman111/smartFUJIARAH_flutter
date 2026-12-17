import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/constants/constant.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:package_info_plus/package_info_plus.dart';

class MoreScreenWidget extends ConsumerStatefulWidget {
  final User? user;
  final VoidCallback onShowLogoutDialog;
  final void Function(int index) onTabChange;
  final void Function(String route) onNavigate;

  const MoreScreenWidget({
    super.key,
    required this.user,
    required this.onShowLogoutDialog,
    required this.onTabChange,
    required this.onNavigate,
  });

  @override
  ConsumerState<MoreScreenWidget> createState() => _MoreScreenWidgetState();
}

class _MoreScreenWidgetState extends ConsumerState<MoreScreenWidget>
    with TickerProviderStateMixin {
  final ValueNotifier<Set<int>> _downloadingItems = ValueNotifier({});
  final InAppReview _inAppReview = InAppReview.instance;
  String? _lastLoginDate;
  String? _lastLoginTime;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  late AnimationController _shimmerController;
  String _appVersion = '';
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();

    _loadLastLoginInfo();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();

    if (!mounted) return;

    setState(() {
      _appVersion = packageInfo.version;
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  Future<void> _loadLastLoginInfo() async {
    if (widget.user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'last_login_${widget.user!.id}';
    final stored = prefs.getString(key);
    if (stored != null && mounted) {
      final lastLogin = DateTime.tryParse(stored);
      if (lastLogin != null) {
        final isArabic = ref.read(languageProvider).isRTL;
        setState(() {
          _lastLoginDate = DateFormat(
            'dd MMM yyyy',
            isArabic ? 'ar' : 'en',
          ).format(lastLogin);
          _lastLoginTime = DateFormat(
            'hh:mm a',
            isArabic ? 'ar' : 'en',
          ).format(lastLogin);
        });
      }
    }
  }

  void _shareApp() {
    HapticFeedback.selectionClick();
    final message = 'Share smartFUJAIRAH App';
    final url = Platform.isIOS
        ? 'https://apps.apple.com/ae/app/smartfujairah/id1373129135'
        : 'https://play.google.com/store/apps/details?id=gov.ae.fujmun.smartfujairah';
    Share.share('$message\n\n$url', subject: 'smartFUJAIRAH');
  }

  Future<void> _rateApp() async {
    HapticFeedback.selectionClick();
    final t = ref.read(languageProvider.notifier);
    try {
      if (await _inAppReview.isAvailable()) {
        await _inAppReview.requestReview();
      } else {
        await _inAppReview.openStoreListing(
          appStoreId: '1373129135',
          microsoftStoreId: null,
        );
      }
    } catch (e) {
      debugPrint('Rating error: $e');
      if (mounted) _showSnack(t.t('more.ratingFailed'), isError: true);
    }
  }

  Future<void> _downloadAndOpenFile(String url, int index) async {
    _downloadingItems.value = {..._downloadingItems.value, index};
    final downloadProgress = ValueNotifier(0.0);

    if (!mounted) return;

    final dir = await getTemporaryDirectory();
    final fileName = Uri.parse(url).pathSegments.last;
    final filePath = "${dir.path}/$fileName";

    if (!mounted) return;

    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (ctx) => ValueListenableBuilder<double>(
        valueListenable: downloadProgress,
        builder: (_, progress, _) {
          return AlertDialog(
            backgroundColor: isDark
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [kBrandMid, kBrand]
                          : [kGradStart, kGradMiddle],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.download_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  t.t('more.downloading'),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: kGradMiddle.withValues(alpha: .1),
                    valueColor: const AlwaysStoppedAnimation(kGradMiddle),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  "${(progress * 100).toStringAsFixed(0)}%",
                  style: const TextStyle(
                    color: kGradMiddle,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    try {
      await Dio().download(
        url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total > 0) downloadProgress.value = received / total;
        },
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop();

      final openResult = await OpenFilex.open(filePath);
      if (mounted && openResult.type != ResultType.done) {
        _showSnack(openResult.message, isError: true);
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _showSnack(t.t('more.unableToOpen'), isError: true);
      }
    } finally {
      _downloadingItems.value = {..._downloadingItems.value}..remove(index);
      downloadProgress.dispose();
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: isError ? const Color(0xFFDC2626) : kGradMiddle,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 8,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  Future<void> _showOpenServiceCatalogDialog() async {
    HapticFeedback.selectionClick();
    final t = ref.read(languageProvider.notifier);
    final isArabic = ref.read(languageProvider).isRTL;
    if (!context.mounted) return;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    size: 28,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  t.t('more.serviceCatelog'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  t.t('more.openServiceCatelogConfirm'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: kGradMiddle.withValues(alpha: .3),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          t.t('common.cancel'),
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () async {
                            Navigator.pop(dialogContext);
                            await _downloadAndOpenFile(
                              serviceCatelogFileLink,
                              -1,
                            );
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Ink(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: (isDark ? kAccents0 : kGradMiddle)
                                      .withValues(alpha: .35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                t.t('common.open'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('nav.more'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('more.access'),
              icon: Icons.apps_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
              onLanguageTap: () => showLanguagePicker(context, ref),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontalPadding = constraints.maxWidth >= 800
                      ? 28.0
                      : 16.0;

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          10,
                          horizontalPadding,
                          42,
                        ),
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.user != null) ...[
                              _buildUserCard(
                                widget.user!,
                                t,
                                scheme,
                                isDark,
                                isArabic,
                              ),
                              const SizedBox(height: 18),
                              _buildQuickActions(t, scheme, isDark, isArabic),
                              const SizedBox(height: 28),
                            ],

                            _buildSection(
                              title: t.t('dashboard.services'),
                              icon: Icons.dashboard_rounded,
                              scheme: scheme,
                              isDark: isDark,
                              isArabic: isArabic,
                              animationOffset: 0,
                              items: [
                                _MenuItem(
                                  Icons.grid_view_rounded,
                                  t.t('more.services'),
                                  kGradMiddle,
                                  () => widget.onTabChange(1),
                                  subtitle: t.t('more.browseServices'),
                                ),
                                _MenuItem(
                                  Icons.track_changes_rounded,
                                  t.t('more.tracking'),
                                  kGradEnd,
                                  () => context.push(
                                    widget.user != null
                                        ? '/more/tracking-request'
                                        : '/login',
                                  ),
                                  subtitle: t.t('more.trackRequests'),
                                ),
                                _MenuItem(
                                  Icons.favorite_rounded,
                                  t.t('more.favorites'),
                                  kGradStart,
                                  () => context.push('/more/favorites'),
                                  subtitle: t.t('more.savedServices'),
                                ),
                              ],
                            ),

                            const SizedBox(height: 22),

                            _buildSection(
                              title: t.t('more.infoSupport'),
                              icon: Icons.support_agent_rounded,
                              scheme: scheme,
                              isDark: isDark,
                              isArabic: isArabic,
                              animationOffset: 1,
                              items: [
                                _MenuItem(
                                  Icons.newspaper_rounded,
                                  t.t('more.media'),
                                  const Color(0xFF2563EB),
                                  () => context.push('/more/media_news'),
                                  subtitle: t.t('more.newsAnnouncements'),
                                ),
                                _MenuItem(
                                  Icons.contact_support_rounded,
                                  t.t('more.contact'),
                                  const Color(0xFF059669),
                                  () => context.push('/more/contact_us'),
                                  subtitle: t.t('more.contactTeam'),
                                ),
                                _MenuItem(
                                  Icons.apartment_rounded,
                                  t.t('more.about'),
                                  const Color(0xFFD97706),
                                  () => context.push('/more/about-us'),
                                  subtitle: t.t('more.aboutDescription'),
                                ),
                                _MenuItem(
                                  Icons.quiz_rounded,
                                  t.t('more.faq'),
                                  const Color(0xFF7C3AED),
                                  () => context.push('/more/faq'),
                                  subtitle: t.t('faq.category'),
                                ),
                                _MenuItem(
                                  Icons.menu_book_rounded,
                                  t.t('more.serviceCatelog'),
                                  kGradStart,
                                  _showOpenServiceCatalogDialog,
                                  subtitle: t.t(
                                    'more.serviceCatalogDescription',
                                  ),
                                ),
                                _MenuItem(
                                  Icons.share_rounded,
                                  t.t('more.share'),
                                  kGradMiddle,
                                  _shareApp,
                                  subtitle: t.t('more.shareDescription'),
                                ),
                              ],
                            ),

                            const SizedBox(height: 22),

                            _buildSection(
                              title: t.t('more.preferencesFeedback'),
                              icon: Icons.tune_rounded,
                              scheme: scheme,
                              isDark: isDark,
                              isArabic: isArabic,
                              animationOffset: 2,
                              items: [
                                _MenuItem(
                                  Icons.settings_rounded,
                                  t.t('more.settings'),
                                  kGradMiddle,
                                  () => context.go('/more/settings'),
                                  subtitle: t.t('settings.subtitle'),
                                ),
                                _MenuItem(
                                  Icons.star_rounded,
                                  t.t('more.rateApp'),
                                  kGold,
                                  _rateApp,
                                  subtitle: t.t('more.rateAppDescription'),
                                ),
                                _MenuItem(
                                  Icons.rate_review_rounded,
                                  t.t('more.rateService'),
                                  const Color(0xFF8B5CF6),
                                  () => context.push('/more/rate-service'),
                                  subtitle: t.t('more.rateServiceDescription'),
                                ),
                              ],
                            ),

                            const SizedBox(height: 30),

                            _buildAuthButton(t, scheme, isDark, isArabic),

                            const SizedBox(height: 32),

                            _buildFooter(t, scheme, isDark, isArabic),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // USER CARD — UNCHANGED
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildUserCard(
    User user,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [scheme.surfaceContainerHigh, scheme.surfaceContainer]
              : [Colors.white, scheme.surfaceContainerLowest],
        ),
        border: Border.all(
          color: isDark
              ? kAccents0.withValues(alpha: .2)
              : kGradMiddle.withValues(alpha: .12),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: .28)
                : kGradMiddle.withValues(alpha: .12),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: (isDark ? kAccents0 : kGradStart).withValues(alpha: .06),
            blurRadius: 48,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -20,
            right: isArabic ? null : -20,
            left: isArabic ? -20 : null,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    kGradEnd.withValues(alpha: isDark ? .08 : .06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -15,
            left: isArabic ? null : -15,
            right: isArabic ? -15 : null,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    kGradStart.withValues(alpha: isDark ? .06 : .04),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Column(
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    height: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 40),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          kGradStart.withValues(alpha: _pulseAnim.value),
                          kGradMiddle,
                          kGradEnd.withValues(alpha: _pulseAnim.value),
                        ],
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                    ),
                  );
                },
              ),
              GestureDetector(
                onTap: () => context.push(
                  '/wallet/profile-details',
                  extra: {"userId": user.id, 'customerType': user.customerType},
                ),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [kGradStart, kGradMiddle, kGradEnd],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: kGradMiddle.withValues(alpha: .35),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark
                                ? scheme.surfaceContainerHighest
                                : Colors.white,
                          ),
                          child: CircleAvatar(
                            radius: 26,
                            backgroundImage: MemoryImage(
                              base64Decode(
                                user.picture.replaceAll(
                                  RegExp(r'data:image/[^;]+;base64,'),
                                  '',
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.t('dashboard.welcomeBack'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isArabic ? user.fullNameAr : user.fullNameEn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                                letterSpacing: -.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    kGold.withValues(alpha: .15),
                                    kGold.withValues(alpha: .06),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: kGold.withValues(alpha: .3),
                                  width: .5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    user.customerType == 'Company'
                                        ? Icons.business_rounded
                                        : Icons.workspace_premium_rounded,
                                    size: 11,
                                    color: kGold,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    user.customerType == 'Company'
                                        ? t.t('more.company')
                                        : t.t('more.customer'),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: kGold,
                                      letterSpacing: .3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _infoPill(
                                  Icons.phone_rounded,
                                  user.mobile,
                                  scheme,
                                  isDark,
                                ),
                                _infoPill(
                                  Icons.alternate_email_rounded,
                                  user.username,
                                  scheme,
                                  isDark,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              (isDark ? kAccents0 : kGradStart).withValues(
                                alpha: .15,
                              ),
                              (isDark ? kAccents1 : kGradEnd).withValues(
                                alpha: .08,
                              ),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: (isDark ? kAccents0 : kGradMiddle)
                                .withValues(alpha: .25),
                          ),
                        ),
                        child: Icon(
                          isArabic
                              ? Icons.arrow_back_ios_rounded
                              : Icons.arrow_forward_ios_rounded,
                          size: 13,
                          color: isDark ? kAccents0 : kGradMiddle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_lastLoginDate != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          (isDark ? kAccents0 : kGradMiddle).withValues(
                            alpha: isDark ? .12 : .05,
                          ),
                          (isDark ? kAccents3 : kGradEnd).withValues(
                            alpha: isDark ? .08 : .02,
                          ),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (isDark ? kAccents0 : kGradMiddle).withValues(
                          alpha: isDark ? .2 : .12,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                (isDark ? kAccents0 : kGradMiddle).withValues(
                                  alpha: .18,
                                ),
                                (isDark ? kAccents3 : kGradEnd).withValues(
                                  alpha: .1,
                                ),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: isDark ? kAccents0 : kGradMiddle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.t('more.lastLogin'),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? kAccents0
                                      : kGradMiddle.withValues(alpha: .7),
                                  letterSpacing: .3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$_lastLoginDate  •  $_lastLoginTime',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? kDarkText1 : kGradStart,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (_, _) => Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark ? kAccents0 : kGradMiddle,
                              boxShadow: [
                                BoxShadow(
                                  color: kGradMiddle.withValues(
                                    alpha: _pulseAnim.value * .5,
                                  ),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_lastLoginDate == null) const SizedBox(height: 16),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoPill(
    IconData icon,
    String text,
    ColorScheme scheme,
    bool isDark,
  ) {
    final foregroundColor = isDark ? scheme.onSurface : scheme.onSurfaceVariant;

    final accentColor = isDark ? kAccents0 : kGradMiddle;

    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.65)
            : kGradMiddle.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : kGradMiddle.withValues(alpha: 0.10),
          width: 0.7,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: accentColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // QUICK ACTIONS — clear, two-column dashboard shortcuts
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildQuickActions(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final actions = [
      _QuickAction(
        Icons.track_changes_rounded,
        t.t('more.track'),
        () => context.push(
          widget.user != null ? '/more/tracking-request' : '/login',
        ),
        isDark ? kAccents0 : kGradEnd,
        subtitle: t.t('more.trackRequests'),
      ),
      _QuickAction(
        Icons.account_balance_wallet_rounded,
        t.t('nav.wallet'),
        () => context.push('/wallet'),
        isDark ? kAccents1 : kGradMiddle,
        subtitle: t.t('wallet.subtitle'),
      ),
      _QuickAction(
        Icons.support_agent_rounded,
        t.t('more.support'),
        () => context.push('/more/contact_us'),
        isDark ? kAccents2 : kGradStart,
        subtitle: t.t('more.contactTeam'),
      ),
      _QuickAction(
        Icons.rate_review_rounded,
        t.t('more.rate'),
        () => context.push('/more/rate-service'),
        isDark ? kAccents3 : const Color(0xFF8B5CF6),
        subtitle: t.t('more.rateServiceDescription'),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.zero,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bolt_rounded,
                color: isDark ? kAccents2 : kGradMiddle,
                size: 19,
              ),
              const SizedBox(width: 7),
              Text(
                t.t('dashboard.quickActions'),
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: actions.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
          ),
          itemBuilder: (context, index) {
            final action = actions[index];

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 250 + (index * 50)),
              curve: Curves.easeOutCubic,
              builder: (_, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 8 * (1 - value)),
                  child: child,
                ),
              ),
              child: Semantics(
                button: true,
                label: '${action.label}. ${action.subtitle}',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      action.onTap();
                    },
                    borderRadius: BorderRadius.circular(17),
                    child: Ink(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? scheme.surfaceContainerHigh
                            : scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          color: action.color.withValues(
                            alpha: isDark ? .24 : .14,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: action.color.withValues(alpha: .07),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: action.color.withValues(
                                    alpha: isDark ? .2 : .1,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  action.icon,
                                  size: 19,
                                  color: action.color,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                isArabic
                                    ? Icons.arrow_back_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 16,
                                color: scheme.onSurfaceVariant.withValues(
                                  alpha: .65,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            action.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            action.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // SECTION — animated entrance + items with subtitles
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildSection({
    required String title,
    required IconData icon,
    required ColorScheme scheme,
    required bool isDark,
    required bool isArabic,
    required List<_MenuItem> items,
    int animationOffset = 0,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + (animationOffset * 100)),
      curve: Curves.easeOutCubic,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: child,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Section header ──
          Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 2, right: 2),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle],
                    ),
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .20),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 13, color: Colors.white),
                ),
                const SizedBox(width: 9),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                    letterSpacing: -.2,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark ? kAccents0 : kGradMiddle).withValues(
                      alpha: isDark ? .14 : .07,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${items.length}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: isDark ? kAccents0 : kGradMiddle,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  height: 1,
                  width: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        kGradMiddle.withValues(alpha: isDark ? .15 : .10),
                        Colors.transparent,
                      ],
                      begin: isArabic
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      end: isArabic
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Items card ──
          Container(
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: .05)
                    : kGradMiddle.withValues(alpha: .06),
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: .20)
                      : kGradMiddle.withValues(alpha: .05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Column(
                children: items.asMap().entries.map((e) {
                  final item = e.value;
                  final isLast = e.key == items.length - 1;
                  final isFirst = e.key == 0;
                  return _buildMenuItem(
                    item,
                    scheme,
                    isDark,
                    isLast,
                    isFirst,
                    isArabic,
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(
    _MenuItem item,
    ColorScheme scheme,
    bool isDark,
    bool isLast,
    bool isFirst,
    bool isArabic,
  ) {
    final itemColor = isDark && item.color.computeLuminance() < .12
        ? kAccents0
        : item.color;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          item.onTap();
        },
        borderRadius: BorderRadius.vertical(
          top: isFirst ? const Radius.circular(18) : Radius.zero,
          bottom: isLast ? const Radius.circular(18) : Radius.zero,
        ),
        splashColor: itemColor.withValues(alpha: .06),
        highlightColor: itemColor.withValues(alpha: .03),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : Border(
                    bottom: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: .04)
                          : kGradMiddle.withValues(alpha: .05),
                    ),
                  ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      itemColor.withValues(alpha: isDark ? .18 : .10),
                      itemColor.withValues(alpha: isDark ? .06 : .03),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: itemColor.withValues(alpha: isDark ? .15 : .08),
                    width: .5,
                  ),
                ),
                child: Icon(item.icon, color: itemColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (item.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant.withValues(
                            alpha: isDark ? .9 : .72,
                          ),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                isArabic
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: isDark
                    ? Colors.white.withValues(alpha: .4)
                    : kGradMiddle.withValues(alpha: .25),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // AUTH BUTTON
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildAuthButton(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    if (widget.user == null) {
      return Semantics(
        button: true,
        label: t.t('more.login'),
        hint: t.t('more.loginHint'),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              context.push('/login');
            },
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: isDark ? .22 : .28),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.login_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.t('more.login'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          t.t('more.loginAccess'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .82),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ExcludeSemantics(
                    child: Icon(
                      isArabic
                          ? Icons.arrow_back_rounded
                          : Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final dangerColor = isDark
        ? const Color(0xFFFF7B7B)
        : const Color(0xFFB42318);

    final dangerSurface = dangerColor.withValues(alpha: isDark ? .12 : .06);

    final dangerBorder = dangerColor.withValues(alpha: isDark ? .35 : .20);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 2, bottom: 8),
            child: Text(
              t.t('more.accountSession'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w800,
                letterSpacing: .45,
              ),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: t.t('more.logout'),
          hint: t.t('more.logoutHint'),
          child: Material(
            color: isDark
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () {
                HapticFeedback.mediumImpact();
                widget.onShowLogoutDialog();
              },
              borderRadius: BorderRadius.circular(16),
              splashColor: dangerColor.withValues(alpha: .10),
              highlightColor: dangerColor.withValues(alpha: .05),
              child: Container(
                constraints: const BoxConstraints(minHeight: 76),
                padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 14, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dangerBorder),
                ),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: dangerSurface,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: dangerBorder),
                        ),
                        child: Icon(
                          Icons.logout_rounded,
                          color: dangerColor,
                          size: 21,
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.t('more.logout'),
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            t.t('more.logoutSubtitle'),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.25,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ExcludeSemantics(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: dangerSurface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isArabic
                              ? Icons.arrow_back_rounded
                              : Icons.arrow_forward_rounded,
                          color: dangerColor,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // FOOTER — powered-by strip + animated gradient divider
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildFooter(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOut,
      builder: (_, value, child) => Opacity(opacity: value, child: child),
      child: Column(
        children: [
          // ── Animated shimmer divider ──
          AnimatedBuilder(
            animation: _shimmerController,
            builder: (_, _) {
              return Container(
                height: 1.5,
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      kGradStart.withValues(alpha: .20),
                      kGradMiddle.withValues(alpha: .35),
                      kGradEnd.withValues(alpha: .20),
                      Colors.transparent,
                    ],
                    stops: [
                      0.0,
                      (_shimmerController.value - 0.1).clamp(0.0, 1.0),
                      _shimmerController.value,
                      (_shimmerController.value + 0.1).clamp(0.0, 1.0),
                      1.0,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(1),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // ── Powered by badge ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  kGradMiddle.withValues(alpha: isDark ? .06 : .03),
                  kGradEnd.withValues(alpha: isDark ? .03 : .015),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? kDarkText2 : kGold,
                width: isDark ? 1.2 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        kGradStart.withValues(alpha: .15),
                        kGradMiddle.withValues(alpha: .08),
                      ],
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/icons/logo.png',
                      width: 14,
                      height: 14,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.t('more.appName'),
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? kDarkText1 : kBrand,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${t.t('more.version')}: $_appVersion',
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant.withValues(alpha: .35),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Copyright ──
          Text(
            t.t('guest.copyright'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurfaceVariant.withValues(alpha: 1.2),
              letterSpacing: .2,
            ),
          ),
        ],
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// DATA CLASSES
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _MenuItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final String? subtitle;
  const _MenuItem(
    this.icon,
    this.label,
    this.color,
    this.onTap, {
    this.subtitle,
  });
}

class _QuickAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final String subtitle;
  const _QuickAction(
    this.icon,
    this.label,
    this.onTap,
    this.color, {
    required this.subtitle,
  });
}
