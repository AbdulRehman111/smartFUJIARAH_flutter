import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smartfujairah/models/plot_history_model.dart';

class PlotHistoryTimeline extends StatelessWidget {
  final List<PlotHistoryModel> history;
  final String isArabic;

  const PlotHistoryTimeline({
    super.key,
    required this.history,
    required this.isArabic,
  });

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case "RESERVED":
        return Colors.green;
      case "RELEASEPLOT":
        return Colors.red;
      case "PENDING":
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = isDark ? const Color(0xFF0F1B2D) : scheme.surface;

    final sortedHistory = List<PlotHistoryModel>.from(history)
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: sortedHistory.length,
      itemBuilder: (context, index) {
        final h = sortedHistory[index];
        final statusColor = _statusColor(h.status);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= TIMELINE =================
            Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (index != sortedHistory.length - 1)
                  Container(
                    width: 2,
                    height: 70,
                    margin: const EdgeInsets.only(top: 4),
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : scheme.outline.withValues(alpha: 0.15),
                  ),
              ],
            ),

            const SizedBox(width: 12),

            // ================= CARD =================
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,

                  borderRadius: BorderRadius.circular(14),

                  // ✅ FIX: NO SIDE SHADOW (ONLY BOTTOM SOFT)
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.25 : 0.15,
                      ),
                      blurRadius: 10,
                      spreadRadius: 0,
                      offset: const Offset(0, 3),
                    ),
                  ],

                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : scheme.outline.withValues(alpha: 0.1),
                  ),
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic == 'ar' ? h.descAr : h.desc,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.9)
                            : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),

                    Text(
                      DateFormat('dd MMM yyyy, hh:mm a').format(h.date),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.6)
                            : scheme.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(
                          alpha: isDark ? 0.18 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isArabic == 'ar'
                            ? "الحالة: ${h.status}"
                            : "Status: ${h.status}",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
