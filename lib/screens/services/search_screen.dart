import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/encrypt_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/search_provider.dart';
import 'package:smartfujairah/providers/service_providers.dart';

class SearchSheet extends ConsumerStatefulWidget {
  final String languageCode;
  final bool isAr;
  final String? initialQuery;

  const SearchSheet({
    super.key,
    required this.languageCode,
    required this.isAr,
    this.initialQuery,
  });

  @override
  ConsumerState<SearchSheet> createState() => SearchSheetState();
}

class SearchSheetState extends ConsumerState<SearchSheet> {
  final _ctrl = TextEditingController();
  String _query = '';
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _ctrl.text = widget.initialQuery!;
      _query = widget.initialQuery!.trim().toLowerCase();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _ut(String raw) {
    final t = raw.toUpperCase().trim();
    return (t == 'B' || t == 'BUSINESS' || t == '1') ? 'B' : 'I';
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: error
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _apply(Map<String, dynamic> s) async {
    if (_applying) return;
    setState(() => _applying = true);

    final user = ref.read(authProvider).user;
    final t = ref.read(languageProvider.notifier);
    final lang = widget.languageCode;

    if (user == null) {
      setState(() => _applying = false);
      Navigator.of(context).pop();
      context.push('/login');
      return;
    }

    final st = (s['CustomerType'] ?? s['Customer_Type'] ?? s['Type'] ?? 'A')
        .toString()
        .toUpperCase()
        .trim();
    final ut = _ut(user.customerType);
    final ok =
        st == 'A' ||
        st.isEmpty ||
        st == ut ||
        (ut == 'I' && (st == '0' || st == 'CUSTOMER')) ||
        (ut == 'B' && (st == '1' || st == 'BUSINESS'));

    if (!ok) {
      _snack(t.t('search.notAvailableForAccount'), error: true);
      setState(() => _applying = false);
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
          r.message.isNotEmpty ? r.message : t.t('search.serviceBlocked'),
          isError: true,
        );
        setState(() => _applying = false);
        return;
      }
    } catch (_) {
      if (!mounted) return;
      _snack(t.t('search.verificationFailed'), error: true);
      setState(() => _applying = false);
      return;
    }

    final enc = await ref.read(encryptCustomerIdProvider(user.id).future);
    if (!mounted || enc == null) {
      _snack(t.t('search.encryptionFailed'), error: true);
      setState(() => _applying = false);
      return;
    }

    setState(() => _applying = false);
    Navigator.of(context).pop();

    context.push(
      '/service-categories/service-list/apply',
      extra: {
        'baseUrl': s['ServiceLink'] ?? '',
        'userId': enc,
        'customerType': user.customerType,
        'userName': user.username,
        'lang': lang,
        'serviceName': s['Name']?.toString() ?? '',
        'serviceIcon': s['iconUrl']?.toString() ?? s['Icon']?.toString() ?? '',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(languageProvider.notifier);
    final allAsync = ref.watch(allServicesProvider(widget.languageCode));

    return Directionality(
      textDirection: widget.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.88,
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            // ── Drag handle ──
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),

            // ── Gradient header ──
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.search_rounded,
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
                          t.t('search.title'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          t.t('search.subtitle'),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white.withValues(alpha: .65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Search input ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? scheme.surfaceContainerHighest.withValues(alpha: .4)
                      : scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(
                      alpha: isDark ? .15 : .3,
                    ),
                  ),
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                  style: TextStyle(fontSize: 14, color: scheme.onSurface),
                  decoration: InputDecoration(
                    hintText: t.t('search.hint'),
                    hintStyle: TextStyle(
                      color: scheme.onSurfaceVariant.withValues(alpha: .5),
                      fontSize: 13,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: scheme.onSurfaceVariant,
                      size: 20,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _ctrl.clear();
                              setState(() => _query = '');
                            },
                            child: Icon(
                              Icons.close_rounded,
                              color: scheme.onSurfaceVariant,
                              size: 18,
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
            ),

            const SizedBox(height: 14),

            // ── Results ──
            Expanded(
              child: allAsync.when(
                loading: () => _buildLoadingState(t, scheme, isDark),
                error: (e, _) => _buildErrorState(t, scheme, isDark),
                data: (all) {
                  final filtered = _query.isEmpty
                      ? all
                      : all.where((s) {
                          final name =
                              (s['Name'] ?? s['NameEn'] ?? s['NameAr'] ?? '')
                                  .toString()
                                  .toLowerCase();
                          return name.contains(_query);
                        }).toList();

                  if (filtered.isEmpty) {
                    return _buildEmptyState(t, scheme, isDark);
                  }

                  return Column(
                    children: [
                      // Count bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Row(
                          children: [
                            Container(
                              width: 4,
                              height: 16,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [kGradStart, kGradMiddle],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${filtered.length} ${t.t('search.results')}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            if (_applying) ...[
                              const SizedBox(width: 8),
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  color: kGradMiddle,
                                  strokeWidth: 2,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // List
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (ctx, i) => _buildResultCard(
                            filtered[i],
                            i,
                            t,
                            scheme,
                            isDark,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── RESULT CARD ──────────────────────────────────────────
  Widget _buildResultCard(
    Map<String, dynamic> s,
    int i,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final name = (s['Name'] ?? s['NameEn'] ?? s['NameAr'] ?? '').toString();
    final desc = (s['Description'] ?? s['DescEn'] ?? s['DescAr'] ?? '')
        .toString();
    final color = kAccents[i % kAccents.length];

    return GestureDetector(
      onTap: _applying ? null : () => _apply(s),
      child: Opacity(
        opacity: _applying ? 0.6 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            color: isDark
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: color.withValues(alpha: .06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Row(
              children: [
                // Accent bar
                Container(width: 3, color: color.withValues(alpha: .6)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Icon
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: isDark ? .14 : .09),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: color.withValues(alpha: .2),
                            ),
                          ),
                          child: Icon(
                            Icons.miscellaneous_services_rounded,
                            color: color,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Name + desc
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                  letterSpacing: -0.1,
                                ),
                              ),
                              if (desc.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  desc,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Arrow
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest.withValues(
                              alpha: isDark ? .3 : .5,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            widget.isAr
                                ? Icons.chevron_left_rounded
                                : Icons.chevron_right_rounded,
                            color: scheme.onSurfaceVariant,
                            size: 18,
                          ),
                        ),
                      ],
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

  // ─── LOADING STATE ────────────────────────────────────────
  Widget _buildLoadingState(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
            ),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: CircularProgressIndicator(
                color: kGradMiddle,
                strokeWidth: 2.5,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            t.t('search.loading'),
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ─── ERROR STATE ──────────────────────────────────────────
  Widget _buildErrorState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFDC2626)
                  .withValues(alpha: isDark ? .12 : .08),
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              size: 30,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            t.t('search.loadFailed'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () =>
                ref.invalidate(allServicesProvider(widget.languageCode)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle],
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: .3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                t.t('search.retry'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── EMPTY STATE ──────────────────────────────────────────
  Widget _buildEmptyState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
              border: Border.all(
                color: kGradMiddle.withValues(alpha: .2),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 30,
              color: kGradMiddle,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            t.t('search.noResults'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('search.tryDifferent'),
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
