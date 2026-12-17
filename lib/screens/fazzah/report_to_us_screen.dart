import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/models/complaint_type_report_to_us.dart';
import 'package:smartfujairah/models/report_to_us_model.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/info/report_to_us_provider.dart';
import 'package:smartfujairah/widgets/common/bottom_sheet_response.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class ReportToUsScreen extends ConsumerStatefulWidget {
  const ReportToUsScreen({super.key});

  @override
  ConsumerState<ReportToUsScreen> createState() => _ReportToUsScreenState();
}

class _ReportToUsScreenState extends ConsumerState<ReportToUsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtr = TextEditingController();
  final _emailCtr = TextEditingController();
  final _emiratesCtr = TextEditingController();
  final _mobileCtr = TextEditingController();
  final _otherTypeCtr = TextEditingController();
  final _witnessCtr = TextEditingController();
  final _detailsCtr = TextEditingController();
  final _suggestionCtr = TextEditingController();

  ComplaintTypeModel? _selectedComplaintType;
  bool _isOtherSelected = false;

  final List<String> _witnesses = [];
  final List<PlatformFile> _files = [];

  int _currentStep = 0;
  int _stepDirection = 1;

  bool _isPickingFiles = false;

  static const int _totalSteps = 3;
  bool _validateAttachments() {
    final t = ref.read(languageProvider.notifier);

    if (_files.isEmpty) {
      _showSnack(t.t('report.attachmentRequired'), isError: true);
      return false;
    }

    return true;
  }

  @override
  void initState() {
    super.initState();

    _prefillUserData();

    Future.microtask(() {
      ref.read(complaintTypesProvider.notifier).fetchComplaintTypes();
    });
  }

  void _prefillUserData() {
    final user = ref.read(userProvider);

    if (user != null) {
      _nameCtr.text = user.fullNameEn ?? '';
      _emailCtr.text = user.email ?? '';
      _emiratesCtr.text = user.idn ?? '';
      _mobileCtr.text = user.mobile ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtr.dispose();
    _emailCtr.dispose();
    _emiratesCtr.dispose();
    _mobileCtr.dispose();
    _otherTypeCtr.dispose();
    _witnessCtr.dispose();
    _detailsCtr.dispose();
    _suggestionCtr.dispose();

    super.dispose();
  }

  // ============================================================
  // STEP NAVIGATION
  // ============================================================

  void _nextStep() {
    if (!_validateCurrentStep()) return;
    if (_currentStep >= _totalSteps - 1) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _stepDirection = 1;
      _currentStep++;
    });
  }

  void _previousStep() {
    if (_currentStep <= 0) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _stepDirection = -1;
      _currentStep--;
    });
  }

  void _goToStep(int step) {
    if (step < 0 || step >= _totalSteps || step == _currentStep) return;

    if (step > _currentStep) {
      for (int i = _currentStep; i < step; i++) {
        if (!_validateStep(i)) return;
      }
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _stepDirection = step > _currentStep ? 1 : -1;
      _currentStep = step;
    });
  }

  bool _validateCurrentStep() {
    return _validateStep(_currentStep);
  }

  bool _validateStep(int step) {
    final t = ref.read(languageProvider.notifier);

    if (step == 0) {
      return _formKey.currentState?.validate() ?? false;
    }

    if (step == 1) {
      final formValid = _formKey.currentState?.validate() ?? false;

      if (_selectedComplaintType == null) {
        _showSnack(t.t('report.selectComplaintType'), isError: true);
        return false;
      }

      if (_isOtherSelected && _otherTypeCtr.text.trim().isEmpty) {
        _showSnack(t.t('report.specifyType'), isError: true);
        return false;
      }

      return formValid;
    }

    if (step == 2) {
      return _validateAttachments();
    }

    return true;
  }
  // ============================================================
  // WITNESSES
  // ============================================================

  void _addWitness() {
    final name = _witnessCtr.text.trim();

    if (name.isEmpty) return;

    setState(() {
      _witnesses.add(name);
      _witnessCtr.clear();
    });
  }

  void _removeWitness(int index) {
    setState(() {
      _witnesses.removeAt(index);
    });
  }

  // ============================================================
  // FILE PICKER
  // Uses the standard file_picker API.
  // ============================================================

  Future<void> _pickFiles() async {
    if (_isPickingFiles) return;

    setState(() {
      _isPickingFiles = true;
    });

    try {
      final List<PlatformFile> result = await FilePicker.pickFiles();

      if (!mounted || result.isEmpty) return;

      setState(() {
        for (final file in result) {
          final alreadyExists = _files.any(
            (existing) =>
                existing.name == file.name && existing.path == file.path,
          );

          if (!alreadyExists) {
            _files.add(file);
          }
        }
      });
    } catch (e) {
      if (mounted) {
        _showSnack('Unable to select files. Please try again.', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPickingFiles = false;
        });
      }
    }
  }

  void _removeFile(int index) {
    setState(() {
      _files.removeAt(index);
    });
  }

  // ============================================================
  // SUBMISSION
  // ============================================================

  Future<void> _submit() async {
    if (_currentStep != 2) return;

    final t = ref.read(languageProvider.notifier);
    final isArabic = ref.read(languageProvider).isRTL;

    if (!_validatePersonalDetails()) {
      setState(() {
        _stepDirection = -1;
        _currentStep = 0;
      });
      return;
    }

    if (!_validateComplaintDetails()) {
      setState(() {
        _stepDirection = -1;
        _currentStep = 1;
      });
      return;
    }
    if (!_validateAttachments()) {
      return;
    }
    final confirmed = await DialogUtils.showConfirmation(
      context,
      t.t('common.confirmText'),
    );

    if (confirmed != true || !mounted) return;
    final user = ref.read(userProvider);

    final complaintTypeValue = _isOtherSelected
        ? _otherTypeCtr.text.trim()
        : (isArabic
              ? _selectedComplaintType!.nameAr
              : _selectedComplaintType!.nameEn);

    final int customerId = int.tryParse('${user?.id ?? 0}') ?? 0;

    final request = ReportToUsRequest(
      name: _nameCtr.text.trim(),
      email: _emailCtr.text.trim(),
      phoneNumber: _mobileCtr.text.trim(),
      complaintText: _detailsCtr.text.trim(),
      complaintSubject: complaintTypeValue,
      notes: _suggestionCtr.text.trim(),
      witnessName: _witnesses.isNotEmpty ? _witnesses.join(', ') : '',
      witnessCount: _witnesses.length,
      complaintAgainst: complaintTypeValue,
      customerType: user?.customerType ?? 'Customer',
      customerId: customerId,
      userId: 157,
      files: _files,
    );

    final notifier = ref.read(reportSubmissionProvider.notifier);
    final success = await notifier.submit(request);

    if (!mounted) return;

    if (success) {
      final submissionState = ref.read(reportSubmissionProvider);

      showSuccessBottomSheet(
        context,
        message: t.t('report.submitSuccess'),
        refNo: submissionState.successRefNo ?? '',
        isAr: isArabic,
      );
    } else {
      final error = ref.read(reportSubmissionProvider).error ?? '';

      _showSnack(_getErrorMessage(error, t), isError: true);
    }
  }

  bool _validatePersonalDetails() {
    final t = ref.read(languageProvider.notifier);

    if (_nameCtr.text.trim().isEmpty) {
      _showSnack(t.t('report.required'), isError: true);
      return false;
    }

    if (_emailCtr.text.trim().isEmpty) {
      _showSnack(t.t('report.required'), isError: true);
      return false;
    }

    if (!RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$')
        .hasMatch(_emailCtr.text.trim())) {
      _showSnack(t.t('report.invalidEmail'), isError: true);
      return false;
    }

    if (!RegExp(r'^784\d{12}$').hasMatch(_emiratesCtr.text.trim())) {
      _showSnack(t.t('report.invalidEmiratesId'), isError: true);
      return false;
    }

    if (_mobileCtr.text.trim().isEmpty) {
      _showSnack(t.t('report.required'), isError: true);
      return false;
    }

    return true;
  }

  bool _validateComplaintDetails() {
    final t = ref.read(languageProvider.notifier);

    if (_selectedComplaintType == null) {
      _showSnack(t.t('report.selectComplaintType'), isError: true);
      return false;
    }

    if (_isOtherSelected && _otherTypeCtr.text.trim().isEmpty) {
      _showSnack(t.t('report.specifyType'), isError: true);
      return false;
    }

    if (_detailsCtr.text.trim().isEmpty) {
      _showSnack(t.t('report.enterDetails'), isError: true);
      return false;
    }

    return true;
  }

  String _getErrorMessage(String error, LanguageNotifier t) {
    if (error.startsWith('status_')) {
      final code = error.replaceFirst('status_', '');
      return '${t.t('report.submitFailed')} ($code)';
    }

    if (error == 'connection_error') {
      return t.t('report.connectionError');
    }

    if (error == 'unexpected_error') {
      return t.t('report.unexpectedError');
    }

    if (error.isNotEmpty) return error;

    return t.t('report.submitFailedRetry');
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));

    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final reportState = ref.watch(reportSubmissionProvider);
    final complaintTypesState = ref.watch(complaintTypesProvider);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('report.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('report.category'),
              icon: Icons.shield_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (_currentStep > 0) {
                  _previousStep();
                } else if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/suggestions&complaints');
                }
              },
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  children: [
                    _buildInfoBanner(t, scheme, isDark),
                    const SizedBox(height: 16),
                    _buildStepIndicator(t, scheme, isDark),
                    const SizedBox(height: 16),
                    ClipRect(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        reverseDuration: const Duration(milliseconds: 350),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          final isCurrent =
                              child.key == ValueKey<int>(_currentStep);

                          final offset = isCurrent
                              ? Offset(_stepDirection.toDouble(), 0)
                              : Offset(-_stepDirection.toDouble(), 0);

                          return SlideTransition(
                            position:
                                Tween<Offset>(
                                  begin: offset,
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeOutCubic,
                                  ),
                                ),
                            child: child,
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey<int>(_currentStep),
                          child: _buildCurrentStep(
                            t: t,
                            scheme: scheme,
                            isDark: isDark,
                            complaintTypesState: complaintTypesState,
                            isArabic: isArabic,
                            isSubmitting: reportState.isSubmitting,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildNavigationButtons(
                      t,
                      scheme,
                      isDark,
                      reportState.isSubmitting,
                    ),
                    const SizedBox(height: 12),
                    _buildSecurityNote(t, scheme),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CURRENT STEP CONTENT
  // ============================================================

  Widget _buildCurrentStep({
    required LanguageNotifier t,
    required ColorScheme scheme,
    required bool isDark,
    required ComplaintTypesState complaintTypesState,
    required bool isArabic,
    required bool isSubmitting,
  }) {
    switch (_currentStep) {
      case 0:
        return _buildReporterStep(t, scheme, isDark);

      case 1:
        return _buildComplaintStep(
          t,
          scheme,
          isDark,
          complaintTypesState,
          isArabic,
        );

      case 2:
        return _buildAttachmentStep(t, scheme, isDark, isSubmitting);

      default:
        return const SizedBox.shrink();
    }
  }

  // ============================================================
  // STEP 1: REPORTER DETAILS
  // ============================================================

  Widget _buildReporterStep(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return _buildSectionCard(
      icon: Icons.person_outline_rounded,
      title: t.t('report.reporterDetails'),
      stepNumber: '1',
      t: t,
      scheme: scheme,
      isDark: isDark,
      children: [
        _buildRow([
          _GovField(
            label: t.t('report.fullName'),
            controller: _nameCtr,
            icon: Icons.badge_outlined,
            scheme: scheme,
            isDark: isDark,
            isRequired: true,
            validator: (v) =>
                (v?.trim().isEmpty ?? true) ? t.t('report.required') : null,
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                RegExp(r'[a-zA-Z\u0600-\u06FF\s]'),
              ),
            ],
          ),
          _GovField(
            label: t.t('report.email'),
            controller: _emailCtr,
            icon: Icons.email_outlined,
            scheme: scheme,
            isDark: isDark,
            isRequired: true,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v?.trim().isEmpty ?? true) {
                return t.t('report.required');
              }

              if (!RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$')
                  .hasMatch(v!.trim())) {
                return t.t('report.invalidEmail');
              }

              return null;
            },
          ),
        ]),
        _buildRow([
          _GovField(
            label: t.t('report.emiratesId'),
            controller: _emiratesCtr,
            icon: Icons.credit_card_outlined,
            hint: '784xxxxxxxxxxxx',
            scheme: scheme,
            isDark: isDark,
            isRequired: true,
            maxLength: 15,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (v) {
              if (v?.trim().isEmpty ?? true) {
                return t.t('report.required');
              }

              if (!RegExp(r'^784\d{12}$').hasMatch(v!.trim())) {
                return t.t('report.invalidEmiratesId');
              }

              return null;
            },
          ),
          _GovField(
            label: t.t('report.mobile'),
            controller: _mobileCtr,
            icon: Icons.phone_outlined,
            scheme: scheme,
            isDark: isDark,
            isRequired: true,
            maxLength: 10,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (v) =>
                (v?.trim().isEmpty ?? true) ? t.t('report.required') : null,
          ),
        ]),
      ],
    );
  }

  // ============================================================
  // STEP 2: COMPLAINT DETAILS
  // ============================================================

  Widget _buildComplaintStep(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    ComplaintTypesState complaintTypesState,
    bool isArabic,
  ) {
    return _buildSectionCard(
      icon: Icons.report_outlined,
      title: t.t('report.complaintData'),
      stepNumber: '2',
      t: t,
      scheme: scheme,
      isDark: isDark,
      children: [
        _GovLabel(
          label: t.t('report.complaintType'),
          icon: Icons.category_outlined,
          scheme: scheme,
          isDark: isDark,
          isRequired: true,
        ),
        const SizedBox(height: 6),
        _buildDropdown(t, scheme, isDark, complaintTypesState, isArabic),
        const SizedBox(height: 14),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: _isOtherSelected
              ? Column(
                  children: [
                    _GovField(
                      label: t.t('report.specifyOther'),
                      controller: _otherTypeCtr,
                      icon: Icons.edit_outlined,
                      scheme: scheme,
                      isDark: isDark,
                      isRequired: true,
                      validator: (v) => (v?.trim().isEmpty ?? true)
                          ? t.t('report.required')
                          : null,
                    ),
                    const SizedBox(height: 14),
                  ],
                )
              : const SizedBox.shrink(),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: _GovLabel(
                label: t.t('report.witnessName'),
                icon: Icons.person_search_outlined,
                scheme: scheme,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 6),
            _OptionalBadge(t: t, scheme: scheme, isDark: isDark),
          ],
        ),
        const SizedBox(height: 6),
        _buildWitnessInput(t, scheme, isDark),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: _witnesses.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _buildWitnessList(scheme, isDark),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 14),
        _GovField(
          label: t.t('report.complaintDetails'),
          controller: _detailsCtr,
          icon: Icons.notes_rounded,
          scheme: scheme,
          isDark: isDark,
          maxLines: 4,
          isRequired: true,
          validator: (v) =>
              (v?.trim().isEmpty ?? true) ? t.t('report.required') : null,
        ),
        const SizedBox(height: 14),
        _GovField(
          label: t.t('report.suggestions'),
          controller: _suggestionCtr,
          icon: Icons.lightbulb_outline_rounded,
          scheme: scheme,
          isDark: isDark,
          maxLines: 3,
        ),
      ],
    );
  }

  // ============================================================
  // STEP 3: ATTACHMENTS
  // ============================================================

  Widget _buildAttachmentStep(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isSubmitting,
  ) {
    return Column(
      children: [
        _buildSectionCard(
          icon: Icons.attach_file_rounded,
          title: t.t('report.attachments'),
          stepNumber: '3',
          t: t,
          scheme: scheme,
          isDark: isDark,
          children: [
            _buildFileZone(t, scheme, isDark),
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              child: _files.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _buildFileList(scheme, isDark),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildReviewCard(t, scheme, isDark),
      ],
    );
  }

  // ============================================================
  // REVIEW CARD
  // ============================================================

  Widget _buildReviewCard(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.fact_check_outlined,
                color: kGradMiddle,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.t('report.reporterDetails'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _goToStep(0),
                child: Text(t.t('report.step')),
              ),
            ],
          ),
          _reviewLine(t.t('report.fullName'), _nameCtr.text, scheme),
          _reviewLine(t.t('report.email'), _emailCtr.text, scheme),
          _reviewLine(t.t('report.mobile'), _mobileCtr.text, scheme),
          const Divider(height: 20),
          Row(
            children: [
              const Icon(Icons.report_outlined, color: kGradMiddle, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.t('report.complaintData'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _goToStep(1),
                child: Text(t.t('report.step')),
              ),
            ],
          ),
          _reviewLine(
            t.t('report.complaintType'),
            _isOtherSelected
                ? _otherTypeCtr.text
                : (ref.read(languageProvider).isRTL
                      ? (_selectedComplaintType?.nameAr ?? '')
                      : (_selectedComplaintType?.nameEn ?? '')),
            scheme,
          ),
          _reviewLine(t.t('report.complaintDetails'), _detailsCtr.text, scheme),
          _reviewLine(t.t('report.witnessName'), _witnesses.join(', '), scheme),
          const Divider(height: 20),
          _reviewLine(t.t('report.attachments'), '${_files.length}', scheme),
        ],
      ),
    );
  }

  Widget _reviewLine(String label, String value, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: TextStyle(
                fontSize: 11.5,
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STEP INDICATOR
  // ============================================================

  Widget _buildStepIndicator(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final steps = [
      t.t('report.stepInfo'),
      t.t('report.stepDetails'),
      t.t('report.stepAttachments'),
    ];

    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          return Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              color: scheme.outlineVariant.withValues(alpha: isDark ? .2 : .35),
            ),
          );
        }

        final index = i ~/ 2;
        final isCompleted = index < _currentStep;
        final isActive = index == _currentStep;

        return GestureDetector(
          onTap: isCompleted ? () => _goToStep(index) : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: isActive ? 30 : 25,
                height: isActive ? 30 : 25,
                decoration: BoxDecoration(
                  gradient: isCompleted || isActive
                      ? const LinearGradient(colors: [kGradStart, kGradMiddle])
                      : null,
                  color: isCompleted || isActive
                      ? null
                      : scheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCompleted || isActive
                        ? Colors.transparent
                        : scheme.outlineVariant,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: kGradMiddle.withValues(alpha: .25),
                            blurRadius: 7,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: isCompleted
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 15,
                        )
                      : Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: isActive
                                ? Colors.white
                                : scheme.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                steps[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                  color: isActive ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // ============================================================
  // NAVIGATION BUTTONS
  // ============================================================

  Widget _buildNavigationButtons(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isSubmitting,
  ) {
    final isLastStep = _currentStep == _totalSteps - 1;

    return Row(
      children: [
        if (_currentStep > 0) ...[
          Expanded(
            child: OutlinedButton.icon(
              onPressed: isSubmitting ? null : _previousStep,
              icon: const Icon(Icons.arrow_back_rounded, size: 17),
              label: Text(t.t('common.back')),
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.onSurface,
                side: BorderSide(color: scheme.outlineVariant),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          flex: _currentStep == 0 ? 1 : 2,
          child: isLastStep
              ? _buildSubmitBtn(t, scheme, isDark, isSubmitting)
              : _buildNextButton(t),
        ),
      ],
    );
  }

  Widget _buildNextButton(LanguageNotifier t) {
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [kGradStart, kGradMiddle, kGradEnd],
          ),
          borderRadius: BorderRadius.circular(13),
          boxShadow: [
            BoxShadow(
              color: kGradMiddle.withValues(alpha: .3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _nextStep,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                t.t('common.continue'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // INFO BANNER
  // ============================================================

  Widget _buildInfoBanner(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            kGradStart.withValues(alpha: isDark ? .17 : .09),
            kGradMiddle.withValues(alpha: isDark ? .08 : .035),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kGradMiddle.withValues(alpha: .16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: kGradMiddle.withValues(alpha: .22),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('report.title'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  t.t('report_to_us'),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.55,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION CARD
  // ============================================================

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String stepNumber,
    required LanguageNotifier t,
    required ColorScheme scheme,
    required bool isDark,
    required List<Widget> children,
  }) {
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
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: kGradStart.withValues(alpha: isDark ? .08 : .04),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              border: Border(
                bottom: BorderSide(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? .1 : .2,
                  ),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle],
                    ),
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 14, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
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
                    color: kGradMiddle.withValues(alpha: isDark ? .15 : .08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${t.t('report.step')} $stepNumber',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: kGradMiddle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(List<Widget> fields) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: fields.asMap().entries.map((entry) {
        return Expanded(
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: entry.key > 0 ? 10 : 0),
            child: entry.value,
          ),
        );
      }).toList(),
    );
  }

  // ============================================================
  // COMPLAINT DROPDOWN
  // ============================================================

  Widget _buildDropdown(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    ComplaintTypesState state,
    bool isArabic,
  ) {
    if (state.isLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(
            alpha: isDark ? .3 : .5,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: kGradMiddle,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              t.t('report.loadingTypes'),
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    if (state.error != null && state.types.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFDC2626).withValues(alpha: isDark ? .1 : .06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFDC2626).withValues(alpha: .2),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 18,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('report.loadTypesFailed'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  Text(
                    t.t('report.checkConnection'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: const Color(0xFFDC2626).withValues(alpha: .7),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                ref.read(complaintTypesProvider.notifier).fetchComplaintTypes();
              },
              child: Text(t.t('report.retry')),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(
          alpha: isDark ? .3 : .5,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _selectedComplaintType != null
              ? kGradMiddle.withValues(alpha: .3)
              : scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedComplaintType?.id,
          isExpanded: true,
          dropdownColor: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          hint: Text(
            t.t('report.selectType'),
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant.withValues(alpha: .5),
            ),
          ),
          items: state.types.map((type) {
            return DropdownMenuItem<int>(
              value: type.id,
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: kGradMiddle.withValues(alpha: .4),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isArabic ? type.nameAr : type.nameEn,
                      style: TextStyle(fontSize: 13.5, color: scheme.onSurface),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (id) {
            if (id == null) return;

            final selected = state.types.firstWhere((type) => type.id == id);

            setState(() {
              _selectedComplaintType = selected;

              _isOtherSelected =
                  selected.nameEn.toLowerCase() == 'other' ||
                  selected.nameAr == 'أخرى';

              if (!_isOtherSelected) {
                _otherTypeCtr.clear();
              }
            });
          },
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // WITNESS INPUT
  // ============================================================

  Widget _buildWitnessInput(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(
                alpha: isDark ? .3 : .5,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .15 : .3,
                ),
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: 10),
                Icon(
                  Icons.person_add_outlined,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _witnessCtr,
                    style: TextStyle(fontSize: 13.5, color: scheme.onSurface),
                    onSubmitted: (_) => _addWitness(),
                    decoration: InputDecoration(
                      hintText: t.t('report.witnessHint'),
                      hintStyle: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant.withValues(alpha: .4),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 44,
          height: 44,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: kGradMiddle.withValues(alpha: .3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: IconButton(
              onPressed: _addWitness,
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // WITNESS LIST
  // ============================================================

  Widget _buildWitnessList(ColorScheme scheme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kGradStart.withValues(alpha: isDark ? .08 : .04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: kGradStart.withValues(alpha: isDark ? .15 : .1),
        ),
      ),
      child: Column(
        children: _witnesses.asMap().entries.map((entry) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: entry.key < _witnesses.length - 1 ? 6 : 0,
            ),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [kGradStart, kGradMiddle]),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${entry.key + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.value,
                    style: TextStyle(fontSize: 13, color: scheme.onSurface),
                  ),
                ),
                IconButton(
                  onPressed: () => _removeWitness(entry.key),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 30,
                  ),
                  padding: const EdgeInsets.all(4),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // FILE PICKER ZONE
  // ============================================================

  Widget _buildFileZone(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isPickingFiles ? null : _pickFiles,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 26),
          decoration: BoxDecoration(
            color: kGradStart.withValues(alpha: isDark ? .06 : .03),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: kGradStart.withValues(alpha: isDark ? .15 : .12),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kGradMiddle.withValues(alpha: isDark ? .15 : .08),
                  shape: BoxShape.circle,
                ),
                child: _isPickingFiles
                    ? const SizedBox(
                        width: 30,
                        height: 30,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: kGradMiddle,
                        ),
                      )
                    : const Icon(
                        Icons.cloud_upload_outlined,
                        color: kGradMiddle,
                        size: 30,
                      ),
              ),
              const SizedBox(height: 10),
              Text(
                _isPickingFiles
                    ? t.t('report.loadingTypes')
                    : t.t('report.tapToAddFiles'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: kGradMiddle,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.t('report.fileFormats'),
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // FILE LIST
  // ============================================================

  Widget _buildFileList(ColorScheme scheme, bool isDark) {
    return Column(
      children: _files.asMap().entries.map((entry) {
        final file = entry.value;
        final ext = file.extension?.toUpperCase() ?? 'FILE';

        int sizeBytes = 0;

        try {
          final filePath = file.path;
          if (filePath != null && filePath.isNotEmpty) {
            sizeBytes = File(filePath).lengthSync();
          }
        } catch (_) {
          sizeBytes = 0;
        }

        final sizeLabel = sizeBytes > 0
            ? '${(sizeBytes / 1024).toStringAsFixed(1)} KB'
            : 'Size unavailable';
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  color: kGradMiddle.withValues(alpha: isDark ? .15 : .08),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  ext,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: kGradMiddle,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      sizeLabel,
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _removeFile(entry.key),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                padding: const EdgeInsets.all(5),
                icon: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ============================================================
  // SUBMIT BUTTON
  // ============================================================

  Widget _buildSubmitBtn(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isSubmitting,
  ) {
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isSubmitting
              ? null
              : const LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
          color: isSubmitting ? kGradMiddle.withValues(alpha: .4) : null,
          borderRadius: BorderRadius.circular(14),
          boxShadow: isSubmitting
              ? null
              : [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: .35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: ElevatedButton(
          onPressed: isSubmitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: isSubmitting
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      t.t('report.submitting'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      t.t('report.submitReport'),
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
    );
  }

  // ============================================================
  // SECURITY NOTE
  // ============================================================

  Widget _buildSecurityNote(LanguageNotifier t, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 12,
            color: scheme.onSurfaceVariant.withValues(alpha: .5),
          ),
          const SizedBox(width: 6),
          Text(
            t.t('report.confidential'),
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurfaceVariant.withValues(alpha: .5),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// GOV FIELD
// ============================================================

class _GovField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final ColorScheme scheme;
  final bool isDark;
  final String? hint;
  final int? maxLength;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final bool isRequired;

  const _GovField({
    required this.label,
    required this.controller,
    required this.icon,
    required this.scheme,
    required this.isDark,
    this.hint,
    this.maxLength,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.isRequired = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GovLabel(
            label: label,
            icon: icon,
            scheme: scheme,
            isDark: isDark,
            isRequired: isRequired,
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            maxLength: maxLength,
            maxLines: maxLines,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            validator: validator,
            style: TextStyle(fontSize: 13.5, color: scheme.onSurface),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                fontSize: 12.5,
                color: scheme.onSurfaceVariant.withValues(alpha: .4),
              ),
              counterText: '',
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(
                alpha: isDark ? .3 : .5,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? .15 : .3,
                  ),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? .15 : .3,
                  ),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kGradMiddle, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFDC2626)),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFDC2626),
                  width: 1.5,
                ),
              ),
              errorStyle: TextStyle(
                color: isDark
                    ? const Color(0xFFF87171)
                    : const Color(0xFFDC2626),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// GOV LABEL
// ============================================================

class _GovLabel extends StatelessWidget {
  final String label;
  final IconData icon;
  final ColorScheme scheme;
  final bool isDark;
  final bool isRequired;

  const _GovLabel({
    required this.label,
    required this.icon,
    required this.scheme,
    required this.isDark,
    this.isRequired = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: scheme.onSurfaceVariant),
        const SizedBox(width: 5),
        Flexible(
          child: Text.rich(
            TextSpan(
              text: label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
              children: [
                if (isRequired)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// OPTIONAL BADGE
// ============================================================

class _OptionalBadge extends StatelessWidget {
  final LanguageNotifier t;
  final ColorScheme scheme;
  final bool isDark;

  const _OptionalBadge({
    required this.t,
    required this.scheme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(
          alpha: isDark ? .3 : .5,
        ),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        t.t('report.optional'),
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
