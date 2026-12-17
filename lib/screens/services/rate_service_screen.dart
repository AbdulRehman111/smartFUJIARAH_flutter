import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/network/apis_services.dart';

import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/common/bottom_sheet_response.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class ServiceCategory {
  final int id;
  final String nameEn;
  final String nameAr;
  const ServiceCategory({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory ServiceCategory.fromJson(Map<String, dynamic> json) {
    return ServiceCategory(
      id: json['id'] ?? json['Id'] ?? 0,
      nameEn: json['nameEn'] ?? json['NameEn'] ?? '',
      nameAr: json['nameAr'] ?? json['NameAr'] ?? '',
    );
  }
}

class ServiceItem {
  final int id;
  final String nameEn;
  final String nameAr;
  const ServiceItem({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    return ServiceItem(
      id: json['id'] ?? json['Id'] ?? 0,
      nameEn: json['nameEn'] ?? json['NameEn'] ?? '',
      nameAr: json['nameAr'] ?? json['NameAr'] ?? '',
    );
  }
}

class RateServiceScreen extends ConsumerStatefulWidget {
  const RateServiceScreen({super.key});

  @override
  ConsumerState<RateServiceScreen> createState() => _RateServiceScreenState();
}

class _RateServiceScreenState extends ConsumerState<RateServiceScreen>
    with TickerProviderStateMixin {
  // ── App Rating ──
  int _appRating = 4;
  final TextEditingController _appCommentController = TextEditingController();
  bool _appAlreadyRated = false;

  // ── Service Rating ──
  int _serviceRating = 3;
  final TextEditingController _serviceCommentController =
      TextEditingController();

  // ── Dropdowns ──
  List<ServiceCategory> _categories = [];
  List<ServiceItem> _services = [];
  ServiceCategory? _selectedCategory;
  ServiceItem? _selectedService;

  // ── State ──
  bool _isLoadingCategories = true;
  bool _isLoadingServices = false;
  bool _isSubmitting = false;
  String? _deviceId;

  late AnimationController _headerPulse;
  late Animation<double> _headerPulseAnim;

  @override
  void initState() {
    super.initState();
    _headerPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _headerPulseAnim = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _headerPulse, curve: Curves.easeInOut));
    _initialize();
  }

  Future<void> _initialize() async {
    await _getDeviceId();
    await _checkAppVoteStatus();
    await _fetchCategories();
  }

  Future<void> _getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();
    try {
      if (Platform.isAndroid) {
        final android = await deviceInfo.androidInfo;
        _deviceId = android.id;
      } else if (Platform.isIOS) {
        final ios = await deviceInfo.iosInfo;
        _deviceId = ios.identifierForVendor ?? 'unknown';
      }
    } catch (_) {
      _deviceId = 'unknown';
    }
  }

  Future<void> _checkAppVoteStatus() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _appAlreadyRated = prefs.getString('appvote') == '4';
      });
    }
  }

  @override
  void dispose() {
    _headerPulse.dispose();
    _appCommentController.dispose();
    _serviceCommentController.dispose();
    super.dispose();
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // API CALLS (using your Apis class)
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Future<void> _fetchCategories() async {
    try {
      final List data = await Apis.getServiceCategories();

      if (mounted) {
        setState(() {
          _categories = data.map((e) => ServiceCategory.fromJson(e)).toList();
          _isLoadingCategories = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      if (mounted) {
        setState(() => _isLoadingCategories = false);
        _showSnack(
          ref.read(languageProvider.notifier).t('rate.loadCategoriesError'),
          isError: true,
        );
      }
    }
  }

  Future<void> _fetchServices(int categoryId) async {
    setState(() {
      _isLoadingServices = true;
      _services = [];
      _selectedService = null;
    });

    try {
      final List data = await Apis.getServicesByCategoryId(categoryId);

      if (mounted) {
        setState(() {
          _services = data.map((e) => ServiceItem.fromJson(e)).toList();
          _isLoadingServices = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching services: $e');
      if (mounted) {
        setState(() => _isLoadingServices = false);
        _showSnack(
          ref.read(languageProvider.notifier).t('rate.loadServicesError'),
          isError: true,
        );
      }
    }
  }

  Future<void> _submitRatings() async {
    final isArabic = ref.read(languageProvider).isRTL;
    final appComment = _appCommentController.text.trim();
    final serviceComment = _serviceCommentController.text.trim();

    final bool hasAppRating = !_appAlreadyRated && appComment.isNotEmpty;
    final bool hasServiceRating =
        serviceComment.isNotEmpty &&
        _selectedCategory != null &&
        _selectedService != null;

    // ── Validation ──
    if (!hasAppRating && !hasServiceRating) {
      _showSnack(
        ref.read(languageProvider.notifier).t('rate.allRequired'),
        isError: true,
      );
      return;
    }

    if (_selectedCategory != null && _selectedService == null) {
      _showSnack(
        ref.read(languageProvider.notifier).t('rate.selectService'),
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    HapticFeedback.mediumImpact();

    // Show loading bottom sheet
    showLoadingBottomSheet(context, isArabic);

    bool anySuccess = false;
    bool anyError = false;
    String errorMsg = '';

    // ── Submit App Rating ──
    if (hasAppRating) {
      try {
        final result = await Apis.submitAppRating(
          deviceId: _deviceId ?? 'unknown',
          comments: appComment,
          ratingValue: _appRating,
        );

        if (result['success'] == true) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('appvote', '1');
          _appCommentController.clear();
          setState(() => _appAlreadyRated = true);
          anySuccess = true;
        } else {
          anyError = true;
          errorMsg =
              result['message'] ??
              ref.read(languageProvider.notifier).t('rate.appFailed');
        }
      } catch (e) {
        debugPrint('App rating error: $e');
        anyError = true;
        errorMsg = ref.read(languageProvider.notifier).t('rate.appError');
      }
    }

    // ── Submit Service Rating ──
    if (hasServiceRating) {
      try {
        final result = await Apis.submitServiceFeed(
          serviceId: _selectedService!.id,
          comment: serviceComment,
          ratingValue: _serviceRating,
        );

        if (result['success'] == true) {
          _serviceCommentController.clear();
          setState(() {
            _selectedCategory = null;
            _selectedService = null;
            _services = [];
            _serviceRating = 1;
          });
          anySuccess = true;
        } else {
          anyError = true;
          errorMsg =
              result['message'] ??
              ref.read(languageProvider.notifier).t('rate.serviceFailed');
        }
      } catch (e) {
        debugPrint('Service rating error: $e');
        anyError = true;
        errorMsg = ref.read(languageProvider.notifier).t('rate.serviceError');
      }
    }

    // Dismiss loading bottom sheet
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    if (mounted) {
      setState(() => _isSubmitting = false);

      if (anySuccess && !anyError) {
        await showSuccessBottomSheet(
          context,
          message: ref.read(languageProvider.notifier).t('rate.success'),
          refNo: ref.read(languageProvider.notifier).t('rate.rating'),
          isAr: isArabic,
        );
      } else if (anyError && !anySuccess) {
        await showFailedBottomSheet(context, message: errorMsg, isAr: isArabic);
      } else if (anySuccess && anyError) {
        // Partial success — app rated but service failed or vice versa
        await showSuccessBottomSheet(
          context,
          message: ref.read(languageProvider.notifier).t('rate.partialSuccess'),
          refNo: ref.read(languageProvider.notifier).t('rate.partial'),
          isAr: isArabic,
        );
      }
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // HELPERS
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: isError ? const Color(0xFFDC2626) : kGradMiddle,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 8,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  Color _ratingColor(int rating) {
    switch (rating) {
      case 1:
        return const Color(0xFFEF4444);
      case 2:
        return const Color(0xFFF97316);
      case 3:
        return kGold;
      case 4:
        return const Color(0xFF22C55E);
      case 5:
        return kGradMiddle;
      default:
        return kGold;
    }
  }

  String _ratingLabel(int rating) {
    const keys = [
      'rate.poor',
      'rate.fair',
      'rate.good',
      'rate.veryGood',
      'rate.excellent',
    ];
    return ref.read(languageProvider.notifier).t(keys[rating - 1]);
  }

  IconData _ratingEmoji(int rating) {
    switch (rating) {
      case 1:
        return Icons.sentiment_very_dissatisfied_rounded;
      case 2:
        return Icons.sentiment_dissatisfied_rounded;
      case 3:
        return Icons.sentiment_neutral_rounded;
      case 4:
        return Icons.sentiment_satisfied_rounded;
      case 5:
        return Icons.sentiment_very_satisfied_rounded;
      default:
        return Icons.sentiment_neutral_rounded;
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // BUILD
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('rate.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('rate.feedback'),
              icon: Icons.star_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Column(
                  children: [
                    // ── SECTION 1: Rate App ──
                    if (!_appAlreadyRated) ...[
                      _buildRateAppSection(scheme, isDark, isArabic),
                      const SizedBox(height: 14),
                      _buildDivider(isDark),
                      const SizedBox(height: 14),
                    ],

                    // ── SECTION 2: Rate Individual Service ──
                    _buildRateServiceSection(scheme, isDark, isArabic),
                    const SizedBox(height: 25),

                    // ── SUBMIT BUTTON ──
                    _buildSubmitButton(scheme, isDark, isArabic),
                    const SizedBox(height: 25),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // SECTION 1 — RATE APP
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildRateAppSection(ColorScheme scheme, bool isDark, bool isArabic) {
    final t = ref.read(languageProvider.notifier);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (_, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - val)),
          child: child,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: .05)
                : kGradMiddle.withValues(alpha: .06),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: .20)
                  : kGradMiddle.withValues(alpha: .05),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _headerPulse,
              builder: (_, _) => Container(
                height: 3,
                margin: const EdgeInsets.symmetric(horizontal: 50),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      kGradStart.withValues(alpha: _headerPulseAnim.value),
                      kGradMiddle,
                      kGradEnd.withValues(alpha: _headerPulseAnim.value),
                    ],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              child: Column(
                children: [
                  _buildSectionHeader(
                    icon: Icons.phone_android_rounded,
                    title: t.t('rate.theApp'),
                    subtitle: t.t('rate.appExperience'),
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 22),
                  _buildStarRating(
                    rating: _appRating,
                    onTap: (val) => setState(() => _appRating = val),
                    scheme: scheme,
                    isDark: isDark,
                    isArabic: isArabic,
                  ),
                  const SizedBox(height: 18),
                  _buildCommentField(
                    controller: _appCommentController,
                    scheme: scheme,
                    isDark: isDark,
                    isArabic: isArabic,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // SECTION 2 — RATE INDIVIDUAL SERVICE
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildRateServiceSection(
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final t = ref.read(languageProvider.notifier);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - val)),
          child: child,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: .05)
                : kGradMiddle.withValues(alpha: .06),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: .20)
                  : kGradMiddle.withValues(alpha: .05),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: 50),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    kGradStart.withValues(alpha: .6),
                    kGradMiddle,
                    kGradEnd.withValues(alpha: .6),
                  ],
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              child: Column(
                children: [
                  _buildSectionHeader(
                    icon: Icons.miscellaneous_services_rounded,
                    title: ref
                        .read(languageProvider.notifier)
                        .t('rate.rateIndividual'),
                    subtitle: ref
                        .read(languageProvider.notifier)
                        .t('rate.rateIndividualDesc'),
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 22),
                  _buildDropdown<ServiceCategory>(
                    items: _categories,
                    selectedItem: _selectedCategory,
                    isLoading: _isLoadingCategories,
                    hint: t.t('rate.selectCategory'),
                    icon: Icons.category_rounded,
                    labelBuilder: (item) =>
                        isArabic ? item.nameAr : item.nameEn,
                    onChanged: (cat) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCategory = cat);
                      if (cat != null) _fetchServices(cat.id);
                    },
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),
                  _buildDropdown<ServiceItem>(
                    items: _services,
                    selectedItem: _selectedService,
                    isLoading: _isLoadingServices,
                    hint: t.t('rate.selectService'),
                    icon: Icons.design_services_rounded,
                    labelBuilder: (item) =>
                        isArabic ? item.nameAr : item.nameEn,
                    onChanged: (svc) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedService = svc);
                    },
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 22),
                  _buildStarRating(
                    rating: _serviceRating,
                    onTap: (val) => setState(() => _serviceRating = val),
                    scheme: scheme,
                    isDark: isDark,
                    isArabic: isArabic,
                  ),
                  const SizedBox(height: 18),
                  _buildCommentField(
                    controller: _serviceCommentController,
                    scheme: scheme,
                    isDark: isDark,
                    isArabic: isArabic,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // SHARED WIDGETS
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [kGradStart, kGradMiddle],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: kGradMiddle.withValues(alpha: .25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                  letterSpacing: -.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant.withValues(alpha: .55),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStarRating({
    required int rating,
    required ValueChanged<int> onTap,
    required ColorScheme scheme,
    required bool isDark,
    required bool isArabic,
  }) {
    final color = _ratingColor(rating);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: isDark ? .08 : .04),
            color.withValues(alpha: isDark ? .03 : .015),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: isDark ? .15 : .08)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final starVal = i + 1;
              final isSelected = starVal <= rating;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTap(starVal);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: AnimatedScale(
                    scale: isSelected ? 1.15 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? color.withValues(alpha: isDark ? .18 : .10)
                            : Colors.transparent,
                      ),
                      child: Icon(
                        isSelected
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 32,
                        color: isSelected
                            ? color
                            : scheme.onSurfaceVariant.withValues(alpha: .20),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Container(
              key: ValueKey(rating),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: .12),
                    color.withValues(alpha: .05),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withValues(alpha: .2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_ratingEmoji(rating), size: 18, color: color),
                  const SizedBox(width: 6),
                  Text(
                    _ratingLabel(rating),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentField({
    required TextEditingController controller,
    required ColorScheme scheme,
    required bool isDark,
    required bool isArabic,
  }) {
    return TextField(
      controller: controller,
      maxLines: 4,
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      style: TextStyle(fontSize: 14, color: scheme.onSurface),
      decoration: InputDecoration(
        hintText: ref.read(languageProvider.notifier).t('rate.commentHint'),
        hintStyle: TextStyle(
          fontSize: 13,
          color: scheme.onSurfaceVariant.withValues(alpha: .35),
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(bottom: 56),
          child: Icon(
            Icons.edit_note_rounded,
            color: kGradMiddle.withValues(alpha: .30),
            size: 22,
          ),
        ),
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: .03)
            : scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: kGradMiddle.withValues(alpha: .08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: kGradMiddle.withValues(alpha: .08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kGradMiddle, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(14),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required List<T> items,
    required T? selectedItem,
    required bool isLoading,
    required String hint,
    required IconData icon,
    required String Function(T) labelBuilder,
    required ValueChanged<T?> onChanged,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    final isArabic = ref.read(languageProvider).isRTL;

    Future<void> openSelectionSheet() async {
      if (isLoading) return;

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.45),
        builder: (sheetContext) {
          return Directionality(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: SafeArea(
              top: false,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.72,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? scheme.surfaceContainerHigh
                      : scheme.surfaceContainerLowest,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  border: Border.all(
                    color: kGradMiddle.withValues(alpha: 0.12),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),

                    // Bottom-sheet handle
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [kGradStart, kGradMiddle],
                              ),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(icon, color: Colors.white, size: 19),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              hint,
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: Icon(
                              Icons.close_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                            tooltip: isArabic ? 'إغلاق' : 'Close',
                          ),
                        ],
                      ),
                    ),

                    Divider(
                      height: 1,
                      color: scheme.onSurface.withValues(alpha: 0.07),
                    ),

                    Flexible(
                      child: items.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 32,
                                horizontal: 20,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.inbox_rounded,
                                    size: 34,
                                    color: scheme.onSurfaceVariant.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    isArabic
                                        ? 'لا توجد خيارات متاحة'
                                        : 'No options available',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 4),
                              itemBuilder: (context, index) {
                                final item = items[index];
                                final isSelected = item == selectedItem;

                                return Material(
                                  color: isSelected
                                      ? kGradMiddle.withValues(alpha: 0.09)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () {
                                      Navigator.pop(sheetContext);
                                      onChanged(item);
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 34,
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? kGradMiddle.withValues(
                                                      alpha: 0.13,
                                                    )
                                                  : scheme.surfaceContainerHigh,
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                            ),
                                            child: Icon(
                                              isSelected
                                                  ? Icons.check_rounded
                                                  : icon,
                                              size: 17,
                                              color: kGradMiddle,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              labelBuilder(item),
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: isSelected
                                                    ? FontWeight.w800
                                                    : FontWeight.w500,
                                                color: scheme.onSurface,
                                              ),
                                            ),
                                          ),
                                          if (isSelected)
                                            const Icon(
                                              Icons.check_circle_rounded,
                                              size: 19,
                                              color: kGradMiddle,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isLoading ? null : openSelectionSheet,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.03)
                : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: kGradMiddle.withValues(alpha: isDark ? 0.12 : 0.08),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: kGradMiddle.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: isLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: kGradMiddle.withValues(alpha: 0.7),
                        ),
                      )
                    : Icon(icon, size: 17, color: kGradMiddle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  selectedItem == null ? hint : labelBuilder(selectedItem),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selectedItem == null
                        ? FontWeight.w500
                        : FontWeight.w700,
                    color: selectedItem == null
                        ? scheme.onSurfaceVariant.withValues(alpha: 0.6)
                        : scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: kGradMiddle.withValues(alpha: 0.75),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 30),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            kGradStart.withValues(alpha: .12),
            kGradMiddle.withValues(alpha: .20),
            kGradEnd.withValues(alpha: .12),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // SUBMIT BUTTON
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildSubmitButton(ColorScheme scheme, bool isDark, bool isArabic) {
    final t = ref.read(languageProvider.notifier);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - val)),
          child: child,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: _isSubmitting ? null : _submitRatings,
          borderRadius: BorderRadius.circular(18),
          splashColor: Colors.white.withValues(alpha: .10),
          child: Ink(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _isSubmitting
                    ? [
                        kGradMiddle.withValues(alpha: .4),
                        kGradEnd.withValues(alpha: .3),
                      ]
                    : [kGradStart, kGradMiddle, kGradEnd],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: _isSubmitting
                  ? null
                  : [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .35),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isSubmitting)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                const SizedBox(width: 12),
                Text(
                  _isSubmitting
                      ? t.t('form.submitting')
                      : t.t('rate.submitRating'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: .3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
