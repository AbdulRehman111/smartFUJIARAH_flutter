import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/cache_manager.dart';
import 'package:smartfujairah/models/category_model.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/service_providers.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class ServiceCatalogScreen extends ConsumerStatefulWidget {
  final bool isRTL;
  final List<Category> categories;
  final bool isLoggedIn;

  const ServiceCatalogScreen({
    super.key,
    required this.categories,
    required this.isLoggedIn,
    this.isRTL = false,
  });

  @override
  ConsumerState<ServiceCatalogScreen> createState() =>
      _ServiceCatalogScreenState();
}

class _ServiceCatalogScreenState extends ConsumerState<ServiceCatalogScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  late String _selectedUserType;
  late List<Category> _categories;
  bool _isLoading = false;

  final Map<int, int> _serviceCounts = {};

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _selectedUserType = 'I';
    _categories = widget.categories;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _fetchCategories(_selectedUserType, forceRefresh: false),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  List<Category> get _filteredCategories {
    if (_searchQuery.isEmpty) return _categories;
    return _categories
        .where(
          (c) => c
              .title(context)
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()),
        )
        .toList();
  }

  Future<void> _fetchCategories(
    String userType, {
    bool forceRefresh = false,
  }) async {
    setState(() => _isLoading = true);
    try {
      final locale = Localizations.localeOf(context).languageCode;
      await ref
          .read(homeUIProvider.notifier)
          .fetchCategories(userType, locale, forceRefresh: forceRefresh);
      final cats = ref
          .read(homeUIProvider)
          .categories
          .map((c) => c.copyWith(type: userType))
          .toList();
      if (mounted) {
        setState(() {
          _categories = cats;
          _isLoading = false;
        });
        _fetchServiceCounts(cats, locale);
      }
    } catch (e) {
      debugPrint('fetchCategories error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchServiceCounts(List<Category> cats, String locale) async {
    for (final cat in cats) {
      final key = CacheKeys.serviceList(cat.packageId, locale);
      try {
        final list = await ref.read(
          getServiceListProvider(
            ServiceListParams(packageId: cat.packageId, languageCode: locale),
          ).future,
        );
        if (mounted) {
          setState(() => _serviceCounts[cat.packageId] = list.length);
        }
        await CacheManager().saveCache(
          key,
          list.map((e) => e.toJson()).toList(),
        );
      } catch (e) {
        try {
          final cached = await CacheManager().getCache(key);
          if (cached != null && cached is List && mounted) {
            setState(() => _serviceCounts[cat.packageId] = cached.length);
          }
        } catch (_) {}
      }
    }
  }

  Future<void> _refreshCategories() async {
    final t = ref.read(languageProvider.notifier);
    try {
      final locale = Localizations.localeOf(context).languageCode;
      await ref
          .read(homeUIProvider.notifier)
          .forceRefreshCategories(_selectedUserType, locale);
      final cats = ref
          .read(homeUIProvider)
          .categories
          .map((c) => c.copyWith(type: _selectedUserType))
          .toList();
      if (!mounted) return;
      setState(() {
        _categories = cats;
        _serviceCounts.clear();
      });
      _fetchServiceCounts(cats, locale);
      _showSnack(t.t('catalog.refreshed'));
    } catch (e) {
      debugPrint('refreshCategories error: $e');
      if (!mounted) return;
      _showSnack(t.t('catalog.refreshFailed'), isError: true);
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

  @override
  Widget build(BuildContext context) {
    final t = ref.read(languageProvider.notifier);
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF141926) : Colors.white;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: .06)
        : const Color(0xFFE8EAF0);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0A0E1A) : scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('catalog.title'),
              subtitle: t.t('catalog.subtitle'),
              category: t.t('catalog.category'),
              icon: Icons.account_balance_rounded,
              isArabic: isArabic,
              bottomWaveColor: isDark
                  ? const Color(0xFF0A0E1A)
                  : scheme.surface,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshCategories,
                color: kGradStart,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                  children: [
                    const SizedBox(height: 8),
                    _buildSearchBar(
                      t,
                      scheme,
                      isDark,
                      isArabic,
                      cardBg,
                      cardBorder,
                    ),
                    const SizedBox(height: 16),
                    if (_isLoading)
                      _buildLoadingState(isDark, cardBg, cardBorder)
                    else if (_filteredCategories.isEmpty)
                      _buildEmptyState(t, scheme, isDark, isArabic)
                    else ...[
                      _buildCatalogSummary(
                        t,
                        scheme,
                        isDark,
                        isArabic,
                        cardBg,
                        cardBorder,
                      ),
                      const SizedBox(height: 16),
                      ..._filteredCategories.asMap().entries.map(
                        (e) => _FadeInItem(
                          delay: e.key * 50,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _CategoryCard(
                              category: e.value,
                              index: e.key,
                              serviceCount: _serviceCounts[e.value.packageId],
                              isDark: isDark,
                              t: t,
                              cardBg: cardBg,
                              cardBorder: cardBorder,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                context.push(
                                  '/service-categories/service-list',
                                  extra: {
                                    'packageId': e.value.packageId,
                                    'categoryName': e.value.title(context),
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // SEARCH BAR
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildSearchBar(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: .25)
                : Colors.black.withValues(alpha: .04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        onChanged: (v) => setState(() => _searchQuery = v.trim()),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: isDark ? const Color(0xFFF1F3F8) : scheme.onSurface,
        ),
        decoration: InputDecoration(
          hintText: t.t('catalog.searchHint'),
          hintStyle: TextStyle(
            color: isDark
                ? const Color(0xFF8B93A7)
                : scheme.onSurfaceVariant.withValues(alpha: .6),
            fontSize: 13,
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.search_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  child: Container(
                    margin: const EdgeInsets.all(9),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: .08)
                          : scheme.surfaceContainerHighest.withValues(
                              alpha: .6,
                            ),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      color: isDark
                          ? const Color(0xFF8B93A7)
                          : scheme.onSurfaceVariant,
                      size: 13,
                    ),
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 4,
          ),
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CATALOG SUMMARY
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildCatalogSummary(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
  ) {
    final count = _filteredCategories.length;
    final totalServices = _serviceCounts.values.fold(0, (a, b) => a + b);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (_, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - val)),
          child: child,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cardBorder),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: .30)
                  : Colors.black.withValues(alpha: .03),
              blurRadius: isDark ? 16 : 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Pulse accent bar
            AnimatedBuilder(
              animation: _pulseController,
              builder: (_, _) => Container(
                height: 2.5,
                margin: const EdgeInsets.symmetric(horizontal: 50),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      kGradStart.withValues(alpha: _pulseAnim.value),
                      kGradMiddle,
                      kGradEnd.withValues(alpha: _pulseAnim.value),
                    ],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [kGradStart, kGradMiddle],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: kGradMiddle.withValues(
                            alpha: isDark ? .30 : .20,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.account_balance_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.t('catalog.govCategories'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark
                                ? const Color(0xFFF1F3F8)
                                : scheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t
                              .t('catalog.countAvailable')
                              .replaceAll('{count}', '$count'),
                          style: TextStyle(
                            color: isDark
                                ? const Color(0xFF8B93A7)
                                : scheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [kGradStart, kGradMiddle],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (totalServices > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: kGold.withValues(alpha: isDark ? .12 : .08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: kGold.withValues(
                                alpha: isDark ? .25 : .22,
                              ),
                            ),
                          ),
                          child: Text(
                            '$totalServices',
                            style: const TextStyle(
                              color: kGold,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // LOADING STATE
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildLoadingState(bool isDark, Color cardBg, Color cardBorder) {
    return Column(
      children: List.generate(
        4,
        (i) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            height: 88,
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cardBorder),
            ),
            child: Row(
              children: [
                // Left gradient bar
                Container(
                  width: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        kGradStart.withValues(alpha: isDark ? .5 : .3),
                        kGradEnd.withValues(alpha: isDark ? .4 : .2),
                      ],
                    ),
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(15),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 10,
                        width: 50,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: .06)
                              : Colors.black.withValues(alpha: .04),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 14,
                        width: double.infinity,
                        margin: const EdgeInsets.only(right: 50),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: .05)
                              : Colors.black.withValues(alpha: .03),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 10,
                        width: 70,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: .04)
                              : Colors.black.withValues(alpha: .02),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // EMPTY STATE
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildEmptyState(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (_, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - val)),
          child: child,
        ),
      ),
      child: SizedBox(
        height: 340,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: kGradMiddle.withValues(alpha: isDark ? .12 : .06),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: kGradMiddle.withValues(alpha: isDark ? .20 : .10),
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.search_off_rounded,
                  size: 48,
                  color: kGradMiddle.withValues(alpha: isDark ? .60 : .40),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                t.t('catalog.noResults'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isDark ? const Color(0xFFF1F3F8) : scheme.onSurface,
                  letterSpacing: -.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.t('catalog.tryDifferent'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: isDark
                      ? const Color(0xFF8B93A7)
                      : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Ink(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [kGradStart, kGradMiddle],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      t.t('catalog.clearSearch'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CATEGORY CARD — matches service card design language
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _CategoryCard extends StatelessWidget {
  final Category category;
  final int index;
  final int? serviceCount;
  final bool isDark;
  final LanguageNotifier t;
  final VoidCallback onTap;
  final Color cardBg;
  final Color cardBorder;

  const _CategoryCard({
    required this.category,
    required this.index,
    required this.onTap,
    required this.isDark,
    required this.t,
    required this.cardBg,
    required this.cardBorder,
    this.serviceCount,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final scheme = Theme.of(context).colorScheme;
    final textPrimary = isDark
        ? const Color(0xFFF1F3F8)
        : const Color(0xFF1A1F2E);
    final textSecondary = isDark
        ? const Color(0xFF8B93A7)
        : const Color(0xFF6B7280);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: .35)
                    : kGradStart.withValues(alpha: .06),
                blurRadius: isDark ? 18 : 10,
                spreadRadius: isDark ? -3 : 0,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Left gradient panel (matches service card) ──
                  Container(
                    width: 64,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? [
                                kGradStart.withValues(alpha: .9),
                                kGradEnd.withValues(alpha: .85),
                              ]
                            : [kGradStart, kGradEnd],
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Gold accent top
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 2.5,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  kGold.withValues(alpha: .6),
                                  kGold,
                                  kGold.withValues(alpha: .6),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -14,
                          right: -14,
                          child: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: .05),
                            ),
                          ),
                        ),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _CategoryIcon(category: category, isDark: isDark),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: kGold.withValues(alpha: .2),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: kGold.withValues(alpha: .45),
                                    width: .5,
                                  ),
                                ),
                                child: Text(
                                  (index + 1).toString().padLeft(2, '0'),
                                  style: const TextStyle(
                                    color: kGold,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Right content ──
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Service count badge
                          Row(
                            children: [
                              if (serviceCount != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2563EB)
                                        .withValues(alpha: isDark ? .15 : .09),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF2563EB,
                                      ).withValues(alpha: isDark ? .30 : .25),
                                      width: .5,
                                    ),
                                  ),
                                  child: Text(
                                    '$serviceCount ${t.t('servicesList.servicesCount')}',
                                    style: const TextStyle(
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ),
                                )
                              else
                                SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.5,
                                    color: isDark
                                        ? Colors.white.withValues(alpha: .4)
                                        : kGradMiddle.withValues(alpha: .4),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Category name
                          Text(
                            category.title(context),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                              height: 1.3,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 6),

                          // Browse label
                          Row(
                            children: [
                              Icon(
                                Icons.apps_rounded,
                                size: 10,
                                color: textSecondary.withValues(alpha: .6),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                t.t('catalog.browse'),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Arrow ──
                  Container(
                    width: 42,
                    alignment: Alignment.center,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: .06)
                            : kGradMiddle.withValues(alpha: .06),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        isArabic
                            ? Icons.keyboard_arrow_left_rounded
                            : Icons.keyboard_arrow_right_rounded,
                        color: isDark
                            ? Colors.white.withValues(alpha: .7)
                            : kGradMiddle.withValues(alpha: .5),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CATEGORY ICON
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _CategoryIcon extends StatelessWidget {
  final Category category;
  final bool isDark;

  const _CategoryIcon({required this.category, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (category.icon.isEmpty) {
      return const Icon(
        Icons.account_balance_rounded,
        color: Colors.white,
        size: 24,
      );
    }

    return SizedBox(
      width: 30,
      height: 30,
      child: Image.network(
        category.icon,
        fit: BoxFit.contain,
        color: Colors.white,
        colorBlendMode: BlendMode.srcIn,
        errorBuilder: (_, _, _) => const Icon(
          Icons.account_balance_rounded,
          color: Colors.white,
          size: 24,
        ),
        loadingBuilder: (_, child, p) {
          if (p == null) return child;
          return Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Colors.white.withValues(alpha: .5),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// STAGGERED FADE-IN
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});
  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        child: widget.child,
      ),
    );
  }
}
