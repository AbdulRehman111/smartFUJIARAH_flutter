import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

// ─────────────────────────────────────────────────────────────
// COLORS
// ─────────────────────────────────────────────────────────────
const _govNavy = Color(0xFF0C2340);
const _govNavyLight = Color(0xFF163A5F);
const _govGoldDark = Color(0xFFB8860B);
const _govGoldLight = Color(0xFFD4A520);

// ─────────────────────────────────────────────────────────────
// HEADER
// ─────────────────────────────────────────────────────────────
Widget buildHeader(
  BuildContext context,
  WidgetRef ref,
  LanguageNotifier languageNotifier,
  bool isArabic,
  bool isDark,
  Color scaffoldBg,
  VoidCallback? onBack,
  int recordCount,
) {
  return Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [_govNavy, kGradStart, kGradMiddle],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    child: SafeArea(
      bottom: false,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Pattern overlay
          Positioned.fill(child: CustomPaint(painter: _HeaderPatternPainter())),
          // Decorative circle
          Positioned(
            top: -40,
            right: isArabic ? null : -50,
            left: isArabic ? -50 : null,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.04),
                  width: 30,
                ),
              ),
            ),
          ),
          Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    _headerBtn(
                      icon: isArabic
                          ? Icons.arrow_forward_rounded
                          : Icons.arrow_back_rounded,
                      onTap: onBack ?? () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    _headerBtn(
                      icon: Icons.language_rounded,
                      onTap: () => showLanguagePicker(context, ref),
                    ),
                  ],
                ),
              ),

              // Title section
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Official badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  _govGoldDark.withValues(alpha: 0.25),
                                  _govGoldLight.withValues(alpha: 0.15),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _govGoldLight.withValues(alpha: 0.40),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shield_rounded,
                                  color: _govGoldLight,
                                  size: 11,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  languageNotifier.t('land.officialRegistry'),
                                  style: TextStyle(
                                    color: _govGoldLight,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            languageNotifier.t('land.title'),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1.1,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            languageNotifier.t('land.emirateMunicipality'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.60),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Record count badge
                    Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _govGoldLight.withValues(alpha: 0.25),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                recordCount > 0 ? '$recordCount' : '—',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: _govGoldLight,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                languageNotifier.t('land.records'),
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.60),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              // Curved bottom edge
              Container(
                height: 24,
                decoration: BoxDecoration(
                  color: scaffoldBg,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(26),
                    topRight: Radius.circular(26),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _HeaderPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.02)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    for (double y = 0; y < size.height; y += 20) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Widget _headerBtn({required IconData icon, required VoidCallback onTap}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    ),
  );
}

// ─────────────────────────────────────────────────────────────
// CARD
// ─────────────────────────────────────────────────────────────
Widget buildCard(
  dynamic item,
  int index,
  int totalCount,
  bool isArabic,
  bool isDark,
  LanguageNotifier languageNotifier,
  Set<int> downloadingItems,
  void Function(String url, int index) onDownload,
) {
  final cardBg = isDark ? const Color(0xFF141D30) : Colors.white;
  final borderClr = isDark
      ? Colors.white.withValues(alpha: 0.08)
      : const Color(0xFFDDE3EC);
  final primaryText = isDark
      ? const Color(0xFFF1F5F9)
      : const Color(0xFF0C2340);
  final subText = isDark
      ? Colors.white.withValues(alpha: 0.45)
      : const Color(0xFF64748B);
  final dividerClr = isDark
      ? Colors.white.withValues(alpha: 0.06)
      : const Color(0xFFF1F3F7);

  String issueDate = '—';
  try {
    issueDate = DateFormat('dd MMM yyyy')
        .format(DateTime.parse(item['IssuedOn']));
  } catch (_) {}

  final status = item['CurrentStatus'] ?? '';
  final statusColor = getStatusColor(status);
  final landType = item['LandType'] ?? '';
  final docNumber = item['DocumentNumber'] ?? item['DeedNumber'] ?? '';
  final recordNumber = index + 1;

  return Container(
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: borderClr),
      boxShadow: [
        BoxShadow(
          color: _govNavy.withValues(alpha: isDark ? 0.20 : 0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: _govNavy.withValues(alpha: isDark ? 0.10 : 0.03),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ],
    ),
    child: Column(
      children: [
        // ── Card header ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      _govNavy.withValues(alpha: 0.50),
                      _govNavyLight.withValues(alpha: 0.30),
                    ]
                  : [
                      _govNavy.withValues(alpha: 0.06),
                      kGradStart.withValues(alpha: 0.04),
                    ],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(19),
              topRight: Radius.circular(19),
            ),
            border: Border(bottom: BorderSide(color: borderClr)),
          ),
          child: Row(
            children: [
              // Record number badge
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [kGradStart, kGradMiddle],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: kGradStart.withValues(alpha: 0.30),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '$recordNumber',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      landType,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (docNumber.isNotEmpty) ...[
                          Icon(
                            Icons.description_outlined,
                            size: 11,
                            color: subText,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            languageNotifier
                                .t('land.docNumber')
                                .replaceAll('{number}', docNumber),
                            style: TextStyle(
                              fontSize: 10.5,
                              color: subText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          languageNotifier
                              .t('land.of')
                              .replaceAll('{current}', '$recordNumber')
                              .replaceAll('{total}', '$totalCount'),
                          style: TextStyle(
                            fontSize: 10,
                            color: subText.withValues(
                              alpha: isDark ? 0.6 : 0.7,
                            ),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (status.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: isDark ? 0.20 : 0.10),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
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
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // ── Card body ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            children: [
              // Location row
              _propertyRow(
                icon: Icons.location_on_rounded,
                label: languageNotifier.t('land.location'),
                value: item['Location'] ?? '—',
                primaryText: primaryText,
                subText: subText,
                isDark: isDark,
              ),

              const SizedBox(height: 10),
              Container(height: 1, color: dividerClr),
              const SizedBox(height: 10),

              // Block & Plot grid
              Row(
                children: [
                  Expanded(
                    child: _propertyTile(
                      icon: Icons.apartment_rounded,
                      label: languageNotifier.t('land.block'),
                      value: item['Block'] ?? '—',
                      primaryText: primaryText,
                      subText: subText,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _propertyTile(
                      icon: Icons.grid_view_rounded,
                      label: languageNotifier.t('land.plot'),
                      value: item['Plot'] ?? '—',
                      primaryText: primaryText,
                      subText: subText,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),

              // Area & Usage (if available)
              if (item['Area'] != null || item['Usage'] != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (item['Area'] != null)
                      Expanded(
                        child: _propertyTile(
                          icon: Icons.square_foot_rounded,
                          label: languageNotifier.t('land.area'),
                          value:
                              '${item['Area']} ${languageNotifier.t('land.sqFt')}',
                          primaryText: primaryText,
                          subText: subText,
                          isDark: isDark,
                        ),
                      ),
                    if (item['Area'] != null && item['Usage'] != null)
                      const SizedBox(width: 10),
                    if (item['Usage'] != null)
                      Expanded(
                        child: _propertyTile(
                          icon: Icons.category_rounded,
                          label: languageNotifier.t('land.usage'),
                          value: item['Usage'] ?? '—',
                          primaryText: primaryText,
                          subText: subText,
                          isDark: isDark,
                        ),
                      ),
                  ],
                ),
              ],

              const SizedBox(height: 12),
              Container(height: 1, color: dividerClr),
              const SizedBox(height: 10),

              // Issue date & download footer
              Row(
                children: [
                  Icon(Icons.event_rounded, size: 13, color: subText),
                  const SizedBox(width: 6),
                  Text(
                    languageNotifier.t('land.issued'),
                    style: TextStyle(
                      fontSize: 11,
                      color: subText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    issueDate,
                    style: TextStyle(
                      fontSize: 11,
                      color: primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (item['siteplanPath'] != null)
                    downloadingItems.contains(index)
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              strokeCap: StrokeCap.round,
                              color: kGradStart,
                            ),
                          )
                        : InkWell(
                            onTap: () {
                              final originalFilePath =
                                  item['BasePath'] +
                                  item['siteplanPath'] +
                                  item['siteplanName'];
                              onDownload(originalFilePath, index);
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [kGradStart, kGradMiddle],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: kGradStart.withValues(alpha: 0.25),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.download_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    languageNotifier.t('myland.sitePlan'),
                                    style: const TextStyle(
                                      fontSize: 11,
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
            ],
          ),
        ),
      ],
    ),
  );
}

// Full-width property row
Widget _propertyRow({
  required IconData icon,
  required String label,
  required String value,
  required Color primaryText,
  required Color subText,
  required bool isDark,
}) {
  return Row(
    children: [
      Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: kGradStart.withValues(alpha: isDark ? 0.14 : 0.08),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 15, color: isDark ? kGradMiddle : kGradStart),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: subText,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: primaryText,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ],
        ),
      ),
    ],
  );
}

// Compact property tile for grid
Widget _propertyTile({
  required IconData icon,
  required String label,
  required String value,
  required Color primaryText,
  required Color subText,
  required bool isDark,
}) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: isDark
          ? Colors.white.withValues(alpha: 0.04)
          : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFEDF0F5),
      ),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: kGradStart.withValues(alpha: isDark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 13, color: isDark ? kGradMiddle : kGradStart),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: subText,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: primaryText,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Color getStatusColor(String status) {
  final s = status.toLowerCase();
  if (s.contains('approved') || s.contains('active')) {
    return const Color(0xFF15803D);
  }
  if (s.contains('pending') || s.contains('processing')) {
    return const Color(0xFFF59E0B);
  }
  if (s.contains('rejected') || s.contains('expired')) {
    return const Color(0xFFB91C1C);
  }
  return kGradStart;
}

// ─────────────────────────────────────────────────────────────
// SHIMMER
// ─────────────────────────────────────────────────────────────
Widget buildShimmer(bool isDark) {
  final shimmerBase = isDark
      ? const Color(0xFF141D30)
      : const Color(0xFFE8ECF2);
  final shimmerHighlight = isDark
      ? const Color(0xFF1E2A42)
      : const Color(0xFFF5F7FA);

  return ListView.builder(
    itemCount: 4,
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
    itemBuilder: (_, index) => TweenAnimationBuilder(
      duration: Duration(milliseconds: 600 + (index * 150)),
      tween: Tween(begin: 0.3, end: 1.0),
      builder: (context, value, child) => Opacity(opacity: value, child: child),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: shimmerBase,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : const Color(0xFFDDE3EC),
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 56,
              decoration: BoxDecoration(
                color: shimmerHighlight,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(19),
                  topRight: Radius.circular(19),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _shimmerLine(shimmerHighlight, double.infinity, 14),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _shimmerBox(shimmerHighlight, 56)),
                      const SizedBox(width: 10),
                      Expanded(child: _shimmerBox(shimmerHighlight, 56)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _shimmerLine(shimmerHighlight, double.infinity, 10),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _shimmerLine(Color color, double width, double height) {
  return Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(8),
    ),
  );
}

Widget _shimmerBox(Color color, double height) {
  return Container(
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
  );
}
