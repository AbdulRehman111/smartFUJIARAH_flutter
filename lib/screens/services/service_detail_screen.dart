import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/encrypt_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/service_providers.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

Color _serviceAccent(bool isDark) =>
    isDark ? const Color(0xFF93C5FD) : kGradMiddle;

class ServiceDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> service;
  const ServiceDetailScreen({super.key, required this.service});

  @override
  ConsumerState<ServiceDetailScreen> createState() =>
      _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends ConsumerState<ServiceDetailScreen> {
  Future<Map<String, dynamic>?>? _future;
  String? _currentLang;
  String? _lastServiceId;
  bool _hasError = false;
  String _errorMessage = '';

  late ProviderSubscription languageSubscription;

  // ── Dark theme palette (matches ServiceCatalogScreen & ServicesListScreen) ──
  static const _scaffoldDark = Color(0xFF0A0E1A);
  static const _cardDark = Color(0xFF141926);
  static const _textPrimaryDark = Color(0xFFF1F3F8);
  static const _textSecondaryDark = Color(0xFF8B93A7);
  static const _accentDark = Color(0xFF93C5FD);
  static const _successDark = Color(0xFF6EE7B7);
  static const _purpleDark = Color(0xFFC4B5FD);
  static const _cyanDark = Color(0xFF67E8F9);

  @override
  void initState() {
    super.initState();
    languageSubscription = ref.listenManual(languageProvider, (prev, next) {
      if (prev?.languageCode != next.languageCode) {
        _fetchFor(next.languageCode);
      }
    });
  }

  @override
  void dispose() {
    languageSubscription.close();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = Localizations.localeOf(context).languageCode;
    final serviceId = _resolveServiceId(widget.service);
    if (_future == null ||
        _currentLang != lang ||
        _lastServiceId != serviceId) {
      _fetchFor(lang);
    }
  }

  String? _resolveServiceId(Map<String, dynamic> data) =>
      data['Id']?.toString() ??
      data['ServiceID']?.toString() ??
      data['PackageId']?.toString();

  void _fetchFor(String lang) {
    setState(() {
      _hasError = false;
      _currentLang = lang;
      _lastServiceId = _resolveServiceId(widget.service);
      _future = _fetchServiceDetails(lang);
    });
  }

  Future<Map<String, dynamic>?> _fetchServiceDetails(String lang) async {
    final t = ref.read(languageProvider.notifier);
    final id = _resolveServiceId(widget.service);
    if (id == null || id.isEmpty) return widget.service;
    try {
      final details = await Apis.getServiceDetails(id, lang, 'I', '');
      if (details != null) {
        setState(() => _hasError = false);
        return details;
      }
      return widget.service;
    } catch (e) {
      debugPrint('Service detail fetch error: $e');
      final isNetwork =
          e.toString().contains('timeout') ||
          e.toString().contains('SocketException');
      setState(() {
        _hasError = true;
        _errorMessage = isNetwork
            ? t.t('serviceDetail.connectionFailed')
            : t.t('serviceDetail.somethingWrong');
      });
      return widget.service;
    }
  }

  bool _isFixedService(Map<String, dynamic> s) {
    final fixed = s['FixedServices'];
    if (fixed == null) return false;
    if (fixed is bool) return fixed;
    final str = fixed.toString().trim().toLowerCase();
    return str == 'true' || str == '1';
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
        ? Colors.white.withValues(alpha: .10)
        : const Color(0xFFE8EAF0);
    final scaffoldBg = isDark ? _scaffoldDark : scheme.surface;
    final textPrimary = isDark ? _textPrimaryDark : const Color(0xFF1A1F2E);
    final textSecondary = isDark ? _textSecondaryDark : const Color(0xFF6B7280);

    if (_future == null) {
      return _buildLoadingScaffold(
        t,
        scheme,
        isDark,
        isArabic,
        scaffoldBg,
        cardBg,
        cardBorder,
      );
    }

    return FutureBuilder<Map<String, dynamic>?>(
      future: _future,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data ?? widget.service;

        final serviceName = isArabic
            ? data['NameAr'] ?? data['Name'] ?? t.t('serviceDetail.service')
            : data['NameEn'] ?? data['Name'] ?? t.t('serviceDetail.service');
        final description = isArabic
            ? data['DescriptionAr'] ??
                  data['Description'] ??
                  t.t('serviceDetail.noDescription')
            : data['DescriptionEn'] ??
                  data['Description'] ??
                  t.t('serviceDetail.noDescription');
        final steps = (data['ProcedureStep'] as List?) ?? [];
        final payments = (data['PaymentMode'] as List?) ?? [];
        final rules = (data['ServiceRules'] as List?) ?? [];
        final svcId = _resolveServiceId(data) ?? '';
        final isFixed = _isFixedService(data);

        final raw =
            (data['CustomerType'] ??
                    data['Customer_Type'] ??
                    data['Type'] ??
                    '')
                .toString()
                .toUpperCase()
                .trim();
        final bool isCustomer =
            raw == 'I' ||
            raw == '0' ||
            raw == 'CUSTOMER' ||
            raw == 'INDIVIDUAL';
        final bool isCompany =
            raw == 'C' || raw == '1' || raw == 'COMPANY' || raw == 'CORPORATE';
        final typeLabel = isCustomer
            ? t.t('servicesList.individual')
            : isCompany
            ? t.t('servicesList.business')
            : t.t('servicesList.all');
        final typeColor = isCustomer
            ? (isDark ? _successDark : const Color(0xFF059669))
            : isCompany
            ? (isDark ? _purpleDark : const Color(0xFF7C3AED))
            : (isDark ? _accentDark : const Color(0xFF2563EB));

        return Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: scaffoldBg,
            body: Column(
              children: [
                ExecutiveHeader(
                  title: serviceName,
                  subtitle: t.t('serviceDetail.subtitle'),
                  category: t.t('serviceDetail.category'),
                  icon: Icons.description_rounded,
                  isArabic: isArabic,
                  bottomWaveColor: scaffoldBg,
                  onBack: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                if (_hasError)
                  _buildErrorBanner(t, isDark, textPrimary, textSecondary),
                if (isLoading) _buildProgressBar(isDark),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDescriptionCard(
                          description,
                          t,
                          isDark,
                          cardBg,
                          cardBorder,
                          textPrimary,
                          textSecondary,
                        ),
                        if (rules.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildRulesCard(
                            rules,
                            t,
                            isDark,
                            isArabic,
                            cardBg,
                            cardBorder,
                            textPrimary,
                            textSecondary,
                          ),
                        ],
                        if (steps.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildStepsSection(
                            steps,
                            t,
                            isDark,
                            isArabic,
                            cardBg,
                            cardBorder,
                            textPrimary,
                            textSecondary,
                          ),
                        ],
                        if (payments.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildPaymentSection(
                            payments,
                            t,
                            isDark,
                            isArabic,
                            cardBg,
                            cardBorder,
                            textPrimary,
                            textSecondary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
            floatingActionButton: _shouldShowApply(data)
                ? _buildApplyButton(context, data, t, isDark, isArabic)
                : null,
          ),
        );
      },
    );
  }

  // ─── BADGE ────────────────────────────────────────────────
  Widget _badge(String label, Color c, bool isDark, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: isDark ? .12 : .09),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: c.withValues(alpha: isDark ? .28 : .35),
          width: .5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: c, size: 9),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              color: c,
            ),
          ),
        ],
      ),
    );
  }

  // ─── LOADING SCAFFOLD ─────────────────────────────────────
  Widget _buildLoadingScaffold(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Color scaffoldBg,
    Color cardBg,
    Color cardBorder,
  ) {
    final textPrimary = isDark ? _textPrimaryDark : scheme.onSurface;
    final textSecondary = isDark ? _textSecondaryDark : scheme.onSurfaceVariant;

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Column(
        children: [
          ExecutiveHeader(
            title: t.t('serviceDetail.loading'),
            subtitle: t.t('serviceDetail.subtitle'),
            category: t.t('serviceDetail.category'),
            icon: Icons.description_rounded,
            isArabic: isArabic,
            bottomWaveColor: scaffoldBg,
            onBack: () => context.pop(),
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: _serviceAccent(isDark)
                          .withValues(alpha: isDark ? .18 : .08),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _serviceAccent(isDark).withValues(alpha: .28),
                        width: 2,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: CircularProgressIndicator(
                        color: _serviceAccent(isDark),
                        strokeWidth: 2.5,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t.t('serviceDetail.loadingDetails'),
                    style: TextStyle(
                      fontSize: 13,
                      color: textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.t('notifications.municipality'),
                    style: TextStyle(fontSize: 11, color: textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(bool isDark) => LinearProgressIndicator(
    color: _serviceAccent(isDark),
    backgroundColor: _serviceAccent(isDark).withValues(alpha: .16),
    minHeight: 2,
  );

  Widget _buildErrorBanner(
    LanguageNotifier t,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFDC2626).withValues(alpha: isDark ? .12 : .08),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFFDC2626).withValues(alpha: .2),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: .15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: Color(0xFFDC2626),
              size: 14,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF9B1C1C),
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              _fetchFor(_currentLang ?? 'en');
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF2563EB), Color(0xFF1D4ED8)]
                      : const [kGradStart, kGradMiddle],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                t.t('serviceDetail.retry'),
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── CARD WRAPPER ─────────────────────────────────────────
  Widget _cardWrap(
    bool isDark,
    Color cardBg,
    Color cardBorder, {
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: .30)
                : Colors.black.withValues(alpha: .03),
            blurRadius: isDark ? 16 : 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _innerBox(bool isDark, Color cardBorder, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: .05)
            : Colors.black.withValues(alpha: .015),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: .10)
              : const Color(0xFFE8EAF0),
        ),
      ),
      child: child,
    );
  }

  // ─── SECTION HEADER ───────────────────────────────────────
  Widget _sectionHeader(
    IconData icon,
    String title,
    bool isDark,
    Color textPrimary, {
    String? badge,
    Color? iconColor,
  }) {
    final ic = iconColor ?? (isDark ? const Color(0xFF2563EB) : kGradStart);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [ic, ic.withValues(alpha: .8)]),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: textPrimary,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (badge != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: ic.withValues(alpha: isDark ? .15 : .08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ic.withValues(alpha: .25)),
            ),
            child: Text(
              badge,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: ic,
              ),
            ),
          ),
      ],
    );
  }

  // ─── DESCRIPTION CARD ─────────────────────────────────────
  Widget _buildDescriptionCard(
    String description,
    LanguageNotifier t,
    bool isDark,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
  ) {
    return _cardWrap(
      isDark,
      cardBg,
      cardBorder,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              Icons.description_rounded,
              t.t('serviceDetail.about'),
              isDark,
              textPrimary,
            ),
            const SizedBox(height: 14),
            _innerBox(
              isDark,
              cardBorder,
              child: Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.75,
                  color: textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── RULES CARD ───────────────────────────────────────────
  Widget _buildRulesCard(
    List rules,
    LanguageNotifier t,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
  ) {
    final ruleColor = isDark ? _successDark : const Color(0xFF059669);
    return _cardWrap(
      isDark,
      cardBg,
      cardBorder,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              Icons.checklist_rounded,
              t.t('serviceDetail.requirements'),
              isDark,
              textPrimary,
              badge: '${rules.length}',
              iconColor: ruleColor,
            ),
            const SizedBox(height: 14),
            ...rules.asMap().entries.map((e) {
              final text = isArabic
                  ? e.value['RuleAr'] ?? t.t('serviceDetail.notAvailable')
                  : e.value['RuleEn'] ?? t.t('serviceDetail.notAvailable');
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: _innerBox(
                  isDark,
                  cardBorder,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              ruleColor,
                              ruleColor.withValues(alpha: .8),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '${e.key + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: 13,
                            color: textSecondary,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ─── STEPS SECTION ────────────────────────────────────────
  Widget _buildStepsSection(
    List steps,
    LanguageNotifier t,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cardWrap(
          isDark,
          cardBg,
          cardBorder,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFF2563EB), Color(0xFF1D4ED8)]
                          : const [kGradStart, kGradMiddle],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.timeline_rounded,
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
                        t.t('serviceDetail.procedureSteps'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      Text(
                        t.t('serviceDetail.followSteps'),
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _serviceAccent(isDark)
                        .withValues(alpha: isDark ? .18 : .08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _serviceAccent(isDark).withValues(alpha: .28),
                    ),
                  ),
                  child: Text(
                    '${steps.length} ${t.t('serviceDetail.steps')}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _serviceAccent(isDark),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...steps.asMap().entries.map(
          (e) => _StepCard(
            index: e.key,
            isLast: e.key == steps.length - 1,
            step: e.value,
            isArabic: isArabic,
            t: t,
            isDark: isDark,
            cardBg: cardBg,
            cardBorder: cardBorder,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
        ),
      ],
    );
  }

  // ─── PAYMENT SECTION ──────────────────────────────────────
  Widget _buildPaymentSection(
    List payments,
    LanguageNotifier t,
    bool isDark,
    bool isArabic,
    Color cardBg,
    Color cardBorder,
    Color textPrimary,
    Color textSecondary,
  ) {
    final payColor = isDark ? _cyanDark : const Color(0xFF0891B2);
    return _cardWrap(
      isDark,
      cardBg,
      cardBorder,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              Icons.payment_rounded,
              t.t('serviceDetail.paymentModes'),
              isDark,
              textPrimary,
              badge: '${payments.length}',
              iconColor: payColor,
            ),
            const SizedBox(height: 14),
            ...payments.map((mode) {
              final name = isArabic
                  ? mode['MethodNameAr'] ?? t.t('serviceDetail.notAvailable')
                  : mode['MethodNameEn'] ?? t.t('serviceDetail.notAvailable');
              final category = isArabic
                  ? mode['CategoryAR'] ?? ''
                  : mode['CategoryEn'] ?? '';
              final raw = mode['Fee']?.toString().trim() ?? '';
              final isFree = raw.isEmpty || raw == '0';
              final fee = isFree
                  ? t.t('serviceDetail.free')
                  : '$raw ${t.t('serviceDetail.currency')}';

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                child: _innerBox(
                  isDark,
                  cardBorder,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [payColor, payColor.withValues(alpha: .8)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.credit_card_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (category.isNotEmpty)
                                  _tag(
                                    category,
                                    isDark
                                        ? _successDark
                                        : const Color(0xFF059669),
                                    isDark,
                                  ),
                                _tag(
                                  fee,
                                  isFree
                                      ? (isDark
                                            ? _successDark
                                            : const Color(0xFF059669))
                                      : payColor,
                                  isDark,
                                  icon: isFree
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.attach_money_rounded,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text, Color color, bool isDark, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? .15 : .09),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: .22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── APPLY BUTTON ─────────────────────────────────────────
  bool _shouldShowApply(Map<String, dynamic> data) {
    final user = ref.watch(authProvider).user;
    if (user == null) return false;
    final src = widget.service;
    final st =
        (src['CustomerType'] ??
                src['Customer_Type'] ??
                src['Type'] ??
                data['CustomerType'] ??
                '')
            .toString()
            .toUpperCase()
            .trim();
    final ut = _userType(user.customerType);
    if (st.isEmpty) return true;
    if (st == 'I' || st == '0' || st == 'CUSTOMER') return ut == 'I';
    if (st == 'B' || st == '1' || st == 'BUSINESS') return ut == 'B';
    return false;
  }

  String _userType(String raw) {
    final t = raw.toUpperCase().trim();
    return (t == 'B' || t == 'COMPANY' || t == '1') ? 'B' : 'I';
  }

  Widget _buildApplyButton(
    BuildContext context,
    Map<String, dynamic> data,
    LanguageNotifier t,
    bool isDark,
    bool isArabic,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: .10)),
        boxShadow: [
          BoxShadow(
            color: kGradMiddle.withValues(alpha: isDark ? .45 : .35),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: kGradStart.withValues(alpha: .20),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.lightImpact();
            _handleApply(context, data, t);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.rocket_launch_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                t.t('serviceDetail.applyNow'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isArabic
                      ? Icons.arrow_back_rounded
                      : Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleApply(
    BuildContext context,
    Map<String, dynamic> data,
    LanguageNotifier t,
  ) async {
    final user = ref.read(authProvider).user;
    final lang = ref.read(languageProvider).languageCode;
    if (user == null) return;

    final baseUrl =
        data['ServiceLink'] ??
        data['serviceLink'] ??
        data['ServiceURL'] ??
        data['Link'] ??
        widget.service['ServiceLink'] ??
        '';
    if (baseUrl.isEmpty || !baseUrl.toString().startsWith('http')) {
      if (!context.mounted) return;
      _showSnack(context, t.t('serviceDetail.urlNotAvailable'), error: true);
      return;
    }

    try {
      final result = await ref.read(
        checkCustomerBlockProvider(
          CheckCustomerBlockParams(
            customerId: user.encryptedUserID,
            licenseNo: '',
            customerType: user.customerType,
            msg: '',
          ),
        ).future,
      );
      if (!context.mounted) return;
      if (result.isBlocked) {
        DialogUtils.showSnackBar(
          context,
          result.message.isNotEmpty
              ? result.message
              : t.t('serviceDetail.serviceBlocked'),
          isError: true,
        );
        return;
      }
    } catch (_) {
      if (!context.mounted) return;
      _showSnack(context, t.t('serviceDetail.verifyFailed'), error: true);
      return;
    }

    final encryptedId = await ref.read(
      encryptCustomerIdProvider(user.id).future,
    );
    if (encryptedId == null) {
      if (!context.mounted) return;
      _showSnack(context, t.t('serviceDetail.encryptFailed'), error: true);
      return;
    }

    if (context.mounted) {
      context.push(
        '/service-categories/service-list/apply',
        extra: {
          'baseUrl': baseUrl,
          'userId': encryptedId,
          'customerType': user.customerType,
          'userName': user.username,
          'lang': lang,
          'serviceName': data['Name'] ?? data['NameEn'] ?? '',
          'serviceIcon': data['Icon'] ?? '',
        },
      );
    }
  }

  void _showSnack(BuildContext ctx, String msg, {bool error = false}) {
    ScaffoldMessenger.of(ctx)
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
}

// ═══════════════════════════════════════════════════════════════
// STEP CARD (redesigned)
// ═══════════════════════════════════════════════════════════════
class _StepCard extends StatelessWidget {
  final int index;
  final bool isLast;
  final dynamic step;
  final bool isArabic;
  final LanguageNotifier t;
  final bool isDark;
  final Color cardBg;
  final Color cardBorder;
  final Color textPrimary;
  final Color textSecondary;

  const _StepCard({
    required this.index,
    required this.isLast,
    required this.step,
    required this.isArabic,
    required this.t,
    required this.isDark,
    required this.cardBg,
    required this.cardBorder,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final title = isArabic
        ? step['NameAr'] ?? step['TitleAr'] ?? t.t('serviceDetail.step')
        : step['NameEn'] ?? step['TitleEn'] ?? t.t('serviceDetail.step');
    final docs = (step['RequiredDocsforStep'] as List?) ?? [];
    final locations = docs
        .map(
          (d) =>
              isArabic ? d['StepLocationAr'] ?? '' : d['StepLocationEn'] ?? '',
        )
        .where((l) => l.isNotEmpty)
        .toSet()
        .toList();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + (index * 80).clamp(0, 500)),
      curve: Curves.easeOutCubic,
      builder: (_, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline column
          Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? const [Color(0xFF2563EB), Color(0xFF1D4ED8)]
                        : const [kGradStart, kGradMiddle],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: isDark ? .30 : .25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 54,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        kGradMiddle.withValues(alpha: .35),
                        kGradMiddle.withValues(alpha: .05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withValues(alpha: .25)
                        : Colors.black.withValues(alpha: .03),
                    blurRadius: isDark ? 12 : 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  title: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: textPrimary,
                    ),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: _serviceAccent(isDark)
                          .withValues(alpha: isDark ? .18 : .08),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: _serviceAccent(isDark).withValues(alpha: .28),
                      ),
                    ),
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: _serviceAccent(isDark),
                      size: 18,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  expandedAlignment: Alignment.centerLeft,
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _serviceAccent(isDark).withValues(alpha: .0),
                            _serviceAccent(isDark)
                                .withValues(alpha: isDark ? .20 : .12),
                            _serviceAccent(isDark).withValues(alpha: .0),
                          ],
                        ),
                      ),
                      margin: const EdgeInsets.only(bottom: 14),
                    ),
                    _subLabel(
                      Icons.folder_open_rounded,
                      t.t('serviceDetail.requiredDocs'),
                    ),
                    const SizedBox(height: 8),
                    if (docs.isNotEmpty)
                      ...docs.map((d) {
                        final name = isArabic
                            ? d['DocNameAr'] ??
                                  d['DocumentNameAr'] ??
                                  t.t('serviceDetail.notAvailable')
                            : d['DocNameEn'] ??
                                  d['DocumentNameEn'] ??
                                  t.t('serviceDetail.notAvailable');
                        return _docRow(name);
                      })
                    else
                      _docRow(t.t('serviceDetail.notAvailable'), faded: true),
                    const SizedBox(height: 12),
                    _subLabel(
                      Icons.location_on_rounded,
                      t.t('serviceDetail.serviceChannel'),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          (locations.isEmpty
                                  ? [t.t('serviceDetail.municipalityHQ')]
                                  : locations)
                              .map(
                                (loc) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _serviceAccent(isDark)
                                        .withValues(alpha: isDark ? .16 : .08),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _serviceAccent(isDark)
                                          .withValues(alpha: .28),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.pin_drop_rounded,
                                        size: 11,
                                        color: _serviceAccent(isDark),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          loc,
                                          style: TextStyle(
                                            color: _serviceAccent(isDark),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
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

  Widget _subLabel(IconData icon, String label) => Row(
    children: [
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _serviceAccent(isDark).withValues(alpha: isDark ? .16 : .08),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Icon(icon, size: 12, color: _serviceAccent(isDark)),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 12,
          color: _serviceAccent(isDark),
        ),
      ),
    ],
  );

  Widget _docRow(String name, {bool faded = false}) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    decoration: BoxDecoration(
      color: faded
          ? (isDark
                ? Colors.white.withValues(alpha: .03)
                : Colors.black.withValues(alpha: .02))
          : _serviceAccent(isDark).withValues(alpha: isDark ? .10 : .04),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: faded
            ? cardBorder
            : _serviceAccent(isDark).withValues(alpha: isDark ? .22 : .15),
      ),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: faded
                ? (isDark
                      ? Colors.white.withValues(alpha: .05)
                      : Colors.black.withValues(alpha: .04))
                : _serviceAccent(isDark).withValues(alpha: isDark ? .16 : .08),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Icon(
            faded
                ? Icons.info_outline_rounded
                : Icons.insert_drive_file_rounded,
            size: 12,
            color: faded ? textSecondary : _serviceAccent(isDark),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            name,
            style: TextStyle(
              fontSize: 12,
              color: textSecondary,
              fontStyle: faded ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ],
    ),
  );
}
