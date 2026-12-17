import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/models/company_profile_model.dart';
import 'package:smartfujairah/models/lookup_models.dart';
import 'package:smartfujairah/models/profile_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/lookup_providers.dart';
import 'package:smartfujairah/providers/wallet/profile_provider.dart';
import 'package:smartfujairah/widgets/common/bottom_sheet_response.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  final ProfileDetails? profile;
  final CompanyProfileDetails? companyProfile;
  final String customerId;
  final String customerType;

  const EditProfileScreen({
    super.key,
    this.profile,
    this.companyProfile,
    required this.customerId,
    required this.customerType,
  });

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  bool get _isCompany => widget.companyProfile != null;

  bool get isArabic => ref.read(languageProvider).isRTL;

  // ── Customer controllers ──
  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _faxCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _idnCtrl;
  late final TextEditingController _idnExpiryCtrl;
  late final TextEditingController _passportCtrl;
  late final TextEditingController _passportExpiryCtrl;
  late final TextEditingController _employerCtrl;
  late final TextEditingController _occupationCtrl;
  late final TextEditingController _familyBookCtrl;
  late final TextEditingController _familyMembersCtrl;
  late final TextEditingController _familyNoCtrl;
  late final TextEditingController _edbaraNoCtrl;
  late final TextEditingController _cityNoCtrl;

  late String _selectedGender;
  late int _selectedNationalityId;
  late String _selectedLanguage;

  // ── Company controllers ──
  late final TextEditingController _companyNameEnCtrl;
  late final TextEditingController _companyNameArCtrl;
  late final TextEditingController _ownerCtrl;
  late final TextEditingController _contactNoCtrl;
  late final TextEditingController _companyMobileCtrl;
  late final TextEditingController _companyEmailCtrl;
  late final TextEditingController _companyFaxCtrl;
  late final TextEditingController _tradeLicenseNoCtrl;
  late final TextEditingController _establishedDateCtrl;
  late final TextEditingController _issueDateCtrl;
  late final TextEditingController _expiryDateCtrl;
  late final TextEditingController _vatNoCtrl;
  late final TextEditingController _supervisor1Ctrl;
  late final TextEditingController _supervisor2Ctrl;
  late final TextEditingController _noOfEmployeesCtrl;
  late final TextEditingController _establishmentTypeCtrl;

  late String _selectedRiskType;
  late bool _isFujLicense;

  // ── Shared ──
  late int _selectedEmirateId;
  late int _selectedCityId;
  late int _selectedLocationId;

  bool _isSaving = false;
  bool _disclaimerAccepted = false;

  @override
  void initState() {
    super.initState();

    if (_isCompany) {
      _initCompanyControllers();
    } else {
      _initCustomerControllers();
    }
  }

  void _initCustomerControllers() {
    final p = widget.profile!;
    _fullNameCtrl = TextEditingController(text: p.englishName);
    _emailCtrl = TextEditingController(text: p.email);
    _mobileCtrl = TextEditingController(text: p.mobileNo);
    _phoneCtrl = TextEditingController(text: p.homePhone);
    _faxCtrl = TextEditingController(text: p.faxNo);
    _titleCtrl = TextEditingController(text: p.title);
    _dobCtrl = TextEditingController(text: p.dateOfBirth);
    _idnCtrl = TextEditingController(text: p.idn);
    _idnExpiryCtrl = TextEditingController(text: p.idnExpiry);
    _passportCtrl = TextEditingController(text: p.passportNo);
    _passportExpiryCtrl = TextEditingController(text: p.passportExpiryDate);
    _employerCtrl = TextEditingController(text: p.employer);
    _occupationCtrl = TextEditingController(text: p.occupation);
    _familyBookCtrl = TextEditingController(text: p.familyBook);
    _familyMembersCtrl = TextEditingController(text: p.familyMembers);
    _familyNoCtrl = TextEditingController(text: p.familyNo);
    _edbaraNoCtrl = TextEditingController(text: p.edbaraNo);
    _cityNoCtrl = TextEditingController(text: p.cityNo);

    _selectedGender = (p.gender.toString().trim().toUpperCase() == 'M')
        ? 'M'
        : 'F';
    _selectedNationalityId = p.nationalityCountryId;
    _selectedEmirateId = p.emirateStateId;
    _selectedCityId = p.emirateCityId;
    _selectedLocationId = p.locationId;
    _selectedLanguage =
        (p.language.trim().toLowerCase() == 'ar' ||
            p.language.trim().toLowerCase() == 'arabic')
        ? 'ar'
        : 'en';

    // Dummy company controllers (won't be used)
    _companyNameEnCtrl = TextEditingController();
    _companyNameArCtrl = TextEditingController();
    _ownerCtrl = TextEditingController();
    _contactNoCtrl = TextEditingController();
    _companyMobileCtrl = TextEditingController();
    _companyEmailCtrl = TextEditingController();
    _companyFaxCtrl = TextEditingController();
    _tradeLicenseNoCtrl = TextEditingController();
    _establishedDateCtrl = TextEditingController();
    _issueDateCtrl = TextEditingController();
    _expiryDateCtrl = TextEditingController();
    _vatNoCtrl = TextEditingController();
    _supervisor1Ctrl = TextEditingController();
    _supervisor2Ctrl = TextEditingController();
    _noOfEmployeesCtrl = TextEditingController();
    _establishmentTypeCtrl = TextEditingController();
    _selectedRiskType = '';
    _isFujLicense = false;
  }

  void _initCompanyControllers() {
    final c = widget.companyProfile!;
    _companyNameEnCtrl = TextEditingController(text: c.companyNameEn);
    _companyNameArCtrl = TextEditingController(text: c.companyNameAr);
    _ownerCtrl = TextEditingController(text: c.owner);
    _contactNoCtrl = TextEditingController(text: c.contactNo);
    _companyMobileCtrl = TextEditingController(text: c.mobileNo);
    _companyEmailCtrl = TextEditingController(text: c.email);
    _companyFaxCtrl = TextEditingController(text: c.faxNo);
    _tradeLicenseNoCtrl = TextEditingController(text: c.tradeLicenseNo);
    _establishedDateCtrl = TextEditingController(text: c.establishedDate);
    _issueDateCtrl = TextEditingController(text: c.issueDate);
    _expiryDateCtrl = TextEditingController(text: c.expiryDate);
    _vatNoCtrl = TextEditingController(text: c.vatNo);
    _supervisor1Ctrl = TextEditingController(text: c.supervisor1);
    _supervisor2Ctrl = TextEditingController(text: c.supervisor2);
    _noOfEmployeesCtrl = TextEditingController(text: '${c.noOfEmployees}');
    _establishmentTypeCtrl = TextEditingController(text: c.establishmentType);

    _selectedRiskType = c.riskType.trim().isNotEmpty ? c.riskType.trim() : '';
    _isFujLicense = c.isFujLicense;

    _selectedEmirateId = c.emirateId;
    _selectedCityId = c.cityId;
    _selectedLocationId = c.locationId;

    // Dummy customer controllers (won't be used)
    _fullNameCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _mobileCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _faxCtrl = TextEditingController();
    _titleCtrl = TextEditingController();
    _dobCtrl = TextEditingController();
    _idnCtrl = TextEditingController();
    _idnExpiryCtrl = TextEditingController();
    _passportCtrl = TextEditingController();
    _passportExpiryCtrl = TextEditingController();
    _employerCtrl = TextEditingController();
    _occupationCtrl = TextEditingController();
    _familyBookCtrl = TextEditingController();
    _familyMembersCtrl = TextEditingController();
    _familyNoCtrl = TextEditingController();
    _edbaraNoCtrl = TextEditingController();
    _cityNoCtrl = TextEditingController();
    _selectedGender = 'M';
    _selectedNationalityId = 0;
    _selectedLanguage = 'en';
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _mobileCtrl.dispose();
    _phoneCtrl.dispose();
    _faxCtrl.dispose();
    _titleCtrl.dispose();
    _dobCtrl.dispose();
    _idnCtrl.dispose();
    _idnExpiryCtrl.dispose();
    _passportCtrl.dispose();
    _passportExpiryCtrl.dispose();
    _employerCtrl.dispose();
    _occupationCtrl.dispose();
    _familyBookCtrl.dispose();
    _familyMembersCtrl.dispose();
    _familyNoCtrl.dispose();
    _edbaraNoCtrl.dispose();
    _cityNoCtrl.dispose();
    _companyNameEnCtrl.dispose();
    _companyNameArCtrl.dispose();
    _ownerCtrl.dispose();
    _contactNoCtrl.dispose();
    _companyMobileCtrl.dispose();
    _companyEmailCtrl.dispose();
    _companyFaxCtrl.dispose();
    _tradeLicenseNoCtrl.dispose();
    _establishedDateCtrl.dispose();
    _issueDateCtrl.dispose();
    _expiryDateCtrl.dispose();
    _vatNoCtrl.dispose();
    _supervisor1Ctrl.dispose();
    _supervisor2Ctrl.dispose();
    _noOfEmployeesCtrl.dispose();
    _establishmentTypeCtrl.dispose();
    super.dispose();
  }

  String _formatDate(String date) {
    if (date.isEmpty) return '';
    if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(date)) return date;
    final parts = date.split('/');
    if (parts.length == 3) {
      return '${parts[2]}-${parts[0].padLeft(2, '0')}-${parts[1].padLeft(2, '0')}';
    }
    return date;
  }

  // ── SAVE CUSTOMER ─────────────────────────────────────────
  Future<void> _saveCustomerProfile() async {
    if (!_disclaimerAccepted) return;

    final t = ref.read(languageProvider.notifier);

    final confirmed = await DialogUtils.showCustomConfirmDialog(
      context: context,
      ref: ref,
      title: t.t('edit.saveChanges'),
      message: t.t('edit.confirmSave'),
      icon: Icons.save_rounded,
      confirmText: t.t('common.save'),
      cancelText: t.t('home.cancel'),
    );

    if (confirmed != true) return;

    setState(() => _isSaving = true);

    String cityName = '';
    final citiesAsync = ref.read(emirateCitiesProvider);
    citiesAsync.whenData((list) {
      final match = list.where((c) => c.id == _selectedCityId).firstOrNull;
      if (match != null) {
        cityName = match.name(isArabic);
      }
    });

    final data = {
      "CustomerID": widget.customerId.toString(),
      "Email": _emailCtrl.text.trim(),
      "PhoneNo": _phoneCtrl.text.trim(),
      "MobileNo": _mobileCtrl.text.trim(),
      "FaxNo": _faxCtrl.text.trim(),
      "Title": _titleCtrl.text.trim(),
      "Language": _selectedLanguage,
      "IDNExpiry": _formatDate(_idnExpiryCtrl.text.trim()),
      "DateOfBirth": _formatDate(_dobCtrl.text.trim()),
      "DisclaimerCheck": "true",
      "PassportNo": _passportCtrl.text.trim(),
      "PassportExpiryDate": _formatDate(_passportExpiryCtrl.text.trim()),
      "FamilyMembers": _familyMembersCtrl.text.trim(),
      "CityNO": _cityNoCtrl.text.trim(),
      "FamilyBook": _familyBookCtrl.text.trim(),
      "FamilyNo": _familyNoCtrl.text.trim(),
      "EdbaraNo": _edbaraNoCtrl.text.trim(),
      "Employer": _employerCtrl.text.trim(),
      "NationalityId": _selectedNationalityId.toString(),
      "Gender": _selectedGender,
      "EmiratesStateId": _selectedEmirateId.toString(),
      "EmirateCityId": _selectedCityId.toString(),
      "LocationId": _selectedLocationId.toString(),
      "Occupation": _occupationCtrl.text.trim(),
      "CityName": cityName,
    };

    final result = await Apis.updateCustomer(data);
    setState(() => _isSaving = false);

    if (result['success'] == true) {
      ref
          .read(profileProvider.notifier)
          .fetchProfileDetails(widget.customerId, widget.customerType);

      if (mounted) {
        await showSuccessBottomSheet(
          context,
          message: t.t('edit.profileUpdated'),
          refNo: widget.customerId,
          isAr: isArabic,
        );
        if (mounted) Navigator.pop(context, true);
      }
    } else {
      _showSnack(result['message'] ?? 'Update failed', isError: true);
    }
  }

  // ── SAVE COMPANY ──────────────────────────────────────────
  Future<void> _saveCompanyProfile() async {
    if (!_disclaimerAccepted) return;

    final t = ref.read(languageProvider.notifier);

    final confirmed = await DialogUtils.showCustomConfirmDialog(
      context: context,
      ref: ref,
      title: t.t('edit.saveChanges'),
      message: t.t('edit.confirmSaveCompany'),
      icon: Icons.save_rounded,
      confirmText: t.t('common.save'),
      cancelText: t.t('home.cancel'),
    );

    if (confirmed != true) return;

    setState(() => _isSaving = true);

    final data = {
      "CompanyID": widget.customerId.toString(),
      "companyName_En": _companyNameEnCtrl.text.trim(),
      "companyName_Ar": _companyNameArCtrl.text.trim(),
      "owner": _ownerCtrl.text.trim(),
      "contactNo": _contactNoCtrl.text.trim(),
      "mobileNo": _companyMobileCtrl.text.trim(),
      "email": _companyEmailCtrl.text.trim(),
      "faxNo": _companyFaxCtrl.text.trim(),
      "tradeLicenseNo": _tradeLicenseNoCtrl.text.trim(),
      "establishmentType": _establishmentTypeCtrl.text.trim(),
      "riskType": _selectedRiskType,
      "supervisor1": _supervisor1Ctrl.text.trim(),
      "supervisor2": _supervisor2Ctrl.text.trim(),
      "noOfEmployees": _noOfEmployeesCtrl.text.trim(),
      "vatNo": _vatNoCtrl.text.trim(),
      "establishedDate": _formatDate(_establishedDateCtrl.text.trim()),
      "issueDate": _formatDate(_issueDateCtrl.text.trim()),
      "expiryDate": _formatDate(_expiryDateCtrl.text.trim()),
      "emirateId": _selectedEmirateId.toString(),
      "cityId": _selectedCityId.toString(),
      "locationId": _selectedLocationId.toString(),
    };

    final result = await Apis.updateCompany(data);
    setState(() => _isSaving = false);

    if (result['success'] == true) {
      ref
          .read(profileProvider.notifier)
          .fetchProfileDetails(widget.customerId, widget.customerType);

      if (mounted) {
        await showSuccessBottomSheet(
          context,
          message: t.t('edit.companyUpdated'),
          refNo: widget.customerId,
          isAr: isArabic,
        );
        if (mounted) Navigator.pop(context, true);
      }
    } else {
      _showSnack(result['message'] ?? 'Update failed', isError: true);
    }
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

  // ── BOTTOM SHEET PICKER ───────────────────────────────────
  void _showLookupPicker<T>({
    required String title,
    required AsyncValue<List<T>> asyncList,
    required int selectedId,
    required int Function(T) getId,
    required String Function(T, bool) getName,
    required bool isArabic,
    required ValueChanged<int> onSelected,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    asyncList.whenData((list) {
      final searchCtrl = TextEditingController();

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              final query = searchCtrl.text.toLowerCase();
              final filtered = query.isEmpty
                  ? list
                  : list.where((item) {
                      final name = getName(item, isArabic).toLowerCase();
                      return name.contains(query);
                    }).toList();

              return Container(
                height: MediaQuery.of(context).size.height * 0.7,
                decoration: BoxDecoration(
                  color: isDark ? scheme.surfaceContainerHigh : scheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant.withValues(alpha: .3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [kGradStart, kGradEnd],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.list_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: kGradMiddle.withValues(alpha: .1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${filtered.length}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: kGradMiddle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: searchCtrl,
                        onChanged: (_) => setSheetState(() {}),
                        style: TextStyle(fontSize: 14, color: scheme.onSurface),
                        decoration: InputDecoration(
                          hintText: ref
                              .read(languageProvider.notifier)
                              .t('edit.search'),
                          hintStyle: TextStyle(
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: .5,
                            ),
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: .5,
                            ),
                            size: 20,
                          ),
                          filled: true,
                          fillColor: isDark
                              ? scheme.surfaceContainerHighest
                              : scheme.surfaceContainerLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.search_off_rounded,
                                    size: 40,
                                    color: scheme.onSurfaceVariant.withValues(
                                      alpha: .3,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    ref
                                        .read(languageProvider.notifier)
                                        .t('search.noResults'),
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant.withValues(
                                        alpha: .5,
                                      ),
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 2),
                              itemBuilder: (_, i) {
                                final item = filtered[i];
                                final itemId = getId(item);
                                final isSelected = itemId == selectedId;
                                final name = getName(item, isArabic);

                                return InkWell(
                                  onTap: () {
                                    onSelected(itemId);
                                    Navigator.pop(ctx);
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? kGradMiddle.withValues(alpha: .12)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                      border: isSelected
                                          ? Border.all(
                                              color: kGradMiddle.withValues(
                                                alpha: .3,
                                              ),
                                              width: 1,
                                            )
                                          : null,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            name,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? kGradMiddle
                                                  : scheme.onSurface,
                                            ),
                                          ),
                                        ),
                                        if (isSelected)
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            color: kGradMiddle,
                                            size: 20,
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    });
  }

  // ── RISK TYPE PICKER ──────────────────────────────────────
  void _showRiskTypePicker(bool isArabic) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final riskTypes = [
      {'value': 'Low Risk', 'labelEn': 'Low Risk', 'labelAr': 'خطر منخفض'},
      {
        'value': 'Medium Risk',
        'labelEn': 'Medium Risk',
        'labelAr': 'خطر متوسط',
      },
      {'value': 'High Risk', 'labelEn': 'High Risk', 'labelAr': 'خطر عالي'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ref.read(languageProvider.notifier).t('edit.selectRiskType'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              ...riskTypes.map((rt) {
                final value = rt['value']!;
                final label = isArabic ? rt['labelAr']! : rt['labelEn']!;
                final isSelected = _selectedRiskType == value;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () {
                      setState(() => _selectedRiskType = value);
                      Navigator.pop(ctx);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? kGradMiddle.withValues(alpha: .12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? kGradMiddle.withValues(alpha: .3)
                              : scheme.outlineVariant.withValues(
                                  alpha: isDark ? .4 : .5,
                                ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 22,
                            color: isSelected
                                ? kGradMiddle
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? kGradMiddle
                                    : scheme.onSurface,
                              ),
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: kGradMiddle,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  // ── LANGUAGE PICKER ───────────────────────────────────────
  void _showLanguagePicker(bool isArabic) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ref.read(languageProvider.notifier).t('edit.selectLanguage'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _languageOption(
                ctx,
                'en',
                ref.read(languageProvider.notifier).t('lang.english'),
                Icons.language_rounded,
              ),
              const SizedBox(height: 8),
              _languageOption(
                ctx,
                'ar',
                ref.read(languageProvider.notifier).t('lang.arabic'),
                Icons.translate_rounded,
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _languageOption(
    BuildContext ctx,
    String value,
    String label,
    IconData icon,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = _selectedLanguage == value;

    return InkWell(
      onTap: () {
        setState(() => _selectedLanguage = value);
        Navigator.pop(ctx);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? kGradMiddle.withValues(alpha: .12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? kGradMiddle.withValues(alpha: .3)
                : scheme.outlineVariant.withValues(alpha: .4),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? kGradMiddle : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? kGradMiddle : scheme.onSurface,
              ),
            ),
            const Spacer(),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: kGradMiddle,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  // ── GENDER PICKER ─────────────────────────────────────────
  void _showGenderPicker(bool isArabic) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ref.read(languageProvider.notifier).t('edit.selectGender'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _genderOption(
                ctx,
                'M',
                ref.read(languageProvider.notifier).t('edit.male'),
                Icons.male_rounded,
                isArabic,
              ),
              const SizedBox(height: 8),
              _genderOption(
                ctx,
                'F',
                ref.read(languageProvider.notifier).t('edit.female'),
                Icons.female_rounded,
                isArabic,
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _genderOption(
    BuildContext ctx,
    String value,
    String label,
    IconData icon,
    bool isArabic,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = _selectedGender == value;

    return InkWell(
      onTap: () {
        setState(() => _selectedGender = value);
        Navigator.pop(ctx);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? kGradMiddle.withValues(alpha: .12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? kGradMiddle.withValues(alpha: .3)
                : scheme.outlineVariant.withValues(alpha: .4),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? kGradMiddle : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? kGradMiddle : scheme.onSurface,
              ),
            ),
            const Spacer(),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: kGradMiddle,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  // ── DROPDOWN ROW ──────────────────────────────────────────
  Widget _buildDropdownRow<T>({
    required String label,
    required AsyncValue<List<T>> asyncList,
    required int selectedId,
    required int Function(T) getId,
    required String Function(T, bool) getName,
    required bool isArabic,
    required ValueChanged<int> onSelected,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    final displayName = asyncList.when(
      data: (list) {
        final match = list
            .where((item) => getId(item) == selectedId)
            .firstOrNull;
        if (match == null) {
          return ref.read(languageProvider.notifier).t('common.select');
        }
        return getName(match, isArabic);
      },
      loading: () => '...',
      error: (_, _) => 'N/A',
    );

    final isLoading = displayName == '...';

    return InkWell(
      onTap: isLoading
          ? null
          : () => _showLookupPicker<T>(
              title: label,
              asyncList: asyncList,
              selectedId: selectedId,
              getId: getId,
              getName: getName,
              isArabic: isArabic,
              onSelected: onSelected,
            ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHighest
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .3 : .5),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: kGradMiddle,
                    ),
                  ),
                  const SizedBox(height: 4),
                  isLoading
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
                          displayName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: scheme.onSurfaceVariant,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  // ── STRING DROPDOWN ROW (for Risk Type) ───────────────────
  Widget _buildStringDropdownRow({
    required String label,
    required String selectedValue,
    required bool isArabic,
    required VoidCallback onTap,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    String displayName;
    if (selectedValue.isEmpty) {
      displayName = ref.read(languageProvider.notifier).t('common.select');
    } else {
      // Map English value to Arabic if needed
      if (isArabic) {
        switch (selectedValue) {
          case 'Low Risk':
            displayName = ref.read(languageProvider.notifier).t('edit.lowRisk');
            break;
          case 'Medium Risk':
            displayName = ref
                .read(languageProvider.notifier)
                .t('edit.mediumRisk');
            break;
          case 'High Risk':
            displayName = ref
                .read(languageProvider.notifier)
                .t('edit.highRisk');
            break;
          default:
            displayName = selectedValue;
        }
      } else {
        displayName = selectedValue;
      }
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHighest
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .3 : .5),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: kGradMiddle,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: scheme.onSurfaceVariant,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  // ── TEXT FIELD ─────────────────────────────────────────────
  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required ColorScheme scheme,
    required bool isDark,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    IconData? icon,
    VoidCallback? onTap,
    String? hintText,
  }) {
    final isLocked = readOnly && onTap == null;

    return Opacity(
      opacity: isLocked ? 0.6 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHighest
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .3 : .5),
          ),
        ),
        child: TextField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          keyboardType: keyboardType,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: kGradMiddle,
            ),
            hintText: hintText,
            hintStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: scheme.onSurfaceVariant.withValues(alpha: .4),
              fontStyle: FontStyle.italic,
            ),
            floatingLabelBehavior: FloatingLabelBehavior.always,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon: icon != null
                ? Icon(icon, size: 20, color: scheme.onSurfaceVariant)
                : null,
          ),
        ),
      ),
    );
  }

  // ── SECTION HEADER ────────────────────────────────────────
  Widget _buildSectionHeader(
    String title,
    IconData icon,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradEnd]),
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
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  // ── DISCLAIMER CHECKBOX ───────────────────────────────────
  Widget _buildDisclaimerCheckbox(
    bool isArabic,
    ColorScheme scheme,
    bool isDark,
  ) {
    final t = ref.read(languageProvider.notifier);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _disclaimerAccepted
              ? kGradMiddle.withValues(alpha: .4)
              : scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
          width: _disclaimerAccepted ? 1.5 : 1,
        ),
        boxShadow: _disclaimerAccepted
            ? [
                BoxShadow(
                  color: kGradMiddle.withValues(alpha: .08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: InkWell(
        onTap: () => setState(() => _disclaimerAccepted = !_disclaimerAccepted),
        borderRadius: BorderRadius.circular(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              width: 24,
              height: 24,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                gradient: _disclaimerAccepted
                    ? const LinearGradient(colors: [kGradStart, kGradEnd])
                    : null,
                color: _disclaimerAccepted
                    ? null
                    : (isDark
                          ? scheme.surfaceContainerHighest
                          : scheme.surfaceContainerLow),
                borderRadius: BorderRadius.circular(7),
                border: _disclaimerAccepted
                    ? null
                    : Border.all(
                        color: scheme.outlineVariant.withValues(
                          alpha: isDark ? .5 : .7,
                        ),
                        width: 1.5,
                      ),
                boxShadow: _disclaimerAccepted
                    ? [
                        BoxShadow(
                          color: kGradMiddle.withValues(alpha: .3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [],
              ),
              child: _disclaimerAccepted
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 16,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.gavel_rounded,
                        size: 14,
                        color: _disclaimerAccepted
                            ? kGradMiddle
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        t.t('edit.disclaimer'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _disclaimerAccepted
                              ? kGradMiddle
                              : scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.t('edit.disclaimerText'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── BUILD
  // ══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('profile.editProfile'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('profile.category'),
              icon: _isCompany ? Icons.business_rounded : Icons.edit_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: _isCompany
                  ? _buildCompanyForm(isArabic, t, scheme, isDark)
                  : _buildCustomerForm(isArabic, t, scheme, isDark),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── CUSTOMER FORM
  // ══════════════════════════════════════════════════════════
  Widget _buildCustomerForm(
    bool isArabic,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final countries = ref.watch(countriesProvider);
    final emirates = ref.watch(emiratesProvider);
    final cities = ref.watch(emirateCitiesProvider);
    final locations = ref.watch(locationsProvider);
    final isUAE = _selectedNationalityId == 225;

    _fullNameCtrl.text = isArabic
        ? widget.profile!.arabicName
        : widget.profile!.englishName;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Personal Info ──
          _buildSectionHeader(
            t.t('profile.personalInfo'),
            Icons.person_outline_rounded,
            scheme,
            isDark,
          ),
          _buildTextField(
            label: t.t('profile.titleLabel'),
            controller: _titleCtrl,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.fullName'),
            controller: _fullNameCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: Icons.lock_rounded,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.dob'),
            controller: _dobCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: Icons.calendar_today_rounded,
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.tryParse(_dobCtrl.text) ?? DateTime(1990),
                firstDate: DateTime(1920),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                _dobCtrl.text =
                    '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
              }
            },
          ),
          const SizedBox(height: 12),
          // Gender
          InkWell(
            onTap: () => _showGenderPicker(isArabic),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isDark
                    ? scheme.surfaceContainerHighest
                    : scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? .3 : .5,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.t('edit.gender'),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: kGradMiddle,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _selectedGender == 'M'
                              ? t.t('edit.male')
                              : t.t('edit.female'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: scheme.onSurfaceVariant,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Nationality
          _buildDropdownRow<LookupCountry>(
            label: t.t('profile.nationality'),
            asyncList: countries,
            selectedId: _selectedNationalityId,
            getId: (c) => c.id,
            getName: (c, ar) => c.name(ar),
            isArabic: isArabic,
            onSelected: (id) => setState(() => _selectedNationalityId = id),
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          // Language
          InkWell(
            onTap: () => _showLanguagePicker(isArabic),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isDark
                    ? scheme.surfaceContainerHighest
                    : scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? .3 : .5,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.t('edit.language'),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: kGradMiddle,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _selectedLanguage == 'ar'
                              ? t.t('lang.arabic')
                              : t.t('lang.english'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: scheme.onSurfaceVariant,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Contact Info ──
          _buildSectionHeader(
            t.t('profile.contactInfo'),
            Icons.phone_rounded,
            scheme,
            isDark,
          ),
          _buildTextField(
            label: t.t('profile.email'),
            controller: _emailCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: Icons.lock_rounded,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.mobile'),
            controller: _mobileCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: Icons.lock_rounded,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.homePhone'),
            controller: _phoneCtrl,
            scheme: scheme,
            isDark: isDark,
            keyboardType: TextInputType.phone,
            hintText: t.t('edit.phoneHint'),
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.fax'),
            controller: _faxCtrl,
            scheme: scheme,
            isDark: isDark,
            keyboardType: TextInputType.phone,
            hintText: t.t('edit.faxHint'),
          ),
          const SizedBox(height: 20),

          // ── Identity Docs ──
          _buildSectionHeader(
            t.t('profile.identityDocs'),
            Icons.badge_rounded,
            scheme,
            isDark,
          ),
          _buildTextField(
            label: t.t('profile.emiratesId'),
            controller: _idnCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: Icons.lock_rounded,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.idExpiry'),
            controller: _idnExpiryCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: Icons.lock_rounded,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.passportNo'),
            controller: _passportCtrl,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.passportExpiry'),
            controller: _passportExpiryCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: Icons.calendar_today_rounded,
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate:
                    DateTime.tryParse(_passportExpiryCtrl.text) ??
                    DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime(2040),
              );
              if (picked != null) {
                _passportExpiryCtrl.text =
                    '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
              }
            },
          ),
          const SizedBox(height: 20),

          // ── Employment ──
          _buildSectionHeader(
            t.t('profile.employment'),
            Icons.work_rounded,
            scheme,
            isDark,
          ),
          _buildTextField(
            label: t.t('profile.employer'),
            controller: _employerCtrl,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.occupation'),
            controller: _occupationCtrl,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 20),

          // ── Location ──
          _buildSectionHeader(
            t.t('profile.locationInfo'),
            Icons.location_on_rounded,
            scheme,
            isDark,
          ),
          _buildDropdownRow<LookupEmirate>(
            label: t.t('profile.emirate'),
            asyncList: emirates,
            selectedId: _selectedEmirateId,
            getId: (e) => e.id,
            getName: (e, ar) => e.name(ar),
            isArabic: isArabic,
            onSelected: (id) => setState(() => _selectedEmirateId = id),
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildDropdownRow<LookupCity>(
            label: t.t('profile.city'),
            asyncList: cities,
            selectedId: _selectedCityId,
            getId: (c) => c.id,
            getName: (c, ar) => c.name(ar),
            isArabic: isArabic,
            onSelected: (id) => setState(() => _selectedCityId = id),
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildDropdownRow<LookupLocation>(
            label: t.t('profile.location'),
            asyncList: locations,
            selectedId: _selectedLocationId,
            getId: (l) => l.id,
            getName: (l, ar) => l.name(ar),
            isArabic: isArabic,
            onSelected: (id) => setState(() => _selectedLocationId = id),
            scheme: scheme,
            isDark: isDark,
          ),

          // ── Family Info (UAE only) ──
          if (isUAE) ...[
            const SizedBox(height: 20),
            _buildSectionHeader(
              t.t('profile.familyInfo'),
              Icons.family_restroom_rounded,
              scheme,
              isDark,
            ),
            _buildTextField(
              label: t.t('profile.familyBook'),
              controller: _familyBookCtrl,
              scheme: scheme,
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              label: t.t('profile.familyMembers'),
              controller: _familyMembersCtrl,
              scheme: scheme,
              isDark: isDark,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              label: t.t('profile.familyNo'),
              controller: _familyNoCtrl,
              scheme: scheme,
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              label: t.t('profile.edbaraNo'),
              controller: _edbaraNoCtrl,
              scheme: scheme,
              isDark: isDark,
            ),
          ],
          const SizedBox(height: 24),

          // ── Disclaimer ──
          _buildDisclaimerCheckbox(isArabic, scheme, isDark),
          const SizedBox(height: 20),

          // ── Save Button ──
          _buildSaveButton(isArabic, scheme, isDark, _saveCustomerProfile),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── COMPANY FORM
  // ══════════════════════════════════════════════════════════
  Widget _buildCompanyForm(
    bool isArabic,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final emirates = ref.watch(emiratesProvider);
    final cities = ref.watch(emirateCitiesProvider);
    final locations = ref.watch(locationsProvider);

    // ── isFujLicense == true → lock these fields:
    //    License No, Company Name EN, Company Name AR, Owner,
    //    Phone Number, Established Date, Issue Date, Expiry Date
    //
    // ── isFujLicense == false → lock these fields:
    //    License No, Company Name EN, Company Name AR

    final bool lockLicenseNo = true; // always locked
    final bool lockCompanyNameEn = true; // always locked
    final bool lockCompanyNameAr = true; // always locked
    final bool lockOwner = _isFujLicense;
    final bool lockPhone = _isFujLicense;
    final bool lockEstablishedDate = _isFujLicense;
    final bool lockIssueDate = _isFujLicense;
    final bool lockExpiryDate = _isFujLicense;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Fujairah License Badge ──
          if (_isFujLicense)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: kGold.withValues(alpha: isDark ? .12 : .08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: kGold.withValues(alpha: .3),
                  width: .5,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, size: 18, color: kGold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ref
                          .read(languageProvider.notifier)
                          .t('edit.licenseNotEditable'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: kGold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ── Company Information ──
          _buildSectionHeader(
            t.t('profile.companyInfo'),
            Icons.business_rounded,
            scheme,
            isDark,
          ),
          _buildTextField(
            label: t.t('profile.licenseNo'),
            controller: _tradeLicenseNoCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: lockLicenseNo,
            icon: lockLicenseNo ? Icons.lock_rounded : null,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.companyNameEn'),
            controller: _companyNameEnCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: lockCompanyNameEn,
            icon: lockCompanyNameEn ? Icons.lock_rounded : null,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.companyNameAr'),
            controller: _companyNameArCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: lockCompanyNameAr,
            icon: lockCompanyNameAr ? Icons.lock_rounded : null,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.owner'),
            controller: _ownerCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: lockOwner,
            icon: lockOwner ? Icons.lock_rounded : null,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.establishmentType'),
            controller: _establishmentTypeCtrl,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          // ── Risk Type Dropdown ──
          _buildStringDropdownRow(
            label: t.t('profile.riskType'),
            selectedValue: _selectedRiskType,
            isArabic: isArabic,
            onTap: () => _showRiskTypePicker(isArabic),
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.noOfEmployees'),
            controller: _noOfEmployeesCtrl,
            scheme: scheme,
            isDark: isDark,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 20),

          // ── Contact Information ──
          _buildSectionHeader(
            t.t('profile.contactInfo'),
            Icons.phone_rounded,
            scheme,
            isDark,
          ),
          _buildTextField(
            label: t.t('profile.mobile'),
            controller: _companyMobileCtrl,
            scheme: scheme,
            isDark: isDark,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('edit.contactNoPhone'),
            controller: _contactNoCtrl,
            scheme: scheme,
            isDark: isDark,
            keyboardType: TextInputType.phone,
            readOnly: lockPhone,
            icon: lockPhone ? Icons.lock_rounded : null,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.email'),
            controller: _companyEmailCtrl,
            scheme: scheme,
            isDark: isDark,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.fax'),
            controller: _companyFaxCtrl,
            scheme: scheme,
            isDark: isDark,
            keyboardType: TextInputType.phone,
            hintText: t.t('profile.faxHint'),
          ),
          const SizedBox(height: 20),

          // ── Trade License Dates ──
          _buildSectionHeader(
            t.t('profile.tradeLicense'),
            Icons.description_rounded,
            scheme,
            isDark,
          ),
          _buildTextField(
            label: t.t('profile.establishedDate'),
            controller: _establishedDateCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: lockEstablishedDate
                ? Icons.lock_rounded
                : Icons.calendar_today_rounded,
            onTap: lockEstablishedDate
                ? null
                : () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          DateTime.tryParse(_establishedDateCtrl.text) ??
                          DateTime.now(),
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      _establishedDateCtrl.text =
                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                    }
                  },
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.issueDate'),
            controller: _issueDateCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: lockIssueDate
                ? Icons.lock_rounded
                : Icons.calendar_today_rounded,
            onTap: lockIssueDate
                ? null
                : () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          DateTime.tryParse(_issueDateCtrl.text) ??
                          DateTime.now(),
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      _issueDateCtrl.text =
                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                    }
                  },
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('profile.expiryDate'),
            controller: _expiryDateCtrl,
            scheme: scheme,
            isDark: isDark,
            readOnly: true,
            icon: lockExpiryDate
                ? Icons.lock_rounded
                : Icons.calendar_today_rounded,
            onTap: lockExpiryDate
                ? null
                : () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          DateTime.tryParse(_expiryDateCtrl.text) ??
                          DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2040),
                    );
                    if (picked != null) {
                      _expiryDateCtrl.text =
                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                    }
                  },
          ),
          const SizedBox(height: 20),

          // ── Tax & Supervisors ──
          _buildSectionHeader(
            t.t('edit.taxSupervisors'),
            Icons.receipt_long_rounded,
            scheme,
            isDark,
          ),
          _buildTextField(
            label: t.t('profile.vatNo'),
            controller: _vatNoCtrl,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('edit.supervisor1'),
            controller: _supervisor1Ctrl,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: t.t('edit.supervisor2'),
            controller: _supervisor2Ctrl,
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 20),

          // ── Location ──
          _buildSectionHeader(
            t.t('profile.location'),
            Icons.location_on_rounded,
            scheme,
            isDark,
          ),
          _buildDropdownRow<LookupEmirate>(
            label: t.t('profile.emirate'),
            asyncList: emirates,
            selectedId: _selectedEmirateId,
            getId: (e) => e.id,
            getName: (e, ar) => e.name(ar),
            isArabic: isArabic,
            onSelected: (id) => setState(() => _selectedEmirateId = id),
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildDropdownRow<LookupCity>(
            label: t.t('profile.city'),
            asyncList: cities,
            selectedId: _selectedCityId,
            getId: (c) => c.id,
            getName: (c, ar) => c.name(ar),
            isArabic: isArabic,
            onSelected: (id) => setState(() => _selectedCityId = id),
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildDropdownRow<LookupLocation>(
            label: t.t('profile.location'),
            asyncList: locations,
            selectedId: _selectedLocationId,
            getId: (l) => l.id,
            getName: (l, ar) => l.name(ar),
            isArabic: isArabic,
            onSelected: (id) => setState(() => _selectedLocationId = id),
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(height: 24),

          // ── Disclaimer ──
          _buildDisclaimerCheckbox(isArabic, scheme, isDark),
          const SizedBox(height: 20),

          // ── Save Button ──
          _buildSaveButton(isArabic, scheme, isDark, _saveCompanyProfile),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ── SAVE BUTTON (shared)
  // ══════════════════════════════════════════════════════════
  Widget _buildSaveButton(
    bool isArabic,
    ColorScheme scheme,
    bool isDark,
    VoidCallback onSave,
  ) {
    final t = ref.read(languageProvider.notifier);
    return GestureDetector(
      onTap: (_isSaving || !_disclaimerAccepted) ? null : onSave,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: (!_disclaimerAccepted || _isSaving)
                ? [
                    kGradMiddle.withValues(alpha: .3),
                    kGradEnd.withValues(alpha: .3),
                  ]
                : [kGradStart, kGradMiddle, kGradEnd],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: (!_disclaimerAccepted || _isSaving)
              ? []
              : [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: .35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _isSaving
              ? [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    t.t('edit.saving'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ]
              : [
                  Icon(
                    Icons.save_rounded,
                    size: 18,
                    color: _disclaimerAccepted
                        ? Colors.white
                        : Colors.white.withValues(alpha: .5),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t.t('edit.saveChanges'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _disclaimerAccepted
                          ? Colors.white
                          : Colors.white.withValues(alpha: .5),
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
        ),
      ),
    );
  }
}
