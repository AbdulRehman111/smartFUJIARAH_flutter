import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/thinkgreen_home_provider.dart';
import 'package:smartfujairah/screens/thinkgreen/thinkgreen_main_charts.dart';
import 'package:smartfujairah/widgets/fujairah_loader.dart';
import 'package:smartfujairah/widgets/thinkgreen/cooking_oil_section.dart';
import 'package:smartfujairah/widgets/thinkgreen/home_screen_widget.dart';
import 'package:smartfujairah/widgets/thinkgreen/save_food_section.dart';
import 'package:smartfujairah/widgets/thinkgreen/stats_card_widget.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_services_section.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class ThinkGreenScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const ThinkGreenScreen({super.key, this.onBack});

  @override
  ConsumerState<ThinkGreenScreen> createState() => _ThinkGreenScreenState();
}

class _ThinkGreenScreenState extends ConsumerState<ThinkGreenScreen> {
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(thinkGreenProvider);
    final notifier = ref.read(thinkGreenProvider.notifier);
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final isAr = languageState.isRTL;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF090E1A)
              : const Color(0xFFF5F7FA),
          body: Stack(
            children: [
              RefreshIndicator(
                onRefresh: notifier.refresh,
                color: kGradMiddle,
                backgroundColor: isDark
                    ? const Color(0xFF1A2235)
                    : Colors.white,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    _buildAppBar(isAr, state, languageNotifier),
                    if (!state.isConnected)
                      SliverFillRemaining(
                        child: buildNoInternetState(
                          state: state,
                          onRetry: () =>
                              ref.read(thinkGreenProvider.notifier).refresh(),
                        ),
                      )
                    else if (state.loading)
                      SliverToBoxAdapter(child: _buildSkeletonLoader(isAr))
                    else if (state.hasError)
                      SliverFillRemaining(
                        child: buildErrorState(
                          context: context,
                          isArabic: isAr,
                          state: state,
                          onRetry: () =>
                              ref.read(thinkGreenProvider.notifier).refresh(),
                        ),
                      )
                    else
                      SliverToBoxAdapter(
                        child: _buildContent(state, isAr, languageNotifier),
                      ),
                  ],
                ),
              ),
              if (state.loading) _buildLoadingOverlay(isAr),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // APP BAR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildAppBar(
    bool isAr,
    ThinkGreenState state,
    LanguageNotifier languageNotifier,
  ) {
    return SliverToBoxAdapter(
      child: ExecutiveHeader(
        title: languageNotifier.t('thinkgreen.title'),
        subtitle: languageNotifier.t('home.municipality'),
        category: languageNotifier.t('thinkgreen.title'),
        icon: Icons.eco_rounded,
        isArabic: isAr,
        bottomWaveColor: Theme.of(context).colorScheme.surface,
        onBack: widget.onBack ?? () => Navigator.pop(context),
        actions: [
          _headerButton(
            icon: Icons.refresh_rounded,
            onTap: () => ref.read(thinkGreenProvider.notifier).refresh(),
            isLoading: state.loading,
          ),
        ],
      ),
    );
  }

  Widget _headerButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isLoading = false,
    bool showLabel = false,
    String label = '',
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : showLabel
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: Colors.white, size: 13),
                  const SizedBox(width: 3),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
            : Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CONTENT
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildContent(
    ThinkGreenState state,
    bool isAr,
    LanguageNotifier languageNotifier,
  ) {
    // debugPrint("Bin data: ${state.binResponse}");
    debugPrint("loginRole: ${state.binResponse?.loginRole}");
    debugPrint("inspectorID: ${state.binResponse?.inspectorID}");

    final loginRole = state.binResponse?.loginRole;
    final inspectorId = state.binResponse?.inspectorID;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        children: [
          StatsCardWidget(
            isArabic: isAr,
            participants: state.participants,
            recycledKg: state.recycledKg,
            totalContributions: state.totalContributions,
            monthlyIncrease: state.monthlyIncrease,
          ),
          const SizedBox(height: 20),
          ChartsSlider(isArabic: isAr),
          const SizedBox(height: 20),

          if (loginRole == "Employee" && inspectorId != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () {
                  final user = state.user;
                  if (user == null) return;

                  RouteTracker.currentScreenName = languageNotifier.t(
                    'thinkgreen.inspectorPortal',
                  );

                  context.push(
                    '/more/inspection',
                    extra: {
                      'userId': user.encryptedUserID,
                      'customerType': user.customerType,
                    },
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF022C22),
                        Color(0xFF047857),
                        Color(0xFF10B981),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -20,
                        bottom: -20,
                        child: Icon(
                          Icons.eco_rounded,
                          size: 120,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Icon(
                                  Icons.badge_outlined,
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),

                              const SizedBox(width: 14),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            languageNotifier.t(
                                              'thinkgreen.inspector',
                                            ),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),

                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFD54F)
                                                .withValues(alpha: 0.25),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            languageNotifier.t(
                                              'thinkgreen.staff',
                                            ),
                                            style: const TextStyle(
                                              color: Color(0xFFFFE082),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 6),

                                    Text(
                                      languageNotifier.t(
                                        'thinkgreen.inspectorDesc',
                                      ),
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.8,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.15),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.touch_app_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: Text(
                                    languageNotifier.t(
                                      'thinkgreen.openDashboard',
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),

                                Icon(
                                  isAr
                                      ? Icons.arrow_back_ios_new_rounded
                                      : Icons.arrow_forward_ios_rounded,
                                  color: Colors.white,
                                  size: 18,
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
            ),
          ThinkGreenServicesSection(
            isArabic: isAr,
            languageNotifier: languageNotifier,
          ),
          const SizedBox(height: 20),
          SaveFoodSection(isArabic: isAr),
          const SizedBox(height: 20),
          CookingOilSection(isArabic: isAr),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // LOADING OVERLAY
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLoadingOverlay(bool isAr) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, opacity, child) {
        return Opacity(opacity: opacity, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(color: Colors.transparent),
            ),
            Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    kGradStart.withValues(alpha: 0.92),
                    kGradEnd.withValues(alpha: 0.96),
                  ],
                ),
              ),
              child: SafeArea(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GovLoader(size: 110),
                      const SizedBox(height: 24),
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('thinkgreen.title'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('thinkgreen.loadingData'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 160,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.15,
                            ),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              kGold,
                            ),
                            minHeight: 4,
                          ),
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
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SKELETON LOADER
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildSkeletonLoader(bool isAr) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSkeletonCard(height: 140),
          const SizedBox(height: 20),
          _buildSkeletonCard(height: 200),
          const SizedBox(height: 20),
          _buildSkeletonCard(height: 120),
          const SizedBox(height: 20),
          _buildSkeletonCard(height: 160),
        ],
      ),
    );
  }

  Widget _buildSkeletonCard({required double height}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2235) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : const Color(0xFFE8EDF5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildShimmerLine(width: 120, height: 12),
            const SizedBox(height: 16),
            _buildShimmerLine(width: double.infinity, height: 10),
            const SizedBox(height: 10),
            _buildShimmerLine(width: 200, height: 10),
            const Spacer(),
            Row(
              children: [
                Expanded(child: _buildShimmerLine(height: 32)),
                const SizedBox(width: 12),
                Expanded(child: _buildShimmerLine(height: 32)),
                const SizedBox(width: 12),
                Expanded(child: _buildShimmerLine(height: 32)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLine({double? width, double height = 10}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.3, end: 0.7),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: isDark
                ? Colors.white.withValues(alpha: value * 0.1)
                : Colors.grey.withValues(alpha: value * 0.15),
          ),
        );
      },
    );
  }

  Widget buildContentState({
    required ThinkGreenState state,
    required bool isArabic,
    required LanguageNotifier languageNotifier,
  }) {
    return _buildContent(state, isArabic, languageNotifier);
  }
}
