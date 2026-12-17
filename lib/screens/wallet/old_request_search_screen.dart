import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartfujairah/models/my_request_model.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

const _pageLight = Color(0xFFF7F5FA);
const _pageDark = Color(0xFF080D18);
const _purple = Color(0xFF6F279E);
const _success = Color(0xFF15803D);
const _warning = Color(0xFFD97706);
const _danger = Color(0xFFB91C1C);
const _blue = Color(0xFF2563EB);

class OldRequestSearchScreen extends ConsumerStatefulWidget {
  const OldRequestSearchScreen({super.key});

  @override
  ConsumerState<OldRequestSearchScreen> createState() =>
      _OldRequestSearchScreenState();
}

class _OldRequestSearchScreenState
    extends ConsumerState<OldRequestSearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<MyRequestModel> _requests = [];

  User? _user;
  bool _isLoadingUser = true;
  bool _isSearching = false;
  String _selectedYear = '';

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    try {
      final user = await UserPreferences.getUser();

      if (!mounted) return;

      setState(() {
        _user = user;
        _isLoadingUser = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoadingUser = false;
      });
    }
  }

  Future<void> _searchByYear([String? submittedValue]) async {
    if (_isSearching) return;

    final language = ref.read(languageProvider);

    final languageNotifier = ref.read(languageProvider.notifier);

    final year = (submittedValue ?? _searchController.text).trim();

    FocusScope.of(context).unfocus();

    if (year.isEmpty) {
      setState(() {
        _requests = [];
        _selectedYear = '';
      });
      return;
    }

    if (!RegExp(r'^\d{4}$').hasMatch(year)) {
      _showSnack(languageNotifier.t('wallet.invalidYear'), isError: true);
      return;
    }

    final numericYear = int.tryParse(year) ?? 0;

    final currentYear = DateTime.now().year;

    if (numericYear < 1900 || numericYear > currentYear) {
      _showSnack(languageNotifier.t('wallet.invalidYear'), isError: true);
      return;
    }

    if (_user == null) {
      _showSnack(
        language.isRTL
            ? 'تعذر تحميل بيانات المستخدم'
            : 'Unable to load user information',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSearching = true;
      _selectedYear = year;
      _requests = [];
    });

    try {
      final result = await Apis.fetchMyOldRequests(
        customerId: _user!.id,
        custType: _user!.customerTypeInt == '1' ? 0 : 1,
        lang: language.languageCode,
        year: year,
      );

      if (!mounted) return;

      setState(() {
        _requests = result;
      });
    } catch (error) {
      debugPrint('Error fetching old requests: $error');

      if (!mounted) return;

      setState(() {
        _requests = [];
      });

      _showSnack(languageNotifier.t('common.errorLoadingData'), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  void _selectQuickYear(int year) {
    final value = year.toString();

    _searchController.text = value;
    _searchController.selection = TextSelection.collapsed(offset: value.length);

    _searchByYear(value);
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);

    final languageNotifier = ref.read(languageProvider.notifier);

    final isArabic = language.isRTL;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark ? _pageDark : _pageLight,
        body: Column(
          children: [
            _buildHeader(
              languageNotifier: languageNotifier,
              isArabic: isArabic,
              isDark: isDark,
            ),

            _buildSearch(
              languageNotifier: languageNotifier,
              isArabic: isArabic,
              isDark: isDark,
            ),

            _buildQuickYears(isArabic: isArabic, isDark: isDark),

            if (_selectedYear.isNotEmpty)
              _buildResultSummary(
                languageNotifier: languageNotifier,
                isArabic: isArabic,
                isDark: isDark,
              ),

            Expanded(
              child: _buildContent(
                languageNotifier: languageNotifier,
                isArabic: isArabic,
                isDark: isDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
  }) {
    final category = _selectedYear.isNotEmpty
        ? languageNotifier
              .t('requests.yearCount')
              .replaceAll('{year}', _selectedYear)
              .replaceAll('{count}', '${_requests.length}')
        : languageNotifier.t('wallet.searchByYear');

    return ExecutiveHeader(
      title: languageNotifier.t('wallet.myOldRequests'),
      subtitle: languageNotifier.t('wallet.searchRequestsByYear'),
      category: category,
      icon: Icons.history_rounded,
      isArabic: isArabic,
      bottomWaveColor: isDark ? _pageDark : _pageLight,
      onBack: _goBack,
      onLanguageTap: () async {
        await showLanguagePicker(context, ref);

        if (_selectedYear.isNotEmpty) {
          await _searchByYear(_selectedYear);
        }
      },
    );
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  // =========================================================
  // SEARCH
  // =========================================================

  Widget _buildSearch({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 46,
              child: TextField(
                controller: _searchController,
                enabled: !_isLoadingUser,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.search,
                maxLength: 4,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onSubmitted: _searchByYear,
                style: TextStyle(
                  color: _primaryText(isDark),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: languageNotifier.t('requests.yearHint'),
                  hintStyle: TextStyle(
                    color: _secondaryText(isDark),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                  ),
                  prefixIcon: Icon(
                    Icons.calendar_month_rounded,
                    color: _purple,
                    size: 19,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: languageNotifier.t('common.clear'),
                          onPressed: () {
                            _searchController.clear();

                            setState(() {
                              _selectedYear = '';
                              _requests = [];
                            });
                          },
                          icon: Icon(
                            Icons.close_rounded,
                            size: 17,
                            color: _secondaryText(isDark),
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: _surface(isDark),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _border(isDark)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _purple, width: 1.3),
                  ),
                ),
                onChanged: (_) {
                  setState(() {});
                },
              ),
            ),
          ),

          const SizedBox(width: 8),

          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _isSearching || _isLoadingUser ? null : _searchByYear,
              borderRadius: BorderRadius.circular(12),
              child: Ink(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF35105F), _purple],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: _purple.withValues(alpha: .25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(13),
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.search_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // QUICK YEAR FILTERS
  // =========================================================

  Widget _buildQuickYears({required bool isArabic, required bool isDark}) {
    final currentYear = DateTime.now().year;

    final years = [
      currentYear,
      currentYear - 1,
      currentYear - 2,
      currentYear - 3,
    ];

    return SizedBox(
      height: 37,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        scrollDirection: Axis.horizontal,
        itemCount: years.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (_, index) {
          final year = years[index];
          final selected = _selectedYear == year.toString();

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _isSearching ? null : () => _selectQuickYear(year),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: selected ? _purple : _surface(isDark),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? _purple : _border(isDark),
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: _purple.withValues(alpha: .20),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Row(
                    children: [
                      if (selected) ...[
                        const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        year.toString(),
                        style: TextStyle(
                          color: selected ? Colors.white : _primaryText(isDark),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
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
    );
  }

  // =========================================================
  // RESULT SUMMARY
  // =========================================================

  Widget _buildResultSummary({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
  }) {
    final pending = _requests.where((request) {
      final status = request.status.trim().toLowerCase();

      return status != 'completed' &&
          status != 'cancelled' &&
          status != 'canceled' &&
          status != 'rejected';
    }).length;

    final completed = _requests.length - pending;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 1),
      child: Row(
        children: [
          Text(
            languageNotifier
                .t('requests.yearResults')
                .replaceAll('{year}', _selectedYear),
            style: TextStyle(
              color: _primaryText(isDark),
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 7),
          _countBadge(count: _requests.length, color: _purple),
          const Spacer(),
          _summaryItem(
            label: languageNotifier.t('requests.pending'),
            count: pending,
            color: _warning,
          ),
          const SizedBox(width: 9),
          _summaryItem(
            label: languageNotifier.t('requests.completed'),
            count: completed,
            color: _success,
          ),
        ],
      ),
    );
  }

  Widget _summaryItem({
    required String label,
    required int count,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label $count',
          style: TextStyle(
            color: color,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _countBadge({required int count, required Color color}) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  // =========================================================
  // CONTENT AND LIST
  // =========================================================

  Widget _buildContent({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
  }) {
    if (_isLoadingUser) {
      return const Center(child: CircularProgressIndicator(color: _purple));
    }

    if (_isSearching) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: _purple, strokeWidth: 2.5),
            const SizedBox(height: 14),
            Text(
              languageNotifier.t('requests.searchingOld'),
              style: TextStyle(
                color: _primaryText(isDark),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    if (_requests.isEmpty) {
      return _buildEmptyState(
        languageNotifier: languageNotifier,
        isArabic: isArabic,
        isDark: isDark,
      );
    }

    return RefreshIndicator(
      color: _purple,
      onRefresh: () => _searchByYear(_selectedYear),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 22),
        itemCount: _requests.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          return _buildRequestCard(
            _requests[index],
            languageNotifier: languageNotifier,
            isArabic: isArabic,
            isDark: isDark,
          );
        },
      ),
    );
  }

  Widget _buildRequestCard(
    MyRequestModel request, {
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
  }) {
    final statusColor = _statusColor(request.status);

    final paymentColor = request.paymentPending ? _warning : _success;

    return Container(
      height: 82,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _surface(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(isDark)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .18 : .035),
            blurRadius: 11,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 11,
            bottom: 11,
            child: Container(
              width: 3,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  context.push(
                    '/wallet/my-requests/request-details',
                    extra: {'reqId': request.referenceNo},
                  );
                },
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 9, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 39,
                        height: 39,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          _statusIcon(request.status),
                          color: statusColor,
                          size: 19,
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.serviceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _primaryText(isDark),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.tag_rounded,
                                  color: _secondaryText(isDark),
                                  size: 11,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    request.referenceNo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _secondaryText(isDark),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 3,
                                  height: 3,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _secondaryText(isDark),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Text(
                                  _formatDate(request.date),
                                  style: TextStyle(
                                    color: _secondaryText(isDark),
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    request.status,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: statusColor,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 7),

                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: paymentColor.withValues(alpha: .09),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  request.paymentPending
                                      ? Icons.account_balance_wallet_outlined
                                      : Icons.verified_rounded,
                                  color: paymentColor,
                                  size: 10,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  request.paymentPending
                                      ? languageNotifier.t('requests.pending')
                                      : languageNotifier.t('requests.paid'),
                                  style: TextStyle(
                                    color: paymentColor,
                                    fontSize: 7.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 9),
                          Container(
                            width: 25,
                            height: 25,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: .05)
                                  : const Color(0xFFF4F1F6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              isArabic
                                  ? Icons.arrow_back_ios_new_rounded
                                  : Icons.arrow_forward_ios_rounded,
                              color: _secondaryText(isDark),
                              size: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _buildEmptyState({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
  }) {
    final hasYear = _selectedYear.isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _purple.withValues(alpha: .08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasYear ? Icons.inbox_outlined : Icons.calendar_month_outlined,
                color: _purple,
                size: 31,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              hasYear
                  ? languageNotifier.t('common.noRecordsFound')
                  : languageNotifier.t('requests.selectYear'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _primaryText(isDark),
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasYear
                  ? languageNotifier
                        .t('requests.noYearResults')
                        .replaceAll('{year}', _selectedYear)
                  : languageNotifier.t('requests.enterOrSelectYear'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _secondaryText(isDark),
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // HELPERS
  // =========================================================

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          backgroundColor: isError ? _danger : _purple,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      );
  }

  String _formatDate(String value) {
    try {
      final date = DateTime.parse(value);

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      return '${date.day} '
          '${months[date.month - 1]} '
          '${date.year}';
    } catch (_) {
      return value.split('T').first;
    }
  }

  Color _statusColor(String status) {
    switch (status.trim().toLowerCase()) {
      case 'completed':
        return _success;

      case 'cancelled':
      case 'canceled':
      case 'rejected':
        return _danger;

      case 'pending':
      case 'approvalpending':
      case 'draft':
        return _warning;

      case 'forwarded':
      case 'forwarded to user':
        return _blue;

      default:
        return _purple;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.trim().toLowerCase()) {
      case 'completed':
        return Icons.check_circle_outline_rounded;

      case 'cancelled':
      case 'canceled':
      case 'rejected':
        return Icons.cancel_outlined;

      case 'forwarded':
      case 'forwarded to user':
        return Icons.forward_to_inbox_rounded;

      default:
        return Icons.schedule_rounded;
    }
  }

  Color _surface(bool isDark) {
    return isDark ? const Color(0xFF111827) : Colors.white;
  }

  Color _border(bool isDark) {
    return isDark
        ? Colors.white.withValues(alpha: .09)
        : const Color(0xFFE7E1EB);
  }

  Color _primaryText(bool isDark) {
    return isDark ? const Color(0xFFF7F4FA) : const Color(0xFF2C2532);
  }

  Color _secondaryText(bool isDark) {
    return isDark ? const Color(0xFFA9A1AF) : const Color(0xFF817787);
  }
}
