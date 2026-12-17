import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';
import 'package:smartfujairah/models/b_tenancy_list_model.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/wallet/licensing_rental_provider.dart';
import 'package:smartfujairah/widgets/common/empty_view.dart';
import 'package:smartfujairah/widgets/common/error_view.dart';

import 'package:smartfujairah/widgets/wallet/rental_tenancy_widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

// ignore: camel_case_types
class Rental_Tenancy_Screen extends ConsumerWidget {
  final String userId;
  final String customerType;

  const Rental_Tenancy_Screen({
    super.key,

    required this.userId,
    required this.customerType,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = ref.watch(languageProvider);
    final langN = ref.read(languageProvider.notifier);
    final isAr = lang.isRTL;
    final params = (custId: userId, custType: customerType);
    final async = ref.watch(rentalDetailsProvider(params));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF0F172A)
              : const Color(0xFFF1F5F9),
          body: Column(
            children: [
              RentalHeader(
                isAr: isAr,
                onBack: context.pop,
                onToggleLang: () => showLanguagePicker(context, ref),
                totalCount: async.valueOrNull?.length,
              ),
              Expanded(
                child: async.when(
                  loading: () => Center(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: 300,
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: headerPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  error: (e, _) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ErrorView(
                      isAr: isAr,
                      message: e.toString(),
                      onRetry: () => ref.refresh(rentalDetailsProvider(params)),
                      titleEn: 'Failed to Load Contracts',
                      titleAr: 'تعذّر تحميل العقود',
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: EmptyView(
                            isAr: isAr,
                            icon: Icons.assignment_outlined,
                            titleEn: 'No Tenancy Contracts',
                            titleAr: 'لا توجد عقود إيجار',
                            subtitleEn: 'No tenancy contracts are linked to your account.',
                            subtitleAr: 'لا توجد عقود إيجار مرتبطة بحسابك.',
                          ),
                        )
                      : _TenancyList(items: items, isAr: isAr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// List
// ─────────────────────────────────────────────────────────────
class _TenancyList extends StatelessWidget {
  final List<BTenancyList> items;
  final bool isAr;
  const _TenancyList({required this.items, required this.isAr});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
      physics: const BouncingScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, i) => FadeInUp(
        delay: Duration(milliseconds: i * 80),
        duration: const Duration(milliseconds: 420),
        child: _TenancyCard(item: items[i], isAr: isAr),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Card
// ─────────────────────────────────────────────────────────────
class _TenancyCard extends StatefulWidget {
  final BTenancyList item;
  final bool isAr;
  const _TenancyCard({required this.item, required this.isAr});

  @override
  State<_TenancyCard> createState() => _TenancyCardState();
}

class _TenancyCardState extends State<_TenancyCard>
    with SingleTickerProviderStateMixin {
  bool _downloading = false;
  String? _errorMsg;
  late AnimationController _shimmerCtrl;
  late Animation<double> _shimmerAnim;

  Color get _accentStart =>
      widget.item.isActive ? headerPrimary : const Color(0xFF374151);

  Color get _accentEnd =>
      widget.item.isActive ? headerSecondary : const Color(0xFF6B7280);

  List<Color> get _shimmerColors => widget.item.isActive
      ? [
          const Color(0xFF1E3A8A),
          const Color(0xFF2563EB),
          const Color(0xFF60A5FA),
          const Color(0xFF2563EB),
          const Color(0xFF1E3A8A),
        ]
      : [const Color(0xFF374151), const Color(0xFF4B5563)];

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

  Future<void> _download() async {
    final url = widget.item.filePath;
    if (url == null || url.isEmpty) return;
    final couldNotOpenMsg = l10n(context, 'lic.couldNotOpenFile');
    final failedToOpenMsg = l10n(context, 'rental.failedToOpen');
    setState(() {
      _downloading = true;
      _errorMsg = null;
    });
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        setState(() {
          _errorMsg = couldNotOpenMsg;
        });
      }
    } catch (e) {
      _showSnack(failedToOpenMsg, isError: true);
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = widget.isAr;
    final item = widget.item;
    final hasPdf = item.filePath != null && item.filePath!.isNotEmpty;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final notchColor = isDark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF1F5F9);
    final primaryText = isDark
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF0F172A);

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
                  colors: [_accentStart, _accentEnd],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),

            // Header row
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
                          color: _accentStart.withValues(alpha: 0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.assignment_rounded,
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
                          item.contractNo ?? '—',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: primaryText,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n(context, 'rental.contractNumber'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _accentStart.withValues(alpha: 0.60),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(isActive: item.isActive, isAr: isAr),
                ],
              ),
            ),

            // Dashed divider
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(
                children: [
                  InfoTileWide(
                    icon: Icons.confirmation_number_rounded,
                    labelEn: 'E-Service Number',
                    labelAr: 'رقم الخدمة الإلكترونية',
                    value: item.eServiceNo ?? '—',
                    isAr: isAr,
                    accentColor: _accentStart,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: InfoTile(
                          icon: Icons.calendar_today_rounded,
                          labelEn: 'Start Date',
                          labelAr: 'تاريخ البداية',
                          value: item.startDate ?? '—',
                          isAr: isAr,
                          accentColor: _accentStart,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InfoTile(
                          icon: Icons.event_rounded,
                          labelEn: 'End Date',
                          labelAr: 'تاريخ الانتهاء',
                          value: item.endDate ?? '—',
                          isAr: isAr,
                          accentColor: _accentStart,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Shimmer download button
            if (hasPdf)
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
                      onTap: _downloading ? null : _download,
                      child: _downloading
                          ? LoadingButton(isAr: isAr, accentColor: _accentStart)
                          : AnimatedBuilder(
                              animation: _shimmerAnim,
                              builder: (context, child) {
                                return Container(
                                  padding: const EdgeInsets.all(1.5),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: _shimmerColors,
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _accentStart.withValues(
                                          alpha: 0.35,
                                        ),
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
                                                alpha: 0.28,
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
                                    colors: [_accentStart, _accentEnd],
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
                                        Icons.picture_as_pdf_rounded,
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
                                            isAr
                                                ? 'تحميل العقد الرسمي'
                                                : 'Download Official Contract',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            isAr
                                                ? 'عقد إيجار رسمي · بلدية الفجيرة'
                                                : 'Official rental contract · FMC',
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
              )
            else
              const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
