import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:url_launcher/url_launcher.dart';

class TawasulScreen extends ConsumerStatefulWidget {
  const TawasulScreen({super.key});

  @override
  ConsumerState<TawasulScreen> createState() => _TawasulScreenState();
}

class _TawasulScreenState extends ConsumerState<TawasulScreen> {
  bool _showPlanningSections = false;

  bool get _isAr => ref.read(languageProvider).isRTL;

  DateTime get _uaeNow => DateTime.now().toUtc().add(const Duration(hours: 4));

  static final List<_TawasulService> _departments = [
    _TawasulService(
      title: 'Land and Property Management Department',
      titleAr: 'إدارة الأراضي والأملاك',
      timeLabel: '10:00 AM - 12:00 PM',
      startHour: 10,
      endHour: 12,
      zoomUrl: 'https://us06web.zoom.us/j/9712227001',
      unavailableMessage: 'Land Service time is from 10:00am to 12:00 noon',
      unavailableMessageAr: 'وقت خدمة الأراضي من 10:00 صباحاً إلى 12:00 ظهراً',
      icon: Icons.landscape_rounded,
    ),
    _TawasulService(
      title: 'Engineering and Planning Department',
      titleAr: 'إدارة الهندسة والتخطيط',
      timeLabel: '09:00 AM - 03:00 PM',
      icon: Icons.architecture_rounded,
      opensPlanningSections: true,
    ),
    _TawasulService(
      title: 'Commercial Licensing Section',
      titleAr: 'قسم الرخص التجارية',
      timeLabel: '09:00 AM - 10:00 AM',
      startHour: 9,
      endHour: 10,
      zoomUrl: 'https://us06web.zoom.us/j/9712227003',
      unavailableMessage: 'License Service time is from 09:00am to 10:00am',
      unavailableMessageAr: 'وقت خدمة الرخص من 09:00 صباحاً إلى 10:00 صباحاً',
      icon: Icons.workspace_premium_rounded,
    ),
    _TawasulService(
      title: 'Customer Happiness Center',
      titleAr: 'مركز سعادة المتعاملين',
      timeLabel: '10:00 AM - 12:00 PM',
      dayLabel: 'Wed & Fri',
      dayLabelAr: 'الأربعاء والجمعة',
      startHour: 10,
      endHour: 12,
      allowedWeekdays: {DateTime.wednesday, DateTime.friday},
      zoomUrl: 'https://us06web.zoom.us/j/9712227005',
      unavailableMessage: 'Customer Service time is from 10:00am to 12:00pm on Wednesday and Friday only',
      unavailableMessageAr: 'وقت خدمة مركز سعادة المتعاملين من 10:00 صباحاً إلى 12:00 ظهراً يومي الأربعاء والجمعة فقط',
      icon: Icons.support_agent_rounded,
    ),
  ];

  static final List<_TawasulService> _planningSections = [
    _TawasulService(
      title: 'Project Management Section',
      titleAr: 'قسم إدارة المشاريع',
      timeLabel: '09:00 AM - 10:00 AM',
      startHour: 9,
      endHour: 10,
      zoomUrl: 'https://us06web.zoom.us/j/9712227002',
      unavailableMessage: 'Time is from 09:00am to 10:00am',
      unavailableMessageAr: 'الوقت من 09:00 صباحاً إلى 10:00 صباحاً',
      icon: Icons.assignment_turned_in_rounded,
    ),
    _TawasulService(
      title: 'Planning Section',
      titleAr: 'قسم التخطيط',
      timeLabel: '10:00 AM - 11:00 AM',
      startHour: 10,
      endHour: 11,
      zoomUrl: 'https://us06web.zoom.us/j/9712227002',
      unavailableMessage: 'Time is from 10:00am to 11:00am',
      unavailableMessageAr: 'الوقت من 10:00 صباحاً إلى 11:00 صباحاً',
      icon: Icons.map_rounded,
    ),
    _TawasulService(
      title: 'Construction Materials Research Lab',
      titleAr: 'قسم مختبر أبحاث مواد البناء',
      timeLabel: '12:00 PM - 01:00 PM',
      startHour: 12,
      endHour: 13,
      zoomUrl: 'https://us06web.zoom.us/j/9712227002',
      unavailableMessage: 'Time is from 12:00pm to 01:00pm',
      unavailableMessageAr: 'الوقت من 12:00 ظهراً إلى 01:00 مساءً',
      icon: Icons.science_rounded,
    ),
    _TawasulService(
      title: 'Building Section',
      titleAr: 'قسم المباني',
      timeLabel: '01:00 PM - 02:00 PM',
      startHour: 13,
      endHour: 14,
      zoomUrl: 'https://us06web.zoom.us/j/9712227002',
      unavailableMessage: 'Time is from 01:00pm to 02:00pm',
      unavailableMessageAr: 'الوقت من 01:00 مساءً إلى 02:00 مساءً',
      icon: Icons.apartment_rounded,
    ),
    _TawasulService(
      title: 'Technical Services Section',
      titleAr: 'قسم الخدمات الفنية',
      timeLabel: '02:00 PM - 03:00 PM',
      startHour: 14,
      endHour: 15,
      zoomUrl: 'https://us06web.zoom.us/j/9712227002',
      unavailableMessage: 'Time is from 02:00pm to 03:00pm',
      unavailableMessageAr: 'الوقت من 02:00 مساءً إلى 03:00 مساءً',
      icon: Icons.engineering_rounded,
    ),
  ];

  Future<void> _handleServiceTap(_TawasulService service) async {
    final t = ref.read(languageProvider.notifier);

    if (service.opensPlanningSections) {
      setState(() => _showPlanningSections = true);
      return;
    }

    if (!service.isAvailable(_uaeNow)) {
      _showSnack(
        _isAr ? service.unavailableMessageAr : service.unavailableMessage,
      );
      return;
    }

    final url = service.zoomUrl;
    if (url == null || url.isEmpty) return;

    final uri = Uri.parse(url);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _showSnack(t.t('tawasul.cannotOpenLink'));
    }
  }

  String _getWeekdayName(DateTime now) {
    const en = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const ar = [
      '',
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    return _isAr ? ar[now.weekday] : en[now.weekday];
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.info_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade600 : kGradMiddle,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _handleBack() {
    if (_showPlanningSections) {
      setState(() => _showPlanningSections = false);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(languageProvider.notifier);
    final services = _showPlanningSections ? _planningSections : _departments;
    final uaeNow = _uaeNow;

    final timeStr =
        '${uaeNow.hour.toString().padLeft(2, '0')}:${uaeNow.minute.toString().padLeft(2, '0')}';
    final dayName = _getWeekdayName(uaeNow);

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: _showPlanningSections
                  ? t.t('tawasul.engineeringTitle')
                  : t.t('tawasul.title'),
              subtitle: t.t('tawasul.subtitle'),
              category: t.t('tawasul.category'),
              icon: _showPlanningSections
                  ? Icons.architecture_rounded
                  : Icons.videocam_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack: _handleBack,
            ),

            // Status bar
            _buildStatusBar(t, scheme, isDark, services, timeStr, dayName),

            // Info/back banner
            if (!_showPlanningSections)
              _buildInfoBanner(t, scheme, isDark)
            else
              _buildBackBanner(t, scheme, isDark, services.length),

            // Service cards
            Expanded(
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                itemCount: services.length,
                itemBuilder: (context, index) {
                  final service = services[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildServiceCard(
                      service: service,
                      index: index + 1,
                      isAvailable: service.isAvailable(uaeNow),
                      t: t,
                      scheme: scheme,
                      isDark: isDark,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── STATUS BAR ───────────────────────────────────────────
  Widget _buildStatusBar(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    List<_TawasulService> services,
    String timeStr,
    String dayName,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
      ),
      child: Row(
        children: [
          // Clock chip
          _statusChip(
            icon: Icons.access_time_rounded,
            label: '$timeStr • $dayName',
            color: kGradMiddle,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          // Department count
          _statusChip(
            icon: Icons.account_balance_rounded,
            label: '${services.length} ${t.t('tawasul.departments')}',
            color: scheme.onSurfaceVariant,
            scheme: scheme,
            isDark: isDark,
            isNeutral: true,
          ),
          const Spacer(),
          // Zoom badge
          _statusChip(
            icon: Icons.videocam_rounded,
            label: 'Zoom',
            color: const Color(0xFF2D8CFF),
            scheme: scheme,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _statusChip({
    required IconData icon,
    required String label,
    required Color color,
    required ColorScheme scheme,
    required bool isDark,
    bool isNeutral = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isNeutral
            ? scheme.surfaceContainerHighest.withValues(alpha: isDark ? .3 : .5)
            : color.withValues(alpha: isDark ? .12 : .08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: isNeutral ? scheme.onSurfaceVariant : color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: isNeutral ? scheme.onSurfaceVariant : color,
            ),
          ),
        ],
      ),
    );
  }

  // ─── INFO BANNER ──────────────────────────────────────────
  Widget _buildInfoBanner(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: kGradMiddle.withValues(alpha: isDark ? .08 : .04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: kGradMiddle.withValues(alpha: isDark ? .15 : .1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              size: 14,
              color: kGradMiddle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.t('tawasul.instruction'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── BACK BANNER ──────────────────────────────────────────
  Widget _buildBackBanner(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    int count,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: InkWell(
        onTap: () => setState(() => _showPlanningSections = false),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                _isAr ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                size: 14,
                color: kGradMiddle,
              ),
              const SizedBox(width: 6),
              Text(
                t.t('tawasul.backToDepartments'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: kGradMiddle,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count ${t.t('tawasul.subSections')}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: kGradMiddle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── SERVICE CARD ─────────────────────────────────────────
  Widget _buildServiceCard({
    required _TawasulService service,
    required int index,
    required bool isAvailable,
    required LanguageNotifier t,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    final Color statusColor;
    final String statusText;
    final IconData actionIcon;

    if (service.opensPlanningSections) {
      statusColor = kGradMiddle;
      statusText = t.t('tawasul.viewSections');
      actionIcon = Icons.account_tree_rounded;
    } else if (isAvailable) {
      statusColor = const Color(0xFF059669);
      statusText = t.t('tawasul.availableNow');
      actionIcon = Icons.videocam_rounded;
    } else {
      statusColor = const Color(0xFFDC2626);
      statusText = t.t('tawasul.outsideHours');
      actionIcon = Icons.schedule_rounded;
    }

    return InkWell(
      onTap: () => _handleServiceTap(service),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Status accent bar
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.only(
                    topLeft: _isAr ? Radius.zero : const Radius.circular(16),
                    bottomLeft: _isAr ? Radius.zero : const Radius.circular(16),
                    topRight: _isAr ? const Radius.circular(16) : Radius.zero,
                    bottomRight: _isAr
                        ? const Radius.circular(16)
                        : Radius.zero,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      // Icon + number
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              ),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              service.icon,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$index',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),

                      // Title + chips
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isAr ? service.titleAr : service.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _buildChip(
                                  Icons.schedule_rounded,
                                  service.timeLabel,
                                  scheme,
                                  isDark,
                                ),
                                if (service.dayLabel != null)
                                  _buildChip(
                                    Icons.calendar_today_rounded,
                                    _isAr
                                        ? service.dayLabelAr!
                                        : service.dayLabel!,
                                    scheme,
                                    isDark,
                                  ),
                                // Status chip
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(
                                      alpha: isDark ? .15 : .08,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: statusColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        statusText,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: statusColor,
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
                      const SizedBox(width: 8),

                      // Action button
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient:
                              (service.opensPlanningSections || isAvailable)
                              ? const LinearGradient(
                                  colors: [kGradStart, kGradMiddle, kGradEnd],
                                )
                              : null,
                          color: (service.opensPlanningSections || isAvailable)
                              ? null
                              : scheme.surfaceContainerHighest.withValues(
                                  alpha: isDark ? .3 : .5,
                                ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          actionIcon,
                          size: 18,
                          color: (service.opensPlanningSections || isAvailable)
                              ? Colors.white
                              : scheme.onSurfaceVariant,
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

  Widget _buildChip(
    IconData icon,
    String label,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(
          alpha: isDark ? .3 : .5,
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: scheme.onSurfaceVariant),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SERVICE MODEL ──────────────────────────────────────────
class _TawasulService {
  final String title;
  final String titleAr;
  final String timeLabel;
  final String? dayLabel;
  final String? dayLabelAr;
  final int? startHour;
  final int? endHour;
  final Set<int>? allowedWeekdays;
  final String? zoomUrl;
  final String unavailableMessage;
  final String unavailableMessageAr;
  final IconData icon;
  final bool opensPlanningSections;

  const _TawasulService({
    required this.title,
    required this.titleAr,
    required this.timeLabel,
    required this.icon,
    this.dayLabel,
    this.dayLabelAr,
    this.startHour,
    this.endHour,
    this.allowedWeekdays,
    this.zoomUrl,
    this.unavailableMessage = '',
    this.unavailableMessageAr = '',
    this.opensPlanningSections = false,
  });

  bool isAvailable(DateTime now) {
    if (opensPlanningSections) return true;
    final start = startHour;
    final end = endHour;
    if (start == null || end == null) return false;
    if (allowedWeekdays != null && !allowedWeekdays!.contains(now.weekday)) {
      return false;
    }
    return now.hour >= start && now.hour < end;
  }
}
