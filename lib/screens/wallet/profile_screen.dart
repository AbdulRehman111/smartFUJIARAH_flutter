import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/company_profile_model.dart';
import 'package:smartfujairah/models/lookup_models.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/lookup_providers.dart';
import 'package:smartfujairah/providers/wallet/profile_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});
  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.08),
        child: widget.child,
      ),
    );
  }
}

class ProfileScreen extends ConsumerStatefulWidget {
  final String customerId;
  final String customerType;
  const ProfileScreen({
    super.key,
    required this.customerId,
    required this.customerType,
  });

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(profileProvider.notifier)
          .fetchProfileDetails(widget.customerId, widget.customerType);
    });
  }

  bool _hasValue(String? value) => value != null && value.trim().isNotEmpty;

  String get _na => ref.read(languageProvider.notifier).t('common.na');

  String _val(String? value) {
    if (!_hasValue(value)) return _na;
    return value!.trim();
  }

  String _languageDisplay(String? lang, bool isArabic) {
    final t = ref.read(languageProvider.notifier);
    if (lang == null || lang.trim().isEmpty) return t.t('common.na');
    final l = lang.trim().toLowerCase();
    if (l == 'en' || l == 'english') return t.t('lang.english');
    if (l == 'ar' || l == 'arabic') return t.t('lang.arabic');
    return lang.trim();
  }

  String _lookupName<T>({
    required AsyncValue<List<T>> asyncList,
    required int id,
    required bool isArabic,
    required String Function(T, bool) getName,
    required int Function(T) getId,
  }) {
    return asyncList.when(
      data: (list) {
        final match = list.where((item) => getId(item) == id).firstOrNull;
        if (match == null) {
          return ref.read(languageProvider.notifier).t('common.na');
        }
        final name = getName(match, isArabic);
        return name.isNotEmpty
            ? name
            : ref.read(languageProvider.notifier).t('common.na');
      },
      loading: () => '...',
      error: (e, _) => ref.read(languageProvider.notifier).t('common.na'),
    );
  }

  Future<void> _onRefresh() async {
    ref.invalidate(countriesProvider);
    ref.invalidate(locationsProvider);
    ref.invalidate(emiratesProvider);
    ref.invalidate(emirateCitiesProvider);
    await ref
        .read(profileProvider.notifier)
        .fetchProfileDetails(widget.customerId, widget.customerType);
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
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
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 6,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(profileProvider);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('profile.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('profile.category'),
              icon: state.isCompany
                  ? Icons.business_rounded
                  : Icons.person_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: state.isCompany
                  ? _buildCompanyBody(state, isArabic, t, scheme, isDark)
                  : _buildCustomerBody(state, isArabic, t, scheme, isDark),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── CUSTOMER PROFILE BODY
  // ══════════════════════════════════════════════════════════
  Widget _buildCustomerBody(
    ProfileState state,
    bool isArabic,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    if (state.isLoading) return _buildLoadingState(t, scheme);
    if (state.hasError) {
      return _buildErrorState(t, state.errorMessage, scheme, isDark);
    }

    final profile = state.profileDetails;
    if (profile == null) return const SizedBox.shrink();

    final countries = ref.watch(countriesProvider);
    final locations = ref.watch(locationsProvider);
    final emirates = ref.watch(emiratesProvider);
    final cities = ref.watch(emirateCitiesProvider);

    final nationalityName = _lookupName<LookupCountry>(
      asyncList: countries,
      id: profile.nationalityCountryId,
      isArabic: isArabic,
      getName: (c, ar) => c.name(ar),
      getId: (c) => c.id,
    );

    final emirateName = _lookupName<LookupEmirate>(
      asyncList: emirates,
      id: profile.emirateStateId,
      isArabic: isArabic,
      getName: (e, ar) => e.name(ar),
      getId: (e) => e.id,
    );

    final cityName = _lookupName<LookupCity>(
      asyncList: cities,
      id: profile.emirateCityId,
      isArabic: isArabic,
      getName: (c, ar) => c.name(ar),
      getId: (c) => c.id,
    );

    final locationName = _lookupName<LookupLocation>(
      asyncList: locations,
      id: profile.locationId,
      isArabic: isArabic,
      getName: (l, ar) => l.name(ar),
      getId: (l) => l.id,
    );

    final displayName = isArabic
        ? _val(profile.arabicName)
        : _val(profile.englishName);

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: kGradMiddle,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          children: [
            _FadeInItem(
              delay: 0,
              child: _buildCustomerHeader(
                profile,
                isArabic,
                displayName,
                t,
                scheme,
                isDark,
              ),
            ),
            const SizedBox(height: 14),
            _FadeInItem(
              delay: 100,
              child: _buildSectionCard(
                title: t.t('profile.personalInfo'),
                icon: Icons.person_outline_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(t.t('profile.titleLabel'), _val(profile.title)),
                  _InfoRow(
                    t.t('profile.fullName'),
                    isArabic
                        ? _val(profile.arabicName)
                        : _val(profile.englishName),
                  ),
                  _InfoRow(t.t('profile.dob'), _val(profile.dateOfBirth)),
                  _InfoRow(
                    t.t('profile.gender'),
                    _val(
                      isArabic ? profile.genderStringAr : profile.genderString,
                    ),
                  ),
                  _InfoRow(t.t('profile.nationality'), nationalityName),
                  _InfoRow(
                    t.t('profile.language'),
                    _languageDisplay(profile.language, isArabic),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _FadeInItem(
              delay: 200,
              child: _buildSectionCard(
                title: t.t('profile.contactInfo'),
                icon: Icons.phone_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(t.t('profile.mobile'), _val(profile.mobileNo)),
                  _InfoRow(
                    t.t('profile.homePhone'),
                    _val(profile.homePhone),
                    hint: isArabic
                        ? 'رقم الهاتف مثال: 091234567'
                        : 'Telephone Number e.g: 091234567',
                  ),
                  _InfoRow(
                    t.t('profile.fax'),
                    _val(profile.faxNo),
                    hint: isArabic
                        ? 'رقم الفاكس مثال: 091234567'
                        : 'Fax Number e.g: 091234567',
                  ),
                  _InfoRow(t.t('profile.email'), _val(profile.email)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _FadeInItem(
              delay: 300,
              child: _buildSectionCard(
                title: t.t('profile.identityDocs'),
                icon: Icons.badge_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(t.t('profile.emiratesId'), _val(profile.idn)),
                  _InfoRow(t.t('profile.idExpiry'), _val(profile.idnExpiry)),
                  _InfoRow(t.t('profile.passportNo'), _val(profile.passportNo)),
                  _InfoRow(
                    t.t('profile.passportExpiry'),
                    _val(profile.passportExpiryDate),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _FadeInItem(
              delay: 400,
              child: _buildSectionCard(
                title: t.t('profile.employment'),
                icon: Icons.work_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(t.t('profile.employer'), _val(profile.employer)),
                  _InfoRow(t.t('profile.occupation'), _val(profile.occupation)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _FadeInItem(
              delay: 500,
              child: _buildSectionCard(
                title: t.t('profile.locationInfo'),
                icon: Icons.location_on_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(t.t('profile.emirate'), emirateName),
                  _InfoRow(t.t('profile.city'), cityName),
                  _InfoRow(t.t('profile.location'), locationName),
                ],
              ),
            ),
            if (profile.nationalityCountryId == 225) ...[
              const SizedBox(height: 12),
              _FadeInItem(
                delay: 600,
                child: _buildSectionCard(
                  title: t.t('profile.familyInfo'),
                  icon: Icons.family_restroom_rounded,
                  scheme: scheme,
                  isDark: isDark,
                  rows: [
                    _InfoRow(
                      t.t('profile.familyBook'),
                      _val(profile.familyBook),
                    ),
                    _InfoRow(
                      t.t('profile.familyMembers'),
                      _val(profile.familyMembers),
                    ),
                    _InfoRow(t.t('profile.familyNo'), _val(profile.familyNo)),
                    _InfoRow(t.t('profile.edbaraNo'), _val(profile.edbaraNo)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            _FadeInItem(
              delay: 700,
              child: _buildAccountStatusCard(
                isApproved: _val(profile.approved).toUpperCase() == 'APPROVED',
                statusText: _val(profile.approved),
                t: t,
                scheme: scheme,
                isDark: isDark,
              ),
            ),
            const SizedBox(height: 20),
            _FadeInItem(delay: 800, child: _buildEditButton(t, scheme, isDark)),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── COMPANY PROFILE BODY (ALL fields always shown)
  // ══════════════════════════════════════════════════════════
  Widget _buildCompanyBody(
    ProfileState state,
    bool isArabic,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    if (state.isLoading) return _buildLoadingState(t, scheme);
    if (state.hasError) {
      return _buildErrorState(t, state.errorMessage, scheme, isDark);
    }

    final company = state.companyDetails;
    if (company == null) return const SizedBox.shrink();

    final locations = ref.watch(locationsProvider);
    final emirates = ref.watch(emiratesProvider);
    final cities = ref.watch(emirateCitiesProvider);

    final emirateName = _lookupName<LookupEmirate>(
      asyncList: emirates,
      id: company.emirateId,
      isArabic: isArabic,
      getName: (e, ar) => e.name(ar),
      getId: (e) => e.id,
    );

    final cityName = _lookupName<LookupCity>(
      asyncList: cities,
      id: company.cityId,
      isArabic: isArabic,
      getName: (c, ar) => c.name(ar),
      getId: (c) => c.id,
    );

    final locationName = _lookupName<LookupLocation>(
      asyncList: locations,
      id: company.locationId,
      isArabic: isArabic,
      getName: (l, ar) => l.name(ar),
      getId: (l) => l.id,
    );

    final displayName = isArabic
        ? _val(company.companyNameAr)
        : _val(company.companyNameEn);

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: kGradMiddle,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          children: [
            // ── Company Header ──
            _FadeInItem(
              delay: 0,
              child: _buildCompanyHeader(
                company,
                isArabic,
                displayName,
                t,
                scheme,
                isDark,
              ),
            ),
            const SizedBox(height: 14),

            // ── Company Information ──
            _FadeInItem(
              delay: 100,
              child: _buildSectionCard(
                title: t.t('profile.companyInfo'),
                icon: Icons.business_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(
                    t.t('profile.companyNameEn'),
                    _val(company.companyNameEn),
                  ),
                  _InfoRow(
                    t.t('profile.companyNameAr'),
                    _val(company.companyNameAr),
                  ),
                  _InfoRow(t.t('profile.owner'), _val(company.owner)),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Contact Information ──
            _FadeInItem(
              delay: 200,
              child: _buildSectionCard(
                title: t.t('profile.contactInfo'),
                icon: Icons.phone_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(t.t('profile.mobile'), _val(company.mobileNo)),
                  _InfoRow(t.t('profile.contactNo'), _val(company.contactNo)),
                  _InfoRow(t.t('profile.email'), _val(company.email)),
                  _InfoRow(
                    t.t('profile.fax'),
                    _val(company.faxNo),
                    hint: t.t('profile.faxHint'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Trade License ──
            _FadeInItem(
              delay: 300,
              child: _buildSectionCard(
                title: t.t('profile.tradeLicense'),
                icon: Icons.description_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(
                    t.t('profile.licenseNo'),
                    _val(company.tradeLicenseNo),
                  ),
                  _InfoRow(
                    t.t('profile.establishedDate'),
                    _val(company.establishedDate),
                  ),
                  _InfoRow(t.t('profile.issueDate'), _val(company.issueDate)),
                  _InfoRow(t.t('profile.expiryDate'), _val(company.expiryDate)),
                  _InfoRow(
                    t.t('profile.fujairahLicense'),
                    company.isFujLicense ? t.t('home.yes') : t.t('home.no'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Public Health Services (NEW) ──
            _FadeInItem(
              delay: 400,
              child: _buildSectionCard(
                title: t.t('profile.publicHealth'),
                icon: Icons.health_and_safety_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(
                    t.t('profile.establishmentType'),
                    _val(company.establishmentType),
                  ),
                  _InfoRow(t.t('profile.riskType'), _val(company.riskType)),
                  _InfoRow(
                    t.t('profile.supervisor1'),
                    _val(company.supervisor1),
                  ),
                  _InfoRow(
                    t.t('profile.supervisor2'),
                    _val(company.supervisor2),
                  ),
                  _InfoRow(
                    t.t('profile.noOfEmployees'),
                    '${company.noOfEmployees}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Tax ──
            _FadeInItem(
              delay: 450,
              child: _buildSectionCard(
                title: t.t('profile.tax'),
                icon: Icons.receipt_long_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [_InfoRow(t.t('profile.vatNo'), _val(company.vatNo))],
              ),
            ),
            const SizedBox(height: 12),

            // ── Location ──
            _FadeInItem(
              delay: 500,
              child: _buildSectionCard(
                title: t.t('profile.location'),
                icon: Icons.location_on_rounded,
                scheme: scheme,
                isDark: isDark,
                rows: [
                  _InfoRow(t.t('profile.emirate'), emirateName),
                  _InfoRow(t.t('profile.city'), cityName),
                  _InfoRow(t.t('profile.location'), locationName),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Edit Button ──
            _FadeInItem(delay: 600, child: _buildEditButton(t, scheme, isDark)),
            const SizedBox(height: 16),

            // ── Edit Button ──
            _FadeInItem(delay: 600, child: _buildEditButton(t, scheme, isDark)),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── CUSTOMER HEADER
  // ══════════════════════════════════════════════════════════
  Widget _buildCustomerHeader(
    dynamic profile,
    bool isArabic,
    String displayName,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final user = ref.watch(userProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
        ),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradEnd],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: user != null && user.picture.isNotEmpty
                      ? _buildBase64Avatar(user.picture, fallback: displayName)
                      : _avatarInitial(displayName),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF16A34A),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              displayName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (isArabic && _hasValue(profile.englishName)) ...[
            const SizedBox(height: 4),
            Text(
              profile.englishName.trim(),
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ] else if (!isArabic && _hasValue(profile.arabicName)) ...[
            const SizedBox(height: 4),
            Text(
              profile.arabicName.trim(),
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kGold.withValues(alpha: .3), width: .5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.badge_rounded, size: 13, color: kGold),
                const SizedBox(width: 5),
                Text(
                  'EID: ${_val(profile.idn)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: kGold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (_hasValue(profile.email))
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.email_rounded,
                  size: 12,
                  color: scheme.onSurfaceVariant.withValues(alpha: .6),
                ),
                const SizedBox(width: 4),
                Text(
                  profile.email.trim(),
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── COMPANY HEADER
  // ══════════════════════════════════════════════════════════
  Widget _buildCompanyHeader(
    CompanyProfileDetails company,
    bool isArabic,
    String displayName,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradEnd]),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: kGradMiddle.withValues(alpha: .3),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.business_rounded,
                size: 36,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              displayName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (isArabic && _hasValue(company.companyNameEn)) ...[
            const SizedBox(height: 4),
            Text(
              company.companyNameEn.trim(),
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ] else if (!isArabic && _hasValue(company.companyNameAr)) ...[
            const SizedBox(height: 4),
            Text(
              company.companyNameAr.trim(),
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kGold.withValues(alpha: .3), width: .5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.description_rounded, size: 13, color: kGold),
                const SizedBox(width: 5),
                Text(
                  '${t.t('profile.license')}: ${_val(company.tradeLicenseNo)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: kGold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (_hasValue(company.email))
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.email_rounded,
                  size: 12,
                  color: scheme.onSurfaceVariant.withValues(alpha: .6),
                ),
                const SizedBox(width: 4),
                Text(
                  company.email.trim(),
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          if (_hasValue(company.owner)) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.person_rounded,
                  size: 12,
                  color: scheme.onSurfaceVariant.withValues(alpha: .6),
                ),
                const SizedBox(width: 4),
                Text(
                  '${t.t('profile.owner')}: ${company.owner.trim()}',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── SHARED WIDGETS
  // ══════════════════════════════════════════════════════════

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<_InfoRow> rows,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  kGradStart.withValues(alpha: isDark ? .15 : .06),
                  kGradEnd.withValues(alpha: isDark ? .08 : .02),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradEnd],
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 14),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          ...rows.asMap().entries.map((entry) {
            final isLast = entry.key == rows.length - 1;
            final row = entry.value;
            final isNA = row.value == _na;
            final isLoading = row.value == '...';
            final showHint = isNA && row.hint != null;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        row.label,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: isLoading
                            ? SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: scheme.onSurfaceVariant.withValues(
                                    alpha: .4,
                                  ),
                                ),
                              )
                            : Text(
                                showHint ? row.hint! : row.value,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: showHint ? 12 : 13,
                                  fontWeight: isNA
                                      ? FontWeight.w500
                                      : FontWeight.w700,
                                  color: isNA
                                      ? scheme.onSurfaceVariant.withValues(
                                          alpha: .4,
                                        )
                                      : scheme.onSurface,
                                  fontStyle: isNA
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          scheme.outlineVariant.withValues(
                            alpha: isDark ? .3 : .5,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildAccountStatusCard({
    required bool isApproved,
    required String statusText,
    required LanguageNotifier t,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  kGradStart.withValues(alpha: isDark ? .15 : .06),
                  kGradEnd.withValues(alpha: isDark ? .08 : .02),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradEnd],
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  t.t('profile.accountStatus'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  t.t('profile.status'),
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (isApproved
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFF59E0B))
                            .withValues(alpha: isDark ? .15 : .08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color:
                          (isApproved
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFFF59E0B))
                              .withValues(alpha: .3),
                      width: .5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isApproved
                            ? Icons.check_circle_rounded
                            : Icons.pending_rounded,
                        size: 12,
                        color: isApproved
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isApproved
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildEditButton(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return GestureDetector(
      onTap: () {
        final profileState = ref.read(profileProvider);
        if (profileState.isCompany && profileState.companyDetails != null) {
          context.push(
            '/wallet/edit-profile',
            extra: {
              'companyProfile': profileState.companyDetails,
              'userId': widget.customerId,
              'customerType': widget.customerType,
            },
          );
        } else if (profileState.profileDetails != null) {
          context.push(
            '/wallet/edit-profile',
            extra: {
              'profile': profileState.profileDetails,
              'userId': widget.customerId,
              'customerType': widget.customerType,
            },
          );
        }
      },
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [kGradStart, kGradMiddle, kGradEnd],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: kGradMiddle.withValues(alpha: .35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.edit_rounded, size: 18, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              t.t('profile.editProfile'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(LanguageNotifier t, ColorScheme scheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: kGradMiddle, strokeWidth: 3),
          const SizedBox(height: 16),
          Text(
            t.t('profile.loading'),
            style: TextStyle(
              fontSize: 14,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(
    LanguageNotifier t,
    String? errorMessage,
    ColorScheme scheme,
    bool isDark,
  ) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 60, 32, 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626)
                    .withValues(alpha: isDark ? .15 : .08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Color(0xFFDC2626),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              errorMessage ?? t.t('profile.errorDefault'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => ref
                  .read(profileProvider.notifier)
                  .fetchProfileDetails(widget.customerId, widget.customerType),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      t.t('profile.retry'),
                      style: const TextStyle(
                        fontSize: 14,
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
      ),
    );
  }

  Widget _buildBase64Avatar(String base64Str, {required String fallback}) {
    try {
      String cleanBase64 = base64Str;
      if (cleanBase64.contains(',')) {
        cleanBase64 = cleanBase64.split(',').last;
      }
      final bytes = base64Decode(cleanBase64);
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: 80,
        height: 80,
        errorBuilder: (_, _, _) => _avatarInitial(fallback),
      );
    } catch (_) {
      return _avatarInitial(fallback);
    }
  }

  Widget _avatarInitial(String name) {
    return Container(
      width: 80,
      height: 80,
      color: Colors.transparent,
      child: Center(
        child: Text(
          _getInitials(name),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    if (name == _na || name.isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }
}

class _InfoRow {
  final String label;
  final String value;
  final String? hint;
  _InfoRow(this.label, this.value, {this.hint});
}
