import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';
import 'package:smartfujairah/models/building_permit_model.dart';

// ─────────────────────────────────────────────────────────────
// HEADER
// ─────────────────────────────────────────────────────────────
class PermitsHeader extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onToggleLang;
  final int? totalCount;
  final bool isAr;

  const PermitsHeader({
    super.key,
    required this.onBack,
    required this.onToggleLang,
    required this.isAr,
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
            right: -40,
            top: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.05),
                  width: 32,
                ),
              ),
            ),
          ),
          Positioned(
            right: -10,
            top: 12,
            child: Opacity(
              opacity: 0.06,
              child: const Icon(
                Icons.business_rounded,
                color: Colors.white,
                size: 120,
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: GovPatternPainter())),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Top bar ──────────────────────────────────
                  Row(
                    children: [
                      HBtn(
                        icon: isAr
                            ? Icons.arrow_forward_rounded
                            : Icons.arrow_back_ios_rounded,
                        onTap: onBack,
                      ),
                      const Spacer(),
                      // ── Language toggle ──────────────────────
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

                  // ── Title with vertical accent bar ────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 3.5,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.white, Color(0xFF86EFAC)],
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
                              l10n(context, 'permits.title'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n(context, 'permits.subtitle'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Stats bar ─────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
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
                          icon: Icons.business_rounded,
                          label: l10n(context, 'permits.total'),
                          value: totalCount != null ? '$totalCount' : 'N/A',
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                        StatItem(
                          icon: Icons.location_city_rounded,
                          label: l10n(context, 'permits.authority'),
                          value: 'FMC',
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                        StatItem(
                          icon: Icons.verified_rounded,
                          label: l10n(context, 'permits.status'),
                          value: l10n(context, 'permits.official'),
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

// ─────────────────────────────────────────────────────────────
// PERMIT LIST
// ─────────────────────────────────────────────────────────────
class PermitList extends StatelessWidget {
  final List<BuildingPermitModel> permits;
  const PermitList({super.key, required this.permits});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
      physics: const BouncingScrollPhysics(),
      itemCount: permits.length,
      itemBuilder: (_, i) => FadeInUp(
        delay: Duration(milliseconds: i * 80),
        duration: const Duration(milliseconds: 420),
        child: PermitCard(permit: permits[i]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// PERMIT CARD
// ─────────────────────────────────────────────────────────────
class PermitCard extends StatefulWidget {
  final BuildingPermitModel permit;
  const PermitCard({super.key, required this.permit});

  @override
  State<PermitCard> createState() => _PermitCardState();
}

class _PermitCardState extends State<PermitCard> {
  bool _loadingConsultants = false;
  String? _infoMsg;

  BuildingPermitModel get p => widget.permit;

  String _na(String? v) => (v == null || v.trim().isEmpty) ? 'N/A' : v;

  Future<void> _viewConsultants() async {
    setState(() {
      _loadingConsultants = true;
      _infoMsg = null;
    });
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() {
        _loadingConsultants = false;
        _infoMsg = 'coming_soon';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final referenceNo = _na(p.referenceNumber);
    final licenseNo = _na(
      p.cleanLicenseNumber.isEmpty ? null : p.cleanLicenseNumber,
    );
    final serviceName = _na(p.serviceName);
    final location = _na(p.location);
    final issueDate = _na(p.formattedDate.isEmpty ? null : p.formattedDate);
    final block = _na(p.block);
    final plot = _na(p.plot);
    final landType = _na(p.landType);

    // ── theme-aware colors ──────────────────────────────────
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final tileBg = isDark ? const Color(0xFF263548) : const Color(0xFFF8FAFB);
    final tileBorder = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFEDF0F3);
    final landBg = isDark ? const Color(0xFF1A2840) : const Color(0xFFF8FAFC);
    final landBorder = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE2E8F0);
    final footerBg = isDark ? const Color(0xFF162032) : const Color(0xFFF8FAFC);
    final footerBorder = isDark
        ? const Color(0xFF1E293B)
        : const Color(0xFFEEF2F7);
    final primaryText = isDark
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF0F172A);
    final secondaryTxt = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final mutedText = isDark
        ? const Color(0xFF475569)
        : const Color(0xFF94A3B8);
    final naColor = isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.30)
                : headerPrimary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: isDark
            ? Border.all(color: const Color(0xFF334155), width: 0.5)
            : null,
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── GRADIENT BANNER ─────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [headerPrimary, headerSecondary],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                  child: const Icon(
                    Icons.assignment_turned_in_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.tag_rounded,
                            size: 10,
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Reference No.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        referenceNo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        serviceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'LICENSE',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 7,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        licenseNo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── ACCENT STRIP ────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 3,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [headerPrimary, headerSecondary],
                    ),
                  ),
                ),
              ),
              Container(width: 3, height: 3, color: cardBg),
              Container(
                width: 7,
                height: 3,
                color: headerPrimary.withValues(alpha: 0.35),
              ),
              Container(width: 3, height: 3, color: cardBg),
              Container(
                width: 7,
                height: 3,
                color: headerPrimary.withValues(alpha: 0.18),
              ),
            ],
          ),

          // ── BODY ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Row 1: Location + Date
                Row(
                  children: [
                    Expanded(
                      child: DetailTile(
                        icon: Icons.location_on_rounded,
                        label: 'Location',
                        value: location,
                        accent: headerPrimary,
                        isNA: location == 'N/A',
                        tileBg: tileBg,
                        tileBorder: tileBorder,
                        primaryText: primaryText,
                        naColor: naColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DetailTile(
                        icon: Icons.calendar_today_rounded,
                        label: 'Issue Date',
                        value: issueDate,
                        accent: headerPrimary,
                        isNA: issueDate == 'N/A',
                        tileBg: tileBg,
                        tileBorder: tileBorder,
                        primaryText: primaryText,
                        naColor: naColor,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Row 2: Block + Plot
                Row(
                  children: [
                    Expanded(
                      child: DetailTile(
                        icon: Icons.grid_view_rounded,
                        label: 'Block',
                        value: block,
                        accent: const Color(0xFF7C3AED),
                        isNA: block == 'N/A',
                        tileBg: tileBg,
                        tileBorder: tileBorder,
                        primaryText: primaryText,
                        naColor: naColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DetailTile(
                        icon: Icons.landscape_rounded,
                        label: 'Plot No',
                        value: plot,
                        accent: const Color(0xFF0891B2),
                        isNA: plot == 'N/A',
                        tileBg: tileBg,
                        tileBorder: tileBorder,
                        primaryText: primaryText,
                        naColor: naColor,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Land type
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: landBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: landBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD97706)
                              .withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.home_work_rounded,
                          size: 15,
                          color: Color(0xFFD97706),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n(context, 'permits.landType'),
                              style: TextStyle(
                                fontSize: 10,
                                color: mutedText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              landType,
                              textDirection: landType == 'N/A'
                                  ? TextDirection.ltr
                                  : TextDirection.rtl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: landType == 'N/A'
                                    ? FontWeight.w500
                                    : FontWeight.w900,
                                color: landType == 'N/A'
                                    ? naColor
                                    : primaryText,
                                fontStyle: landType == 'N/A'
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (landType != 'N/A')
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD97706)
                                .withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFD97706)
                                  .withValues(alpha: 0.20),
                            ),
                          ),
                          child: const Text(
                            'Residential',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFD97706),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Consultants button
                if (p.consultantsUrl != null) ...[
                  const SizedBox(height: 10),

                  if (_infoMsg != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0C2233)
                            : const Color(0xFFF0F9FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF0369A1).withValues(alpha: 0.40)
                              : const Color(0xFFBAE6FD),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFF0EA5E9)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(
                              Icons.rocket_launch_rounded,
                              size: 15,
                              color: Color(0xFF0EA5E9),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Coming Soon',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0EA5E9),
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'This feature will be available in the next update.',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: Color(0xFF38BDF8),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  GestureDetector(
                    onTap: _loadingConsultants ? null : _viewConsultants,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? headerPrimary.withValues(alpha: 0.08)
                            : headerPrimary.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: headerPrimary.withValues(alpha: 0.20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: headerPrimary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: _loadingConsultants
                                ? const Padding(
                                    padding: EdgeInsets.all(9),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: headerPrimary,
                                    ),
                                  )
                                : const Icon(
                                    Icons.engineering_rounded,
                                    color: headerPrimary,
                                    size: 17,
                                  ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'View Consultants',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: primaryText,
                                  ),
                                ),
                                Text(
                                  'Assigned engineers & consultants',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: secondaryTxt,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: headerPrimary.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: headerPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 14),
              ],
            ),
          ),

          // ── FOOTER STAMP ────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: footerBg,
              border: Border(top: BorderSide(color: footerBorder)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 12,
                  color: headerPrimary,
                ),
                const SizedBox(width: 5),
                Text(
                  'Fujairah Municipality',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: secondaryTxt,
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  width: 3,
                  height: 3,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: mutedText,
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'Building Permits Dept.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: mutedText),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: headerPrimary.withValues(
                      alpha: isDark ? 0.15 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'ID: $referenceNo',
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: headerPrimary,
                      fontWeight: FontWeight.w800,
                    ),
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

// ─────────────────────────────────────────────────────────────
// DETAIL TILE
// ─────────────────────────────────────────────────────────────
class DetailTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color accent;
  final bool isNA;
  final Color tileBg;
  final Color tileBorder;
  final Color primaryText;
  final Color naColor;

  const DetailTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    this.isNA = false,
    this.tileBg = const Color(0xFFF8FAFB),
    this.tileBorder = const Color(0xFFEDF0F3),
    this.primaryText = const Color(0xFF0F172A),
    this.naColor = const Color(0xFFCBD5E1),
  });

  @override
  Widget build(BuildContext context) {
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
              Icon(icon, size: 11, color: accent.withValues(alpha: 0.6)),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9.5,
                  color: accent.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isNA ? 12 : 13.5,
              fontWeight: isNA ? FontWeight.w500 : FontWeight.w900,
              color: isNA ? naColor : primaryText,
              fontStyle: isNA ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// HELPERS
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

class HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const HeaderChip({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.amber.shade300, size: 12),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: Colors.amber.shade200,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class StatItem extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const StatItem({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white, size: 14),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────
// PAINTERS
// ─────────────────────────────────────────────────────────────
class GovPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (double i = -size.height; i < size.width + size.height; i += 28) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
