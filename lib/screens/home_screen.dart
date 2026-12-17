import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nb_utils/nb_utils.dart' as system_nav;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/helper/tutorial_helper.dart';
import 'package:smartfujairah/core/routes/app_routes.dart';
import 'package:smartfujairah/core/routes/app_routes_constants.dart';
import 'package:smartfujairah/core/theme/app_colors.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/encrypt_provider.dart';
import 'package:smartfujairah/providers/favorites_provider.dart';
import 'package:smartfujairah/providers/login_status_provider.dart';
import 'package:smartfujairah/providers/wallet/notification_provider.dart';
import 'package:smartfujairah/providers/wallet/my_requests_provider.dart';
import 'package:smartfujairah/providers/wallet/quick_pay_provider.dart';
import 'package:smartfujairah/providers/wallet/quickpay_prefill_provider.dart';
import 'package:smartfujairah/models/my_request_model.dart';
import 'package:smartfujairah/providers/push_notification_provider.dart';
import 'package:smartfujairah/models/main_service_item.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/recommended_services_provider.dart';
import 'package:smartfujairah/providers/service_providers.dart';
import 'package:smartfujairah/screens/services/category_list_screen.dart';
import 'package:smartfujairah/screens/services/favorites_screen.dart';
import 'package:smartfujairah/screens/more_screen.dart';
import 'package:smartfujairah/providers/remote_config_provider.dart';
import 'package:smartfujairah/screens/wallet/quick_pay_screen.dart';
import 'package:smartfujairah/screens/services/search_screen.dart';
import 'package:smartfujairah/screens/wallet/wallet_screen.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/main.dart' show currentUser;
import 'package:smartfujairah/services/app_rating_service.dart';
import 'package:smartfujairah/services/remote_config_service.dart';
import 'package:smartfujairah/services/voice_assistant_search.dart';
import 'package:smartfujairah/widgets/chat_bot_sheet.dart';

import 'package:smartfujairah/widgets/check_login_state.dart';
import 'package:smartfujairah/widgets/login/fade_in_item_widget.dart';
import 'package:smartfujairah/widgets/guest_login_widget.dart';

import 'package:smartfujairah/widgets/notification_list_widget.dart';
import 'package:smartfujairah/widgets/wallet/wallet_landing_screen_widgets.dart';
import 'package:smartfujairah/widgets/wallet/request_details_widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeHeaderWaveClipper extends CustomClipper<Path> {
  const _HomeHeaderWaveClipper();

  @override
  Path getClip(Size size) {
    final path = Path();

    // Start from the top-left
    path.lineTo(0, size.height - 18);

    // First wave: goes downward toward the center
    path.cubicTo(
      size.width * 0.18,
      size.height - 46,
      size.width * 0.32,
      size.height - 48,
      size.width * 0.50,
      size.height - 28,
    );

    // Second wave: rises again toward the right
    path.cubicTo(
      size.width * 0.70,
      size.height - 12,
      size.width * 0.84,
      size.height - 15,
      size.width,
      size.height - 42,
    );

    path.lineTo(size.width, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant _HomeHeaderWaveClipper oldClipper) {
    return false;
  }
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with RouteAware, WidgetsBindingObserver {
  bool _isExiting = false;
  bool _homeDataLoadPending = false;
  ModalRoute<dynamic>? _homeRoute;
  final ScrollController _scrollController = ScrollController();
  final PageController _bannerController = PageController();
  int _bannerPage = 0;
  Timer? _bannerTimer;
  final ScrollController _recommendedScrollController = ScrollController();
  final ScrollController _pendingRequestsScrollController = ScrollController();
  Timer? _recommendedTimer;
  int _recommendedScrollIndex = 0;

  bool _isFixedService(Map<String, dynamic> s) {
    // Check multiple possible key names
    final fixed = s['FixedServices'];

    if (fixed == null) return false;
    if (fixed is bool) return fixed;
    final str = fixed.toString().trim().toLowerCase();
    return str == 'true' || str == '1';
  }

  String _ut(String r) {
    final t = r.toUpperCase().trim();
    if (t == 'C' || t == 'COMPANY' || t == 'BUSINESS' || t == '1') return 'C';
    return 'I';
  }

  @override
  void initState() {
    super.initState();

    currentUser.addListener(_syncAuthFromCurrentUser);

    // Initial synchronization after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncAuthFromCurrentUser();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      try {
        // Cache providers BEFORE any await
        final authNotifier = ref.read(authProvider.notifier);
        final loginNotifier = ref.read(loginStatusProvider.notifier);
        final homeNotifier = ref.read(homeUIProvider.notifier);

        // Initialize push notifications
        ref.read(pushNotificationProvider);

        // Load saved user
        final u = await UserPreferences.getUser();
        if (!mounted) return;

        if (u != null) {
          authNotifier.setUser(u);

          await Future.delayed(const Duration(seconds: 1));
          if (!mounted) return;

          await loginNotifier.checkLoginStatus(
            u.encryptedUserID,
            context,
            allowSurvey: true,
            ref: ref,
          );

          if (!_isCurrentHomeRoute) {
            _homeDataLoadPending = true;
            return;
          }
        }

        if (!_isCurrentHomeRoute) {
          _homeDataLoadPending = true;
          return;
        }

        await _fetchHomeCategories(homeNotifier);

        if (!_isCurrentHomeRoute) return;

        await Future.delayed(const Duration(milliseconds: 600));
        if (!_isCurrentHomeRoute) return;

        TutorialHelper.initTutorialTargets();

        await TutorialHelper.showTutorialIfNeeded(
          context: context,
          scrollController: _scrollController,
        );

        // Rating prompt — runs LAST
        if (!mounted) return;
        await Future.delayed(const Duration(seconds: 2));
        if (!_isCurrentHomeRoute) return;

        if (_homeRoute?.isCurrent == true) {
          await _checkRatingPrompt();
        }
      } catch (e, stack) {
        if (!_isCurrentHomeRoute) return;

        debugPrint("❌ HomeScreen init error: $e");
        debugPrint(stack.toString());

        _showNetworkError();
      }
    });
  }

  bool get _isCurrentHomeRoute => mounted && (_homeRoute?.isCurrent ?? false);

  Future<void> _fetchHomeCategories(HomeNotifier homeNotifier) async {
    final user = ref.read(userProvider);
    final locale = WidgetsBinding.instance.platformDispatcher.locale;

    debugPrint('[HOME DEBUG] userProvider populated: ${user != null}');
    debugPrint(
      '[HOME DEBUG] authProvider authenticated: '
      '${ref.read(authProvider).isAuthenticated}',
    );

    await homeNotifier.fetchCategories(
      user?.customerType ?? 'I',
      locale.languageCode,
    );
  }

  void _startRecommendedAutoSlide(int itemCount) {
    _recommendedTimer?.cancel();
    if (itemCount <= 2) return;
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) return;

    _recommendedTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_recommendedScrollController.hasClients) return;

      _recommendedScrollIndex++;
      final cardWidth = 165.0 + 12.0; // card width + separator
      final maxScroll = _recommendedScrollController.position.maxScrollExtent;
      final targetOffset = _recommendedScrollIndex * cardWidth;

      if (targetOffset >= maxScroll) {
        _recommendedScrollIndex = 0;
        _recommendedScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      } else {
        _recommendedScrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  Future<void> _checkRatingPrompt() async {
    if (!_isCurrentHomeRoute) return;
    final shouldPrompt = await AppRatingService.shouldPromptRating();
    if (!shouldPrompt || !_isCurrentHomeRoute) return;

    await AppRatingService.markPromptShown();
    if (!_isCurrentHomeRoute) return;
    _showRatingDialog();
  }

  void _showRatingDialog() {
    if (!_isCurrentHomeRoute) return;
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Star icon ──
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [kGradStart, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 2.5,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              kGold.withValues(alpha: .3),
                              kGold,
                              kGold.withValues(alpha: .3),
                            ],
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20),
                          ),
                        ),
                      ),
                    ),
                    const Center(
                      child: Icon(
                        Icons.star_rounded,
                        size: 36,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // ── Title ──
              Text(
                t.t('rating.title'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // ── Subtitle ──
              Text(
                t.t('rating.subtitle'),
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              // ── Stars row ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(
                      Icons.star_rounded,
                      size: 32,
                      color: kGold.withValues(alpha: .7 + (i * .075)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // ── Rate Now button ──
              GestureDetector(
                onTap: () async {
                  Navigator.pop(ctx);
                  await AppRatingService.markUserRated();
                  await AppRatingService.requestNativeReview();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      t.t('rating.rateNow'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── Later button ──
              GestureDetector(
                onTap: () async {
                  Navigator.pop(ctx);
                  await AppRatingService.markUserDeclined();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(
                        alpha: isDark ? .4 : .6,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      t.t('rating.later'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // ── Never ask ──
              GestureDetector(
                onTap: () async {
                  Navigator.pop(ctx);
                  await AppRatingService.markUserRated(); // Treat as "don't ask again"
                },
                child: Text(
                  t.t('rating.noThanks'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant.withValues(alpha: .5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _startBannerTimer(int count) {
    _bannerTimer?.cancel();
    if (count <= 1) return;
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_bannerController.hasClients) return;
      final next = (_bannerPage + 1) % count;
      _bannerController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _openSearchSheet(BuildContext context) {
    final lang = ref.read(languageProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProviderScope(
        parent: ProviderScope.containerOf(context),
        child: SearchSheet(languageCode: lang.languageCode, isAr: lang.isRTL),
      ),
    );
  }

  void _showRemoveFavDialog(FavoriteService fav, WidgetRef r) {
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = ref.read(languageProvider).isRTL;
    final displayName = isAr && fav.nameAr.isNotEmpty ? fav.nameAr : fav.name;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444)
                    .withValues(alpha: isDark ? .15 : .08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Color(0xFFEF4444),
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                t.t('home.removeFavorite'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          t.t('home.removeFavoriteMsg').replaceAll('{name}', displayName),
          style: TextStyle(
            fontSize: 14,
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              t.t('home.cancel'),
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pop(dialogCtx);
              r.read(favoritesProvider.notifier).remove(fav.id);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withValues(alpha: .3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                t.t('home.remove'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showNetworkError() {
    if (!_isCurrentHomeRoute) return;
    final isAr = ref.read(languageProvider).isRTL;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isAr
                    ? 'تعذّر الاتصال. تحقق من الإنترنت وأعد المحاولة.'
                    : 'Connection failed. Check your internet and try again.',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: isAr ? 'إعادة' : 'Retry',
          textColor: Colors.white,
          onPressed: _refreshCategories,
        ),
      ),
    );
  }

  Future<void> _loadUserInfo() async {
    try {
      final u = await UserPreferences.getUser();
      if (!mounted) return;
      if (u != null) {
        ref.read(authProvider.notifier).setUser(u);
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (mounted) {
            ref
                .read(loginStatusProvider.notifier)
                .checkLoginStatus(
                  u.encryptedUserID,
                  context,
                  allowSurvey: true,
                  ref: ref,
                );
          }
        });
      }
    } catch (e) {
      debugPrint("❌ Error loading user: $e");
    }
  }

  Widget _buildBotFAB() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => showChatBotSheet(context),

      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [kGradStart, kGradMiddle, kGradEnd],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kGold.withValues(alpha: .3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: kGradMiddle.withValues(alpha: isDark ? .4 : .3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: kGradStart.withValues(alpha: .2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              'assets/icons/Obaid_icon.png',
              width: 35,
              height: 35,
              fit: BoxFit.cover, // Keeps the full icon visible
            ),

            // Online dot
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF4ADE80),
                  border: Border.all(color: kGradEnd, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4ADE80).withValues(alpha: .5),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBase64Avatar(String base64String, {String fallback = ''}) {
    try {
      final clean = base64String.contains(',')
          ? base64String.split(',').last
          : base64String;
      final bytes = base64Decode(clean);
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: 48,
        height: 48,
        errorBuilder: (_, _, _) => _avatarInitial(fallback),
      );
    } catch (_) {
      return _avatarInitial(fallback);
    }
  }

  Widget _avatarInitial(String name) {
    final initial = name.trim().isNotEmpty
        ? name.trim().characters.first.toUpperCase()
        : '?';
    return Container(
      color: Colors.white.withValues(alpha: 0.20),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Future<void> _refreshCategories() async {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;

    try {
      // Fetch and parse the latest Remote Config values.
      await RemoteConfigService().refresh();

      if (!mounted) return;

      // Clear the cached Riverpod announcement list.
      ref.invalidate(announcementsProvider);

      // Immediately rebuild with the updated value.
      final announcements = ref.read(announcementsProvider);

      debugPrint(
        '📢 UI announcements after refresh: '
        '${announcements.length}',
      );

      if (announcements.isEmpty) {
        _bannerTimer?.cancel();
        _bannerPage = 0;
      }

      final user = ref.read(userProvider);
      final userType = user?.customerType ?? 'I';

      await ref
          .read(homeUIProvider.notifier)
          .forceRefreshCategories(userType, locale.languageCode);

      await _loadUserInfo();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 10),
              Text(
                locale.languageCode == 'ar'
                    ? 'تم تحديث البيانات'
                    : 'Data refreshed',
              ),
            ],
          ),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e, stack) {
      debugPrint('❌ Error refreshing: $e');
      debugPrintStack(stackTrace: stack);

      if (mounted) {
        _showNetworkError();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    _homeRoute = route;
    if (route is PageRoute) RouteTracker().subscribe(this, route);
  }

  @override
  void dispose() {
    currentUser.removeListener(_syncAuthFromCurrentUser);
    _bannerTimer?.cancel();
    _recommendedTimer?.cancel();
    _bannerController.dispose();
    _recommendedScrollController.dispose();
    _pendingRequestsScrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    RouteTracker().unsubscribe(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {}

  void _syncAuthFromCurrentUser() {
    final user = currentUser.value;
    if (!mounted || user == null) return;

    final authUser = ref.read(authProvider).user;
    if (identical(authUser, user)) return;

    debugPrint('[HOME AUTH] Syncing authenticated session into HomeScreen.');
    ref.read(authProvider.notifier).setUser(user);
  }

  @override
  void didPopNext() {
    if (!_isCurrentHomeRoute) return;

    debugPrint('[HOME AUTH] Home route resumed after another screen.');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_isCurrentHomeRoute) return;

      try {
        final u = await UserPreferences.getUser();

        // Widget may have been disposed while awaiting preferences.
        if (!_isCurrentHomeRoute) return;

        if (u == null) return;

        if (ref.read(authProvider).user?.id != u.id) {
          ref.read(authProvider.notifier).setUser(u);
        }

        // Check again immediately before accessing ref.
        if (!_isCurrentHomeRoute) return;

        await ref
            .read(loginStatusProvider.notifier)
            .checkLoginStatus(
              u.encryptedUserID,
              context,
              allowSurvey: true,
              ref: ref,
            );

        if (_homeDataLoadPending && _isCurrentHomeRoute) {
          _homeDataLoadPending = false;
          await _fetchHomeCategories(ref.read(homeUIProvider.notifier));
        }
      } catch (e, stackTrace) {
        if (!_isCurrentHomeRoute) return;

        debugPrint('❌ didPopNext error: $e');
        debugPrintStack(stackTrace: stackTrace);
      }
    });
  }

  @override
  Future<void> didPush() async {
    debugPrint("Screen view: ${RouteTracker.currentScreenName}");
  }

  void _handleTabChange(int index) =>
      ref.read(homeUIProvider.notifier).setTab(index);

  void _handleNavigation(String route) {
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final user = ref.watch(userProvider);
    final isLoggedIn = ref.watch(isLoggedInProvider);
    final categories = ref.watch(categoriesProvider);

    switch (route.toLowerCase()) {
      case 'myaddress':
        context.push(
          '/more/my-address',
          extra: {
            'isRTL': languageState.isRTL,
            'translate': languageNotifier.t,
          },
        );
        break;
      case 'suggestionsandcomplaints':
        context.push('/suggestions&complaints');
        break;
      case 'thinkgreen':
        context.push('/more/thinkgreen');
        break;
      case 'tawasul':
        context.push('/more/tawasul');
        break;
      case 'myland':
        if (isLoggedIn && user != null) {
          context.push('/myland');
        } else {
          context.go('/login');
        }
        break;
      case 'services':
        context.go(
          '/service-categories',
          extra: {'categories': categories, 'isLoggedIn': isLoggedIn},
        );
        break;
      case 'ideas':
        context.push('/suggestions&complaints/ideas');
        break;
      case 'quickpay':
        context.push('/quickpay');
        break;
      case 'ejaar':
        if (isLoggedIn && user != null) {
          final uri = Uri.parse(AppRoutes.ejaar).replace(
            queryParameters: {
              'mobile': '1',
              'lang': languageState.isRTL ? 'ar' : 'en',
              'CustomerID': user.encryptedUserID,
              'customerType': user.customerType,
              'UserName': user.username,
            },
          );
          context.push(
            '/webview',
            extra: {'pageUrl': uri.toString(), 'pageTitle': route},
          );
        } else {
          context.push('/login');
        }
        break;
      case 'rukhsati':
        if (isLoggedIn && user != null) {
          final uri = Uri.parse(AppRoutes.rukhsati).replace(
            queryParameters: {
              'mobile': '1',
              'lang': languageState.isRTL ? 'ar' : 'en',
              'CustomerID': user.encryptedUserID,
              'customerType': user.customerType,
              'UserName': user.username,
            },
          );
          context.push(
            '/webview',
            extra: {'pageUrl': uri.toString(), 'pageTitle': route},
          );
        } else {
          context.push('/login');
        }
        break;
      default:
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Route "$route" not found')));
    }
  }

  Future<void> _openService(Map<String, dynamic> s) async {
    final svcId = (s['Id'] ?? s['ID'] ?? s['ServiceID'] ?? '0').toString();

    // ── DEBUG: Print the service map to check FixedServices field ──
    debugPrint('🔍 _openService called for: $svcId');
    debugPrint('🔍 FixedServices value: ${s['FixedServices']}');
    debugPrint('🔍 FixedServices type: ${s['FixedServices']?.runtimeType}');
    debugPrint('🔍 _isFixedService result: ${_isFixedService(s)}');
    debugPrint('🔍 ServiceLink: ${s['ServiceLink']}');
    debugPrint('🔍 All keys: ${s.keys.toList()}');

    // ... rest of method

    HapticFeedback.lightImpact();

    final user = ref.read(authProvider).user;
    final t = ref.read(languageProvider.notifier);
    final lang = ref.read(languageProvider).languageCode;

    // ── Login check ──
    if (user == null) {
      context.push('/login');
      return;
    }

    // ── Customer type compatibility check ──
    final st = (s['CustomerType'] ?? s['Customer_Type'] ?? s['Type'] ?? 'B')
        .toString()
        .toUpperCase()
        .trim();
    final ut = _ut(user.customerType);
    final ok =
        st == 'B' ||
        st.isEmpty ||
        st == ut ||
        (ut == 'I' && (st == 'CUSTOMER' || st == '0')) ||
        (ut == 'C' && (st == 'COMPANY' || st == '1'));

    if (!ok) {
      DialogUtils.showSnackBar(
        context,
        t.t('servicesList.notAvailableForAccount'),
        isError: true,
      );
      return;
    }

    // ── Block check ──
    try {
      final r = await ref.read(
        checkCustomerBlockProvider(
          CheckCustomerBlockParams(
            customerId: user.encryptedUserID,
            licenseNo: s['LicenseNo'] ?? '',
            customerType: user.customerType,
            msg: '',
          ),
        ).future,
      );
      if (!_isCurrentHomeRoute) return;
      if (r.isBlocked) {
        DialogUtils.showSnackBar(
          context,
          r.message.isNotEmpty ? r.message : t.t('servicesList.serviceBlocked'),
          isError: true,
        );
        return;
      }
    } catch (_) {
      if (!mounted) return;
      DialogUtils.showSnackBar(
        context,
        t.t('servicesList.verificationFailed'),
        isError: true,
      );
      return;
    }

    // ── Encrypt customer ID ──
    final enc = await ref.read(encryptCustomerIdProvider(user.id).future);
    if (!mounted || enc == null) {
      DialogUtils.showSnackBar(
        context,
        t.t('servicesList.encryptionFailed'),
        isError: true,
      );
      return;
    }

    final serviceId = int.tryParse(svcId) ?? 0;

    // ── Route based on service type ──
    if (_isFixedService(s)) {
      // General form (fixed service)
      context.push(
        '/service-categories/service-list/general-form',
        extra: {
          'serviceId': serviceId.toString(),
          'serviceName': s['Name'] ?? '',
          'serviceIcon': s['Icon'] ?? '',
          'userId': enc,
          'customerType': user.customerType,
        },
      );
    } else {
      final serviceLink = (s['ServiceLink'] ?? '').toString();
      if (serviceLink.startsWith('http')) {
        // Web form service
        context.push(
          '/service-categories/service-list/apply',
          extra: {
            'baseUrl': serviceLink,
            'userId': enc,
            'customerType': user.customerType,
            'userName': user.username,
            'lang': lang,
            'serviceName': s['Name'] ?? '',
            'serviceIcon': s['Icon'] ?? '',
          },
        );
      } else if (serviceLink.isNotEmpty) {
        // Internal navigation route
        _handleNavigation(serviceLink);
      }
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);
    final homeState = ref.watch(homeUIProvider);

    return PopScope(
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (_isExiting) return;
        _isExiting = true;
        final bool? exit = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              languageState.isRTL ? "تأكيد الخروج" : "Exit App",
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            content: Text(
              languageState.isRTL
                  ? "هل أنت متأكد أنك تريد الخروج من التطبيق؟"
                  : "Are you sure you want to exit the app?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(languageState.isRTL ? "لا" : "No"),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kBrand),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(languageState.isRTL ? "نعم" : "Yes"),
              ),
            ],
          ),
        );
        _isExiting = false;
        if (exit ?? false) system_nav.pop();
      },
      child: Directionality(
        textDirection: languageState.isRTL
            ? TextDirection.rtl
            : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: kSurface,
          body: Stack(
            fit: StackFit.expand,
            children: [
              _buildCurrentScreen(),
              if (homeState.showNotifications)
                Positioned.fill(
                  child: Stack(
                    children: [
                      GestureDetector(
                        onTap: () => ref
                            .read(homeUIProvider.notifier)
                            .hideNotifications(),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.4),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _buildNotificationPanel(),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          floatingActionButton: _buildBotFAB(),
        ),
      ),
    );
  }

  Widget _buildCurrentScreen() {
    final homeState = ref.watch(homeUIProvider);
    final user = ref.watch(userProvider);
    final isLoggedIn = ref.watch(isLoggedInProvider);

    switch (homeState.currentTabIndex) {
      case 0:
        return _buildHomeScreen();
      case 1:
        return ServiceCatalogScreen(
          categories: ref.watch(categoriesProvider),
          isLoggedIn: isLoggedIn,
        );
      case 2:
        return QuickPayScreen();

      case 3:
        return WalletScreen(user: user);
      case 4:
        return MoreScreenWidget(
          user: user,
          onShowLogoutDialog: () => DialogUtils.showLogoutDialog(
            context,
            ref,
            onLogout: () async {
              await logout(context, user, ref);
            },
          ),
          onTabChange: _handleTabChange,
          onNavigate: _handleNavigation,
        );
      default:
        return _buildHomeScreen();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HOME SCREEN
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildHomeScreen() {
    final router = ref.watch(routerProvider);
    final languageState = ref.watch(languageProvider);
    final isLoggedIn = ref.watch(authProvider).isAuthenticated;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final announcements = ref.watch(announcementsProvider);
    final hasAnnouncements = announcements.isNotEmpty;

    return Directionality(
      textDirection: languageState.isRTL
          ? TextDirection.rtl
          : TextDirection.ltr,
      child: RefreshIndicator(
        onRefresh: _refreshCategories,
        color: kGradStart,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: Column(
            children: [
              _buildHomeHeader(router),
              if (hasAnnouncements) _buildAnnouncementsBanner(),
              // Pull content up behind the wave when no announcements
              Transform.translate(
                offset: Offset(0, hasAnnouncements ? 0 : -14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  // constraints: const BoxConstraints(maxWidth: 848),
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFF0F3F9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 18),
                      if (isLoggedIn) ...[
                        _buildPendingWalletRequests(),
                        const SizedBox(height: 10),
                        _buildRecommendedServices(),
                      ],
                      _buildFavorites(),
                      _buildMainServices(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPendingWalletRequests() {
    final user = ref.watch(userProvider);
    final language = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    if (user == null || user.id.isEmpty) return const SizedBox.shrink();

    final params = MyRequestsParams(
      customerId: user.id,
      customerType: user.customerTypeInt == '1' ? 0 : 1,
      language: language.languageCode,
    );
    final requestsAsync = ref.watch(fetchMyRequestsDataProvider(params));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    return requestsAsync.maybeWhen(
      data: (requests) {
        const pendingStatuses = {
          'pending',
          'forwarded',
          'forwarded to user',
          'draft',
          'approvalpending',
          'approval pending',
          'تم الحفظ',
        };
        final pending = requests
            .where(
              (request) =>
                  pendingStatuses.contains(request.status.trim().toLowerCase()),
            )
            .take(3)
            .toList();
        if (pending.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              languageNotifier.t('wallet.myRequests'),
              Icons.assignment_rounded,
              scheme,
              isDark,
              count: pending.length,
              actionText: languageNotifier.t('dashboard.viewAll'),
              onAction: () => context.push('/wallet/my-requests'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 220,
              child: ListView.separated(
                controller: _pendingRequestsScrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(2, 2, 16, 6),
                itemCount: pending.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, index) => SizedBox(
                  width: 320,
                  child: _buildHomeRequestCard(
                    pending[index],
                    isDark: isDark,
                    isArabic: language.isRTL,
                  ),
                ),
              ),
            ),
            if (pending.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _RecommendedScrollIndicator(
                  scrollController: _pendingRequestsScrollController,
                  itemCount: pending.length,
                  cardWidth: 310,
                  isDark: isDark,
                ),
              ),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  Widget _buildHomeRequestCard(
    MyRequestModel request, {
    required bool isDark,
    required bool isArabic,
  }) {
    final primary = Colors.white;
    final secondary = Colors.white.withValues(alpha: .78);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      color: isDark ? const Color(0xFF172033) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: kGradMiddle.withValues(alpha: isDark ? .25 : .14),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: isDark
                    ? Theme.of(context).colorScheme.surfaceContainerHigh
                    : Theme.of(context).colorScheme.surfaceContainerLowest,
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 64,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: 1.5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          kGold.withValues(alpha: .3),
                          kGold,
                          kGold.withValues(alpha: .3),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push(
                  '/wallet/my-requests/request-details',
                  extra: {'reqId': request.referenceNo},
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.assignment_outlined,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  request.serviceName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${request.referenceNo}  •  ${request.date}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: secondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (request.paymentPending)
                            SizedBox(
                              height: 32,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(9),
                                  onTap: () {
                                    ref.read(quickPayProvider.notifier).reset();
                                    ref
                                        .read(quickPayPrefillProvider.notifier)
                                        .state = request
                                        .referenceNo;
                                    context.push('/quickpay');
                                  },
                                  child: Ink(
                                    decoration: BoxDecoration(
                                      color: kGold,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.credit_card_rounded,
                                          color: kGradMiddle,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          ref
                                              .read(languageProvider.notifier)
                                              .t('requests.payNow'),
                                          style: const TextStyle(
                                            color: kGradMiddle,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF4DB),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                request.status,
                                style: const TextStyle(
                                  color: Color(0xFF9A6700),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      RequestProgressCard(
                        status: request.status,
                        isArabic: isArabic,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HEADER
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildHomeHeader(GoRouter router) {
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final user = ref.watch(userProvider);
    final isLoggedIn = ref.watch(isLoggedInProvider);
    final authState = ref.watch(authProvider);
    final notificationState = ref.watch(notificationProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notificationCount = notificationState.notifications.fold<int>(
      0,
      (sum, n) => sum + (n.isRead ? 0 : 1),
    );
    final announcements = ref.watch(announcementsProvider);
    final hasAnnouncements = announcements.isNotEmpty;
    // final hasAnnouncements = false;
    final isRTL = languageState.isRTL;

    final headerContent = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [headerDark, headerPrimary, headerSecondary],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ── Radial glow (top-right) ──
            Positioned(
              top: -20,
              right: isRTL ? null : -20,
              left: isRTL ? -20 : null,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.07),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // ── Radial glow (bottom-left) ──
            Positioned(
              bottom: 40,
              left: isRTL ? null : 30,
              right: isRTL ? 30 : null,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // ── Dot pattern ──
            Positioned.fill(child: CustomPaint(painter: DotPainter())),

            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                hasAnnouncements ? 24 : 72,
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Top bar: Logo + Language + Notifications ──
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.20),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/icons/fujmun.png',
                          width: 34,
                          height: 34,
                          semanticLabel: 'Fujmun Logo',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isRTL ? 'بلدية الفجيرة' : 'Fujairah Municipality',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Text(
                              isRTL ? 'Fujairah Municipality' : 'بلدية الفجيرة',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55),
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _headerIconBtn(
                        key: TutorialHelper.langugaeToggleIconKey,
                        onTap: () => languageNotifier.toggleLanguage(),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.language_rounded,
                              color: Colors.white.withValues(alpha: 0.90),
                              size: 14,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              isRTL ? 'EN' : 'ع',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Stack(
                        key: TutorialHelper.notificationIconKey,
                        clipBehavior: Clip.none,
                        children: [
                          _headerIconBtn(
                            onTap: () =>
                                context.push('/more/user-notifications'),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          if (notificationCount > 0)
                            Positioned(
                              right: isRTL ? null : -3,
                              left: isRTL ? -3 : null,
                              top: -3,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade500,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 14,
                                  minHeight: 14,
                                ),
                                child: Text(
                                  notificationCount > 99
                                      ? '99+'
                                      : '$notificationCount',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── User info section ──
                  Row(
                    key: TutorialHelper.userInfoSectionKey,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              languageNotifier.t('dashboard.welcomeBack'),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.65),
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            authState.isLoading
                                ? Container(
                                    width: 140,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  )
                                : Text(
                                    isLoggedIn && user != null
                                        ? (isRTL
                                              ? user.familyNameAr
                                              : user.fullNameEn)
                                        : languageNotifier.t('guest.title'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                            const SizedBox(height: 6),
                            if (isLoggedIn && user != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.20),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      color: Colors.amber.shade400,
                                      size: 12,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isRTL
                                          ? 'مواطن موثّق'
                                          : 'Verified Citizen',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (isLoggedIn && user != null)
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.15),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: user.picture.isNotEmpty
                                ? _buildBase64Avatar(
                                    user.picture,
                                    fallback: isRTL
                                        ? user.familyNameAr
                                        : user.fullNameEn,
                                  )
                                : _avatarInitial(
                                    isRTL ? user.familyNameAr : user.fullNameEn,
                                  ),
                          ),
                        )
                      else if (!authState.isLoading)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  color: Colors.white.withValues(alpha: 0.80),
                                  size: 14,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                isRTL ? 'زائر' : 'Guest',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  // ── Guest login card ──
                  if (!isLoggedIn && user == null && !authState.isLoading) ...[
                    const SizedBox(height: 14),
                    GuestLoginCard(
                      key: const ValueKey('guestCard'),
                      title: languageNotifier.t('guest.exploreApp'),
                      message: languageNotifier.t('guest.loginMessage'),
                      buttonText: languageNotifier.t('guest.loginButton'),
                    ),
                  ],
                  const SizedBox(height: 20),

                  // ── Search bar ──
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () => _openSearchSheet(context),
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: scheme.onSurfaceVariant,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  languageNotifier.t('dashboard.search'),
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () async {
                                    final isArabic = ref
                                        .read(languageProvider)
                                        .isRTL;
                                    final result =
                                        await showModalBottomSheet<String>(
                                          context: context,
                                          isScrollControlled: true,
                                          backgroundColor: Colors.transparent,
                                          builder: (_) => VoiceAssistantSearch(
                                            isArabic: isArabic,
                                          ),
                                        );
                                    if (result != null &&
                                        result.trim().isNotEmpty) {
                                      if (!mounted) return;
                                      showModalBottomSheet(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (_) => ProviderScope(
                                          parent: ProviderScope.containerOf(
                                            context,
                                          ),
                                          child: SearchSheet(
                                            languageCode: isArabic
                                                ? 'ar'
                                                : 'en',
                                            isAr: isArabic,
                                            initialQuery: result.trim(),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: kGradStart.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.mic_rounded,
                                      color: kGradStart,
                                      size: 17,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: kGradStart.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.tune_rounded,
                                  color: kGradStart,
                                  size: 17,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    // ── Wave clip when no announcements, flat when announcements exist ──
    if (hasAnnouncements) {
      return headerContent;
    }

    return Container(
      color: isDark ? const Color(0xFF0F1115) : const Color(0xFFF0F3F9),
      child: ClipPath(
        clipper: const _HomeHeaderWaveClipper(),
        clipBehavior: Clip.antiAlias,
        child: headerContent,
      ),
    );
  }

  Widget _headerIconBtn({
    Key? key,
    required VoidCallback onTap,
    required Widget child,
  }) => InkWell(
    key: key,
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: child,
    ),
  );

  // ══════════════════════════════════════════════════════════════════════════
  // ANNOUNCEMENTS BANNER
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildAnnouncementsBanner() {
    final languageState = ref.watch(languageProvider);
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final announcements = ref.watch(announcementsProvider);

    if (announcements.isEmpty) return const SizedBox.shrink();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startBannerTimer(announcements.length);
    });

    return StatefulBuilder(
      builder: (context, setLocal) {
        return Column(
          key: TutorialHelper.announcementsTitleKey,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    kGradStart.withValues(alpha: isDark ? .2 : .08),
                    kGradEnd.withValues(alpha: isDark ? .05 : .02),
                  ],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: kGold.withValues(alpha: isDark ? .35 : .25),
                    width: 1,
                  ),
                ),
              ),
              child: SizedBox(
                height: 80,
                child: PageView.builder(
                  controller: _bannerController,
                  onPageChanged: (p) {
                    setLocal(() => _bannerPage = p);
                    setState(() => _bannerPage = p);
                  },
                  itemCount: announcements.length,
                  itemBuilder: (_, i) {
                    final ann = announcements[i];
                    final msg = ann.message(languageState.languageCode);

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          // ── Left gradient strip ──
                          Container(
                            width: 4,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [kGradStart, kGold],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // ── Icon container ──
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [kGradStart, kGradEnd],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: kGradMiddle.withValues(
                                    alpha: isDark ? .15 : .2,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    height: 1.5,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          kGold.withValues(alpha: .3),
                                          kGold,
                                          kGold.withValues(alpha: .3),
                                        ],
                                      ),
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(12),
                                        topRight: Radius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                const Center(
                                  child: Icon(
                                    Icons.campaign_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),

                          // ── Content ──
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    // NOTICE badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [kGradStart, kGradMiddle],
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                        boxShadow: [
                                          BoxShadow(
                                            color: kGradMiddle.withValues(
                                              alpha: .2,
                                            ),
                                            blurRadius: 4,
                                            offset: const Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        t.t('home.notice'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 7.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    // Municipality label
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: kGold.withValues(
                                          alpha: isDark ? .12 : .08,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: kGold.withValues(alpha: .3),
                                          width: .5,
                                        ),
                                      ),
                                      child: Text(
                                        t.t('notifications.municipality'),
                                        style: const TextStyle(
                                          fontSize: 8,
                                          fontWeight: FontWeight.w700,
                                          color: kGold,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    // Page indicator
                                    if (announcements.length > 1)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: scheme.onSurfaceVariant
                                              .withValues(alpha: .08),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          '${i + 1}/${announcements.length}',
                                          style: TextStyle(
                                            fontSize: 8,
                                            fontWeight: FontWeight.w800,
                                            color: scheme.onSurfaceVariant
                                                .withValues(alpha: .6),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  msg,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),

                          // ── Dot indicators (vertical) ──
                          if (announcements.length > 1)
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(announcements.length, (
                                dot,
                              ) {
                                final active = dot == _bannerPage;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  width: 4,
                                  height: active ? 16 : 4,
                                  decoration: BoxDecoration(
                                    gradient: active
                                        ? const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [kGradStart, kGold],
                                          )
                                        : null,
                                    color: active
                                        ? null
                                        : scheme.onSurfaceVariant.withValues(
                                            alpha: .2,
                                          ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                );
                              }),
                            ),
                          const SizedBox(width: 12),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // RECOMMENDED SERVICES
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildRecommendedServices() {
    final t = ref.read(languageProvider.notifier);
    final languageState = ref.watch(languageProvider);
    final recommendedAsync = ref.watch(recommendedServicesProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRTL = languageState.isRTL;

    Widget header(int? count) => _sectionHeader(
      t.t('home.recommended_service'),
      Icons.auto_awesome_rounded,
      scheme,
      isDark,
      count: count,
    );

    return recommendedAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header(null),
          const SizedBox(height: 12),
          SizedBox(
            height: 118,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(2, 2, 16, 6),
              itemCount: 4,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _shimmerCard(isDark),
              ),
            ),
          ),
        ],
      ),
      error: (e, _) => _buildErrorCard(
        t.t('home.failedToLoadServices'),
        onRetry: () => ref.invalidate(recommendedServicesProvider),
      ),
      data: (services) {
        if (services.isEmpty) return const SizedBox.shrink();

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _startRecommendedAutoSlide(services.length);
        });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header(services.length),
            const SizedBox(height: 14),
            NotificationListener<UserScrollNotification>(
              onNotification: (notification) {
                // Reset auto-slide timer on manual interaction
                _recommendedScrollIndex = 0;
                _startRecommendedAutoSlide(services.length);
                return false;
              },
              child: SizedBox(
                height: 118,
                child: ListView.separated(
                  controller: _recommendedScrollController,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(2, 2, 16, 6),
                  itemCount: services.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final service = services[index];
                    final svcId = service['Id']?.toString() ?? '';
                    final name = service['Name'] ?? '';
                    debugPrint('RECOMMENDED SERVICE DATA: $service');
                    debugPrint('SERVICE ID: ${service['Id']}');
                    return TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: Duration(milliseconds: 450 + (index * 80)),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(20 * (1 - value), 0),
                          child: child,
                        ),
                      ),
                      child: GestureDetector(
                        onTap: () => _openService(service),
                        child: Container(
                          width: 165,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: kGradStart.withValues(
                                  alpha: isDark ? .18 : .10,
                                ),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                              if (!isDark)
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: .03),
                                  blurRadius: 3,
                                  offset: const Offset(0, 1),
                                ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Stack(
                              children: [
                                // ── Full card background ──
                                Positioned.fill(
                                  child: Container(
                                    color: isDark
                                        ? scheme.surfaceContainerHigh
                                        : scheme.surfaceContainerLowest,
                                  ),
                                ),

                                // ── Top gradient header band ──
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          kGradStart,
                                          kGradMiddle,
                                          kGradEnd,
                                        ],
                                      ),
                                    ),
                                    child: Stack(
                                      children: [
                                        // Gold top accent line
                                        Positioned(
                                          top: 0,
                                          left: 0,
                                          right: 0,
                                          child: Container(
                                            height: 1.5,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  kGold.withValues(alpha: .3),
                                                  kGold,
                                                  kGold.withValues(alpha: .3),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        // Decorative circles
                                        Positioned(
                                          top: -12,
                                          right: isRTL ? null : -12,
                                          left: isRTL ? -12 : null,
                                          child: Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white.withValues(
                                                alpha: .06,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: -8,
                                          left: isRTL ? null : -8,
                                          right: isRTL ? -8 : null,
                                          child: Container(
                                            width: 26,
                                            height: 26,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white.withValues(
                                                alpha: .04,
                                              ),
                                            ),
                                          ),
                                        ),
                                        // Header content: logo + index + star
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: Row(
                                            children: [
                                              // Logo circle
                                              Container(
                                                width: 26,
                                                height: 26,
                                                margin: const EdgeInsets.only(
                                                  top: 7,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withValues(alpha: .18),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withValues(alpha: .25),
                                                    width: .5,
                                                  ),
                                                ),
                                                child: ClipOval(
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(4),
                                                    child: Image.asset(
                                                      'assets/icons/logo.png',
                                                      colorBlendMode:
                                                          BlendMode.srcIn,
                                                      errorBuilder: (_, _, _) =>
                                                          const Icon(
                                                            Icons
                                                                .account_balance_rounded,
                                                            color: Colors.white,
                                                            size: 12,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              // Index badge
                                              Container(
                                                margin: const EdgeInsets.only(
                                                  top: 7,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 5,
                                                      vertical: 1.5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: kGold.withValues(
                                                    alpha: .25,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: kGold.withValues(
                                                      alpha: .5,
                                                    ),
                                                    width: .5,
                                                  ),
                                                ),
                                                child: Text(
                                                  '#${(index + 1).toString().padLeft(2, '0')}',
                                                  style: const TextStyle(
                                                    color: kGold,
                                                    fontSize: 7,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ),
                                              const Spacer(),
                                              // Star icon
                                              Container(
                                                margin: const EdgeInsets.only(
                                                  top: 7,
                                                ),
                                                padding: const EdgeInsets.all(
                                                  3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withValues(alpha: .12),
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withValues(alpha: .18),
                                                    width: .5,
                                                  ),
                                                ),
                                                child: const Icon(
                                                  Icons.auto_awesome_rounded,
                                                  color: kGold,
                                                  size: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // ── Border frame ──
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isDark
                                            ? kGradMiddle.withValues(alpha: .2)
                                            : scheme.outlineVariant.withValues(
                                                alpha: .4,
                                              ),
                                      ),
                                    ),
                                  ),
                                ),

                                // ── Content area (below header) ──
                                Positioned(
                                  top: 43,
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      10,
                                      3,
                                      10,
                                      8,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Service name
                                        Expanded(
                                          child: Text(
                                            name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: scheme.onSurface,
                                              height: 1.3,
                                              letterSpacing: -0.1,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        // Bottom row: recommended tag + arrow
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 2.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? kGradStart.withValues(
                                                        alpha: .1,
                                                      )
                                                    : kGradStart.withValues(
                                                        alpha: .05,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                border: Border.all(
                                                  color: kGradStart.withValues(
                                                    alpha: .15,
                                                  ),
                                                  width: .5,
                                                ),
                                              ),
                                              child: Text(
                                                t.t('home.recommended'),
                                                style: TextStyle(
                                                  fontSize: 7.5,
                                                  color: isDark
                                                      ? kAccents0
                                                      : kGradStart,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.2,
                                                ),
                                              ),
                                            ),
                                            const Spacer(),
                                            // Arrow button
                                            Container(
                                              width: 22,
                                              height: 22,
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    kGradStart,
                                                    kGradMiddle,
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: kGradStart
                                                        .withValues(alpha: .25),
                                                    blurRadius: 4,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: Icon(
                                                isRTL
                                                    ? Icons
                                                          .arrow_back_ios_rounded
                                                    : Icons
                                                          .arrow_forward_ios_rounded,
                                                size: 10,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // ── Favorite button ──
                                Positioned(
                                  top: 29,
                                  right: isRTL ? null : 8,
                                  left: isRTL ? 8 : null,
                                  child: Consumer(
                                    builder: (_, r, _) {
                                      final isFav = r
                                          .watch(favoritesProvider)
                                          .any((f) => f.id == svcId);
                                      return GestureDetector(
                                        onTap: () => r
                                            .read(favoritesProvider.notifier)
                                            .toggle(
                                              FavoriteService.fromServiceMap(
                                                service,
                                              ),
                                            ),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: isFav
                                                ? const Color(0xFFFFF1F2)
                                                : (isDark
                                                      ? scheme
                                                            .surfaceContainerHighest
                                                      : Colors.white),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isFav
                                                  ? const Color(0xFFEF4444)
                                                        .withValues(alpha: .35)
                                                  : scheme.outlineVariant
                                                        .withValues(
                                                          alpha: isDark
                                                              ? .3
                                                              : .5,
                                                        ),
                                              width: .5,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: .1,
                                                ),
                                                blurRadius: 5,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            child: Icon(
                                              isFav
                                                  ? Icons.favorite_rounded
                                                  : Icons
                                                        .favorite_border_rounded,
                                              key: ValueKey(isFav),
                                              size: 11,
                                              color: isFav
                                                  ? const Color(0xFFEF4444)
                                                  : scheme.onSurfaceVariant,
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
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // ── Scroll indicator dots ──
            if (services.length > 2)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _RecommendedScrollIndicator(
                  scrollController: _recommendedScrollController,
                  itemCount: services.length,
                  cardWidth: 165.0 + 12.0,
                  isDark: isDark,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _shimmerCard(bool isDark) {
    final base = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.black.withValues(alpha: 0.04);
    final highlight = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.07);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1500),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        final pulse = ((value * 6.28).abs() % 6.28);
        final p = (pulse < 3.14) ? pulse / 3.14 : 2.0 - (pulse / 3.14);
        final pulseColor = Color.lerp(base, highlight, p)!;
        return Container(
          width: 165,
          height: 118,
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Container(
                height: 40,
                decoration: BoxDecoration(
                  color: kGradStart.withValues(alpha: isDark ? 0.18 : 0.08),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .08),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 28,
                      height: 12,
                      decoration: BoxDecoration(
                        color: pulseColor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        height: 9,
                        decoration: BoxDecoration(
                          color: pulseColor,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 70,
                        height: 9,
                        decoration: BoxDecoration(
                          color: pulseColor,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 44,
                            height: 16,
                            decoration: BoxDecoration(
                              color: pulseColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: pulseColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FAVORITES SECTION
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildFavorites() {
    final favorites = ref.watch(favoritesProvider);
    final languageState = ref.watch(languageProvider);
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (favorites.isEmpty) return const SizedBox.shrink();

    const maxVisible = 3;
    final showAll = favorites.length <= maxVisible;
    final visible = showAll ? favorites : favorites.take(maxVisible).toList();
    final remaining = favorites.length - maxVisible;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          t.t('home.myFavorites'),
          Icons.favorite_rounded,
          scheme,
          isDark,
          count: favorites.length,
          actionText: showAll ? null : t.t('dashboard.viewAll'),
          onAction: showAll
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FavoritesScreen()),
                ),
        ),
        const SizedBox(height: 12),
        ...visible.asMap().entries.map((entry) {
          final i = entry.key;
          final fav = entry.value;

          return FadeInItem(
            delay: i * 50,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Consumer(
                builder: (_, r, _) {
                  final isFav = r
                      .watch(favoritesProvider)
                      .any((f) => f.id == fav.id);

                  return GestureDetector(
                    onTap: () => _openService(
                      fav.serviceData ??
                          {
                            'ServiceLink': fav.serviceLink,
                            'Id': fav.id,
                            'Name': languageState.isRTL && fav.nameAr.isNotEmpty
                                ? fav.nameAr
                                : fav.name,
                            'Icon': '',
                          },
                    ),
                    child: Container(
                      height: 68,
                      decoration: BoxDecoration(
                        color: isDark
                            ? scheme.surfaceContainerHigh
                            : scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(
                            alpha: isDark ? .4 : .6,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? .1 : .03,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Row(
                          children: [
                            // ── Left gradient strip ──
                            Container(
                              width: 56,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [kGradStart, kGradEnd],
                                ),
                              ),
                              child: Stack(
                                children: [
                                  // Gold top accent
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: Container(
                                      height: 2.5,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            kGold.withValues(alpha: .4),
                                            kGold,
                                            kGold.withValues(alpha: .4),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Inner subtle glow
                                  Center(
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withValues(
                                          alpha: .08,
                                        ),
                                      ),
                                      child: Icon(
                                        fav.serviceLink.startsWith('http')
                                            ? Icons.language_rounded
                                            : Icons.apps_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                  // Index badge
                                  Positioned(
                                    bottom: 4,
                                    left: 0,
                                    right: 0,
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: kGold.withValues(alpha: .18),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          border: Border.all(
                                            color: kGold.withValues(alpha: .35),
                                            width: .5,
                                          ),
                                        ),
                                        child: Text(
                                          (i + 1).toString().padLeft(2, '0'),
                                          style: const TextStyle(
                                            color: kGold,
                                            fontSize: 7,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // ── Content ──
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      languageState.isRTL &&
                                              fav.nameAr.isNotEmpty
                                          ? fav.nameAr
                                          : fav.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: scheme.onSurface,
                                        letterSpacing: -0.2,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Container(
                                          width: 4,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: kGold.withValues(alpha: .7),
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            t.t('home.savedService'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEF4444)
                                                .withValues(
                                                  alpha: isDark ? .15 : .08,
                                                ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFEF4444)
                                                  .withValues(alpha: .25),
                                              width: .5,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.favorite_rounded,
                                                color: Color(0xFFEF4444),
                                                size: 7,
                                              ),
                                              const SizedBox(width: 2),
                                              Text(
                                                t.t('home.fav'),
                                                style: const TextStyle(
                                                  color: Color(0xFFEF4444),
                                                  fontSize: 7,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // ── Delete ──
                            GestureDetector(
                              onTap: () {
                                if (!isFav) {
                                  r
                                      .read(favoritesProvider.notifier)
                                      .toggle(fav);
                                  return;
                                }
                                _showRemoveFavDialog(fav, r);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFFEF4444)
                                            .withValues(alpha: .1)
                                      : const Color(0xFFFFF1F2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFEF4444)
                                        .withValues(alpha: .18),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 14,
                                  color: Color(0xFFEF4444),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),

                            // ── Arrow ──
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [kGradStart, kGradMiddle],
                                ),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: kGradStart.withValues(alpha: .2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                languageState.isRTL
                                    ? Icons.arrow_back_ios_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        }),

        // ── See more button ──
        if (!showAll)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoritesScreen()),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      kGradStart.withValues(alpha: isDark ? .1 : .06),
                      kGradEnd.withValues(alpha: isDark ? .05 : .03),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: kGradStart.withValues(alpha: isDark ? .25 : .2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      color: Color(0xFFEF4444),
                      size: 14,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      t.t('home.seeMore').replaceAll('{count}', '$remaining'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? kGradEnd : kGradStart,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      languageState.isRTL
                          ? Icons.arrow_back_rounded
                          : Icons.arrow_forward_rounded,
                      color: isDark ? kGradEnd : kGradStart,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // MAIN SERVICES
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildMainServices() {
    final t = ref.read(languageProvider.notifier);
    final languageState = ref.watch(languageProvider);
    final homeState = ref.watch(homeUIProvider);
    final allServices = getMainServices();
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final services = allServices.where((s) {
      if (s.featureId.isEmpty) return true;
      return ref.watch(isFeatureActiveProvider(s.featureId));
    }).toList();

    if (services.isEmpty) return const SizedBox.shrink();

    final visibleServices = homeState.showAllServices
        ? services
        : services.take(4).toList();

    return Column(
      key: TutorialHelper.featuresSectionKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          t.t('dashboard.services'),
          Icons.grid_view_rounded,
          scheme,
          isDark,
          count: services.length,
          actionText: services.length > 4
              ? (homeState.showAllServices
                    ? t.t('common.showLess')
                    : t.t('dashboard.viewAll'))
              : null,
          onAction: services.length > 4
              ? () => ref.read(homeUIProvider.notifier).toggleShowAllServices()
              : null,
        ),
        const SizedBox(height: 12),
        ...visibleServices.asMap().entries.map((entry) {
          final index = entry.key;
          final service = entry.value;

          return FadeInItem(
            delay: index * 60,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Consumer(
                builder: (_, r, _) {
                  final isFav = r
                      .watch(favoritesProvider)
                      .any((f) => f.id == service.route);

                  return GestureDetector(
                    onTap: () => _handleNavigation(service.route),
                    child: Container(
                      height: 76,
                      decoration: BoxDecoration(
                        color: isDark
                            ? scheme.surfaceContainerHigh
                            : scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark
                              ? kGradMiddle.withValues(alpha: .15)
                              : scheme.outlineVariant.withValues(alpha: .5),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? Colors.black.withValues(alpha: .2)
                                : kGradStart.withValues(alpha: .06),
                            blurRadius: isDark ? 10 : 12,
                            offset: const Offset(0, 4),
                          ),
                          if (!isDark)
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .02),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Stack(
                          children: [
                            // ── Subtle top shimmer line ──
                            if (!isDark)
                              Positioned(
                                top: 0,
                                left: 60,
                                right: 0,
                                child: Container(
                                  height: 0.5,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        kGradStart.withValues(alpha: .08),
                                        kGradMiddle.withValues(alpha: .04),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            Row(
                              children: [
                                // ── Left gradient strip ──
                                Container(
                                  width: 62,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        kGradStart,
                                        kGradMiddle,
                                        kGradEnd,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: kGradStart.withValues(alpha: .3),
                                        blurRadius: 8,
                                        offset: const Offset(2, 0),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    children: [
                                      // Gold top accent line
                                      Positioned(
                                        top: 0,
                                        left: 0,
                                        right: 0,
                                        child: Container(
                                          height: 2.5,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                kGold.withValues(alpha: .3),
                                                kGold,
                                                kGold.withValues(alpha: .3),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Decorative pattern overlay
                                      Positioned.fill(
                                        child: Opacity(
                                          opacity: .06,
                                          child: Container(
                                            decoration: const BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topRight,
                                                end: Alignment.bottomLeft,
                                                colors: [
                                                  Colors.white,
                                                  Colors.transparent,
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Icon with frosted circle
                                      Center(
                                        child: Container(
                                          padding: const EdgeInsets.all(11),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: .18,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: .25,
                                              ),
                                              width: .5,
                                            ),
                                          ),
                                          child: Icon(
                                            service.icon,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                      // Number badge
                                      Positioned(
                                        bottom: 6,
                                        left: 0,
                                        right: 0,
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: .2,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: Colors.white.withValues(
                                                  alpha: .3,
                                                ),
                                                width: .5,
                                              ),
                                            ),
                                            child: Text(
                                              (index + 1).toString().padLeft(
                                                2,
                                                '0',
                                              ),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 7,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // ── Content area ──
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.t(service.titleKey),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: scheme.onSurface,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          t.t(service.descKey),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: scheme.onSurfaceVariant,
                                            height: 1.2,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        // Category tag
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? kGradStart.withValues(
                                                    alpha: .12,
                                                  )
                                                : kGradStart.withValues(
                                                    alpha: .06,
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: kGradStart.withValues(
                                                alpha: .15,
                                              ),
                                              width: .5,
                                            ),
                                          ),
                                          child: Text(
                                            t.t('home.eService'),
                                            style: TextStyle(
                                              fontSize: 8,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? kAccents0
                                                  : kGradStart,
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // ── Favorite button ──
                                GestureDetector(
                                  onTap: () => r
                                      .read(favoritesProvider.notifier)
                                      .toggle(
                                        FavoriteService(
                                          id: service.route,
                                          name: t.t(service.titleKey),
                                          nameAr: t.t(service.titleKey),
                                          serviceLink: service.route,
                                          iconUrl: '',
                                        ),
                                      ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: isFav
                                          ? const Color(0xFFEF4444).withValues(
                                              alpha: isDark ? .18 : .1,
                                            )
                                          : scheme.outlineVariant.withValues(
                                              alpha: isDark ? .12 : .08,
                                            ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isFav
                                            ? const Color(0xFFEF4444)
                                                  .withValues(alpha: .35)
                                            : scheme.outlineVariant.withValues(
                                                alpha: isDark ? .15 : .12,
                                              ),
                                        width: .5,
                                      ),
                                      boxShadow: isFav
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFFEF4444)
                                                    .withValues(alpha: .15),
                                                blurRadius: 6,
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      child: Icon(
                                        isFav
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        key: ValueKey(isFav),
                                        size: 15,
                                        color: isFav
                                            ? const Color(0xFFEF4444)
                                            : scheme.onSurfaceVariant
                                                  .withValues(alpha: .45),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // ── Arrow button ──
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        kGradStart,
                                        kGradMiddle,
                                        kGradEnd,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: kGradStart.withValues(alpha: .3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    languageState.isRTL
                                        ? Icons.arrow_back_ios_rounded
                                        : Icons.arrow_forward_ios_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        }),

        // ── Show more/less toggle ──
        if (services.length > 4 && !homeState.showAllServices)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Center(
              child: GestureDetector(
                onTap: () =>
                    ref.read(homeUIProvider.notifier).toggleShowAllServices(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? scheme.surfaceContainerHigh
                        : scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? kGradMiddle.withValues(alpha: .2)
                          : scheme.outlineVariant.withValues(alpha: .5),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? .15 : .04,
                        ),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) =>
                            const LinearGradient(colors: [kGradStart, kGradEnd])
                                .createShader(bounds),
                        child: Text(
                          '${services.length - 4} ${t.t('dashboard.moreServices')}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [kGradStart, kGradEnd],
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildErrorCard(String message, {VoidCallback? onRetry}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1F2),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFFFCDD2), width: 1),
    ),
    child: Row(
      children: [
        const Icon(Icons.wifi_off_rounded, color: Color(0xFFDC2626), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(fontSize: 13, color: Color(0xFF9B1C1C)),
          ),
        ),
        if (onRetry != null) ...[
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              backgroundColor: kBrand,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Retry', style: TextStyle(fontSize: 12)),
          ),
        ],
      ],
    ),
  );
  Widget _sectionHeader(
    String title,
    IconData icon,
    ColorScheme scheme,
    bool isDark, {
    int? count,
    String? actionText,
    VoidCallback? onAction,
  }) {
    return Row(
      children: [
        // ── Gradient icon container ──
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [kGradStart, kGradEnd],
            ),
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: kGradMiddle.withValues(alpha: isDark ? .15 : .25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Gold top accent
              Container(height: 1.5),
              Center(child: Icon(icon, size: 16, color: Colors.white)),
            ],
          ),
        ),
        const SizedBox(width: 10),

        // ── Title + count badge ──
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: scheme.onSurface,
            letterSpacing: -0.2,
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: isDark ? .15 : .1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: kGold.withValues(alpha: .35),
                width: .5,
              ),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: kGold,
              ),
            ),
          ),
        ],
        const SizedBox(width: 10),

        // ── Decorative gradient line ──
        Expanded(
          child: Container(
            height: 1.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  kGradStart.withValues(alpha: isDark ? .3 : .25),
                  kGradEnd.withValues(alpha: .05),
                ],
              ),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),

        // ── Action button ──
        if (actionText != null && onAction != null) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onAction,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    kGradStart.withValues(alpha: isDark ? .15 : .08),
                    kGradEnd.withValues(alpha: isDark ? .1 : .04),
                  ],
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: kGradStart.withValues(alpha: isDark ? .3 : .2),
                  width: .5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionText,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: isDark ? kGradEnd : kGradStart,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    actionText ==
                            ref
                                .read(languageProvider.notifier)
                                .t('common.showLess')
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 14,
                    color: isDark ? kGradEnd : kGradStart,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  // Widget _sectionHeader(
  //   String title,
  //   ColorScheme scheme,
  //   String? actionLabel,
  //   VoidCallback? onAction,
  // ) {
  //   final isDark = Theme.of(context).brightness == Brightness.dark;
  //   return Row(
  //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //     children: [
  //       Flexible(
  //         child: Row(
  //           mainAxisSize: MainAxisSize.min,
  //           children: [
  //             Container(
  //               width: 4,
  //               height: 20,
  //               decoration: BoxDecoration(
  //                 color: kGradStart,
  //                 borderRadius: BorderRadius.circular(2),
  //               ),
  //             ),
  //             const SizedBox(width: 10),
  //             Flexible(
  //               child: Text(
  //                 title,
  //                 style: TextStyle(
  //                   fontSize: 16,
  //                   fontWeight: FontWeight.w700,
  //                   color: scheme.onSurface,
  //                   letterSpacing: -0.2,
  //                 ),
  //                 overflow: TextOverflow.ellipsis,
  //                 maxLines: 1,
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //       if (actionLabel != null && onAction != null) ...[
  //         const SizedBox(width: 8),
  //         GestureDetector(
  //           onTap: onAction,
  //           child: Container(
  //             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
  //             decoration: BoxDecoration(
  //               color: kGradStart.withValues(alpha: isDark ? .15 : .08),
  //               borderRadius: BorderRadius.circular(20),
  //               border: Border.all(
  //                 color: kGradStart.withValues(alpha: .2),
  //                 width: 1,
  //               ),
  //             ),
  //             child: Text(
  //               actionLabel,
  //               style: const TextStyle(
  //                 fontSize: 12,
  //                 fontWeight: FontWeight.w600,
  //                 color: kGradStart,
  //               ),
  //             ),
  //           ),
  //         ),
  //       ],
  //     ],
  //   );
  // }

  Widget _buildNotificationBody(NotificationState state, bool isArabic) =>
      NotificationListWidget(
        state: state,
        onRefresh: () async {
          final user = ref.read(authProvider).user;
          if (user == null) return;
          try {
            final ct = user.customerType == "Customer" ? "0" : "1";
            await ref
                .read(notificationProvider.notifier)
                .refresh(user.id, ct, isArabic);
          } catch (e) {
            _showNetworkError();
          }
        },
      );

  Widget _buildNotificationPanel() {
    final languageProviders = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final notificationState = ref.watch(notificationProvider);
    final notificationNotifier = ref.read(notificationProvider.notifier);
    final user = ref.read(authProvider).user;

    if (user != null &&
        notificationState.notifications.isEmpty &&
        !notificationState.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ct = user.customerType == "Customer" ? "0" : "1";
        notificationNotifier.loadNotifications(
          user.id,
          ct,
          languageProviders.isRTL,
        );
      });
    }

    final size = MediaQuery.of(context).size;

    return Align(
      alignment: languageProviders.isRTL
          ? Alignment.centerLeft
          : Alignment.centerRight,
      child: Container(
        width: size.width * 0.94,
        height: size.height * 0.92,
        margin: const EdgeInsets.only(top: 40, bottom: 20),
        decoration: BoxDecoration(
          color: AppColors.scheme(context).surface,
          borderRadius: languageProviders.isRTL
              ? const BorderRadius.only(
                  topRight: Radius.circular(42),
                  bottomRight: Radius.circular(42),
                )
              : const BorderRadius.only(
                  topLeft: Radius.circular(42),
                  bottomLeft: Radius.circular(42),
                ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 40,
              offset: const Offset(-12, 0),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kBrandLight, Colors.white, Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(42),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 55,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          languageNotifier.t('notifications.title'),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => ref
                            .read(homeUIProvider.notifier)
                            .hideNotifications(),
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, size: 18),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _buildNotificationBody(
                  notificationState,
                  languageProviders.isRTL,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendedScrollIndicator extends StatefulWidget {
  final ScrollController scrollController;
  final int itemCount;
  final double cardWidth;
  final bool isDark;

  const _RecommendedScrollIndicator({
    required this.scrollController,
    required this.itemCount,
    required this.cardWidth,
    required this.isDark,
  });

  @override
  State<_RecommendedScrollIndicator> createState() =>
      _RecommendedScrollIndicatorState();
}

class _RecommendedScrollIndicatorState
    extends State<_RecommendedScrollIndicator> {
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (!widget.scrollController.hasClients) return;
    final offset = widget.scrollController.offset;
    final newIndex = (offset / widget.cardWidth).round().clamp(
      0,
      widget.itemCount - 1,
    );
    if (newIndex != _activeIndex) {
      setState(() => _activeIndex = newIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show max 7 dots, collapse the rest
    final maxDots = widget.itemCount > 7 ? 7 : widget.itemCount;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(maxDots, (i) {
        final isActive = i == _activeIndex.clamp(0, maxDots - 1);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          width: isActive ? 18 : 5,
          height: 5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: isActive
                ? const LinearGradient(colors: [kGradStart, kGradEnd])
                : null,
            color: isActive
                ? null
                : (widget.isDark
                      ? Colors.white.withValues(alpha: .15)
                      : Colors.black.withValues(alpha: .1)),
          ),
        );
      }),
    );
  }
}
