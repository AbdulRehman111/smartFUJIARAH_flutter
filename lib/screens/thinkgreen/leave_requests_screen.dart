import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/leave_request_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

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
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.08),
        child: widget.child,
      ),
    );
  }
}

class LeaveRequestsManjami extends ConsumerStatefulWidget {
  final String? userID;
  const LeaveRequestsManjami({super.key, required this.userID});

  @override
  ConsumerState<LeaveRequestsManjami> createState() =>
      _LeaveRequestsManjamiState();
}

class _LeaveRequestsManjamiState extends ConsumerState<LeaveRequestsManjami> {
  int? _loadingAttachmentIndex;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (widget.userID != null) {
        ref.read(leaveRequestProvider.notifier).init(widget.userID!);
      }
    });
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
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
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 6,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(leaveRequestProvider);
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF151D27)
            : const Color(0xFFF3F6FA),
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('leaveRequests.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('leaveRequests.category'),
              icon: Icons.event_note_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: state.isLoading
                  ? _buildLoadingState(t, scheme)
                  : _buildContentState(isArabic, t, state, scheme, isDark),
            ),
          ],
        ),
      ),
    );
  }

  // ── LOADING ───────────────────────────────────────────────

  Widget _buildLoadingState(LanguageNotifier t, ColorScheme scheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainerLowest,
              shape: BoxShape.circle,
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: .35),
              ),
            ),
            child: const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                color: kGradMiddle,
                strokeWidth: 3,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            t.t('leaveRequests.loading'),
            style: TextStyle(
              fontSize: 14,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── CONTENT ───────────────────────────────────────────────
  Widget _buildContentState(
    bool isArabic,
    LanguageNotifier t,
    LeaveRequestState state,
    ColorScheme scheme,
    bool isDark,
  ) {
    if (state.error != null) {
      return _buildErrorState(t, state.error!, scheme, isDark);
    }

    final data = state.data;
    if (data == null || data.requests.isEmpty) {
      return _buildEmptyState(t, scheme, isDark);
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
      itemCount: data.requests.length,
      itemBuilder: (context, index) {
        final item = data.requests[index];
        return _FadeInItem(
          delay: index * 80,
          child: _buildRequestCard(item, index, isArabic, t, scheme, isDark),
        );
      },
    );
  }

  // ── REQUEST CARD ──────────────────────────────────────────

  Widget _buildRequestCard(
    dynamic item,
    int index,
    bool isArabic,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final status = item.status.toString().toLowerCase();
    final isAccepted = status == 'accepted';
    final isRejected = status == 'rejected';

    final statusColor = isAccepted
        ? const Color(0xFF16A34A)
        : isRejected
        ? const Color(0xFFEF4444)
        : const Color(0xFFF59E0B);

    final statusIcon = isAccepted
        ? Icons.verified_rounded
        : isRejected
        ? Icons.cancel_rounded
        : Icons.hourglass_top_rounded;

    final cardColor = isDark ? const Color(0xFF202A35) : Colors.white;

    final tileColor = isDark
        ? const Color(0xFF293542)
        : const Color(0xFFF5F7FA);

    final borderColor = isDark
        ? Colors.white.withValues(alpha: .07)
        : const Color(0xFFE8EDF3);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .16 : .055),
            blurRadius: 22,
            spreadRadius: 0,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ───────── STATUS HEADER ─────────
            Container(
              padding: const EdgeInsets.fromLTRB(17, 16, 17, 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    statusColor.withValues(alpha: isDark ? .18 : .09),
                    statusColor.withValues(alpha: isDark ? .07 : .025),
                  ],
                ),
                border: Border(
                  bottom: BorderSide(color: statusColor.withValues(alpha: .15)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: isDark ? .20 : .13),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.event_available_rounded,
                      color: statusColor,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.customerName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.leaveType,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: isDark ? .20 : .12),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: statusColor.withValues(alpha: .28),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, color: statusColor, size: 13),
                        const SizedBox(width: 5),
                        Text(
                          item.status,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ───────── REQUEST DETAILS ─────────
            Padding(
              padding: const EdgeInsets.all(17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section heading
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 17,
                        decoration: BoxDecoration(
                          color: kGradMiddle,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isArabic ? 'تفاصيل الطلب' : 'Request Details',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Contact and leave type
                  Row(
                    children: [
                      Expanded(
                        child: _buildDetailTile(
                          icon: Icons.phone_rounded,
                          title: isArabic ? 'رقم الهاتف' : 'Mobile Number',
                          value: item.customerMobile,
                          scheme: scheme,
                          tileColor: tileColor,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildDetailTile(
                          icon: Icons.category_rounded,
                          title: isArabic ? 'نوع الإجازة' : 'Leave Type',
                          value: item.leaveType,
                          scheme: scheme,
                          tileColor: tileColor,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Date range
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: tileColor,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_month_rounded,
                              size: 16,
                              color: kGradMiddle,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              isArabic ? 'فترة الإجازة' : 'Leave Period',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDateColumn(
                                isArabic ? 'من تاريخ' : 'START DATE',
                                item.startDateStr,
                                scheme,
                              ),
                            ),
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: kGradMiddle.withValues(alpha: .12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                                color: kGradMiddle,
                              ),
                            ),
                            Expanded(
                              child: _buildDateColumn(
                                isArabic ? 'إلى تاريخ' : 'END DATE',
                                item.endDateStr,
                                scheme,
                                alignEnd: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Duration summary
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [
                                kGradStart.withValues(alpha: .18),
                                kGradMiddle.withValues(alpha: .10),
                              ]
                            : [
                                kGradStart.withValues(alpha: .09),
                                kGradMiddle.withValues(alpha: .045),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: kGradMiddle.withValues(alpha: .18),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: kGradMiddle.withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.timelapse_rounded,
                            color: kGradMiddle,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isArabic ? 'إجمالي المدة' : 'Total Duration',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.noOfDays} ${t.t('leaveRequests.days')}',
                                style: TextStyle(
                                  color: scheme.onSurface,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 34,
                          width: 1,
                          color: kGradMiddle.withValues(alpha: .25),
                        ),
                        const SizedBox(width: 13),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isArabic ? 'الساعات' : 'Hours',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.totalHoursConsumed} ${t.t('leaveRequests.hours')}',
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ───────── ATTACHMENT ─────────
                  if (item.filePath.isNotEmpty) ...[
                    const SizedBox(height: 13),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _loadingAttachmentIndex == index
                            ? null
                            : () async {
                                setState(() {
                                  _loadingAttachmentIndex = index;
                                });

                                try {
                                  await openFile(item.filePath);
                                } catch (e) {
                                  _showSnack(
                                    t.t('leaveRequests.error'),
                                    isError: true,
                                  );
                                } finally {
                                  if (mounted) {
                                    setState(() {
                                      _loadingAttachmentIndex = null;
                                    });
                                  }
                                }
                              },
                        child: Ink(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF293B4B)
                                : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: kGradStart.withValues(
                                alpha: isDark ? .28 : .20,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: kGradStart.withValues(
                                    alpha: isDark ? .20 : .12,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: _loadingAttachmentIndex == index
                                      ? const SizedBox(
                                          width: 17,
                                          height: 17,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: kGradStart,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.description_rounded,
                                          color: kGradStart,
                                          size: 20,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _loadingAttachmentIndex == index
                                          ? t.t('leaveRequests.opening')
                                          : t.t('leaveRequests.viewAttachment'),
                                      style: const TextStyle(
                                        color: kGradStart,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      isArabic
                                          ? 'عرض المستند المرفق'
                                          : 'View supporting document',
                                      style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: kGradStart,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailTile({
    required IconData icon,
    required String title,
    required String value,
    required ColorScheme scheme,
    required Color tileColor,
    required bool isDark,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 91),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tileColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: kGradMiddle),
          const SizedBox(height: 9),
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateColumn(
    String label,
    String date,
    ColorScheme scheme, {
    bool alignEnd = false,
  }) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: .4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          date,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // ── INFO ROW ──────────────────────────────────────────────

  Widget _buildInfoRow(
    IconData icon,
    String text,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: isDark
                ? scheme.surfaceContainerHighest.withValues(alpha: .65)
                : scheme.surfaceContainerHigh.withValues(alpha: .7),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 15, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.4,
              color: scheme.onSurface.withValues(alpha: isDark ? .88 : .85),
            ),
          ),
        ),
      ],
    );
  }

  // ── EMPTY STATE ───────────────────────────────────────────
  Widget _buildEmptyState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainerLowest,
              shape: BoxShape.circle,
              border: Border.all(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .4 : .6,
                ),
              ),
            ),
            child: Icon(
              Icons.event_busy_rounded,
              size: 48,
              color: scheme.onSurfaceVariant.withValues(alpha: .4),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.t('leaveRequests.noRequests'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('leaveRequests.noRequestsDesc'),
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ── ERROR STATE ───────────────────────────────────────────
  Widget _buildErrorState(
    LanguageNotifier t,
    String error,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626)
                  .withValues(alpha: isDark ? .15 : .08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              size: 44,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.t('leaveRequests.error'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () {
              if (widget.userID != null) {
                ref.read(leaveRequestProvider.notifier).init(widget.userID!);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: .3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t.t('leaveRequests.retry'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
