import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/encrypt_provider.dart';
import 'package:smartfujairah/providers/favorites_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/service_providers.dart';
import 'package:smartfujairah/services/remote_config_service.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class ServicesListScreen extends ConsumerStatefulWidget {
  final int packageId;
  final String categoryName;

  const ServicesListScreen({
    super.key,
    required this.packageId,
    required this.categoryName,
  });

  @override
  ConsumerState<ServicesListScreen> createState() => _ServicesListScreenState();
}

class _ServicesListScreenState extends ConsumerState<ServicesListScreen>
    with TickerProviderStateMixin {
  List<dynamic> _all = [];
  List<dynamic> _filtered = [];
  final _search = TextEditingController();
  bool _loading = true;
  String? _error;
  bool _searchFocused = false;
  String? _applyingServiceId;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  static const _scaffoldDark = Color(0xFF0A0E1A);
  static const _cardDark = Color(0xFF141926);
  static const _textPrimaryDark = Color(0xFFF1F3F8);
  static const _textSecondaryDark = Color(0xFF8B93A7);

  @override
  void initState() {
    super.initState();
    _search.addListener(_filter);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  void _load() {
    final lang = ref.read(languageProvider).languageCode;
    ref
        .read(
          getServiceListProvider(
            ServiceListParams(packageId: widget.packageId, languageCode: lang),
          ).future,
        )
        .then((list) {
          if (!mounted) return;
          setState(() {
            _all = list;
            _filter();
            _loading = false;
            _error = null;
          });
        })
        .catchError((e) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = e.toString();
          });
        });
  }

  void _filter() {
    final q = _search.text.toLowerCase();
    final remote = RemoteConfigService();
    setState(() {
      _filtered = _all.where((s) {
        final id = int.tryParse(s['Id']?.toString() ?? '') ?? 0;
        if (id > 0 && remote.isServiceHidden(id)) return false;
        if (q.isNotEmpty) {
          return (s['Name'] ?? '').toString().toLowerCase().contains(q);
        }
        return true;
      }).toList();
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final lang = ref.read(languageProvider).languageCode;
    try {
      final list = await ref.read(
        getServiceListProvider(
          ServiceListParams(packageId: widget.packageId, languageCode: lang),
        ).future,
      );
      if (!mounted) return;
      setState(() {
        _all = list;
        _filter();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _toDetail(Map<String, dynamic> s) {
    HapticFeedback.selectionClick();
    context.push(
      '/service-categories/service-list/detail',
      extra: {'service': s},
    );
  }

  bool _isFixedService(Map<String, dynamic> s) {
    final fixed = s['FixedServices'];
    if (fixed == null) return false;
    if (fixed is bool) return fixed;
    final str = fixed.toString().trim().toLowerCase();
    return str == 'true' || str == '1';
  }

  Future<void> _apply(Map<String, dynamic> s) async {
    final svcId = (s['Id'] ?? s['ID'] ?? s['ServiceID'] ?? '0').toString();
    if (_applyingServiceId != null) return;

    HapticFeedback.lightImpact();
    setState(() => _applyingServiceId = svcId);

    try {
      final user = ref.read(authProvider).user;
      final t = ref.read(languageProvider.notifier);
      final lang = ref.read(languageProvider).languageCode;

      if (user == null) {
        context.push('/login');
        return;
      }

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
        _snack(t.t('servicesList.notAvailableForAccount'), error: true);
        return;
      }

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
        if (!mounted) return;
        if (r.isBlocked) {
          DialogUtils.showSnackBar(
            context,
            r.message.isNotEmpty
                ? r.message
                : t.t('servicesList.serviceBlocked'),
            isError: true,
          );
          return;
        }
      } catch (_) {
        if (!mounted) return;
        _snack(t.t('servicesList.verificationFailed'), error: true);
        return;
      }

      final enc = await ref.read(encryptCustomerIdProvider(user.id).future);
      if (!mounted || enc == null) {
        _snack(t.t('servicesList.encryptionFailed'), error: true);
        return;
      }

      final serviceId = int.tryParse(svcId) ?? 0;

      if (_isFixedService(s)) {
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
        context.push(
          '/service-categories/service-list/apply',
          extra: {
            'baseUrl': s['ServiceLink'] ?? '',
            'userId': enc,
            'customerType': user.customerType,
            'userName': user.username,
            'lang': lang,
            'serviceName': s['Name'] ?? '',
            'serviceIcon': s['Icon'] ?? '',
          },
        );
      }
    } finally {
      if (mounted) setState(() => _applyingServiceId = null);
    }
  }

  String _ut(String r) {
    final t = r.toUpperCase().trim();
    if (t == 'C' ||
        t == 'COMPANY' ||
        t == 'CORPORATE' ||
        t == 'BUSINESS' ||
        t == '1') {
      return 'C';
    }
    return 'I';
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  error
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color: Colors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: error
              ? const Color(0xFFDC2626)
              : const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          margin: const EdgeInsets.all(16),
          elevation: 8,
        ),
      );
  }

  String _buildServiceUrl(String serviceLink, String serviceId) {
    final uri = Uri.tryParse(serviceLink.trim());

    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return serviceLink;
    }

    final query = Map<String, String>.from(uri.queryParameters);

    // Use the selected service record's ID.
    query['serviceId'] = serviceId;

    return uri.replace(queryParameters: query).toString();
  }

  String _resolveType(Map<String, dynamic> s) {
    final candidates = [
      s['CustomerType'],
      s['Customer_Type'],
      s['customerType'],
      s['Type'],
      s['ServiceType'],
      s['UserType'],
      s['CustomerTypeName'],
    ];
    for (final c in candidates) {
      final v = c?.toString().trim() ?? '';
      if (v.isNotEmpty && v != '0' && v.toLowerCase() != 'null') return v;
    }
    return '';
  }

  @override
  void dispose() {
    _search.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? _cardDark : Colors.white;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: .06)
        : const Color(0xFFE8EAF0);
    final scaffoldBg = isDark ? _scaffoldDark : scheme.surface;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scaffoldBg,
        body: Column(
          children: [
            ExecutiveHeader(
              title: widget.categoryName.isNotEmpty
                  ? widget.categoryName
                  : t.t('servicesList.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('servicesList.category'),
              icon: Icons.apps_rounded,
              isArabic: isArabic,
              bottomWaveColor: scaffoldBg,
              onBack: () => context.pop(),
              onLanguageTap: () async {
                await showLanguagePicker(context, ref);
                setState(() => _loading = true);
                _load();
              },
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                color: kGradMiddle,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  children: [
                    _buildSearchBar(
                      t,
                      scheme,
                      isDark,
                      isArabic,
                      cardBg,
                      cardBorder,
                    ),
                    const SizedBox(height: 16),
                    _buildBody(t, scheme, isDark, isArabic, cardBg, cardBorder),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SEARCH BAR ───────────────────────────────────────────
  Widget _buildSearchBar(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
  ) {
    return Focus(
      onFocusChange: (f) => setState(() => _searchFocused = f),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _searchFocused
                ? kGradMiddle.withValues(alpha: .5)
                : cardBorder,
            width: _searchFocused ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: _searchFocused
                  ? kGradMiddle.withValues(alpha: isDark ? .15 : .08)
                  : Colors.black.withValues(alpha: isDark ? .20 : .04),
              blurRadius: _searchFocused ? 16 : 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: TextField(
          controller: _search,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? _textPrimaryDark : scheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: t.t('servicesList.searchHint'),
            hintStyle: TextStyle(
              color: isDark
                  ? _textSecondaryDark
                  : scheme.onSurfaceVariant.withValues(alpha: .6),
              fontSize: 13,
            ),
            prefixIcon: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle],
                ),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            suffixIcon: _search.text.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _search.clear();
                      setState(() {});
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
                            ? _textSecondaryDark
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
      ),
    );
  }

  // ─── BODY ─────────────────────────────────────────────────
  Widget _buildBody(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
  ) {
    if (_loading) return _buildLoadingState(isDark, cardBg, cardBorder);
    if (_error != null) return _buildErrorState(t, scheme, isDark);
    if (_filtered.isEmpty) return _buildEmptyState(t, scheme, isDark, isArabic);

    return Column(
      children: [
        _buildStatsBar(t, scheme, isDark, isArabic, cardBg, cardBorder),
        const SizedBox(height: 14),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _filtered.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _buildServiceCard(
            _filtered[i],
            i,
            t,
            scheme,
            isDark,
            isArabic,
            cardBg,
            cardBorder,
          ),
        ),
      ],
    );
  }

  // ─── STATS BAR ────────────────────────────────────────────
  Widget _buildStatsBar(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
  ) {
    int ind = 0, biz = 0, shared = 0;
    for (final s in _filtered) {
      final tp = (s['CustomerType'] ?? s['Customer_Type'] ?? s['Type'] ?? 'B')
          .toString()
          .toUpperCase()
          .trim();
      if (tp == 'I' || tp == '0' || tp == 'CUSTOMER') {
        ind++;
      } else if (tp == 'C' || tp == '1' || tp == 'COMPANY') {
        biz++;
      } else {
        shared++;
      }
    }

    final textPrimary = isDark ? _textPrimaryDark : scheme.onSurface;
    final textSecondary = isDark ? _textSecondaryDark : scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.list_alt_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('servicesList.directory'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                Text(
                  '${_filtered.length} ${t.t('servicesList.servicesCount')}',
                  style: TextStyle(fontSize: 11, color: textSecondary),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _statChip(
                shared,
                t.t('servicesList.all'),
                const Color(0xFF2563EB),
                isDark,
              ),
              const SizedBox(width: 6),
              _statChip(
                ind,
                t.t('servicesList.individual'),
                const Color(0xFF059669),
                isDark,
              ),
              const SizedBox(width: 6),
              _statChip(
                biz,
                t.t('servicesList.business'),
                const Color(0xFF7C3AED),
                isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip(int n, String label, Color c, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: isDark ? .15 : .08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.withValues(alpha: isDark ? .30 : .22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: n),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (_, value, _) => Text(
              '$value',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: c,
              ),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: c,
            ),
          ),
        ],
      ),
    );
  }

  // ─── SERVICE CARD ─────────────────────────────────────────
  Widget _buildServiceCard(
    Map<String, dynamic> s,
    int i,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
  ) {
    final svcId = s['Id']?.toString() ?? '';
    final name = s['Name'] ?? s['NameEn'] ?? t.t('servicesList.service');
    final raw = _resolveType(s).toUpperCase();
    final isApplying = _applyingServiceId == svcId;
    final isFixed = _isFixedService(s);

    final bool isCustomer =
        raw == 'I' ||
        raw == '0' ||
        raw == 'CUSTOMER' ||
        raw == 'INDIVIDUAL' ||
        raw == 'INDV' ||
        raw == 'PERSONAL' ||
        raw == 'PERSON';
    final bool isCompany =
        raw == 'C' ||
        raw == '1' ||
        raw == 'COMPANY' ||
        raw == 'CORPORATE' ||
        raw == 'ENTERPRISE' ||
        raw == '2';

    final typeLabel = isCustomer
        ? t.t('servicesList.individual')
        : isCompany
        ? t.t('servicesList.business')
        : t.t('servicesList.all');
    final typeColor = isCustomer
        ? const Color(0xFF059669)
        : isCompany
        ? const Color(0xFF7C3AED)
        : const Color(0xFF2563EB);

    final textPrimary = isDark ? _textPrimaryDark : const Color(0xFF1A1F2E);
    final textSecondary = isDark ? _textSecondaryDark : const Color(0xFF6B7280);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + (i * 60).clamp(0, 400)),
      curve: Curves.easeOutCubic,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: child,
        ),
      ),
      child: Consumer(
        builder: (_, r, _) {
          final isFav = r.watch(favoritesProvider).any((f) => f.id == svcId);

          return Container(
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
                    // ── Left gradient panel ──
                    Container(
                      width: 64,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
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
                          // Gold accent bottom
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 1.5,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    kGold.withValues(alpha: .0),
                                    kGold.withValues(alpha: .4),
                                    kGold.withValues(alpha: .0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Decorative circles
                          Positioned(
                            bottom: -14,
                            right: -14,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: .06),
                              ),
                            ),
                          ),
                          Positioned(
                            top: -8,
                            left: -8,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: .04),
                              ),
                            ),
                          ),
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Logo circle
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .18),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: .25,
                                      ),
                                      width: .5,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Image.asset(
                                        'assets/icons/logo.png',
                                        colorBlendMode: BlendMode.srcIn,
                                        errorBuilder: (_, _, _) => Icon(
                                          isFixed
                                              ? Icons.edit_note_rounded
                                              : Icons.language_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                // Index badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kGold.withValues(alpha: .22),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: kGold.withValues(alpha: .50),
                                      width: .5,
                                    ),
                                  ),
                                  child: Text(
                                    (i + 1).toString().padLeft(2, '0'),
                                    style: const TextStyle(
                                      color: kGold,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                // Service type icon (small)
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .12),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: .18,
                                      ),
                                      width: .5,
                                    ),
                                  ),
                                  child: Icon(
                                    isFixed
                                        ? Icons.edit_note_rounded
                                        : Icons.language_rounded,
                                    color: kGold,
                                    size: 12,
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
                        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Badges row ──
                            Row(
                              children: [
                                _badge(typeLabel, typeColor, isDark),
                                if (isFixed) ...[
                                  const SizedBox(width: 5),
                                  _badge(
                                    t.t('common.form'),
                                    const Color(0xFF059669),
                                    isDark,
                                    icon: Icons.edit_note_rounded,
                                  ),
                                ],
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: .04)
                                        : Colors.black.withValues(alpha: .025),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    '#$svcId',
                                    style: TextStyle(
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w600,
                                      color: textSecondary.withValues(
                                        alpha: .5,
                                      ),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                _buildFavoriteButton(
                                  s,
                                  svcId,
                                  isFav,
                                  r,
                                  isDark,
                                  scheme,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // ── Service name ──
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                                height: 1.3,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 4),

                            // ── Municipality ──
                            Row(
                              children: [
                                Icon(
                                  Icons.location_city_rounded,
                                  size: 10,
                                  color: textSecondary.withValues(alpha: .6),
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    t.t('notifications.municipality'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            const SizedBox(height: 10),

                            // ── Action buttons ──
                            Row(
                              children: [
                                Expanded(
                                  child: _actionButton(
                                    label: t.t('servicesList.details'),
                                    icon: Icons.info_outline_rounded,
                                    onTap: () => _toDetail(s),
                                    isDark: isDark,
                                    isPrimary: false,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _actionButton(
                                    label: isApplying
                                        ? t.t('servicesList.loading')
                                        : t.t('servicesList.apply'),
                                    icon: isArabic
                                        ? Icons.arrow_back_ios_rounded
                                        : Icons.arrow_forward_ios_rounded,
                                    onTap: isApplying ? null : () => _apply(s),
                                    isDark: isDark,
                                    isPrimary: true,
                                    isLoading: isApplying,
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
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── BADGE ────────────────────────────────────────────────
  Widget _badge(String label, Color c, bool isDark, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: isDark ? .12 : .09),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: c.withValues(alpha: isDark ? .28 : .35),
          width: .5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: c, size: 8),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w900,
              color: c,
            ),
          ),
        ],
      ),
    );
  }

  // ─── FAVORITE BUTTON ──────────────────────────────────────
  Widget _buildFavoriteButton(
    Map<String, dynamic> s,
    String svcId,
    bool isFav,
    WidgetRef r,
    bool isDark,
    ColorScheme scheme,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          r
              .read(favoritesProvider.notifier)
              .toggle(FavoriteService.fromServiceMap(s));
        },
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: isFav
                ? const Color(0xFFEF4444).withValues(alpha: isDark ? .15 : .08)
                : isDark
                ? Colors.white.withValues(alpha: .05)
                : scheme.surfaceContainerHighest.withValues(alpha: .5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isFav
                  ? const Color(0xFFEF4444).withValues(alpha: .3)
                  : isDark
                  ? Colors.white.withValues(alpha: .08)
                  : scheme.outlineVariant.withValues(alpha: .3),
            ),
          ),
          child: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 14,
            color: isFav
                ? const Color(0xFFEF4444)
                : isDark
                ? _textSecondaryDark
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  // ─── ACTION BUTTON ────────────────────────────────────────
  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    required bool isDark,
    required bool isPrimary,
    bool isLoading = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            gradient: isPrimary
                ? LinearGradient(
                    colors: isLoading
                        ? [
                            kGradStart.withValues(alpha: .7),
                            kGradMiddle.withValues(alpha: .7),
                          ]
                        : [kGradStart, kGradMiddle],
                  )
                : null,
            color: isPrimary
                ? null
                : isDark
                ? Colors.white.withValues(alpha: .06)
                : Colors.black.withValues(alpha: .035),
            borderRadius: BorderRadius.circular(9),
            border: isPrimary
                ? null
                : Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: .10)
                        : const Color(0xFFDDE0E8),
                  ),
            boxShadow: isPrimary
                ? [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: isDark ? .35 : .25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: isLoading
                ? [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white.withValues(alpha: .85),
                      ),
                    ),
                  ]
                : [
                    if (!isPrimary)
                      Icon(
                        icon,
                        size: 13,
                        color: isDark
                            ? _textPrimaryDark.withValues(alpha: .7)
                            : const Color(0xFF4B5563),
                      ),
                    if (!isPrimary) const SizedBox(width: 4),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isPrimary
                            ? FontWeight.w800
                            : FontWeight.w700,
                        color: isPrimary
                            ? Colors.white
                            : isDark
                            ? _textPrimaryDark.withValues(alpha: .8)
                            : const Color(0xFF374151),
                      ),
                    ),
                    if (isPrimary) const SizedBox(width: 4),
                    if (isPrimary) Icon(icon, size: 10, color: Colors.white),
                  ],
          ),
        ),
      ),
    );
  }

  // ─── LOADING STATE ────────────────────────────────────────
  Widget _buildLoadingState(bool isDark, Color cardBg, Color cardBorder) {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, _) => Column(
        children: List.generate(
          4,
          (i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              height: 130,
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cardBorder),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Row(
                  children: [
                    // Left gradient skeleton
                    Container(
                      width: 64,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            kGradStart.withValues(
                              alpha: isDark
                                  ? .3 + _pulseAnim.value * .2
                                  : .15 + _pulseAnim.value * .15,
                            ),
                            kGradEnd.withValues(
                              alpha: isDark
                                  ? .25 + _pulseAnim.value * .15
                                  : .1 + _pulseAnim.value * .1,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Opacity(
                        opacity: .4 + _pulseAnim.value * .3,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _skeletonBox(40, 12, isDark),
                                const SizedBox(width: 6),
                                _skeletonBox(35, 12, isDark),
                                const SizedBox(width: 6),
                                _skeletonBox(28, 12, isDark),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _skeletonBox(
                              double.infinity,
                              14,
                              isDark,
                              margin: 50,
                            ),
                            const SizedBox(height: 6),
                            _skeletonBox(120, 10, isDark),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _skeletonBox(
                                    double.infinity,
                                    30,
                                    isDark,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _skeletonBox(
                                    double.infinity,
                                    30,
                                    isDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _skeletonBox(double w, double h, bool isDark, {double margin = 0}) {
    return Container(
      height: h,
      width: w,
      margin: EdgeInsets.only(right: margin),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: .06)
            : Colors.black.withValues(alpha: .04),
        borderRadius: BorderRadius.circular(h / 2),
      ),
    );
  }

  // ─── ERROR STATE ──────────────────────────────────────────
  Widget _buildErrorState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    final textPrimary = isDark ? _textPrimaryDark : scheme.onSurface;
    final textSecondary = isDark ? _textSecondaryDark : scheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFDC2626)
                  .withValues(alpha: isDark ? .12 : .08),
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              size: 34,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            t.t('servicesList.loadFailed'),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: .05)
                  : scheme.surfaceContainerHighest.withValues(alpha: .5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: .06)
                    : scheme.outlineVariant.withValues(alpha: .3),
              ),
            ),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: textSecondary),
            ),
          ),
          const SizedBox(height: 22),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  _loading = true;
                  _error = null;
                });
                _load();
              },
              borderRadius: BorderRadius.circular(12),
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      t.t('servicesList.tryAgain'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── EMPTY STATE ──────────────────────────────────────────
  Widget _buildEmptyState(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final isSearch = _search.text.isNotEmpty;
    final textPrimary = isDark ? _textPrimaryDark : scheme.onSurface;
    final textSecondary = isDark ? _textSecondaryDark : scheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
              border: Border.all(
                color: kGradMiddle.withValues(alpha: .2),
                width: 2,
              ),
            ),
            child: Icon(
              isSearch ? Icons.search_off_rounded : Icons.inbox_rounded,
              size: 34,
              color: kGradMiddle,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            t.t('servicesList.noServices'),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSearch
                ? t.t('servicesList.tryDifferentSearch')
                : t.t('servicesList.noServicesInCategory'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: textSecondary, height: 1.5),
          ),
          if (isSearch) ...[
            const SizedBox(height: 20),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _search.clear();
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
        ],
      ),
    );
  }
}
