import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/contact_us_model.dart';
import 'package:smartfujairah/providers/info/contact_us_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_sliver_header.dart';
import 'package:smartfujairah/widgets/loading_overlay.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactUsScreen extends ConsumerStatefulWidget {
  const ContactUsScreen({super.key});

  @override
  ConsumerState<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends ConsumerState<ContactUsScreen> {
  int? _expandedIndex;

  final _formKey = GlobalKey<FormState>();
  final _nameCtr = TextEditingController();
  final _emailCtr = TextEditingController();
  final _phoneCtr = TextEditingController();
  final _messageCtr = TextEditingController();

  String _selectedInquiryEn = 'Customer Service';
  bool _initialLoadDone = false;

  static const List<Map<String, String>> _inquiryTypes = [
    {'en': 'Customer Service', 'ar': 'خدمة العملاء'},
    {'en': 'Trade License', 'ar': 'الرخصة التجارية'},
    {'en': 'IT Section', 'ar': 'قسم تقنية المعلومات'},
  ];

  bool get _isAr => ref.read(languageProvider).isRTL;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _loadData());
  }

  Future<void> _loadData() async {
    final t = ref.read(languageProvider.notifier);

    LoadingOverlay.show(
      context,
      title: t.t('notifications.municipality'),
      subtitle: t.t('contactUs.loading'),
    );

    await ref.read(contactUsProvider.notifier).loadLocations();

    LoadingOverlay.dismiss();

    if (mounted) setState(() => _initialLoadDone = true);
  }

  @override
  void dispose() {
    _nameCtr.dispose();
    _emailCtr.dispose();
    _phoneCtr.dispose();
    _messageCtr.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    final t = ref.read(languageProvider.notifier);
    final isMyMaps = url.contains('google.com/maps/d/') || url.contains('mid=');

    if (isMyMaps) {
      context.push(
        '/webview',
        extra: {'pageUrl': url, 'pageTitle': t.t('contactUs.locationMap')},
      );
    } else {
      LoadingOverlay.show(
        context,
        title: t.t('notifications.municipality'),
        subtitle: t.t('contactUs.openingMap'),
      );
      try {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
        await Future.delayed(const Duration(milliseconds: 500));
        LoadingOverlay.dismiss();
      } catch (e) {
        LoadingOverlay.dismiss();
        if (mounted) _showSnack(t.t('contactUs.mapError'), isError: true);
      }
    }
  }

  Future<void> _launchPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _launchEmail(String email) async {
    final uri = Uri(scheme: 'mailto', path: email);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _submitContactForm() async {
    if (!_formKey.currentState!.validate()) return;

    final t = ref.read(languageProvider.notifier);
    final request = ContactUsRequest(
      name: _nameCtr.text.trim(),
      phoneNo: _phoneCtr.text.trim(),
      email: _emailCtr.text.trim(),
      message: _messageCtr.text.trim(),
      enquiryType: _selectedInquiryEn,
    );

    final success = await ref
        .read(contactFormProvider.notifier)
        .submit(request);
    if (!mounted) return;

    if (success) {
      final msg = ref.read(contactFormProvider).successMessage ?? '';
      _showSuccessSheet(
        t,
        msg.isNotEmpty ? msg : t.t('contactUs.successMessage'),
      );
      _nameCtr.clear();
      _emailCtr.clear();
      _phoneCtr.clear();
      _messageCtr.clear();
    } else {
      final error = ref.read(contactFormProvider).error ?? '';
      _showSnack(_getErrorMessage(error, t), isError: true);
    }
  }

  String _getErrorMessage(String error, LanguageNotifier t) {
    if (error.startsWith('status_')) {
      final code = error.replaceFirst('status_', '');
      return '${t.t('contactUs.submitFailed')} ($code)';
    }
    if (error == 'connection_error' || error == 'connection_timeout') {
      return t.t('contactUs.connectionError');
    }
    if (error == 'send_timeout' || error == 'receive_timeout') {
      return t.t('contactUs.timeoutError');
    }
    if (error == 'unexpected_error') return t.t('contactUs.unexpectedError');
    if (error.isNotEmpty) return error;
    return t.t('contactUs.submitFailed');
  }

  void _showSuccessSheet(LanguageNotifier t, String message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final isDark = Theme.of(ctx).brightness == Brightness.dark;

        return Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 28),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.green.withValues(alpha: isDark ? .15 : .08),
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 40,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                t.t('contactUs.successTitle'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 12,
                    color: scheme.onSurfaceVariant.withValues(alpha: .5),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    t.t('contactUs.responseTime'),
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant.withValues(alpha: .5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    t.t('contactUs.ok'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(languageProvider.notifier);
    final state = ref.watch(contactUsProvider);
    final formState = ref.watch(contactFormProvider);

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            ExecutiveSliverHeader(
              title: t.t('contactUs.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('contactUs.category'),
              icon: Icons.contact_phone_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack: () => context.pop(),
            ),
            if (!_initialLoadDone)
              const SliverFillRemaining(child: SizedBox.shrink())
            else if (state.error != null && state.locations.isEmpty)
              SliverFillRemaining(child: _buildError(t, scheme, isDark))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Locations
                    ...state.locations.asMap().entries.map(
                      (e) =>
                          _buildLocationCard(e.value, e.key, t, scheme, isDark),
                    ),
                    const SizedBox(height: 20),

                    // Contact form
                    _buildContactForm(
                      t,
                      scheme,
                      isDark,
                      formState.isSubmitting,
                    ),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── ERROR STATE ──────────────────────────────────────────
  Widget _buildError(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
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
                Icons.cloud_off_rounded,
                size: 40,
                color: kGradMiddle,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('contactUs.loadError'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                t.t('contactUs.loadErrorHint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _loadData,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.t('contactUs.retry'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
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
    );
  }

  // ─── LOCATION CARD ────────────────────────────────────────
  Widget _buildLocationCard(
    ContactUsLocation loc,
    int index,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final isExpanded = _expandedIndex == index;

    final List<IconData> icons = [
      Icons.location_city_rounded,
      Icons.emoji_people_rounded,
      Icons.emoji_people_rounded,
      Icons.emoji_people_rounded,
      Icons.science_rounded,
      Icons.restaurant_rounded,
      Icons.support_agent_rounded,
    ];
    final iconData = index < icons.length ? icons[index] : Icons.place_rounded;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isExpanded
                ? kGradMiddle.withValues(alpha: isDark ? .4 : .3)
                : scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
            width: isExpanded ? 1.5 : 1,
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: isExpanded
                        ? kGradMiddle.withValues(alpha: .08)
                        : Colors.black.withValues(alpha: .03),
                    blurRadius: isExpanded ? 12 : 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () =>
                  setState(() => _expandedIndex = isExpanded ? null : index),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: isExpanded
                            ? const LinearGradient(
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              )
                            : null,
                        color: isExpanded
                            ? null
                            : kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        iconData,
                        size: 20,
                        color: isExpanded ? Colors.white : kGradMiddle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.title(_isAr),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          if (loc.hasEmail)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                loc.email,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: isDark ? .3 : .5,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: _buildExpandedContent(loc, t, scheme, isDark),
              crossFadeState: isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 300),
            ),
          ],
        ),
      ),
    );
  }

  // ─── EXPANDED CONTENT ─────────────────────────────────────
  Widget _buildExpandedContent(
    ContactUsLocation loc,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Column(
      children: [
        Divider(
          height: 1,
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            children: [
              if (loc.hasPhone)
                _detailRow(
                  Icons.phone_rounded,
                  t.t('contactUs.phone'),
                  loc.phone,
                  scheme,
                  isDark,
                  onTap: () => _launchPhone(loc.phone),
                ),
              if (loc.hasFax)
                _detailRow(
                  Icons.fax_rounded,
                  t.t('contactUs.fax'),
                  loc.fax,
                  scheme,
                  isDark,
                ),
              if (loc.poBox.isNotEmpty)
                _detailRow(
                  Icons.markunread_mailbox_rounded,
                  t.t('contactUs.poBox'),
                  loc.poBox,
                  scheme,
                  isDark,
                ),
              if (loc.hasEmail)
                _detailRow(
                  Icons.email_rounded,
                  t.t('contactUs.email'),
                  loc.email,
                  scheme,
                  isDark,
                  onTap: () => _launchEmail(loc.email),
                ),
              if (loc.hasAddress)
                _detailRow(
                  Icons.pin_drop_rounded,
                  t.t('contactUs.address'),
                  loc.address(_isAr),
                  scheme,
                  isDark,
                ),
              if (loc.hasWorkingHours)
                _detailRow(
                  Icons.schedule_rounded,
                  t.t('contactUs.workingHours'),
                  loc.workingHours(_isAr),
                  scheme,
                  isDark,
                ),
              if (loc.hasMapUrl) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _launchUrl(loc.mapUrl),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: kGradMiddle.withValues(alpha: .3),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.map_rounded,
                              size: 16,
                              color: kGradMiddle,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              t.t('contactUs.openInMaps'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: kGradMiddle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value,
    ColorScheme scheme,
    bool isDark, {
    VoidCallback? onTap,
  }) {
    final isAction = onTap != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: isDark ? .12 : .06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 14, color: kGradMiddle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isAction ? kGradMiddle : scheme.onSurface,
                      decoration: isAction ? TextDecoration.underline : null,
                      decorationColor: isAction ? kGradMiddle : null,
                    ),
                  ),
                ],
              ),
            ),
            if (isAction)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Icon(
                  Icons.open_in_new_rounded,
                  size: 14,
                  color: kGradMiddle.withValues(alpha: .5),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── CONTACT FORM ─────────────────────────────────────────
  Widget _buildContactForm(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isSubmitting,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        children: [
          // Form header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [kGradStart, kGradMiddle, kGradEnd],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(17),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.mail_outline_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.t('contactUs.getInTouch'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.t('contactUs.responseTime'),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: .55),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Form fields
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  _formField(
                    controller: _nameCtr,
                    label: t.t('contactUs.name'),
                    icon: Icons.person_outline_rounded,
                    scheme: scheme,
                    isDark: isDark,
                    validator: (v) {
                      if (v?.trim().isEmpty ?? true) {
                        return t.t('contactUs.nameRequired');
                      }
                      if (v!.trim().length < 2) {
                        return t.t('contactUs.nameMinLength');
                      }
                      return null;
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[a-zA-Z\u0600-\u06FF\s]'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _formField(
                    controller: _emailCtr,
                    label: t.t('contactUs.email'),
                    icon: Icons.email_outlined,
                    scheme: scheme,
                    isDark: isDark,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v?.trim().isEmpty ?? true) {
                        return t.t('contactUs.emailRequired');
                      }
                      if (!RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$')
                          .hasMatch(v!.trim())) {
                        return t.t('contactUs.emailInvalid');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _formField(
                    controller: _phoneCtr,
                    label: t.t('contactUs.phoneNumber'),
                    icon: Icons.phone_outlined,
                    hint: t.t('contactUs.phoneHint'),
                    scheme: scheme,
                    isDark: isDark,
                    maxLength: 10,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) {
                      if (v?.trim().isEmpty ?? true) {
                        return t.t('contactUs.phoneRequired');
                      }
                      if (v!.trim().length < 9) {
                        return t.t('contactUs.phoneMinLength');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _buildInquiryDropdown(t, scheme, isDark),
                  const SizedBox(height: 14),
                  _formField(
                    controller: _messageCtr,
                    label: t.t('contactUs.message'),
                    icon: Icons.message_outlined,
                    scheme: scheme,
                    isDark: isDark,
                    maxLines: 4,
                    validator: (v) {
                      if (v?.trim().isEmpty ?? true) {
                        return t.t('contactUs.messageRequired');
                      }
                      if (v!.trim().length < 10) {
                        return t.t('contactUs.messageMinLength');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Submit button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: isSubmitting ? null : _submitContactForm,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: isSubmitting
                                ? null
                                : const LinearGradient(
                                    colors: [kGradStart, kGradMiddle, kGradEnd],
                                  ),
                            color: isSubmitting
                                ? scheme.onSurfaceVariant.withValues(alpha: .15)
                                : null,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: isSubmitting
                                ? null
                                : [
                                    BoxShadow(
                                      color: kGradMiddle.withValues(alpha: .3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: isSubmitting
                                ? [
                                    const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      t.t('contactUs.submitting'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ]
                                : [
                                    const Icon(
                                      Icons.send_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      t.t('contactUs.submit'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 12,
                        color: scheme.onSurfaceVariant.withValues(alpha: .5),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        t.t('contactUs.responseTime'),
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant.withValues(alpha: .5),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required ColorScheme scheme,
    required bool isDark,
    String? hint,
    int? maxLength,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: .3)
            : scheme.surfaceContainerHighest.withValues(alpha: .3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: TextFormField(
        controller: controller,
        maxLength: maxLength,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        style: TextStyle(fontSize: 14, color: scheme.onSurface),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          labelStyle: TextStyle(
            fontSize: 13,
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: TextStyle(
            fontSize: 12,
            color: scheme.onSurfaceVariant.withValues(alpha: .4),
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: kGradMiddle, size: 16),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 14,
          ),
          errorStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.red.shade600,
          ),
          errorMaxLines: 2,
        ),
      ),
    );
  }

  Widget _buildInquiryDropdown(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: .3)
            : scheme.surfaceContainerHighest.withValues(alpha: .3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: Row(
        children: [
          Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.category_outlined,
              color: kGradMiddle,
              size: 16,
            ),
          ),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedInquiryEn,
                isExpanded: true,
                dropdownColor: isDark
                    ? scheme.surfaceContainerHigh
                    : scheme.surfaceContainerLowest,
                items: _inquiryTypes.map((type) {
                  return DropdownMenuItem<String>(
                    value: type['en'],
                    child: Text(
                      _isAr ? type['ar']! : type['en']!,
                      style: TextStyle(fontSize: 14, color: scheme.onSurface),
                    ),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedInquiryEn = v);
                },
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
