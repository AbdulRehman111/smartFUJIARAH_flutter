import 'package:flutter/material.dart';

import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/models/user_model.dart';

const requestCanvas = Color(0xFFF5F6FA);
const requestCanvasDark = Color(0xFF080D18);

const requestNavy = Color(0xFF031B45);
const requestPurple = kGradMiddle;
const requestGold = kGold;

const requestSuccess = Color(0xFF15803D);
const requestWarning = Color(0xFFD97706);
const requestDanger = Color(0xFFB91C1C);
const requestBlue = Color(0xFF2563EB);

const requestGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF031B45), kGradStart, kGradMiddle, kGradEnd],
);

Color requestSurface(bool isDark) {
  return isDark ? const Color(0xFF111827) : Colors.white;
}

Color requestPrimaryText(bool isDark) {
  return isDark ? const Color(0xFFF8FAFC) : const Color(0xFF202737);
}

Color requestSecondaryText(bool isDark) {
  return isDark ? const Color(0xFFAAB1C0) : const Color(0xFF707889);
}

Color requestBorder(bool isDark) {
  return isDark
      ? Colors.white.withValues(alpha: .09)
      : kGradMiddle.withValues(alpha: .10);
}

BoxDecoration requestCardDecoration(
  bool isDark, {
  bool elevated = true,
  Color? accent,
}) {
  return BoxDecoration(
    color: requestSurface(isDark),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(
      color: accent?.withValues(alpha: .18) ?? requestBorder(isDark),
    ),
    boxShadow: elevated
        ? [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: .30)
                  : kGradStart.withValues(alpha: .08),
              blurRadius: 24,
              spreadRadius: -5,
              offset: const Offset(0, 10),
            ),
          ]
        : null,
  );
}

Color requestStatusColor(String status) {
  switch (status.trim().toLowerCase()) {
    case 'completed':
      return requestSuccess;

    case 'cancelled':
    case 'canceled':
    case 'rejected':
      return requestDanger;

    case 'pending':
    case 'approvalpending':
    case 'approval pending':
    case 'draft':
      return requestWarning;

    case 'forwarded':
    case 'forwarded to user':
      return requestBlue;

    default:
      return requestPurple;
  }
}

IconData requestStatusIcon(String status) {
  switch (status.trim().toLowerCase()) {
    case 'completed':
      return Icons.check_circle_rounded;

    case 'cancelled':
    case 'canceled':
    case 'rejected':
      return Icons.cancel_rounded;

    case 'forwarded':
    case 'forwarded to user':
      return Icons.forward_to_inbox_rounded;

    default:
      return Icons.pending_actions_rounded;
  }
}

bool requestAllowsFileUpload(String status) {
  const closedStatuses = {'completed', 'cancelled', 'canceled', 'rejected'};

  return !closedStatuses.contains(status.trim().toLowerCase());
}

// ============================================================
// REFERENCE
// ============================================================

class RequestReferenceCard extends StatelessWidget {
  final String reference;
  final String status;
  final bool paymentPending;
  final bool isArabic;
  final bool isDark;
  final bool isRefreshing;
  final VoidCallback onCopy;
  final VoidCallback onRefresh;

  const RequestReferenceCard({
    super.key,
    required this.reference,
    required this.status,
    required this.paymentPending,
    required this.isArabic,
    required this.isDark,
    required this.isRefreshing,
    required this.onCopy,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = requestStatusColor(status);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: requestCardDecoration(isDark, accent: kGradMiddle),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: requestGradient,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .24),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.tag_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Translations.get(
                        'requests.referenceLabel',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: TextStyle(
                        color: requestSecondaryText(isDark),
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: isArabic ? 0 : .45,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      reference.trim().isEmpty ? '—' : reference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: requestPrimaryText(isDark),
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              _SquareAction(
                icon: Icons.copy_rounded,
                tooltip: Translations.get(
                  'requests.copyReference',
                  isArabic ? 'ar' : 'en',
                ),
                loading: false,
                onTap: onCopy,
              ),
              const SizedBox(width: 6),
              _SquareAction(
                icon: Icons.refresh_rounded,
                tooltip: Translations.get(
                  'requests.refreshRequest',
                  isArabic ? 'ar' : 'en',
                ),
                loading: isRefreshing,
                onTap: onRefresh,
              ),
            ],
          ),
          const SizedBox(height: 11),
          Container(height: 1, color: requestBorder(isDark)),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(requestStatusIcon(status), color: statusColor, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  Translations.get(
                    'requests.applicationStatus',
                    isArabic ? 'ar' : 'en',
                  ),
                  style: TextStyle(
                    color: requestSecondaryText(isDark),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _SmallPill(
                label: status.isEmpty ? '—' : status,
                color: statusColor,
              ),
              if (paymentPending) ...[
                const SizedBox(width: 6),
                _SmallPill(
                  label: Translations.get(
                    'requests.paymentPending',
                    isArabic ? 'ar' : 'en',
                  ),
                  color: requestWarning,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SquareAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool loading;
  final VoidCallback onTap;

  const _SquareAction({
    required this.icon,
    required this.tooltip,
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: loading ? null : onTap,
          borderRadius: BorderRadius.circular(10),
          child: Ink(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: requestPurple.withValues(alpha: .075),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: requestPurple.withValues(alpha: .10)),
            ),
            child: loading
                ? const Padding(
                    padding: EdgeInsets.all(9),
                    child: CircularProgressIndicator(
                      color: requestPurple,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(icon, color: requestPurple, size: 16),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PROGRESS
// ============================================================

class RequestProgressCard extends StatelessWidget {
  final String status;
  final bool isArabic;
  final bool isDark;

  const RequestProgressCard({
    super.key,
    required this.status,
    required this.isArabic,
    required this.isDark,
  });

  int get _currentStep {
    switch (status.trim().toLowerCase()) {
      case 'completed':
        return 3;

      case 'forwarded':
      case 'forwarded to user':
        return 2;

      case 'cancelled':
      case 'canceled':
      case 'rejected':
        return 2;

      case 'pending':
      case 'approvalpending':
      case 'approval pending':
        return 1;

      default:
        return 0;
    }
  }

  bool get _isClosed {
    final value = status.trim().toLowerCase();

    return value == 'cancelled' || value == 'canceled' || value == 'rejected';
  }

  @override
  Widget build(BuildContext context) {
    final labels = isArabic
        ? ['تم التقديم', 'قيد المعالجة', 'المراجعة', 'مكتمل']
        : ['Submitted', 'Processing', 'Review', 'Completed'];

    final activeColor = _isClosed ? requestDanger : requestPurple;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(15),
      decoration: requestCardDecoration(isDark, accent: activeColor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  gradient: _isClosed
                      ? const LinearGradient(
                          colors: [Color(0xFF7F1D1D), requestDanger],
                        )
                      : requestGradient,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  _isClosed ? Icons.block_rounded : Icons.route_rounded,
                  color: Colors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Translations.get(
                        'requests.requestProgress',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: TextStyle(
                        color: requestPrimaryText(isDark),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Translations.get(
                        _isClosed ? 'requests.closed' : 'requests.followStages',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: TextStyle(
                        color: requestSecondaryText(isDark),
                        fontSize: 8.5,
                      ),
                    ),
                  ],
                ),
              ),
              _SmallPill(
                label: status.isEmpty ? '—' : status,
                color: _isClosed ? requestDanger : requestStatusColor(status),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(labels.length, (index) {
              final completed = index <= _currentStep;

              final isLast = index == labels.length - 1;

              final color = completed ? activeColor : requestBorder(isDark);

              return Expanded(
                flex: isLast ? 0 : 1,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 25,
                          height: 25,
                          decoration: BoxDecoration(
                            gradient: completed && !_isClosed
                                ? requestGradient
                                : null,
                            color: completed && _isClosed
                                ? requestDanger
                                : completed
                                ? null
                                : color,
                            shape: BoxShape.circle,
                            boxShadow: completed
                                ? [
                                    BoxShadow(
                                      color: activeColor.withValues(alpha: .24),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            completed
                                ? _isClosed && index == _currentStep
                                      ? Icons.close_rounded
                                      : Icons.check_rounded
                                : Icons.circle_outlined,
                            color: completed
                                ? Colors.white
                                : requestSecondaryText(isDark),
                            size: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 58,
                          child: Text(
                            labels[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: completed
                                  ? requestPrimaryText(isDark)
                                  : requestSecondaryText(isDark),
                              fontSize: 7.5,
                              fontWeight: completed
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          height: 2,
                          margin: const EdgeInsets.only(
                            left: 3,
                            right: 3,
                            top: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: index < _currentStep && !_isClosed
                                ? requestGradient
                                : null,
                            color: index < _currentStep && _isClosed
                                ? requestDanger
                                : index < _currentStep
                                ? null
                                : requestBorder(isDark),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// APPLICANT
// ============================================================

class RequestApplicantCard extends StatelessWidget {
  final User? user;
  final bool isArabic;
  final bool isDark;

  const RequestApplicantCard({
    super.key,
    required this.user,
    required this.isArabic,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const SizedBox.shrink();
    }

    final name = isArabic ? user!.fullNameAr : user!.fullNameEn;

    final initials = name.trim().isEmpty
        ? '?'
        : name
              .trim()
              .split(RegExp(r'\s+'))
              .where((part) => part.isNotEmpty)
              .take(2)
              .map((part) => part[0])
              .join()
              .toUpperCase();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: requestCardDecoration(isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: requestGradient,
                ),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: requestSurface(isDark),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: requestPurple,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Translations.get(
                        'requests.applicantDetails',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: TextStyle(
                        color: requestPrimaryText(isDark),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name.trim().isEmpty ? '—' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: requestSecondaryText(isDark),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: requestPurple.withValues(alpha: .08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: requestPurple,
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _ApplicantValue(
                  icon: Icons.phone_outlined,
                  label: Translations.get(
                    'requests.mobile',
                    isArabic ? 'ar' : 'en',
                  ),
                  value: user!.mobile,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _ApplicantValue(
                  icon: Icons.badge_outlined,
                  label: Translations.get(
                    'requests.idLicense',
                    isArabic ? 'ar' : 'en',
                  ),
                  value: user!.idn,
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApplicantValue extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const _ApplicantValue({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: .035)
            : const Color(0xFFF8F6FA),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: requestBorder(isDark)),
      ),
      child: Row(
        children: [
          Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(
              color: requestPurple.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: requestPurple, size: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: requestSecondaryText(isDark),
                    fontSize: 8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value.trim().isEmpty ? '—' : value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: requestPrimaryText(isDark),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// OVERVIEW
// ============================================================

class RequestCaseSummary extends StatelessWidget {
  final String status;
  final String submissionDate;
  final String lastUpdated;
  final String duration;
  final bool paymentPending;
  final bool isArabic;
  final bool isDark;

  const RequestCaseSummary({
    super.key,
    required this.status,
    required this.submissionDate,
    required this.lastUpdated,
    required this.duration,
    required this.paymentPending,
    required this.isArabic,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = requestStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(top: 12),
      clipBehavior: Clip.antiAlias,
      decoration: requestCardDecoration(isDark),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  statusColor.withValues(alpha: isDark ? .14 : .08),
                  statusColor.withValues(alpha: isDark ? .04 : .015),
                ],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 41,
                  height: 41,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: .11),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    requestStatusIcon(status),
                    color: statusColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Translations.get(
                          'requests.requestOverview',
                          isArabic ? 'ar' : 'en',
                        ),
                        style: TextStyle(
                          color: requestPrimaryText(isDark),
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        Translations.get(
                          'requests.overviewHint',
                          isArabic ? 'ar' : 'en',
                        ),
                        style: TextStyle(
                          color: requestSecondaryText(isDark),
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
                _SmallPill(
                  label: status.isEmpty ? '—' : status,
                  color: statusColor,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _OverviewItem(
                        icon: Icons.calendar_today_outlined,
                        label: Translations.get(
                          'requests.submitted',
                          isArabic ? 'ar' : 'en',
                        ),
                        value: submissionDate,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _OverviewItem(
                        icon: Icons.update_rounded,
                        label: Translations.get(
                          'requests.lastUpdated',
                          isArabic ? 'ar' : 'en',
                        ),
                        value: lastUpdated,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                _OverviewItem(
                  icon: Icons.schedule_rounded,
                  label: Translations.get(
                    'requests.processingDuration',
                    isArabic ? 'ar' : 'en',
                  ),
                  value: duration,
                  isDark: isDark,
                  horizontal: true,
                ),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: paymentPending
                        ? requestWarning.withValues(alpha: .07)
                        : requestSuccess.withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: paymentPending
                          ? requestWarning.withValues(alpha: .20)
                          : requestSuccess.withValues(alpha: .20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 31,
                        height: 31,
                        decoration: BoxDecoration(
                          color:
                              (paymentPending ? requestWarning : requestSuccess)
                                  .withValues(alpha: .10),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          paymentPending
                              ? Icons.account_balance_wallet_outlined
                              : Icons.verified_rounded,
                          color: paymentPending
                              ? requestWarning
                              : requestSuccess,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Translations.get(
                                paymentPending
                                    ? 'requests.paymentRequired'
                                    : 'requests.paymentStatus',
                                isArabic ? 'ar' : 'en',
                              ),
                              style: TextStyle(
                                color: paymentPending
                                    ? requestWarning
                                    : requestSuccess,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Translations.get(
                                paymentPending
                                    ? 'requests.completePayment'
                                    : 'requests.noPendingPayment',
                                isArabic ? 'ar' : 'en',
                              ),
                              style: TextStyle(
                                color: requestPrimaryText(isDark),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;
  final bool horizontal;

  const _OverviewItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
    this.horizontal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: .035)
            : const Color(0xFFF8F6FA),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: requestBorder(isDark)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: requestPurple.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: requestPurple, size: 15),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: horizontal
                ? Row(
                    children: [
                      Expanded(child: _label()),
                      const SizedBox(width: 8),
                      Flexible(child: _value(TextAlign.end)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(),
                      const SizedBox(height: 3),
                      _value(TextAlign.start),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _label() {
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: requestSecondaryText(isDark), fontSize: 8.5),
    );
  }

  Widget _value(TextAlign alignment) {
    return Text(
      value.trim().isEmpty ? '—' : value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: alignment,
      style: TextStyle(
        color: requestPrimaryText(isDark),
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

// ============================================================
// ACTIVITY TIMELINE
// ============================================================

class RequestActivityTimeline extends StatelessWidget {
  final List<dynamic> comments;
  final bool isArabic;
  final bool isDark;
  final Future<void> Function(String url) onOpenFile;

  const RequestActivityTimeline({
    super.key,
    required this.comments,
    required this.isArabic,
    required this.isDark,
    required this.onOpenFile,
  });

  @override
  Widget build(BuildContext context) {
    final timelineComments = comments.reversed.toList();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 5),
      decoration: requestCardDecoration(isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  gradient: requestGradient,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.timeline_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Translations.get(
                        'requests.commentsActivity',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: TextStyle(
                        color: requestPrimaryText(isDark),
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Translations.get(
                        'requests.latestUpdates',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: TextStyle(
                        color: requestSecondaryText(isDark),
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              _SmallPill(label: '${comments.length}', color: requestPurple),
            ],
          ),
          const SizedBox(height: 16),
          if (timelineComments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: requestPurple.withValues(alpha: .07),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.forum_outlined,
                        color: requestPurple,
                        size: 25,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      Translations.get(
                        'requests.noActivity',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: TextStyle(
                        color: requestSecondaryText(isDark),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...timelineComments.asMap().entries.map((entry) {
              final raw = entry.value;

              if (raw is! Map) {
                return const SizedBox.shrink();
              }

              return _TimelineComment(
                comment: Map<String, dynamic>.from(raw),
                isLatest: entry.key == 0,
                isLast: entry.key == timelineComments.length - 1,
                isArabic: isArabic,
                isDark: isDark,
                onOpenFile: onOpenFile,
              );
            }),
        ],
      ),
    );
  }
}

class _TimelineComment extends StatelessWidget {
  final Map<String, dynamic> comment;
  final bool isLatest;
  final bool isLast;
  final bool isArabic;
  final bool isDark;
  final Future<void> Function(String url) onOpenFile;

  const _TimelineComment({
    required this.comment,
    required this.isLatest,
    required this.isLast,
    required this.isArabic,
    required this.isDark,
    required this.onOpenFile,
  });

  @override
  Widget build(BuildContext context) {
    final userName =
        comment['UserName']?.toString().trim() ??
        Translations.get('requests.update', isArabic ? 'ar' : 'en');

    final message = comment['Commenttxt']?.toString().trim() ?? '';

    final date = comment['CommentDate']?.toString().trim() ?? '';

    final rawAttachments =
        comment['ct'] ??
        comment['GetFiles'] ??
        comment['Attachments'] ??
        comment['Files'];

    final attachments = rawAttachments is List
        ? rawAttachments
        : rawAttachments != null
        ? [rawAttachments]
        : const [];

    final markerColor = isLatest ? requestPurple : requestGold;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  width: isLatest ? 13 : 11,
                  height: isLatest ? 13 : 11,
                  decoration: BoxDecoration(
                    color: requestSurface(isDark),
                    shape: BoxShape.circle,
                    border: Border.all(color: markerColor, width: 2),
                    boxShadow: isLatest
                        ? [
                            BoxShadow(
                              color: markerColor.withValues(alpha: .24),
                              blurRadius: 7,
                            ),
                          ]
                        : null,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: requestPurple.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isLatest
                    ? requestPurple.withValues(alpha: isDark ? .10 : .035)
                    : (isDark
                          ? Colors.white.withValues(alpha: .025)
                          : const Color(0xFFFAF9FB)),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isLatest
                      ? requestPurple.withValues(alpha: .16)
                      : requestBorder(isDark),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 29,
                        height: 29,
                        decoration: BoxDecoration(
                          color: markerColor.withValues(alpha: .10),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _commentIcon(userName),
                          color: markerColor,
                          size: 14,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: requestPrimaryText(isDark),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (isLatest)
                              Text(
                                Translations.get(
                                  'requests.latestUpdate',
                                  isArabic ? 'ar' : 'en',
                                ),
                                style: const TextStyle(
                                  color: requestPurple,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (date.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: requestSecondaryText(isDark)
                                .withValues(alpha: .07),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            date,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              color: requestSecondaryText(isDark),
                              fontSize: 7.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (message.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Text(
                      message,
                      style: TextStyle(
                        color: requestSecondaryText(isDark),
                        fontSize: 10,
                        height: 1.48,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  if (attachments.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: attachments.asMap().entries.map((entry) {
                        final data = _attachmentData(entry.value, entry.key);

                        if (data.url.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return _AttachmentFile(
                          name: data.name,
                          isDark: isDark,
                          onTap: () => onOpenFile(data.url),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _commentIcon(String userName) {
    final normalized = userName.toLowerCase();

    if (normalized.contains('staff') || normalized.contains('officer')) {
      return Icons.account_balance_outlined;
    }

    return Icons.person_outline_rounded;
  }

  _AttachmentData _attachmentData(dynamic item, int index) {
    if (item is Map) {
      final url =
          (item['FileUrl'] ??
                  item['FileURL'] ??
                  item['DownloadUrl'] ??
                  item['DownloadURL'] ??
                  item['Url'] ??
                  item['URL'] ??
                  item['FilePath'] ??
                  item['Path'] ??
                  item['GetFiles'] ??
                  '')
              .toString()
              .trim();

      final providedName =
          (item['FileName'] ??
                  item['Filename'] ??
                  item['fileName'] ??
                  item['Name'] ??
                  item['DocumentName'] ??
                  item['AttachmentName'] ??
                  '')
              .toString()
              .trim();

      return _AttachmentData(
        url: url,
        name: providedName.isNotEmpty
            ? providedName
            : _fileNameFromUrl(url, index),
      );
    }

    final url = item.toString().trim();

    return _AttachmentData(url: url, name: _fileNameFromUrl(url, index));
  }

  String _fileNameFromUrl(String url, int index) {
    if (url.isEmpty) {
      return Translations.get(
        'requests.attachmentN',
        isArabic ? 'ar' : 'en',
      ).replaceAll('{n}', '${index + 1}');
    }

    final uri = Uri.tryParse(url);

    if (uri != null) {
      final filePath =
          uri.queryParameters['filePath'] ?? uri.queryParameters['FilePath'];

      if (filePath != null && filePath.trim().isNotEmpty) {
        final normalized = filePath.replaceAll('\\', '/');

        final segments = normalized
            .split('/')
            .where((segment) => segment.trim().isNotEmpty)
            .toList();

        if (segments.isNotEmpty) {
          return segments.last;
        }
      }

      const nameKeys = ['fileName', 'filename', 'name', 'documentName'];

      for (final key in nameKeys) {
        final value = uri.queryParameters[key];

        if (value != null && value.trim().isNotEmpty) {
          return value.trim();
        }
      }

      if (uri.pathSegments.isNotEmpty) {
        final fallback = Uri.decodeComponent(uri.pathSegments.last);

        if (!{
          'getfiles',
          'getfile',
          'download',
        }.contains(fallback.toLowerCase())) {
          return fallback;
        }
      }
    }

    return Translations.get(
      'requests.attachmentN',
      isArabic ? 'ar' : 'en',
    ).replaceAll('{n}', '${index + 1}');
  }
}

class _AttachmentFile extends StatelessWidget {
  final String name;
  final bool isDark;
  final VoidCallback onTap;

  const _AttachmentFile({
    required this.name,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final extension = name.contains('.')
        ? name.split('.').last.toUpperCase()
        : 'FILE';
    final fileNameColor = isDark ? const Color(0xFFF1EDFF) : requestPurple;
    final fileTypeColor = isDark
        ? const Color(0xFFC3B8E8)
        : requestPurple.withValues(alpha: .72);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(8, 7, 9, 7),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF1B1A2B)
                : requestPurple.withValues(alpha: .065),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: requestPurple.withValues(alpha: isDark ? .32 : .15),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  gradient: requestGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _fileIcon(extension),
                  color: Colors.white,
                  size: 14,
                ),
              ),
              const SizedBox(width: 7),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'File' : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fileNameColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      extension,
                      style: TextStyle(
                        color: fileTypeColor,
                        fontSize: 8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.open_in_new_rounded,
                color: requestPurple,
                size: 12,
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _fileIcon(String extension) {
    switch (extension) {
      case 'PDF':
        return Icons.picture_as_pdf_outlined;

      case 'PNG':
      case 'JPG':
      case 'JPEG':
        return Icons.image_outlined;

      default:
        return Icons.insert_drive_file_outlined;
    }
  }
}

class _AttachmentData {
  final String url;
  final String name;

  const _AttachmentData({required this.url, required this.name});
}

// ============================================================
// BOTTOM ACTIONS
// ============================================================

class RequestBottomActions extends StatelessWidget {
  final bool canUpload;
  final bool paymentPending;
  final bool isArabic;
  final bool isDark;
  final VoidCallback onUpload;
  final VoidCallback onPayment;

  const RequestBottomActions({
    super.key,
    required this.canUpload,
    required this.paymentPending,
    required this.isArabic,
    required this.isDark,
    required this.onUpload,
    required this.onPayment,
  });

  @override
  Widget build(BuildContext context) {
    if (!canUpload && !paymentPending) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: requestSurface(isDark),
          border: Border(top: BorderSide(color: requestBorder(isDark))),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? .26 : .08),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          children: [
            if (canUpload)
              Expanded(
                child: _BottomButton(
                  icon: Icons.upload_file_rounded,
                  label: Translations.get(
                    'requests.addFiles',
                    isArabic ? 'ar' : 'en',
                  ),
                  primary: !paymentPending,
                  onTap: onUpload,
                ),
              ),
            if (canUpload && paymentPending) const SizedBox(width: 9),
            if (paymentPending)
              Expanded(
                child: _BottomButton(
                  icon: Icons.credit_card_rounded,
                  label: Translations.get(
                    'requests.payNow',
                    isArabic ? 'ar' : 'en',
                  ),
                  primary: true,
                  onTap: onPayment,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool primary;
  final VoidCallback onTap;

  const _BottomButton({
    required this.icon,
    required this.label,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 49,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            decoration: BoxDecoration(
              gradient: primary ? requestGradient : null,
              color: primary ? null : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: primary
                  ? null
                  : Border.all(color: requestPurple.withValues(alpha: .45)),
              boxShadow: primary
                  ? [
                      BoxShadow(
                        color: requestPurple.withValues(alpha: .28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: primary ? Colors.white : requestPurple,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    color: primary ? Colors.white : requestPurple,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SECURITY
// ============================================================

class RequestSecurityFooter extends StatelessWidget {
  final bool isArabic;
  final bool isDark;

  const RequestSecurityFooter({
    super.key,
    required this.isArabic,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: requestSurface(isDark),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: requestBorder(isDark)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                color: requestSuccess.withValues(alpha: .08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_user_outlined,
                size: 12,
                color: requestSuccess,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              Translations.get('requests.infoSecure', isArabic ? 'ar' : 'en'),
              style: TextStyle(
                color: requestSecondaryText(isDark),
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SHARED
// ============================================================

class _SmallPill extends StatelessWidget {
  final String label;
  final Color color;

  const _SmallPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 105),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: .12)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
