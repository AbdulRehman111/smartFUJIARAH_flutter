import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/login_status_provider.dart';
import 'package:smartfujairah/providers/myland/myland_provider.dart';
import 'package:smartfujairah/widgets/executive_sliver_header.dart';
import 'package:smartfujairah/widgets/myland/myland_widgets.dart';

class MyLandScreen extends ConsumerStatefulWidget {
  final bool isArabic;

  const MyLandScreen({super.key, this.isArabic = false});

  @override
  ConsumerState<MyLandScreen> createState() => _MyLandScreenState();
}

class _MyLandScreenState extends ConsumerState<MyLandScreen> with RouteAware {
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  ColorScheme get scheme => Theme.of(context).colorScheme;
  bool _isCheckingLoginStatus = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(myLandProvider.notifier).loadUserInfo();
      if (!mounted) return;
      await _checkLoginStatus();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) RouteTracker().subscribe(this, route);
  }

  @override
  void didPopNext() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkLoginStatus();
    });
  }

  Future<void> _checkLoginStatus() async {
    if (_isCheckingLoginStatus) return;
    _isCheckingLoginStatus = true;

    try {
      final user = await UserPreferences.getUser();
      if (!mounted || user == null || user.encryptedUserID.isEmpty) return;

      await ref
          .read(loginStatusProvider.notifier)
          .checkLoginStatus(user.encryptedUserID, context, ref: ref);
    } catch (error, stackTrace) {
      debugPrint('My Land login status check failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isCheckingLoginStatus = false;
    }
  }

  @override
  void dispose() {
    RouteTracker().unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);
    final myLandState = ref.watch(myLandProvider);
    final isArabic = languageState.isRTL;
    final languageNotifier = ref.read(languageProvider.notifier);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: CustomScrollView(
          slivers: [
            ExecutiveSliverHeader(
              title: languageNotifier.t('myLand.title'),
              subtitle: languageNotifier.t('home.municipality'),
              category: languageNotifier.t('myland.category'),
              icon: Icons.landscape_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Column(
                  children: [
                    _buildWelcomeCard(isArabic),
                    const SizedBox(height: 20),
                    _buildStatsRow(isArabic, myLandState),
                    const SizedBox(height: 24),
                    _buildSectionHeader(isArabic),
                    const SizedBox(height: 14),
                    _buildFeatureCards(isArabic, myLandState),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(bool isArabic) {
    final languageNotifier = ref.read(languageProvider.notifier);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1A2235), const Color(0xFF151C2E)]
              : [Colors.white, const Color(0xFFFCFDFF)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : kGradStart.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: kGradStart.withValues(alpha: isDark ? 0.15 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: kGradStart.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.waving_hand_rounded,
              color: kGold,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  languageNotifier.t('myland.welcome'),
                  style: TextStyle(
                    color: isDark ? Colors.white : kGradStart,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  languageNotifier.t('myland.welcomeService'),

                  style: TextStyle(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.6)
                        : const Color(0xFF5A6E82),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(bool isArabic, MyLandState state) {
    if (state.isLoadingUser) {
      return Row(
        children: List.generate(
          3,
          (index) => Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index < 2 ? 10 : 0),
              child: _shimmerBox(height: 70),
            ),
          ),
        ),
      );
    }

    final languageNotifier = ref.read(languageProvider.notifier);

    final stats = [
      (
        icon: Icons.map_outlined,
        label: languageNotifier.t('myland.reserve'),
        color: kGold,
      ),
      (
        icon: Icons.domain_outlined,
        label: languageNotifier.t('myland.manage'),
        color: const Color(0xFF3B82F6),
      ),
      (
        icon: Icons.public_outlined,
        label: languageNotifier.t('myland.simulate'),
        color: const Color(0xFF10B981),
      ),
    ];
    return Row(
      children: stats.asMap().entries.map((entry) {
        final i = entry.key;
        final s = entry.value;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 2 ? 10 : 0),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A2235) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : s.color.withValues(alpha: 0.15),
                ),
                boxShadow: [
                  BoxShadow(
                    color: s.color.withValues(alpha: isDark ? 0.08 : 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: s.color.withValues(alpha: isDark ? 0.15 : 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(s.icon, color: s.color, size: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.8)
                          : const Color(0xFF1B2A3D),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSectionHeader(bool isArabic) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: kGold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          ref.read(languageProvider.notifier).t('myland.availableServices'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : kGradStart,
            letterSpacing: -0.2,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: kGold.withValues(alpha: isDark ? 0.12 : 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kGold.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_rounded, color: kGold, size: 12),
              const SizedBox(width: 4),
              Text(
                ref.read(languageProvider.notifier).t('myland.official'),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: kGold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCards(bool isArabic, MyLandState state) {
    if (state.isLoadingUser) return _buildShimmer();

    final languageNotifier = ref.read(languageProvider.notifier);

    final features = [
      (
        title: languageNotifier.t('myland.landReservation'),
        subtitle: languageNotifier.t('myland.landReservationDesc'),
        icon: Icons.map_outlined,
        color: kGold,
        gradStart: kGradStart,
        gradEnd: kGradMiddle,
        onTap: () =>
            ref.read(myLandProvider.notifier).navigateToReservation(context),
      ),
      (
        title: languageNotifier.t('myland.landManagement'),
        subtitle: languageNotifier.t('myland.landManagementDesc'),
        icon: Icons.domain_outlined,
        color: const Color(0xFF3B82F6),
        gradStart: const Color(0xFF1E40AF),
        gradEnd: const Color(0xFF3B82F6),
        onTap: () =>
            ref.read(myLandProvider.notifier).navigateToManagement(context),
      ),
      (
        title: languageNotifier.t('myland.landSimulator'),
        subtitle: languageNotifier.t('myland.landSimulatorDesc'),
        icon: Icons.public_outlined,
        color: const Color(0xFF10B981),
        gradStart: const Color(0xFF065F46),
        gradEnd: const Color(0xFF10B981),
        onTap: () =>
            ref.read(myLandProvider.notifier).navigateToSimulator(context),
      ),
    ];

    return Column(
      children: features.asMap().entries.map((entry) {
        final i = entry.key;
        final f = entry.value;

        return featureCard(
          title: f.title,
          subtitle: f.subtitle,
          icon: f.icon,
          color: f.color,
          gradStart: f.gradStart,
          gradEnd: f.gradEnd,
          index: i,
          isArabic: isArabic,
          isDark: isDark,
          onTap: f.onTap,
        );
      }).toList(),
    );
  }

  Widget _buildShimmer() {
    return Column(
      children: List.generate(
        3,
        (_) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _shimmerBox(height: 84),
        ),
      ),
    );
  }

  Widget _shimmerBox({required double height}) {
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF1A2235) : Colors.grey.shade200,
      highlightColor: isDark ? const Color(0xFF243049) : Colors.grey.shade100,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2235) : Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
