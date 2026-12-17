import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartfujairah/models/my_request_model.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/wallet/my_requests_provider.dart';
import 'package:smartfujairah/widgets/fujairah_loader.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/request_file_uploader.dart';

const _pageLight = Color(0xFFF7F5FA);
const _pageDark = Color(0xFF080D18);
const _purple = Color(0xFF6F279E);
const _success = Color(0xFF15803D);
const _warning = Color(0xFFD97706);
const _danger = Color(0xFFB91C1C);
const _blue = Color(0xFF2563EB);

class MyRequestsScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  final String userId;
  final String customerType;

  const MyRequestsScreen({
    super.key,
    this.onBack,
    required this.userId,
    required this.customerType,
  });

  @override
  ConsumerState<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends ConsumerState<MyRequestsScreen> {
  final TextEditingController _searchController = TextEditingController();

  bool _isRefreshing = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  MyRequestsParams _params(String language) {
    return MyRequestsParams(
      customerId: widget.userId,
      customerType: widget.customerType == '1' ? 0 : 1,
      language: language,
    );
  }

  Future<void> _reloadRequests({bool showSuccessMessage = false}) async {
    if (_isRefreshing) return;

    setState(() => _isRefreshing = true);

    try {
      final language = ref.read(languageProvider).languageCode;

      final provider = fetchMyRequestsDataProvider(_params(language));

      await ref.refresh(provider.future);

      if (!mounted) return;

      if (showSuccessMessage) {
        _showSnack(ref.read(languageProvider.notifier).t('requests.updated'));
      }
    } catch (e, stackTrace) {
      debugPrint('MY REQUESTS REFRESH ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      _showSnack(
        ref.read(languageProvider.notifier).t('requests.refreshListFailed'),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);

    final languageNotifier = ref.read(languageProvider.notifier);

    final isArabic = language.isRTL;
    final languageCode = language.languageCode;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final provider = fetchMyRequestsDataProvider(_params(languageCode));

    final requestsAsync = ref.watch(provider);
    final state = ref.watch(myRequestsProvider);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark ? _pageDark : _pageLight,
        body: requestsAsync.when(
          loading: () => _buildLoading(
            languageNotifier: languageNotifier,
            isArabic: isArabic,
            isDark: isDark,
            state: state,
          ),
          error: (_, _) => _buildError(
            languageNotifier: languageNotifier,
            isArabic: isArabic,
            isDark: isDark,
            state: state,
          ),
          data: (requests) => _buildContent(
            languageNotifier: languageNotifier,
            isArabic: isArabic,
            isDark: isDark,
            state: state,
            allRequests: requests,
          ),
        ),
      ),
    );
  }

  Widget _buildContent({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
    required MyRequestsState state,
    required List<MyRequestModel> allRequests,
  }) {
    // The FutureProvider response is the single source of truth for API data.
    // The StateNotifier is only used for local UI state (search and selected tab).
    final query = state.searchQuery.trim().toLowerCase();

    final filteredRequests = query.isEmpty
        ? allRequests
        : allRequests.where((request) {
            return request.referenceNo.toLowerCase().contains(query) ||
                request.serviceName.toLowerCase().contains(query) ||
                request.status.toLowerCase().contains(query);
          }).toList();

    const pendingStatuses = {
      'pending',
      'forwarded',
      'forwarded to user',
      'draft',
      'approvalpending',
      'approval pending',
      'تم الحفظ',
    };

    const completedStatuses = {
      'completed',
      'cancelled',
      'canceled',
      'rejected',
    };

    final pendingRequests = filteredRequests.where((request) {
      return pendingStatuses.contains(request.status.trim().toLowerCase());
    }).toList();

    final completedRequests = filteredRequests.where((request) {
      return completedStatuses.contains(request.status.trim().toLowerCase());
    }).toList();

    final requests = state.selectedTabIndex == 0
        ? pendingRequests
        : completedRequests;

    return Column(
      children: [
        _buildHeader(
          languageNotifier: languageNotifier,
          isArabic: isArabic,
          isDark: isDark,
          totalRequests: allRequests.length,
        ),
        _buildSearchToolbar(state: state, isArabic: isArabic, isDark: isDark),
        _buildTabs(
          state: state,
          pendingCount: pendingRequests.length,
          completedCount: completedRequests.length,
          isArabic: isArabic,
          isDark: isDark,
        ),
        _buildListHeader(
          count: requests.length,
          isArabic: isArabic,
          isDark: isDark,
        ),
        Expanded(
          child: RefreshIndicator(
            color: _purple,
            onRefresh: _reloadRequests,
            child: _buildRequestList(
              requests: requests,
              isArabic: isArabic,
              isDark: isDark,
              languageNotifier: languageNotifier,
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
    required int totalRequests,
  }) {
    return ExecutiveHeader(
      title: languageNotifier.t('services.myRequests'),
      subtitle: languageNotifier.t('services.trackYourRequests'),
      category: '$totalRequests ${languageNotifier.t('requests.countSuffix')}',
      icon: Icons.assignment_rounded,
      isArabic: isArabic,
      bottomWaveColor: isDark ? _pageDark : _pageLight,
      onBack: widget.onBack ?? _goBack,
    );
  }

  void _goBack() {
    final location = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

    if (location == '/my-requests') {
      context.go('/');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  // =========================================================
  // COMPACT SEARCH TOOLBAR
  // =========================================================

  Widget _buildSearchToolbar({
    required MyRequestsState state,
    required bool isArabic,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 45,
              child: TextField(
                controller: _searchController,
                onChanged: ref
                    .read(myRequestsProvider.notifier)
                    .updateSearchQuery,
                style: TextStyle(
                  color: _primaryText(isDark),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: ref
                      .read(languageProvider.notifier)
                      .t('requests.searchHint'),
                  hintStyle: TextStyle(
                    color: _secondaryText(isDark),
                    fontSize: 11.5,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: _secondaryText(isDark),
                    size: 19,
                  ),
                  suffixIcon: state.searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: ref
                              .read(languageProvider.notifier)
                              .t('requests.clearSearch'),
                          onPressed: () {
                            _searchController.clear();

                            ref
                                .read(myRequestsProvider.notifier)
                                .updateSearchQuery('');
                          },
                          icon: Icon(
                            Icons.close_rounded,
                            color: _secondaryText(isDark),
                            size: 17,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: _surface(isDark),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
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
              ),
            ),
          ),

          const SizedBox(width: 8),

          _toolbarButton(
            tooltip: ref
                .read(languageProvider.notifier)
                .t('wallet.myOldRequests'),
            icon: Icons.history_rounded,
            isDark: isDark,
            onTap: () {
              context.push('/wallet/old-request-search');
            },
          ),

          const SizedBox(width: 7),

          _toolbarButton(
            tooltip: ref.read(languageProvider.notifier).t('requests.refresh'),
            icon: Icons.refresh_rounded,
            isDark: isDark,
            loading: _isRefreshing,
            onTap: () => _reloadRequests(showSuccessMessage: true),
          ),
        ],
      ),
    );
  }

  Widget _toolbarButton({
    required String tooltip,
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
    bool loading = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: loading ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: _surface(isDark),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border(isDark)),
            ),
            child: loading
                ? const GovLoader(size: 30)
                : Icon(icon, color: _purple, size: 20),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // TABS
  // =========================================================

  Widget _buildTabs({
    required MyRequestsState state,
    required int pendingCount,
    required int completedCount,
    required bool isArabic,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 3, 14, 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: .05)
            : const Color(0xFFEDE9F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(isDark)),
      ),
      child: Row(
        children: [
          _tabButton(
            index: 0,
            label: ref.read(languageProvider.notifier).t('tracking.pending'),
            count: pendingCount,
            icon: Icons.schedule_rounded,
            accent: _warning,
            selected: state.selectedTabIndex == 0,
            isDark: isDark,
          ),
          const SizedBox(width: 4),
          _tabButton(
            index: 1,
            label: ref.read(languageProvider.notifier).t('tracking.completed'),
            count: completedCount,
            icon: Icons.check_circle_rounded,
            accent: _success,
            selected: state.selectedTabIndex == 1,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _tabButton({
    required int index,
    required String label,
    required int count,
    required IconData icon,
    required Color accent,
    required bool selected,
    required bool isDark,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            ref.read(myRequestsProvider.notifier).changeTab(index);
          },
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: selected ? _surface(isDark) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: selected
                  ? Border.all(color: _purple.withValues(alpha: .14))
                  : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? .22 : .07,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? accent : _secondaryText(isDark),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? _primaryText(isDark)
                          : _secondaryText(isDark),
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  constraints: const BoxConstraints(minWidth: 23),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: selected ? .13 : .08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? accent : _secondaryText(isDark),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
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

  Widget _buildListHeader({
    required int count,
    required bool isArabic,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 7, 16, 1),
      child: Row(
        children: [
          Text(
            ref.read(languageProvider.notifier).t('requests.listTitle'),
            style: TextStyle(
              color: _primaryText(isDark),
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 7),
          Container(
            constraints: const BoxConstraints(minWidth: 22),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: _purple.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _purple,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const Spacer(),
          Text(
            ref.read(languageProvider.notifier).t('requests.pullToRefresh'),
            style: TextStyle(
              color: _secondaryText(isDark),
              fontSize: 8.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // REQUEST LIST
  // =========================================================

  Widget _buildRequestList({
    required List<MyRequestModel> requests,
    required bool isArabic,
    required bool isDark,
    required LanguageNotifier languageNotifier,
  }) {
    if (requests.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 40),
          _buildEmptyState(
            isArabic: isArabic,
            isDark: isDark,
            languageNotifier: languageNotifier,
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(14, 7, 14, 20),
      itemCount: requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        return _buildCompactRequestCard(
          request: requests[index],
          isArabic: isArabic,
          isDark: isDark,
        );
      },
    );
  }

  Widget _buildCompactRequestCard({
    required MyRequestModel request,
    required bool isArabic,
    required bool isDark,
  }) {
    final statusColor = _statusColor(request.status);
    final canUpload = canUploadMoreFiles(request.status);

    final paymentColor = request.paymentPending ? _warning : _success;

    return Container(
      height: 86,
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
            top: 12,
            bottom: 12,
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
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 11, 8, 11),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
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
                                  size: 11,
                                  color: _secondaryText(isDark),
                                ),
                                const SizedBox(width: 3),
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

                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 10,
                                  color: _secondaryText(isDark),
                                ),
                                const SizedBox(width: 3),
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
                                Flexible(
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
                          if (request.hasPaymentDetails) ...[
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
                                        ? ref
                                              .read(languageProvider.notifier)
                                              .t('tracking.pending')
                                        : ref
                                              .read(languageProvider.notifier)
                                              .t('requests.paid'),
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
                          ],

                          const SizedBox(height: 9),

                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (canUpload)
                                _compactAction(
                                  tooltip: ref
                                      .read(languageProvider.notifier)
                                      .t('requests.addFiles'),
                                  icon: Icons.attach_file_rounded,
                                  color: _purple,
                                  isDark: isDark,
                                  onTap: () {
                                    _openUploader(request, isArabic);
                                  },
                                ),

                              if (canUpload) const SizedBox(width: 5),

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

  Widget _compactAction({
    required String tooltip,
    required IconData icon,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Ink(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: .12)),
            ),
            child: Icon(icon, color: color, size: 13),
          ),
        ),
      ),
    );
  }

  Future<void> _openUploader(MyRequestModel request, bool isArabic) async {
    final uploaded = await showAddRequestFilesSheet(
      context: context,
      requestRefNo: request.referenceNo,
      isArabic: isArabic,
    );

    if (!uploaded || !mounted) return;

    _showSnack(ref.read(languageProvider.notifier).t('fileUpload.allSuccess'));

    await _reloadRequests();
  }

  Widget _buildEmptyState({
    required bool isArabic,
    required bool isDark,
    required LanguageNotifier languageNotifier,
  }) {
    return Column(
      children: [
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            color: _purple.withValues(alpha: .08),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.inbox_outlined, color: _purple, size: 30),
        ),
        const SizedBox(height: 14),
        Text(
          languageNotifier.t('common.noRecordsFound'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _primaryText(isDark),
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          ref.read(languageProvider.notifier).t('requests.emptyHint'),
          textAlign: TextAlign.center,
          style: TextStyle(color: _secondaryText(isDark), fontSize: 11),
        ),
      ],
    );
  }

  // =========================================================
  // LOADING / ERROR
  // =========================================================

  Widget _buildLoading({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
    required MyRequestsState state,
  }) {
    return Column(
      children: [
        _buildHeader(
          languageNotifier: languageNotifier,
          isArabic: isArabic,
          isDark: isDark,
          totalRequests: 0,
        ),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GovLoader(size: 100),
                const SizedBox(height: 20),
                Text(
                  languageNotifier.t('requests.loading'),
                  style: TextStyle(
                    color: _primaryText(isDark),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError({
    required LanguageNotifier languageNotifier,
    required bool isArabic,
    required bool isDark,
    required MyRequestsState state,
  }) {
    return Column(
      children: [
        _buildHeader(
          languageNotifier: languageNotifier,
          isArabic: isArabic,
          isDark: isDark,
          totalRequests: 0,
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _surface(isDark),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _border(isDark)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      color: _danger,
                      size: 42,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      languageNotifier.t('requests.loadFailed'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _primaryText(isDark),
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: _reloadRequests,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(languageNotifier.t('common.tryAgain')),
                        style: FilledButton.styleFrom(
                          backgroundColor: _purple,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
      ],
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
