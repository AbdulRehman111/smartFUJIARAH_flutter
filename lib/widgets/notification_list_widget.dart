import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/theme/app_colors.dart';
import 'package:smartfujairah/models/notification_model.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/wallet/notification_provider.dart';

class NotificationListWidget extends ConsumerWidget {
  final NotificationState state;
  final Future<void> Function() onRefresh;

  const NotificationListWidget({
    super.key,
    required this.state,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (state.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.notifications.isEmpty) {
      return Center(
        child: Text(
          'No notifications found',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: state.notifications.length,
        itemBuilder: (context, index) {
          final n = state.notifications[index];

          return AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: n.isRead
                  ? AppColors.bgCard(context)
                  : AppColors.bgCard(context),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.4)
                      : Colors.black12,
                  blurRadius: 5,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              leading: AnimatedScale(
                scale: n.isRead ? 0.9 : 1.15,
                duration: const Duration(milliseconds: 300),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: n.isRead
                      ? (isDark ? Colors.grey.shade800 : Colors.grey.shade300)
                      : Colors.blue.shade400,
                  child: const Icon(Icons.notifications, color: Colors.white),
                ),
              ),
              title: Text(
                n.message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold,
                  fontSize: 15,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_month,
                        size: 14,
                        color: isDark
                            ? Colors.grey.shade400
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        DateFormat('MMMM dd yyyy - h:mm a')
                            .format(n.messageDate),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey.shade400 : Colors.black,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Ref No: ${n.refNo}",
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? Colors.grey.shade500
                          : Colors.grey.shade700,
                      fontWeight: n.isRead
                          ? FontWeight.normal
                          : FontWeight.w600,
                    ),
                  ),
                ],
              ),
              onTap: () async {
                final user = ref.read(authProvider).user;
                if (user == null) return;

                String customerType = user.customerType == "Customer"
                    ? "0"
                    : "1";

                if (!n.isRead) {
                  await ref
                      .read(notificationProvider.notifier)
                      .markAsRead(index, user.id, customerType);
                }
              },
            ),
          );
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ════════════════════════════════════════════════════════════════════════════
class NavBtn extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const NavBtn({super.key, required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: child,
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
// NOTIFICATION CARD
// ════════════════════════════════════════════════════════════════════════════
class NotifCard extends StatelessWidget {
  final NotificationModel notification;
  final int index;
  final bool isDark, isAr;
  final VoidCallback onTap;

  const NotifCard({
    super.key,
    required this.notification,
    required this.index,
    required this.isDark,
    required this.isAr,
    required this.onTap,
  });

  String _formatDate(DateTime dt) {
    try {
      return DateFormat('dd MMM yyyy').format(dt); // e.g. 24 Jun 2025
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRead = notification.isRead;
    // Replace these three lines at the top of build():
    final message = (notification.message as String?) ?? '';
    final refNo = (notification.refNo as String?) ?? '';

    // messageDate is DateTime — format it safely
    final date = _formatDate(notification.messageDate);

    final accent = isRead ? kText3 : kGradMiddle;
    final cardBg = isDark
        ? (isRead ? const Color(0xFF1A1F2E) : const Color(0xFF162040))
        : (isRead ? Colors.white : const Color(0xFFEEF3FF));
    final border = isDark
        ? Colors.white.withValues(alpha: isRead ? 0.06 : 0.14)
        : (isRead ? kBorder : kGradMiddle.withValues(alpha: 0.30));
    final barColor = isRead
        ? kText3.withValues(alpha: 0.25)
        : kGradMiddle.withValues(alpha: 0.85);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: isRead
                  ? Colors.black.withValues(alpha: isDark ? 0.14 : 0.04)
                  : kGradMiddle.withValues(alpha: isDark ? 0.15 : 0.09),
              blurRadius: isRead ? 6 : 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Row(
            children: [
              // Left accent bar
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 4,
                color: barColor,
              ),

              // Body
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon circle
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.24),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          isRead
                              ? Icons.notifications_rounded
                              : Icons.notifications_active_rounded,
                          color: accent,
                          size: 20,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Meta row: GOV badge | unread dot | date
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kGradStart.withValues(
                                      alpha: isDark ? 0.20 : 0.07,
                                    ),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: kGradStart.withValues(alpha: 0.18),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.account_balance_rounded,
                                        size: 9,
                                        color: kGradMiddle,
                                      ),
                                      const SizedBox(width: 3),
                                      const Text(
                                        'GOV',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: kGradMiddle,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isRead) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFF3B82F6),
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                if (date.isNotEmpty)
                                  Text(
                                    date,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: kText3,
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 7),

                            // Message
                            Text(
                              message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isRead
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                                color: isDark ? kDarkText1 : kText1,
                                height: 1.45,
                              ),
                            ),

                            // Ref + tap hint
                            if (refNo.isNotEmpty) ...[
                              const SizedBox(height: 7),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.07)
                                          : kSurface,
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(color: kBorder),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.tag_rounded,
                                          size: 10,
                                          color: isDark ? kText3 : kText2,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          refNo,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: isDark ? kText3 : kText2,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  if (!isRead)
                                    Text(
                                      isAr
                                          ? 'اضغط للقراءة'
                                          : 'Tap to mark read',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: kGradMiddle.withValues(
                                          alpha: 0.70,
                                        ),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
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
    );
  }
}

class StatChip extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const StatChip({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.20), width: 1),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 13),
        const SizedBox(width: 5),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: '$value  ',
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextSpan(
                text: label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
