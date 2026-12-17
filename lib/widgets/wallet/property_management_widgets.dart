// ─────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';
import 'package:smartfujairah/models/b_license_list_model.dart';

class OwnershipHeader extends StatelessWidget {
  final bool isAr;
  final VoidCallback onBack;
  final VoidCallback onToggleLang;
  final int? totalCount;

  const OwnershipHeader({
    super.key,
    required this.isAr,
    required this.onBack,
    required this.onToggleLang,
    this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [headerDark, headerPrimary, headerSecondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: isAr ? null : -40,
            left: isAr ? -40 : null,
            top: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.05),
                  width: 30,
                ),
              ),
            ),
          ),
          Positioned(
            right: isAr ? null : -10,
            left: isAr ? -10 : null,
            top: 10,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.07),
                  width: 1,
                ),
              ),
              child: Center(
                child: Opacity(
                  opacity: 0.12,
                  child: const Icon(
                    Icons.domain_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Top row: back + lang toggle ──────────
                  Row(
                    children: [
                      HBtn(
                        icon: isAr
                            ? Icons.arrow_forward_ios_rounded
                            : Icons.arrow_back_ios_rounded,
                        onTap: onBack,
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onToggleLang,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.language_rounded,
                                color: Colors.white,
                                size: 13,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isAr ? 'EN' : 'ع',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 3.5,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.white, Color(0xFF7DD3FC)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n(context, 'prop.title'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n(context, 'prop.registry'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        StatItem(
                          icon: Icons.home_work_rounded,
                          label: l10n(context, 'prop.totalProperties'),
                          value: totalCount != null ? '$totalCount' : '—',
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                        StatItem(
                          icon: Icons.location_city_rounded,
                          label: l10n(context, 'prop.authority'),
                          value: l10n(context, 'common.fmc'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const StatItem({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Property list
// ─────────────────────────────────────────────────────────────
class PropertyList extends StatelessWidget {
  final List<BOwnershipList> items;
  final bool isAr;

  const PropertyList({super.key, required this.items, required this.isAr});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
      physics: const BouncingScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, i) => FadeInUp(
        delay: Duration(milliseconds: i * 80),
        duration: const Duration(milliseconds: 420),
        child: PropertyCard(item: items[i], isAr: isAr),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Property card
// ─────────────────────────────────────────────────────────────
class PropertyCard extends StatelessWidget {
  final BOwnershipList item;
  final bool isAr;

  const PropertyCard({super.key, required this.item, required this.isAr});

  bool get _isOwned => item.manageRole == 'Owned';

  Color get _accentStart =>
      _isOwned ? const Color(0xFF065F46) : const Color(0xFF1E40AF);

  Color get _accentEnd =>
      _isOwned ? const Color(0xFF10B981) : const Color(0xFF3B82F6);

  String get _locationEn =>
      item.locationName?.split('||').firstOrNull?.trim() ?? '—';

  String get _locationAr {
    final parts = item.locationName?.split('||');
    return (parts != null && parts.length > 1)
        ? parts.last.trim()
        : (item.locationName ?? '—');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final primaryText = isDark
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF0F172A);
    final notchColor = isDark
        ? const Color(0xFF0F172A)
        : const Color(0xFFEEF4F0);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _accentStart.withValues(alpha: isDark ? 0.15 : 0.09),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Accent strip
            Container(
              height: 6,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [headerPrimary, headerSecondary],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),

            // Header: name + role badge
            Stack(
              children: [
                Positioned(
                  right: isAr ? null : 12,
                  left: isAr ? 12 : null,
                  top: 8,
                  child: Opacity(
                    opacity: isDark ? 0.06 : 0.04,
                    child: Icon(
                      _isOwned ? Icons.home_rounded : Icons.business_rounded,
                      size: 80,
                      color: _accentStart,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_accentStart, _accentEnd],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: _accentStart.withValues(alpha: 0.30),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          _isOwned
                              ? Icons.home_rounded
                              : Icons.manage_accounts_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.buildingName ?? '—',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: primaryText,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.buildingNo ?? '—',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _accentStart.withValues(alpha: 0.65),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      RoleBadge(isOwned: _isOwned, isAr: isAr),
                    ],
                  ),
                ),
              ],
            ),

            // Location section
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _accentStart.withValues(alpha: isDark ? 0.12 : 0.07),
                    _accentEnd.withValues(alpha: isDark ? 0.08 : 0.04),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _accentStart.withValues(alpha: isDark ? 0.20 : 0.12),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _accentStart.withValues(
                        alpha: isDark ? 0.15 : 0.08,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(13),
                        topRight: Radius.circular(13),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: 13,
                          color: _accentStart,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n(context, 'prop.location'),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: _accentStart,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: LocationChip(
                            flag: '🇬🇧',
                            name: _locationEn,
                            accentColor: _accentStart,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LocationChip(
                            flag: '🇦🇪',
                            name: _locationAr,
                            accentColor: _accentStart,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Dashed divider with notches
            Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: CustomPaint(
                    size: const Size(double.infinity, 1),
                    painter: DashedPainter(
                      color: _accentStart.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                Positioned(left: 0, top: -9, child: Notch(color: notchColor)),
                Positioned(right: 0, top: -9, child: Notch(color: notchColor)),
              ],
            ),

            const SizedBox(height: 14),

            // Info grid
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: InfoTile(
                          icon: Icons.grid_3x3_rounded,
                          labelEn: 'Block No.',
                          labelAr: 'رقم القطعة',
                          value: item.blockNo ?? '—',
                          isAr: isAr,
                          accentColor: _accentStart,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InfoTile(
                          icon: Icons.crop_square_rounded,
                          labelEn: 'Plot No.',
                          labelAr: 'رقم الأرض',
                          value: item.plotNo ?? '—',
                          isAr: isAr,
                          accentColor: _accentStart,
                        ),
                      ),
                    ],
                  ),
                  if (item.eServiceNo != null) ...[
                    const SizedBox(height: 8),
                    InfoTileWide(
                      icon: Icons.confirmation_number_rounded,
                      labelEn: 'E-Service Number',
                      labelAr: 'رقم الخدمة الإلكترونية',
                      value: item.eServiceNo!,
                      isAr: isAr,
                      accentColor: _accentStart,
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
}

// ─────────────────────────────────────────────────────────────
// Location chip
// ─────────────────────────────────────────────────────────────
class LocationChip extends StatelessWidget {
  final String flag;
  final String name;
  final Color accentColor;

  const LocationChip({
    super.key,
    required this.flag,
    required this.name,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipBg = isDark ? const Color(0xFF263548) : Colors.white;
    final border = isDark
        ? const Color(0xFF334155)
        : accentColor.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: chipBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.04 : 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(flag, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: accentColor,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Role badge
// ─────────────────────────────────────────────────────────────
class RoleBadge extends StatelessWidget {
  final bool isOwned;
  final bool isAr;
  const RoleBadge({super.key, required this.isOwned, required this.isAr});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isOwned ? const Color(0xFF065F46) : const Color(0xFF1E40AF);
    final bg = isOwned
        ? (isDark
              ? const Color(0xFF065F46).withValues(alpha: 0.22)
              : const Color(0xFFD1FAE5))
        : (isDark
              ? const Color(0xFF1E40AF).withValues(alpha: 0.22)
              : const Color(0xFFDBEAFE));
    final textColor = isOwned
        ? (isDark ? const Color(0xFF34D399) : const Color(0xFF065F46))
        : (isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF));
    final icon = isOwned ? Icons.key_rounded : Icons.manage_accounts_rounded;
    final label = isOwned
        ? l10n(context, 'prop.ownedBadge')
        : l10n(context, 'prop.managerBadge');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: textColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Info tile (half width)
// ─────────────────────────────────────────────────────────────
class InfoTile extends StatelessWidget {
  final IconData icon;
  final String labelEn, labelAr, value;
  final bool isAr;
  final Color accentColor;

  const InfoTile({
    super.key,
    required this.icon,
    required this.labelEn,
    required this.labelAr,
    required this.value,
    required this.isAr,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tileBg = isDark ? const Color(0xFF263548) : const Color(0xFFF8FAFB);
    final tileBorder = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFEDF0F3);
    final primaryText = isDark
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF0F172A);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: tileBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tileBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 11, color: const Color(0xFF94A3B8)),
              const SizedBox(width: 5),
              Text(
                isAr ? labelAr : labelEn,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Info tile (full width)
// ─────────────────────────────────────────────────────────────
class InfoTileWide extends StatelessWidget {
  final IconData icon;
  final String labelEn, labelAr, value;
  final bool isAr;
  final Color accentColor;

  const InfoTileWide({
    super.key,
    required this.icon,
    required this.labelEn,
    required this.labelAr,
    required this.value,
    required this.isAr,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tileBg = isDark ? const Color(0xFF263548) : const Color(0xFFF8FAFB);
    final tileBorder = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFEDF0F3);
    final primaryText = isDark
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF0F172A);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: tileBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tileBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.15 : 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: accentColor),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? labelAr : labelEn,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: primaryText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Ticket notch
// ─────────────────────────────────────────────────────────────
class Notch extends StatelessWidget {
  final Color color;
  const Notch({super.key, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: 18,
    height: 18,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

// ─────────────────────────────────────────────────────────────
// Dashed painter
// ─────────────────────────────────────────────────────────────
class DashedPainter extends CustomPainter {
  final Color color;
  const DashedPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    const dashWidth = 6.0;
    const dashSpace = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant DashedPainter old) => old.color != color;
}

// ─────────────────────────────────────────────────────────────
// Header button
// ─────────────────────────────────────────────────────────────
class HBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const HBtn({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Icon(icon, color: Colors.white, size: 19),
    ),
  );
}
