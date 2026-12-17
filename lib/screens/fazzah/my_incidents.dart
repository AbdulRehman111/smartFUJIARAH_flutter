import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';
import 'package:smartfujairah/core/theme/app_colors.dart';
import 'package:smartfujairah/models/complaint.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/fazzah/my_complaints_provider.dart';
import 'package:smartfujairah/widgets/fazzah/attachment_preview.dart';

const String downloadHandlerForWalletBasePath =
    "https://api.fujmun.gov.ae/cleaningapi/api/filehandler/GetFiles?filePath=";

class MyIncidentsScreen extends ConsumerStatefulWidget {
  const MyIncidentsScreen({super.key});

  @override
  ConsumerState<MyIncidentsScreen> createState() => _MyIncidentsScreenState();
}

class _MyIncidentsScreenState extends ConsumerState<MyIncidentsScreen> {
  String _filter = "all";

  _StatusCfg _cfg(String s) {
    switch (s.toLowerCase()) {
      case "resolved":
        return _StatusCfg(
          "resolved",
          "Resolved",
          "مكتمل",
          const Color(0xFF16A34A),
          const Color(0xFFDCFCE7),
          Icons.check_circle_rounded,
          3,
        );
      case "in progress":
        return _StatusCfg(
          "in_progress",
          "In Progress",
          "جارية",
          const Color(0xFFD97706),
          const Color(0xFFFEF3C7),
          Icons.autorenew_rounded,
          2,
        );
      case "completed":
        return _StatusCfg(
          "completed",
          "Completed",
          "مكتمل",
          const Color(0xFF2563EB),
          const Color(0xFFDBEAFE),
          Icons.task_alt_rounded,
          3,
        );
      case "cancelled":
        return _StatusCfg(
          "cancelled",
          "Cancelled",
          "ملغى",
          const Color(0xFF6B7280),
          const Color(0xFFF3F4F6),
          Icons.cancel_rounded,
          0,
        );
      default:
        return _StatusCfg(
          "pending",
          "Pending",
          "انتظار",
          const Color(0xFFDC2626),
          const Color(0xFFFEE2E2),
          Icons.schedule_rounded,
          1,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final async = ref.watch(complaintsProvider);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: headerPrimary),
        ),
        error: (e, _) => _buildError(context, e.toString(), isArabic),
        data: (all) {
          final list = _filter == "all"
              ? all
              : all.where((c) => _cfg(c.status).key == _filter).toList();

          final counts = {
            "all": all.length,
            "pending": all
                .where((c) => c.status.toLowerCase() == "pending")
                .length,
            "in_progress": all
                .where((c) => c.status.toLowerCase() == "in progress")
                .length,
            "completed": all
                .where((c) => c.status.toLowerCase() == "completed")
                .length, // ← was "resolved"
          };

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeader(context, isArabic, all, counts),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _PinDelegate(
                  height: 56,
                  child: _buildFilters(context, isArabic, counts),
                ),
              ),
              if (list.isEmpty)
                SliverFillRemaining(child: _buildEmpty(isArabic))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => _IncidentRow(
                        complaint: list[i],
                        cfg: _cfg(list[i].status),
                        isArabic: isArabic,
                        isFirst: i == 0,
                        isLast: i == list.length - 1,
                        onTap: () => context.push(
                          '/suggestions&complaints/incident-details',
                          extra: list[i],
                        ),
                      ),
                      childCount: list.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ─── HEADER ───────────────────────────────────────────────
  Widget _buildHeader(
    BuildContext context,
    bool isArabic,
    List<Complaint> all,
    Map<String, int> counts,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [headerDark, headerPrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: headerDark.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ref
                          .read(languageProvider.notifier)
                          .t('myIncidents.title'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      ref
                          .read(languageProvider.notifier)
                          .t('home.municipality'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              _TotalBadge(
                count: all.length,
                label: ref
                    .read(languageProvider.notifier)
                    .t('myIncidents.total'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StatTile(
                value:
                    "${counts['completed'] ?? 0}", // ← was counts['resolved']
                label: ref
                    .read(languageProvider.notifier)
                    .t('tracking.completed'),
                color: const Color(0xFF4ADE80),
              ),

              _vDivider(),
              _StatTile(
                value: "${counts['in_progress'] ?? 0}",
                label: ref
                    .read(languageProvider.notifier)
                    .t('dashboard.inProgress'),
                color: const Color(0xFFFBBF24),
              ),
              _vDivider(),
              _StatTile(
                value: "${counts['pending'] ?? 0}",
                label: ref
                    .read(languageProvider.notifier)
                    .t('tracking.pending'),
                color: const Color(0xFFF87171),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(
    width: 1,
    height: 28,
    color: Colors.white.withValues(alpha: 0.18),
    margin: const EdgeInsets.symmetric(horizontal: 12),
  );

  // ─── FILTERS ──────────────────────────────────────────────
  Widget _buildFilters(
    BuildContext context,
    bool isArabic,
    Map<String, int> counts,
  ) {
    final chips = [
      _ChipData(
        "all",
        ref.read(languageProvider.notifier).t('common.all'),
        null,
        counts["all"] ?? 0,
      ),
      _ChipData(
        "pending",
        ref.read(languageProvider.notifier).t('tracking.pending'),
        const Color(0xFFDC2626),
        counts["pending"] ?? 0,
      ),
      _ChipData(
        "in_progress",
        ref.read(languageProvider.notifier).t('dashboard.inProgress'),
        const Color(0xFFD97706),
        counts["in_progress"] ?? 0,
      ),
      _ChipData(
        "completed",
        ref.read(languageProvider.notifier).t('tracking.completed'),
        const Color(0xFF2563EB),
        counts["completed"] ?? 0,
      ), // ← was "resolved"
    ];

    return Container(
      color: const Color(0xFFF0F4F8),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: chips.map((chip) {
            final active = _filter == chip.key;
            final c = chip.color ?? headerPrimary;
            return GestureDetector(
              onTap: () => setState(() => _filter = chip.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: active ? c : Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: active ? c : const Color(0xFFE5E7EB),
                  ),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: c.withValues(alpha: 0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      chip.label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white.withValues(alpha: 0.22)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${chip.count}",
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: active
                              ? Colors.white
                              : const Color(0xFF9CA3AF),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmpty(bool isArabic) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.a(headerPrimary, 0.08),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.inbox_rounded,
            size: 34,
            color: headerPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          ref.read(languageProvider.notifier).t('myIncidents.empty'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          ref.read(languageProvider.notifier).t('myIncidents.emptySubtitle'),
          style: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
        ),
      ],
    ),
  );

  Widget _buildError(BuildContext context, String msg, bool isArabic) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: Color(0xFFFEE2E2),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.error_outline_rounded,
            size: 32,
            color: Color(0xFFDC2626),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          ref.read(languageProvider.notifier).t('common.error'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            msg,
            style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────
// INCIDENT ROW — timeline style
// ─────────────────────────────────────────────────────────────

class _IncidentRow extends StatelessWidget {
  final Complaint complaint;
  final _StatusCfg cfg;
  final bool isArabic, isFirst, isLast;
  final VoidCallback onTap;

  const _IncidentRow({
    required this.complaint,
    required this.cfg,
    required this.isArabic,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  void _openDetails(BuildContext context) {
    context.push(
      '/suggestions&complaints/incident-details',
      extra: complaint, // passes the Complaint object
    );
  }

  @override
  Widget build(BuildContext context) {
    final attachments = complaint.attachments ?? [];

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── TIMELINE COLUMN
          SizedBox(
            width: 36,
            child: Column(
              children: [
                if (!isFirst)
                  Container(
                    width: 2,
                    height: 16,
                    color: const Color(0xFFE5E7EB),
                  ),

                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cfg.bg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: cfg.color.withValues(alpha: 0.4),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: cfg.color.withValues(alpha: 0.2),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Icon(cfg.icon, size: 17, color: cfg.color),
                ),

                if (!isLast)
                  Expanded(
                    child: Container(width: 2, color: const Color(0xFFE5E7EB)),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // ── CARD
          Expanded(
            child: Container(
              margin: EdgeInsets.only(
                top: isFirst ? 0 : 8,
                bottom: isLast ? 0 : 8,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border(left: BorderSide(color: cfg.color, width: 4)),
                boxShadow: [
                  BoxShadow(
                    color: cfg.color.withValues(alpha: 0.06),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── TOP TINTED HEADER
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                      color: cfg.bg.withValues(alpha: 0.5),
                      child: Row(
                        children: [
                          // ref chip
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: cfg.color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: cfg.color.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Text(
                              l10n(context, 'myIncidents.refNo'),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: cfg.color,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          Flexible(
                            child: Text(
                              "#${complaint.refNo ?? '—'}",
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF111827),
                                letterSpacing: 0.3,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),

                          const SizedBox(width: 8),

                          // status pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: cfg.color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: cfg.color.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: cfg.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  isArabic ? cfg.labelAr : cfg.labelEn,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: cfg.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── BODY
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // dates row
                          Row(
                            children: [
                              Expanded(
                                child: _MiniDate(
                                  icon: Icons.upload_file_rounded,
                                  label: l10n(context, 'myIncidents.submitted'),
                                  value: complaint.submittedDate ?? "—",
                                  color: headerPrimary,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 32,
                                color: const Color(0xFFE5E7EB),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                              Expanded(
                                child: _MiniDate(
                                  icon: Icons.done_all_rounded,
                                  label: l10n(context, 'myIncidents.closed'),
                                  value: complaint.completionDate ?? "—",
                                  color: cfg.color,
                                ),
                              ),
                            ],
                          ),

                          // attachments row
                          if (attachments.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            const Divider(height: 1, color: Color(0xFFF3F4F6)),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: cfg.color.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Icon(
                                    Icons.attach_file_rounded,
                                    size: 13,
                                    color: cfg.color,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    "${attachments.length} ${l10n(context, 'myIncidents.attachment')}",
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: cfg.color,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                // thumbnails
                                ...attachments
                                    .take(3)
                                    .map(
                                      (url) => Container(
                                        margin: const EdgeInsets.only(left: 5),
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            7,
                                          ),
                                          border: Border.all(
                                            color: cfg.color.withValues(
                                              alpha: 0.2,
                                            ),
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          child: AttachmentPreview(
                                            fileUrl: url,
                                          ),
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ── CTA FOOTER (full width, tinted)
                    GestureDetector(
                      onTap: () => _openDetails(context),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 11,
                          horizontal: 14,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              cfg.color.withValues(alpha: 0.08),
                              cfg.color.withValues(alpha: 0.04),
                            ],
                          ),
                          border: Border(
                            top: BorderSide(
                              color: cfg.color.withValues(alpha: 0.12),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: cfg.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Icon(
                                Icons.open_in_new_rounded,
                                size: 13,
                                color: cfg.color,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isArabic
                                  ? "عرض التفاصيل الكاملة"
                                  : "View Full Details",
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: cfg.color,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: cfg.color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Icon(
                                isArabic
                                    ? Icons.arrow_back_ios_new_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                size: 11,
                                color: cfg.color,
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
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// SMALL WIDGETS
// ─────────────────────────────────────────────────────────────
class _MiniDate extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;

  const _MiniDate({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 13, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: Color(0xFF9CA3AF),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF374151),
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TotalBadge extends StatelessWidget {
  final int count;
  final String label;

  const _TotalBadge({required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Text(
            "$count",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value, label;
  final Color color;

  const _StatTile({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// MODELS
// ─────────────────────────────────────────────────────────────
class _StatusCfg {
  final String key, labelEn, labelAr;
  final Color color, bg;
  final IconData icon;
  final int step;

  const _StatusCfg(
    this.key,
    this.labelEn,
    this.labelAr,
    this.color,
    this.bg,
    this.icon,
    this.step,
  );
}

class _ChipData {
  final String key, label;
  final Color? color;
  final int count;

  const _ChipData(this.key, this.label, this.color, this.count);
}

class _PinDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  const _PinDelegate({required this.child, required this.height});

  @override
  Widget build(_, _, _) => child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  bool shouldRebuild(_) => true;
}
