import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/notification_model.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/wallet/notification_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final lang = ref.read(languageProvider);
    final user = ref.read(authProvider).user;

    if (user == null) {
      if (mounted) context.push('/login');
      return;
    }

    final ct = user.customerType == 'Customer' ? '0' : '1';

    await ref
        .read(notificationProvider.notifier)
        .loadNotifications(user.id, ct, lang.isRTL);
  }

  Future<void> _refresh() async {
    final lang = ref.read(languageProvider);
    final user = ref.read(authProvider).user;

    if (user == null) return;

    final ct = user.customerType == 'Customer' ? '0' : '1';

    await ref
        .read(notificationProvider.notifier)
        .refresh(user.id, ct, lang.isRTL);
  }

  void _showNotifSheet(BuildContext ctx, NotificationModel n, int index) {
    if (!n.isRead) {
      _markRead(index);
    }

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NotifSheet(notification: n),
    );
  }

  Future<void> _markRead(int index) async {
    final user = ref.read(authProvider).user;

    if (user == null) return;

    final ct = user.customerType == 'Customer' ? '0' : '1';

    await ref
        .read(notificationProvider.notifier)
        .markAsRead(index, user.id, ct);
  }

  List<NotificationModel> _filtered(List<NotificationModel> all) {
    if (_selectedTab == 1) {
      return all.where((n) => !n.isRead).toList();
    }

    if (_selectedTab == 2) {
      return all.where((n) => n.isRead).toList();
    }

    return all;
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final t = ref.read(languageProvider.notifier);
    final nState = ref.watch(notificationProvider);

    final isAr = lang.isRTL;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final total = nState.notifications.length;

    final unread = nState.notifications.fold<int>(
      0,
      (sum, n) => sum + (n.isRead ? 0 : 1),
    );

    final read = total - unread;
    final filtered = _filtered(nState.notifications);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('notifications.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('notifications.govNotification'),
              icon: Icons.notifications_active_rounded,
              isArabic: isAr,
              bottomWaveColor: scheme.surface,
              onBack: () {
                context.canPop() ? context.pop() : context.go('/');
              },
              onLanguageTap: () async {
                await showLanguagePicker(context, ref);
                if (mounted) _load();
              },
            ),

            // Segmented tabs
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark
                      ? scheme.surfaceContainerHigh
                      : scheme.surfaceContainerHighest.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(
                      alpha: isDark ? .15 : .25,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    _tabItem(
                      0,
                      t.t('notifications.total'),
                      total,
                      scheme,
                      isDark,
                    ),
                    _tabItem(
                      1,
                      t.t('notifications.unread'),
                      unread,
                      scheme,
                      isDark,
                    ),
                    _tabItem(
                      2,
                      t.t('notifications.read'),
                      read,
                      scheme,
                      isDark,
                    ),
                  ],
                ),
              ),
            ),

            // Notification list
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final Widget scrollable;
                  if (nState.loading) {
                    scrollable = _refreshableState(
                      _buildLoading(t, scheme),
                      constraints.maxHeight,
                    );
                  } else if (nState.error != null && filtered.isEmpty) {
                    scrollable = _refreshableState(
                      _buildError(t, scheme),
                      constraints.maxHeight,
                    );
                  } else if (filtered.isEmpty) {
                    scrollable = _refreshableState(
                      _buildEmpty(t, scheme),
                      constraints.maxHeight,
                    );
                  } else {
                    final hasRefreshError = nState.error != null;
                    scrollable = ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      itemCount: filtered.length + (hasRefreshError ? 1 : 0),
                      itemBuilder: (ctx, i) {
                        if (hasRefreshError && i == 0) {
                          return _buildRefreshError(t, scheme, isDark);
                        }

                        final itemIndex = i - (hasRefreshError ? 1 : 0);
                        final n = filtered[itemIndex];
                        final origIndex = nState.notifications.indexOf(n);

                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: itemIndex < filtered.length - 1 ? 12 : 0,
                          ),
                          child: _notifCard(
                            n,
                            origIndex,
                            scheme,
                            isAr,
                            isDark,
                            t,
                          ),
                        );
                      },
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _refresh,
                    color: kGradMiddle,
                    child: scrollable,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TAB ITEM
  // ============================================================

  Widget _tabItem(
    int index,
    String label,
    int count,
    ColorScheme scheme,
    bool isDark,
  ) {
    final selected = _selectedTab == index;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected
                ? isDark
                      ? const Color(0xFF304451)
                      : Colors.white
                : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected && !isDark
                ? [
                    BoxShadow(
                      color: const Color(0xFF152C40).withValues(alpha: .07),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? (isDark
                              ? const Color(0xFF64C7DC)
                              : const Color(0xFF087E9B))
                        : scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? (isDark
                              ? const Color(0xFF64C7DC).withValues(alpha: .15)
                              : const Color(0xFF087E9B).withValues(alpha: .10))
                        : isDark
                        ? scheme.surfaceContainerHighest
                        : scheme.surfaceContainerHigh.withValues(alpha: .6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? (isDark
                                ? const Color(0xFF64C7DC)
                                : const Color(0xFF087E9B))
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // NOTIFICATION CARD
  // ============================================================

  Widget _notifCard(
    NotificationModel n,
    int index,
    ColorScheme scheme,
    bool isAr,
    bool isDark,
    LanguageNotifier t,
  ) {
    final message = (n.message as String?) ?? '';
    final hasRef = (n.refNo as String?)?.isNotEmpty == true;

    // Light and dark color palettes
    final Color cardBg;
    final Color cardBorder;
    final Color accentColor;
    final Color iconBg;
    final Color messageColor;
    final Color metadataColor;

    if (n.isRead) {
      // READ NOTIFICATION
      cardBg = isDark ? const Color(0xFF202B36) : Colors.white;

      cardBorder = isDark ? const Color(0xFF354452) : const Color(0xFFE6ECF2);

      accentColor = isDark ? const Color(0xFFB0BEC9) : const Color(0xFF64748B);

      iconBg = isDark ? const Color(0xFF303E4B) : const Color(0xFFF0F4F8);

      messageColor = isDark ? const Color(0xFFBAC6D0) : const Color(0xFF526477);

      metadataColor = isDark
          ? const Color(0xFF9AAAB8)
          : const Color(0xFF718096);
    } else {
      // UNREAD NOTIFICATION
      cardBg = isDark ? const Color(0xFF1D3440) : const Color(0xFFF0F8FC);

      cardBorder = isDark ? const Color(0xFF315A6A) : const Color(0xFFB9DCEB);

      accentColor = isDark ? const Color(0xFF64C7DC) : const Color(0xFF087E9B);

      iconBg = isDark ? const Color(0xFF285264) : const Color(0xFF087E9B);

      messageColor = isDark ? const Color(0xFFD0DCE3) : const Color(0xFF40596B);

      metadataColor = isDark
          ? const Color(0xFF9CB8C5)
          : const Color(0xFF58798B);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showNotifSheet(context, n, index),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cardBorder, width: n.isRead ? 1 : 1.3),
            boxShadow: [
              if (!isDark)
                BoxShadow(
                  color: n.isRead
                      ? const Color(0xFF152C40).withValues(alpha: .035)
                      : const Color(0xFF087E9B).withValues(alpha: .075),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Notification icon
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: n.isRead
                          ? null
                          : LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isDark
                                  ? const [Color(0xFF327D91), Color(0xFF24576C)]
                                  : const [
                                      Color(0xFF159AB5),
                                      Color(0xFF087E9B),
                                    ],
                            ),
                      color: n.isRead ? iconBg : null,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      n.isRead
                          ? Icons.notifications_none_rounded
                          : Icons.notifications_active_rounded,
                      color: n.isRead ? accentColor : Colors.white,
                      size: 22,
                    ),
                  ),

                  // Unread indicator
                  if (!n.isRead)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E),
                          shape: BoxShape.circle,
                          border: Border.all(color: cardBg, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF22C55E)
                                  .withValues(alpha: .25),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(width: 12),

              // Notification content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title and time
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.t('notifications.govNotification'),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: n.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                              color: accentColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _timeAgo(n.messageDate, t),
                          style: TextStyle(
                            fontSize: 10,
                            color: metadataColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),

                    // Message
                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: messageColor,
                        height: 1.5,
                        fontWeight: n.isRead
                            ? FontWeight.w400
                            : FontWeight.w500,
                      ),
                    ),

                    // Date and reference
                    if (hasRef || n.messageDate != null) ...[
                      const SizedBox(height: 11),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (n.messageDate != null)
                            _metaChip(
                              icon: Icons.calendar_today_rounded,
                              text: _fmtDate(n.messageDate),
                              bgColor: isDark
                                  ? const Color(0xFF2B3B48)
                                  : const Color(0xFFEAF0F5),
                              contentColor: metadataColor,
                            ),
                          if (hasRef)
                            _metaChip(
                              icon: Icons.tag_rounded,
                              text: n.refNo ?? '',
                              bgColor: accentColor.withValues(
                                alpha: isDark ? .14 : .09,
                              ),
                              contentColor: accentColor,
                              borderColor: accentColor.withValues(
                                alpha: isDark ? .25 : .18,
                              ),
                            ),
                          Icon(
                            isAr
                                ? Icons.chevron_left_rounded
                                : Icons.chevron_right_rounded,
                            color: metadataColor.withValues(alpha: .65),
                            size: 18,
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
    );
  }

  // ============================================================
  // METADATA CHIP
  // ============================================================

  Widget _metaChip({
    required IconData icon,
    required String text,
    required Color bgColor,
    required Color contentColor,
    Color? borderColor,
  }) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 170),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(7),
        border: borderColor != null ? Border.all(color: borderColor) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: contentColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: contentColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DATE HELPERS
  // ============================================================

  String _timeAgo(DateTime dt, LanguageNotifier t) {
    final diff = DateTime.now().difference(dt);

    if (diff.inMinutes < 1) {
      return t.t('notifications.justNow');
    }

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m';
    }

    if (diff.inHours < 24) {
      return '${diff.inHours}h';
    }

    if (diff.inDays < 7) {
      return '${diff.inDays}d';
    }

    return _fmtDate(dt);
  }

  String _fmtDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${dt.day.toString().padLeft(2, '0')} '
        '${months[dt.month - 1]} ${dt.year}';
  }

  // ============================================================
  // LOADING STATE
  // ============================================================

  Widget _buildLoading(LanguageNotifier t, ColorScheme scheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradMiddle.withValues(alpha: .08),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(
                color: kGradMiddle,
                strokeWidth: 2.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.t('notifications.loading'),
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _refreshableState(Widget child, double height) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [SizedBox(height: height, child: child)],
    );
  }

  Widget _buildError(LanguageNotifier t, ColorScheme scheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_rounded, size: 44, color: scheme.error),
            const SizedBox(height: 14),
            Text(
              t.t('common.errorLoadingData'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(t.t('common.retry')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRefreshError(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: isDark ? .35 : .65),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: scheme.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t.t('common.errorLoadingData'),
              style: TextStyle(
                color: scheme.onErrorContainer,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: _refresh, child: Text(t.t('common.retry'))),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmpty(LanguageNotifier t, ColorScheme scheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGradMiddle.withValues(alpha: .08),
              ),
              child: const Icon(
                Icons.notifications_off_rounded,
                size: 38,
                color: kGradMiddle,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _selectedTab == 1
                  ? t.t('notifications.noUnread')
                  : _selectedTab == 2
                  ? t.t('notifications.noRead')
                  : t.t('notifications.noNotifications'),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                t.t('notifications.notificationsAppearHere'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// NOTIFICATION DETAIL BOTTOM SHEET
// ============================================================

class _NotifSheet extends ConsumerWidget {
  final NotificationModel notification;

  const _NotifSheet({required this.notification});

  String _fmt(DateTime? dt) {
    if (dt == null) return '';

    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${dt.day.toString().padLeft(2, '0')} '
        '${months[dt.month - 1]} ${dt.year}  '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.read(languageProvider.notifier);
    final isAr = ref.watch(languageProvider).isRTL;

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final message = (notification.message as String?) ?? '';
    final refNo = (notification.refNo as String?) ?? '';
    final date = _fmt(notification.messageDate);

    final Color detailBg = isDark
        ? const Color(0xFF202B36)
        : const Color(0xFFF5F8FB);

    final Color detailBorder = isDark
        ? const Color(0xFF354452)
        : const Color(0xFFE4EBF1);

    final Color detailText = scheme.onSurface;

    final Color accentColor = isDark
        ? const Color(0xFF64C7DC)
        : const Color(0xFF087E9B);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: .2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sheet handle
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant.withValues(alpha: .5),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),

            // Scrollable content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header banner
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [kGradStart, kGradMiddle, kGradEnd],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.notifications_active_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.t('notifications.govNotification'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  t.t('notifications.municipality'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: .75),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: notification.isRead
                                  ? const Color(0xFF059669)
                                        .withValues(alpha: .22)
                                  : Colors.white.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: notification.isRead
                                    ? const Color(0xFF4ADE80)
                                          .withValues(alpha: .4)
                                    : Colors.white.withValues(alpha: .25),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: notification.isRead
                                        ? const Color(0xFF4ADE80)
                                        : Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  notification.isRead
                                      ? t.t('notifications.read')
                                      : t.t('notifications.unread'),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: notification.isRead
                                        ? const Color(0xFF4ADE80)
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Metadata row
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(
                              alpha: isDark ? .14 : .08,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: accentColor.withValues(
                                alpha: isDark ? .25 : .15,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.account_balance_rounded,
                                size: 12,
                                color: accentColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'GOV',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: accentColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (date.isNotEmpty)
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: detailBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: detailBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      date,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Notification message
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: detailBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: detailBorder),
                      ),
                      child: Text(
                        message,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.7,
                          color: detailText,
                        ),
                      ),
                    ),

                    // Reference number
                    if (refNo.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(
                            alpha: isDark ? .10 : .05,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: accentColor.withValues(
                              alpha: isDark ? .22 : .15,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.tag_rounded,
                                size: 15,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              t.t('notifications.refNo'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                refNo,
                                textAlign: isAr
                                    ? TextAlign.start
                                    : TextAlign.end,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: accentColor,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),

            // Close button
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                MediaQuery.of(context).padding.bottom + 14,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.pop(context),
                  child: Ink(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [kGradStart, kGradMiddle],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: kGradStart.withValues(alpha: .25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          t.t('notifications.close'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
