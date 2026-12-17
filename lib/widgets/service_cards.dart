import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';

// ════════════════════════════════════════════════════════════════════════════
// SERVICE CARD
// ════════════════════════════════════════════════════════════════════════════
class ServiceCard extends StatelessWidget {
  final Map<String, dynamic> service;
  final Color color;
  final IconData icon;
  final int index;
  final bool isAr, isDark;
  final VoidCallback onTap, onApply;

  const ServiceCard({
    super.key,
    required this.service,
    required this.color,
    required this.icon,
    required this.index,
    required this.isAr,
    required this.isDark,
    required this.onTap,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    final title =
        (service['Name'] ?? service['NameEn'] ?? service['NameAr'] ?? '')
            .toString();
    final sid = service['Id']?.toString() ?? '';
    final ti = _ti(context);
    final bg = isDark ? const Color(0xFF161C2D) : Colors.white;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + (index * 45)),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Transform.translate(
        offset: Offset(0, 14 * (1 - v)),
        child: Opacity(opacity: v, child: child),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white.withValues(alpha: 0.07) : kBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: isDark ? 0.08 : 0.08),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              // Top accent bar
              Container(
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, kGradMiddle],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Main row ──────────────────────────────────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Icon box
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: color.withValues(
                              alpha: isDark ? 0.16 : 0.09,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: color.withValues(alpha: 0.22),
                              width: 1.5,
                            ),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(icon, color: color, size: 26),
                              Positioned(
                                bottom: 3,
                                right: 3,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF059669),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: bg, width: 2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Service ID
                              if (sid.isNotEmpty)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 4),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kGradStart.withValues(alpha: 0.07),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: kGradStart.withValues(alpha: 0.15),
                                    ),
                                  ),
                                  child: Text(
                                    '${l10n(context, 'svcCard.no')} #$sid',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? kText3 : kText2,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                              // Title
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : kText1,
                                  height: 1.2,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 5),
                              // Municipality
                              Row(
                                children: [
                                  Icon(
                                    Icons.account_balance_rounded,
                                    size: 11,
                                    color: isDark ? kText3 : kText2,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    l10n(context, 'svcCard.municipality'),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? kText3 : kText2,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Chevron
                        GestureDetector(
                          onTap: onTap,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : kSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: kBorder),
                            ),
                            child: Icon(
                              isAr ? Icons.chevron_left : Icons.chevron_right,
                              color: isDark ? kText3 : kText2,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // ── Tags ─────────────────────────────────────────────
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        _tag(ti.icon, ti.label, ti.color),
                        _tag(
                          Icons.verified_rounded,
                          l10n(context, 'svcCard.govService'),
                          const Color(0xFF0891B2),
                        ),
                        _tag(
                          Icons.language_rounded,
                          l10n(context, 'svcCard.online'),
                          const Color(0xFF059669),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                    Divider(
                      height: 1,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.07)
                          : kBorder,
                    ),
                    const SizedBox(height: 12),

                    // ── Buttons ───────────────────────────────────────────
                    Row(
                      children: [
                        // Details
                        Expanded(
                          child: GestureDetector(
                            onTap: onTap,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : kSurface,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: kBorder),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 15,
                                    color: isDark ? Colors.white54 : kText2,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    l10n(context, 'svcCard.details'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? Colors.white70 : kText2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        // Apply
                        Expanded(
                          child: GestureDetector(
                            onTap: onApply,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [kGradStart, kGradMiddle],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(11),
                                boxShadow: [
                                  BoxShadow(
                                    color: kGradStart.withValues(alpha: 0.40),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.send_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    l10n(context, 'svcCard.applyNow'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(IconData icon, String label, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: c.withValues(alpha: 0.22)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 10, color: c),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: c,
          ),
        ),
      ],
    ),
  );

  ({IconData icon, String label, Color color}) _ti(BuildContext context) {
    final t =
        (service['CustomerType'] ??
                service['Customer_Type'] ??
                service['Type'] ??
                'A')
            .toString()
            .toUpperCase()
            .trim();
    if (t == 'A' || t.isEmpty) {
      return (
        icon: Icons.groups_rounded,
        label: l10n(context, 'svcCard.allUsers'),
        color: const Color(0xFF2563EB),
      );
    }
    if (t == 'I' || t == '0' || t == 'CUSTOMER') {
      return (
        icon: Icons.person_rounded,
        label: l10n(context, 'svcCard.individual'),
        color: const Color(0xFF059669),
      );
    }
    return (
      icon: Icons.business_center_rounded,
      label: l10n(context, 'svcCard.business'),
      color: const Color(0xFF7C3AED),
    );
  }
}
