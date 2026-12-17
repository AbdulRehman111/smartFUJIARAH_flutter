// ─────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';
import 'package:smartfujairah/models/b_license_list_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:url_launcher/url_launcher.dart';

class LicensingHeader extends StatelessWidget {
  final bool isAr;

  final VoidCallback onToggleLang;
  final int? totalCount;

  const LicensingHeader({
    super.key,
    required this.isAr,

    required this.onToggleLang,
    this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A1628), headerPrimary, headerSecondary],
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
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 1,
                ),
              ),
              child: Center(
                child: Opacity(
                  opacity: 0.12,
                  child: const Icon(
                    Icons.account_balance_rounded,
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
                        onTap: context.pop,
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
                              l10n(context, 'lic.tradeLicenses'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n(context, 'lic.officialRegistry'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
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
                        StatChip(
                          icon: Icons.receipt_long_rounded,
                          label: l10n(context, 'lic.totalLicenses'),
                          value: totalCount != null ? '$totalCount' : '—',
                          isAr: isAr,
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                        StatChip(
                          icon: Icons.shield_rounded,
                          label: l10n(context, 'lic.issuedBy'),
                          value: l10n(context, 'lic.fmc'),
                          isAr: isAr,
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

class StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isAr;

  const StatChip({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.isAr,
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
                  letterSpacing: 0.3,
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
// License list
// ─────────────────────────────────────────────────────────────
class LicenseList extends StatelessWidget {
  final List<BLicenseList> licenses;
  final bool isAr;

  const LicenseList({super.key, required this.licenses, required this.isAr});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
      physics: const BouncingScrollPhysics(),
      itemCount: licenses.length,
      itemBuilder: (context, i) => FadeInUp(
        delay: Duration(milliseconds: i * 80),
        duration: const Duration(milliseconds: 420),
        child: LicenseCard(license: licenses[i], isAr: isAr),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// License card
// ─────────────────────────────────────────────────────────────
class LicenseCard extends StatefulWidget {
  final BLicenseList license;
  final bool isAr;

  const LicenseCard({super.key, required this.license, required this.isAr});

  @override
  State<LicenseCard> createState() => LicenseCardState();
}

class LicenseCardState extends State<LicenseCard>
    with SingleTickerProviderStateMixin {
  bool _downloading = false;
  String? _errorMsg;
  late AnimationController _shimmerCtrl;
  late Animation<double> _shimmerAnim;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _shimmerAnim = Tween<double>(
      begin: -2.0,
      end: 2.5,
    ).animate(CurvedAnimation(parent: _shimmerCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _onDownloadCertificate() async {
    final licenseNo = widget.license.licenseNo;
    if (licenseNo == null || licenseNo.isEmpty) return;
    final couldNotOpenMsg = l10n(context, 'lic.couldNotOpenFile');
    final certNotAvailableMsg = l10n(context, 'lic.certNotAvailable');
    final downloadFailedMsg = l10n(context, 'lic.downloadFailed');
    setState(() {
      _downloading = true;
      _errorMsg = null;
    });
    try {
      final result = await Apis.getTradeLicenseCertificate(
        licenseNo: licenseNo,
      );
      String? fileUrl;
      if (result != null) {
        fileUrl =
            result['FilePath'] as String? ??
            result['filePath'] as String? ??
            result['CertificateUrl'] as String? ??
            result['certificateUrl'] as String? ??
            result['Url'] as String? ??
            result['url'] as String? ??
            result['FileUrl'] as String? ??
            result['Data'] as String?;
      }
      if (fileUrl != null && fileUrl.isNotEmpty) {
        final uri = Uri.parse(fileUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          _showSnack(couldNotOpenMsg, isError: true);
        }
      } else {
        setState(() {
          _errorMsg = certNotAvailableMsg;
        });
      }
    } catch (e) {
      _showSnack(downloadFailedMsg, isError: true);
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final license = widget.license;
    final isAr = widget.isAr;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final primaryText = isDark
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF0F172A);
    final notchColor = isDark
        ? const Color(0xFF0F172A)
        : const Color(0xFFEEF2F7);

    final name = isAr
        ? (license.businessNameAr ?? license.businessNameEn ?? '—')
        : (license.businessNameEn ?? license.businessNameAr ?? '—');
    final role = isAr
        ? (license.ownerShipAr ?? license.ownerShipEn ?? '—')
        : (license.ownerShipEn ?? license.ownerShipAr ?? '—');

    final expired = license.isExpired;
    final hasLicenseNo =
        license.licenseNo != null && license.licenseNo!.isNotEmpty;

    final accentStart = expired ? const Color(0xFFDC2626) : headerPrimary;
    final accentEnd = expired ? const Color(0xFFF87171) : headerSecondary;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: accentStart.withValues(alpha: isDark ? 0.14 : 0.08),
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
                  colors: [accentStart, accentEnd],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),

            // Card header
            Stack(
              children: [
                Positioned(
                  right: isAr ? null : 10,
                  left: isAr ? 10 : null,
                  top: 10,
                  child: Opacity(
                    opacity: isDark ? 0.06 : 0.04,
                    child: Icon(
                      Icons.account_balance_rounded,
                      size: 80,
                      color: accentStart,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [accentStart, accentEnd],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: accentStart.withValues(alpha: 0.30),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.business_center_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: primaryText,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF475569)
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Text(
                                role,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF475569),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(isExpired: expired, isAr: isAr),
                    ],
                  ),
                ),
              ],
            ),

            // License number stamp
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    accentStart.withValues(alpha: isDark ? 0.12 : 0.06),
                    accentEnd.withValues(alpha: isDark ? 0.08 : 0.03),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: accentStart.withValues(alpha: isDark ? 0.25 : 0.15),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accentStart.withValues(
                        alpha: isDark ? 0.18 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.tag_rounded,
                      size: 14,
                      color: accentStart,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n(context, 'lic.licenseNumber'),
                        style: TextStyle(
                          fontSize: 9.5,
                          color: accentStart.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        license.licenseNo ?? '—',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: accentStart,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Icon(
                    Icons.verified_rounded,
                    size: 20,
                    color: accentStart.withValues(alpha: 0.25),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Dashed divider
            Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: CustomPaint(
                    size: const Size(double.infinity, 1),
                    painter: DashedPainter(
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFDDE3EE),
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
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: InfoTile(
                      icon: Icons.event_rounded,
                      labelEn: 'Expiry Date',
                      labelAr: 'تاريخ الانتهاء',
                      value: license.expiryDate ?? '—',
                      isAr: isAr,
                      valueColor: expired
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF16A34A),
                      badge: expired
                          ? MiniTag(
                              label: l10n(context, 'lic.expired'),
                              color: const Color(0xFFDC2626),
                              bg: isDark
                                  ? const Color(0xFF3B1219)
                                  : const Color(0xFFFEE2E2),
                            )
                          : MiniTag(
                              label: l10n(context, 'lic.valid'),
                              color: const Color(0xFF16A34A),
                              bg: isDark
                                  ? const Color(0xFF14532D)
                                  : const Color(0xFFDCFCE7),
                            ),
                    ),
                  ),
                  if ((license.ownerSharePercentage ?? '0.0000') !=
                      '0.0000') ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: InfoTile(
                        icon: Icons.donut_small_rounded,
                        labelEn: 'Ownership',
                        labelAr: 'نسبة الملكية',
                        value: '${license.ownerSharePercentage}%',
                        isAr: isAr,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Download certificate button
            if (hasLicenseNo) ...[
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    if (_errorMsg != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2D1F00)
                              : const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF854D0E)
                                : const Color(0xFFFDE68A),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: Color(0xFFD97706),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMsg!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFFD97706),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    GestureDetector(
                      onTap: _downloading ? null : _onDownloadCertificate,
                      child: _downloading
                          ? LoadingButton(isAr: isAr)
                          : AnimatedBuilder(
                              animation: _shimmerAnim,
                              builder: (context, child) {
                                return Container(
                                  padding: const EdgeInsets.all(1.5),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: expired
                                          ? [
                                              const Color(0xFF475569),
                                              const Color(0xFF64748B),
                                            ]
                                          : [
                                              const Color(0xFF92400E),
                                              const Color(0xFFD97706),
                                              const Color(0xFFFBBF24),
                                              const Color(0xFFD97706),
                                              const Color(0xFF92400E),
                                            ],
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: expired
                                        ? null
                                        : [
                                            BoxShadow(
                                              color: const Color(0xFFD97706)
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(13),
                                    child: ShaderMask(
                                      shaderCallback: (bounds) =>
                                          LinearGradient(
                                            colors: [
                                              Colors.transparent,
                                              Colors.white.withValues(
                                                alpha: 0.30,
                                              ),
                                              Colors.transparent,
                                            ],
                                            stops: const [0.0, 0.5, 1.0],
                                            begin: Alignment(
                                              _shimmerAnim.value - 0.8,
                                              -1,
                                            ),
                                            end: Alignment(
                                              _shimmerAnim.value,
                                              1,
                                            ),
                                          ).createShader(bounds),
                                      blendMode: BlendMode.srcATop,
                                      child: child,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: expired
                                        ? [
                                            const Color(0xFF374151),
                                            const Color(0xFF4B5563),
                                          ]
                                        : [
                                            const Color(0xFFB45309),
                                            const Color(0xFFD97706),
                                            const Color(0xFFF59E0B),
                                          ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.18,
                                        ),
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: const Icon(
                                        Icons.workspace_premium_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n(
                                              context,
                                              'lic.downloadOfficialCert',
                                            ),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            l10n(
                                              context,
                                              'lic.officialCertDoc',
                                            ),
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.white.withValues(
                                                alpha: 0.70,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.download_rounded,
                                        color: Colors.white,
                                        size: 17,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ] else
              const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Loading button state
// ─────────────────────────────────────────────────────────────
class LoadingButton extends StatelessWidget {
  final bool isAr;
  const LoadingButton({super.key, required this.isAr});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFFD97706),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            l10n(context, 'lic.fetchingCertificate'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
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
// Info tile
// ─────────────────────────────────────────────────────────────
class InfoTile extends StatelessWidget {
  final IconData icon;
  final String labelEn, labelAr, value;
  final bool isAr;
  final Color? valueColor;
  final Widget? badge;

  const InfoTile({
    super.key,
    required this.icon,
    required this.labelEn,
    required this.labelAr,
    required this.value,
    required this.isAr,
    this.valueColor,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tileBg = isDark ? const Color(0xFF263548) : const Color(0xFFF8FAFC);
    final tileBorder = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFEDF0F3);
    final primaryText = isDark
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF0F172A);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              Icon(icon, size: 12, color: const Color(0xFF94A3B8)),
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
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: valueColor ?? primaryText,
            ),
          ),
          if (badge != null) ...[const SizedBox(height: 5), badge!],
        ],
      ),
    );
  }
}

class MiniTag extends StatelessWidget {
  final String label;
  final Color color, bg;
  const MiniTag({
    super.key,
    required this.label,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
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
// Status badge
// ─────────────────────────────────────────────────────────────
class StatusBadge extends StatelessWidget {
  final bool isExpired;
  final bool isAr;
  const StatusBadge({super.key, required this.isExpired, required this.isAr});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isExpired ? const Color(0xFFDC2626) : const Color(0xFF16A34A);
    final bg = isExpired
        ? (isDark ? const Color(0xFF3B1219) : const Color(0xFFFEE2E2))
        : (isDark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7));
    final textColor = isExpired
        ? (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626))
        : (isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A));
    final label = isExpired
        ? l10n(context, 'lic.expiredBadge')
        : l10n(context, 'lic.activeBadge');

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
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(shape: BoxShape.circle, color: textColor),
          ),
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
