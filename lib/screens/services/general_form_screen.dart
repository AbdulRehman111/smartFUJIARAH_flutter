import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/models/general_form_model.dart' hide FormField;
import 'package:smartfujairah/models/general_form_model.dart' as model;
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/general_form_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/wallet/quick_pay_provider.dart';
import 'package:smartfujairah/providers/wallet/quickpay_prefill_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class GeneralFormScreen extends ConsumerStatefulWidget {
  final String serviceId;
  final String serviceName;
  final String serviceIcon;
  final String userId;
  final String customerType;

  const GeneralFormScreen({
    super.key,
    required this.serviceId,
    required this.serviceName,
    required this.serviceIcon,
    required this.userId,
    required this.customerType,
  });

  @override
  ConsumerState<GeneralFormScreen> createState() => _GeneralFormScreenState();
}

enum _SubmissionAction { payNow, close }

class _GeneralFormScreenState extends ConsumerState<GeneralFormScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final Map<int, TextEditingController> _controllers = {};

  static const String _landCriteriaDraftKey = '_selectedLandCriteriaId';

  int _currentStep = 0;
  bool _draftLoaded = false;
  bool _service9IdentityPrefilled = false;
  final Set<int> _service9ReadOnlyFieldIds = {};
  bool _isSubmitting = false;

  late final PageController _pageController;
  late final AnimationController _progressAnimController;
  late final AnimationController _pulseController;

  late Animation<double> _progressAnimation;
  double _displayedProgress = 0.0;

  bool get _isService9 => int.tryParse(widget.serviceId.trim()) == 9;

  String get _draftKey => 'general_form_draft_${widget.serviceId}';

  @override
  void initState() {
    super.initState();

    _pageController = PageController();

    _progressAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _progressAnimation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(
        parent: _progressAnimController,
        curve: Curves.easeOutCubic,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // The notifier loads GetLandCriteria only for service 9.
      ref
          .read(generalFormProvider.notifier)
          .fetchForm(
            widget.serviceId,
            languageCode: ref.read(languageProvider).languageCode,
          );
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressAnimController.dispose();
    _pulseController.dispose();

    for (final controller in _controllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  // ── Navigation ──────────────────────────────────────────

  void _handleBack() {
    if (_isSubmitting) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              ref.read(languageProvider.notifier).t('form.waitSubmit'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            backgroundColor: const Color(0xFFD97706),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );

      return;
    }

    if (_currentStep > 0) {
      _goToStep(_currentStep - 1);
      return;
    }

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _goToStep(int step) {
    if (_isSubmitting || step < 0 || step > 2) return;

    if (step > _currentStep && _currentStep == 1) {
      final valid = _formKey.currentState?.validate() ?? false;
      final validCriteria = _validateLandCriteria();

      if (!valid || !validCriteria) return;
    }

    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    setState(() => _currentStep = step);

    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
    );

    _animateProgress();
  }

  // ── Draft save / load ────────────────────────────────────

  Future<void> _saveDraft() async {
    if (_isSubmitting) return;

    final formState = ref.read(generalFormProvider);
    final data = <String, dynamic>{};

    formState.fieldValues.forEach((key, value) {
      data[key.toString()] = value;
    });

    if (_isService9) {
      data[_landCriteriaDraftKey] = formState.selectedLandCriteriaId;
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_draftKey, jsonEncode(data));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.save_rounded, color: Colors.white, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ref.read(languageProvider.notifier).t('form.draftSaved'),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF059669),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _loadSavedDraft() async {
    if (_draftLoaded) return;
    _draftLoaded = true;

    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;

      final raw = preferences.getString(_draftKey);
      if (raw == null) return;

      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;

      final data = Map<String, dynamic>.from(decoded);
      final notifier = ref.read(generalFormProvider.notifier);

      for (final entry in data.entries) {
        final fieldId = int.tryParse(entry.key);
        if (fieldId == null) continue;

        notifier.setFieldValue(fieldId, entry.value);

        if (entry.value is String) {
          _controllerFor(fieldId).text = entry.value as String;
        }
      }

      if (_isService9) {
        final savedId = int.tryParse(
          data[_landCriteriaDraftKey]?.toString() ?? '',
        );

        if (savedId != null) {
          final exists = ref
              .read(generalFormProvider)
              .landCriteria
              .any((item) => int.tryParse(item['Id'].toString()) == savedId);

          if (exists) {
            notifier.setLandCriteria(savedId);
          }
        }
      }

      if (!mounted) return;

      setState(() {});
      _animateProgress();
    } catch (_) {
      // An invalid draft must not block form loading.
    }
  }

  /// Service 9 requires the family-book identifiers already held in the
  /// signed-in user's session. Match by the server-provided field labels so
  /// this remains correct if the API changes the numeric field IDs.
  bool _isService9CityField(model.FormField field) {
    final label = '${field.fieldNameEn} ${field.fieldNameAr}'.toLowerCase();
    return label.contains('city no') ||
        label.contains('city number') ||
        label.contains('رقم المدينة');
  }

  bool _isService9FamilyField(model.FormField field) {
    final label = '${field.fieldNameEn} ${field.fieldNameAr}'.toLowerCase();
    return label.contains('family no') ||
        label.contains('family number') ||
        label.contains('رقم العائلة');
  }

  Future<void> _prefillService9IdentityFields() async {
    if (!_isService9 || _service9IdentityPrefilled || !mounted) return;

    final fields = ref.read(generalFormProvider).formResponse?.formFields;
    if (fields == null) return;

    final user = await UserPreferences.getUser();
    if (!mounted || user == null) return;

    final notifier = ref.read(generalFormProvider.notifier);

    for (final field in fields) {
      final value = _isService9CityField(field)
          ? user.cityNo
          : _isService9FamilyField(field)
          ? user.familyNo
          : null;

      if (value == null || value.trim().isEmpty) continue;

      notifier.setFieldValue(field.fieldId, value);
      _controllerFor(field.fieldId).text = value;
      _service9ReadOnlyFieldIds.add(field.fieldId);
    }

    _service9IdentityPrefilled = true;
  }

  Future<void> _clearDraft() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_draftKey);
  }

  // ── Land criteria ────────────────────────────────────────

  bool _hasValidLandCriteria(GeneralFormState formState) {
    final selectedId = formState.selectedLandCriteriaId;
    if (selectedId == null) return false;

    return formState.landCriteria.any(
      (item) => int.tryParse(item['Id'].toString()) == selectedId,
    );
  }

  bool _validateLandCriteria() {
    if (!_isService9) return true;

    if (_hasValidLandCriteria(ref.read(generalFormProvider))) {
      return true;
    }

    final isArabic = ref.read(languageProvider).isRTL;

    _showSubmissionError(
      isArabic ? 'يرجى اختيار معيار الأرض' : 'Please select land criteria',
    );

    return false;
  }

  String _landCriteriaLabel(Map<String, dynamic> item, bool isArabic) {
    final preferred = item[isArabic ? 'NameAr' : 'NameEn']?.toString().trim();

    if (preferred != null && preferred.isNotEmpty) {
      return preferred;
    }

    return item[isArabic ? 'NameEn' : 'NameAr']?.toString().trim() ?? '';
  }

  Widget _buildLandCriteriaField(
    GeneralFormState formState,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final label = isArabic ? 'معيار الأرض' : 'Land Criteria';

    Map<String, dynamic>? selectedItem;

    if (formState.selectedLandCriteriaId != null) {
      for (final item in formState.landCriteria) {
        if (int.tryParse(item['Id'].toString()) ==
            formState.selectedLandCriteriaId) {
          selectedItem = item;
          break;
        }
      }
    }

    final selectedLabel = selectedItem == null
        ? null
        : _landCriteriaLabel(selectedItem, isArabic);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(label, scheme),
        FormField<int>(
          key: ValueKey('land-criteria-${formState.selectedLandCriteriaId}'),
          initialValue: formState.selectedLandCriteriaId,
          validator: (_) {
            final valid = _hasValidLandCriteria(ref.read(generalFormProvider));

            return valid
                ? null
                : isArabic
                ? 'يرجى اختيار قيمة'
                : 'Please select a value';
          },
          builder: (fieldState) {
            final enabled = !_isSubmitting && formState.landCriteria.isNotEmpty;

            return Semantics(
              button: true,
              enabled: enabled,
              label: label,
              value: selectedLabel,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: enabled
                      ? () => _showLandCriteriaPicker(isArabic)
                      : null,
                  child: InputDecorator(
                    decoration: _inputDecoration(label, scheme, isDark)
                        .copyWith(
                          enabled: enabled,
                          errorText: fieldState.errorText,
                        ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.list_rounded,
                          size: 18,
                          color: selectedLabel == null
                              ? scheme.onSurfaceVariant
                              : headerPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            selectedLabel ??
                                (formState.landCriteria.isEmpty
                                    ? isArabic
                                          ? 'لا توجد خيارات متاحة'
                                          : 'No options available'
                                    : label),
                            style: TextStyle(
                              fontSize: 13,
                              color: selectedLabel == null
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: scheme.onSurfaceVariant,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _showLandCriteriaPicker(bool isArabic) async {
    if (_isSubmitting || !_isService9) return;

    final current = ref.read(generalFormProvider);
    final items = current.landCriteria;
    if (items.isEmpty) return;

    final scheme = Theme.of(context).colorScheme;

    final selectedId = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .6,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            isArabic ? 'معيار الأرض' : 'Land Criteria',
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: ref
                            .read(languageProvider.notifier)
                            .t('common.close'),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: scheme.outlineVariant),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: items.length,
                    itemBuilder: (_, index) {
                      final item = items[index];
                      final id = int.tryParse(item['Id'].toString());
                      final selected =
                          id != null && id == current.selectedLandCriteriaId;

                      return Semantics(
                        selected: selected,
                        child: ListTile(
                          enabled: id != null,
                          selected: selected,
                          selectedTileColor: scheme.primaryContainer,
                          leading: Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked,
                            color: selected
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                          title: Text(
                            _landCriteriaLabel(item, isArabic),
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 14,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                          onTap: id == null
                              ? null
                              : () => Navigator.of(sheetContext).pop(id),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || selectedId == null) return;

    HapticFeedback.selectionClick();

    ref.read(generalFormProvider.notifier).setLandCriteria(selectedId);

    _animateProgress();
  }

  // ── Completion ───────────────────────────────────────────

  double _computeCompletion() {
    final formState = ref.read(generalFormProvider);
    final response = formState.formResponse;
    if (response == null) return 0;

    int total = 4;
    int filled = 4;

    for (final field in response.formFields) {
      total++;
      final value = formState.fieldValues[field.fieldId];

      if (value != null && value.toString().trim().isNotEmpty) {
        filled++;
      }
    }

    for (final file in response.requiredFiles) {
      total++;

      if (formState.fileAttachments[file.fieldId] != null) {
        filled++;
      }
    }

    if (_isService9) {
      total++;
      if (_hasValidLandCriteria(formState)) filled++;
    }

    return total == 0 ? 1.0 : (filled / total).clamp(0.0, 1.0).toDouble();
  }

  void _animateProgress() {
    if (!mounted) return;

    final target = _computeCompletion();

    _progressAnimation = Tween<double>(begin: _displayedProgress, end: target)
        .animate(
          CurvedAnimation(
            parent: _progressAnimController,
            curve: Curves.easeOutCubic,
          ),
        );

    _progressAnimController.forward(from: 0);
    _displayedProgress = target;
  }

  TextEditingController _controllerFor(int fieldId) {
    return _controllers.putIfAbsent(fieldId, () => TextEditingController());
  }

  // ── Shadow sanitization ──────────────────────────────────

  TextStyle? _safeShadowStyleNullable(TextStyle? style) {
    return style == null ? null : _safeShadowStyle(style);
  }

  TextStyle _safeShadowStyle(TextStyle style) {
    if (style.shadows == null || style.shadows!.isEmpty) {
      return style;
    }

    return style.copyWith(
      shadows: style.shadows!.map((shadow) {
        return Shadow(
          color: shadow.color,
          offset: shadow.offset,
          blurRadius: shadow.blurRadius < 0 ? 0 : shadow.blurRadius,
        );
      }).toList(),
    );
  }

  TextTheme _sanitizeTextTheme(TextTheme theme) {
    return TextTheme(
      displayLarge: _safeShadowStyleNullable(theme.displayLarge),
      displayMedium: _safeShadowStyleNullable(theme.displayMedium),
      displaySmall: _safeShadowStyleNullable(theme.displaySmall),
      headlineLarge: _safeShadowStyleNullable(theme.headlineLarge),
      headlineMedium: _safeShadowStyleNullable(theme.headlineMedium),
      headlineSmall: _safeShadowStyleNullable(theme.headlineSmall),
      titleLarge: _safeShadowStyleNullable(theme.titleLarge),
      titleMedium: _safeShadowStyleNullable(theme.titleMedium),
      titleSmall: _safeShadowStyleNullable(theme.titleSmall),
      bodyLarge: _safeShadowStyleNullable(theme.bodyLarge),
      bodyMedium: _safeShadowStyleNullable(theme.bodyMedium),
      bodySmall: _safeShadowStyleNullable(theme.bodySmall),
      labelLarge: _safeShadowStyleNullable(theme.labelLarge),
      labelMedium: _safeShadowStyleNullable(theme.labelMedium),
      labelSmall: _safeShadowStyleNullable(theme.labelSmall),
    );
  }

  bool _apiBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;

    final normalized = value?.toString().trim().toLowerCase();
    return normalized == 'true' || normalized == '1';
  }

  // ── Submission ───────────────────────────────────────────

  Future<void> _submit() async {
    if (_isSubmitting) return;

    HapticFeedback.mediumImpact();

    final formState = ref.read(generalFormProvider);
    final t = ref.read(languageProvider.notifier);
    final response = formState.formResponse;
    final user = ref.read(authProvider).user;

    if (response == null || user == null) {
      _showSubmissionError(t.t('form.unavailable'));
      return;
    }

    final formIsValid = _formKey.currentState?.validate() ?? false;
    final criteriaIsValid = _validateLandCriteria();

    if (!formIsValid || !criteriaIsValid) {
      if (!formIsValid) {
        _showSubmissionError(t.t('form.fillRequired'));
      }
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      int branchValue = 0;

      for (final field in response.formFields) {
        if (field.fieldId == 0 && field.isDropdown) {
          branchValue =
              int.tryParse(
                formState.fieldValues[field.fieldId]?.toString() ?? '',
              ) ??
              0;
          break;
        }
      }

      final fieldValues = <Map<String, dynamic>>[];

      for (final field in response.formFields) {
        if (field.fieldId == 0 && field.isDropdown) continue;

        fieldValues.add({
          'FieldID': field.fieldId,
          'Value':
              formState.fieldValues[field.fieldId]?.toString().trim() ?? '',
        });
      }
      // Service 9: submit the selected Land Criteria display text as FieldID 64.
      if (_isService9) {
        final selectedCriteriaId = formState.selectedLandCriteriaId;

        if (selectedCriteriaId != null) {
          Map<String, dynamic>? selectedCriteria;

          for (final item in formState.landCriteria) {
            if (int.tryParse(item['Id'].toString()) == selectedCriteriaId) {
              selectedCriteria = item;
              break;
            }
          }

          if (selectedCriteria != null) {
            final isArabic = ref.read(languageProvider).isRTL;

            fieldValues.add({
              'FieldID': 64,
              'Value': _landCriteriaLabel(selectedCriteria, isArabic),
            });
          }
        }
      }
      final filesBytes = <Uint8List>[];
      final fileNames = <String>[];

      for (final requiredFile in response.requiredFiles) {
        final bytes = formState.fileAttachments[requiredFile.fieldId];
        final name = formState.fileNames[requiredFile.fieldId]?.trim();

        if (bytes == null || bytes.isEmpty || name == null || name.isEmpty) {
          continue;
        }

        filesBytes.add(bytes);
        fileNames.add(name);
      }

      // Existing API signature is preserved.
      // selectedLandCriteriaId needs its confirmed backend
      // parameter before it can be included in this request.
      final result = await Apis.submitGeneralForm(
        serviceId: widget.serviceId,
        userId: user.id.toString(),
        customerType: widget.customerType,
        branch: branchValue,
        fieldValues: fieldValues,
      );

      if (!mounted) return;

      final referenceNumber =
          (result?['ReferenceNumber'] ??
                  result?['referenceNumber'] ??
                  result?['RefNo'] ??
                  result?['refNo'] ??
                  result?['refNumber'])
              ?.toString()
              .trim() ??
          '';

      final succeeded =
          result != null &&
          (_apiBool(result['Success']) ||
              _apiBool(result['success']) ||
              referenceNumber.isNotEmpty);

      if (!succeeded) {
        final message = (result?['Message'] ?? result?['message'])
            ?.toString()
            .trim();

        _showSubmissionError(
          message != null && message.isNotEmpty
              ? message
              : t.t('form.submitFailed'),
        );
        return;
      }

      if (referenceNumber.isEmpty) {
        _showSubmissionError(t.t('form.noRefReturned'));
        return;
      }

      bool filesUploaded = true;

      if (filesBytes.isNotEmpty) {
        try {
          final uploadResult = await Apis.addMoreFiles(
            requestRefNo: referenceNumber,
            filesBytes: filesBytes,
            fileNames: fileNames,
            customerFiles: 'true',
          );

          filesUploaded =
              _apiBool(uploadResult['success']) ||
              _apiBool(uploadResult['Success']);
        } catch (_) {
          filesUploaded = false;
          debugPrint('Attachment upload failed');
        }
      }

      await _clearDraft();
      if (!mounted) return;

      final onlinePayment = _apiBool(
        result['OnlinePayment'] ?? result['onlinePayment'],
      );

      await _showSuccessSheet(
        refNumber: referenceNumber,
        onlinePayment: onlinePayment,
        fileUploadFailed: !filesUploaded,
      );
    } catch (_) {
      if (mounted) {
        _showSubmissionError(t.t('form.submitError'));
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSubmissionError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _showSuccessSheet({
    required String refNumber,
    bool onlinePayment = false,
    bool fileUploadFailed = false,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = ref.read(languageProvider).isRTL;
    final t = ref.read(languageProvider.notifier);

    final action = await showModalBottomSheet<_SubmissionAction>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: .20),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 27),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (_, value, child) =>
                      Transform.scale(scale: value, child: child),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF22C55E), Color(0xFF15803D)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF16A34A).withValues(alpha: .30),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 44,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  t.t('form.submittedSuccess'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: isArabic ? 0 : -.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  onlinePayment
                      ? t.t('form.submitPayContinue')
                      : t.t('form.submitReviewNotify'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A)
                        .withValues(alpha: isDark ? .11 : .055),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF16A34A).withValues(alpha: .20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A).withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.receipt_long_outlined,
                          color: Color(0xFF15803D),
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.t('form.referenceNumber'),
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: isArabic ? 0 : .4,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              refNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: t.t('common.copy'),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: refNumber));
                          HapticFeedback.selectionClick();
                        },
                        icon: const Icon(
                          Icons.copy_rounded,
                          color: Color(0xFF15803D),
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                if (fileUploadFailed) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: .24),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.orange.shade700,
                          size: 18,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            t.t('form.fileUploadPartial'),
                            style: TextStyle(
                              color: Colors.orange.shade800,
                              fontSize: 11,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                if (onlinePayment) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () =>
                            Navigator.of(sheetContext)
                                .pop(_SubmissionAction.payNow),
                        borderRadius: BorderRadius.circular(14),
                        child: Ink(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF15803D), Color(0xFF16A34A)],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF15803D)
                                    .withValues(alpha: .30),
                                blurRadius: 13,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.payment_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 9),
                              Text(
                                t.t('quickpay.payNow'),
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
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.of(sheetContext)
                              .pop(_SubmissionAction.close),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.onSurfaceVariant,
                        side: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: .60),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        t.t('form.payLater'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ] else
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: () =>
                          Navigator.of(sheetContext)
                              .pop(_SubmissionAction.close),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        t.t('common.done'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || action == null) return;

    switch (action) {
      case _SubmissionAction.payNow:
        await _goToQuickPayWithPrefill(refNumber);
        break;
      case _SubmissionAction.close:
        if (context.canPop()) {
          context.pop(true);
        } else {
          context.go('/');
        }
        break;
    }
  }

  Future<void> _goToQuickPayWithPrefill(String referenceNumber) async {
    final value = referenceNumber.trim();

    if (value.isEmpty) {
      _showSubmissionError(
        ref.read(languageProvider.notifier).t('form.payRefUnavailable'),
      );
      return;
    }

    HapticFeedback.lightImpact();

    ref.read(quickPayProvider.notifier).reset();
    ref.read(quickPayPrefillProvider.notifier).state = value;

    final paymentCompleted = await context.push<bool>('/quickpay');

    if (!mounted) return;

    ref.read(quickPayPrefillProvider.notifier).state = null;

    if (paymentCompleted == true) {
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go('/');
      }
    }
  }

  // ── Screen ───────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final language = ref.watch(languageProvider);
    final isArabic = language.isRTL;
    final t = ref.read(languageProvider.notifier);
    final formState = ref.watch(generalFormProvider);
    final notifier = ref.read(generalFormProvider.notifier);
    final user = ref.watch(authProvider).user;

    final scaffoldBg = isDark
        ? const Color(0xFF0A0F1E)
        : const Color(0xFFF4F6FA);

    ref.listen<GeneralFormState>(generalFormProvider, (previous, next) {
      if (!mounted) return;

      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        _showSubmissionError(next.errorMessage!);
      }

      if (previous?.formResponse == null &&
          next.formResponse != null &&
          !next.isLoading) {
        _loadSavedDraft().whenComplete(_prefillService9IdentityFields);
        _animateProgress();
      }

      if (previous?.fieldValues != next.fieldValues ||
          previous?.fileAttachments != next.fileAttachments ||
          previous?.selectedLandCriteriaId != next.selectedLandCriteriaId ||
          previous?.landCriteria != next.landCriteria) {
        _animateProgress();
      }
    });

    final currentTheme = Theme.of(context);
    final safeTheme = currentTheme.copyWith(
      textTheme: _sanitizeTextTheme(currentTheme.textTheme),
      primaryTextTheme: _sanitizeTextTheme(currentTheme.primaryTextTheme),
      inputDecorationTheme: currentTheme.inputDecorationTheme.copyWith(
        labelStyle: _safeShadowStyleNullable(
          currentTheme.inputDecorationTheme.labelStyle,
        ),
        hintStyle: _safeShadowStyleNullable(
          currentTheme.inputDecorationTheme.hintStyle,
        ),
        errorStyle: _safeShadowStyleNullable(
          currentTheme.inputDecorationTheme.errorStyle,
        ),
      ),
    );

    return Theme(
      data: safeTheme,
      child: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: PopScope(
          canPop: !_isSubmitting && _currentStep == 0,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (!didPop) _handleBack();
          },
          child: Scaffold(
            backgroundColor: scaffoldBg,
            body: Stack(
              children: [
                Column(
                  children: [
                    ExecutiveHeader(
                      title: widget.serviceName,
                      subtitle: t.t('home.municipality'),
                      category: t
                          .t('form.stepOf')
                          .replaceAll('{n}', '${_currentStep + 1}'),
                      icon: Icons.description_rounded,
                      isArabic: isArabic,
                      bottomWaveColor: scaffoldBg,
                      onBack: _handleBack,
                      onLanguageTap: _isSubmitting
                          ? null
                          : () => showLanguagePicker(context, ref),
                    ),
                    Expanded(
                      child: formState.isLoading
                          ? _buildLoading(scheme, isDark, isArabic)
                          : formState.formResponse == null
                          ? _buildError(scheme, isDark, isArabic)
                          : Column(
                              children: [
                                _buildStepIndicator(scheme, isDark, isArabic),
                                Expanded(
                                  child: Form(
                                    key: _formKey,
                                    child: PageView(
                                      controller: _pageController,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      children: [
                                        _buildStep1ApplicantInfo(
                                          user,
                                          scheme,
                                          isDark,
                                          isArabic,
                                        ),
                                        _buildStep2FormDetails(
                                          formState,
                                          notifier,
                                          scheme,
                                          isDark,
                                          isArabic,
                                        ),
                                        _buildStep3Documents(
                                          formState,
                                          notifier,
                                          scheme,
                                          isDark,
                                          isArabic,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                _buildBottomNav(
                                  formState,
                                  scheme,
                                  isDark,
                                  isArabic,
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
                if (_isSubmitting)
                  Positioned.fill(
                    child: AbsorbPointer(
                      child: AnimatedOpacity(
                        opacity: 1,
                        duration: const Duration(milliseconds: 250),
                        child: Container(
                          color: (isDark ? Colors.black : Colors.white)
                              .withValues(alpha: .55),
                          child: Center(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: .8, end: 1),
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.elasticOut,
                              builder: (_, scale, child) =>
                                  Transform.scale(scale: scale, child: child),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: 24,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF1A1F2E)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: [
                                    BoxShadow(
                                      color: kGradMiddle.withValues(
                                        alpha: isDark ? .25 : .15,
                                      ),
                                      blurRadius: 30,
                                      offset: const Offset(0, 10),
                                    ),
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: isDark ? .4 : .08,
                                      ),
                                      blurRadius: 20,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            kGradStart,
                                            kGradMiddle,
                                            kGradEnd,
                                          ],
                                        ),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: kGradMiddle.withValues(
                                              alpha: .35,
                                            ),
                                            blurRadius: 16,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: const Padding(
                                        padding: EdgeInsets.all(14),
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.5,
                                          strokeCap: StrokeCap.round,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      t.t('form.submittingRequest'),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF1A1F2E),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      t.t('form.doNotClose'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? Colors.white60
                                            : Colors.grey.shade600,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Step indicator ───────────────────────────────────────

  Widget _buildStepIndicator(ColorScheme scheme, bool isDark, bool isArabic) {
    final t = ref.read(languageProvider.notifier);

    const steps = [
      _StepData(
        icon: Icons.person_rounded,
        titleEn: 'Applicant',
        titleAr: 'المتقدم',
      ),
      _StepData(
        icon: Icons.edit_note_rounded,
        titleEn: 'Details',
        titleAr: 'البيانات',
      ),
      _StepData(
        icon: Icons.upload_file_rounded,
        titleEn: 'Documents',
        titleAr: 'المرفقات',
      ),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 3),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: .04) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: .06)
              : Colors.grey.shade200,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: .035),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _progressAnimController,
            builder: (_, _) {
              final pct = _progressAnimation.value.clamp(0.0, 1.0).toDouble();
              final percent = (pct * 100).toInt();

              final progressColor = pct < .4
                  ? Colors.orange
                  : pct < .75
                  ? Colors.blue
                  : Colors.green;

              return Column(
                children: [
                  Row(
                    children: [
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (_, child) => Transform.scale(
                          scale: _currentStep == 2 && pct >= 1
                              ? 1 + _pulseController.value * .04
                              : 1,
                          child: child,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: pct >= 1
                                  ? [
                                      Colors.green.shade400,
                                      Colors.green.shade600,
                                    ]
                                  : [
                                      progressColor.withValues(alpha: .8),
                                      progressColor,
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: progressColor.withValues(alpha: .25),
                                blurRadius: 5,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                pct >= 1
                                    ? Icons.check_circle_rounded
                                    : Icons.trending_up_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '$percent%',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: .3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          pct >= 1
                              ? t.t('form.completeReady')
                              : t.t('form.fillAllRequired'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: pct >= 1
                                ? Colors.green.shade600
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: _isSubmitting ? null : _saveDraft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: headerPrimary.withValues(
                              alpha: isDark ? .12 : .06,
                            ),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: headerPrimary.withValues(alpha: .15),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.save_outlined,
                                size: 11,
                                color: headerPrimary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                t.t('common.save'),
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: headerPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: SizedBox(
                      height: 4,
                      child: Stack(
                        children: [
                          Container(
                            color: isDark
                                ? Colors.white.withValues(alpha: .06)
                                : Colors.grey.shade200,
                          ),
                          FractionallySizedBox(
                            widthFactor: pct,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: pct >= 1
                                      ? [
                                          Colors.green.shade400,
                                          Colors.green.shade600,
                                        ]
                                      : [kGradStart, kGradMiddle, kGradEnd],
                                ),
                                borderRadius: BorderRadius.circular(5),
                                boxShadow: [
                                  BoxShadow(
                                    color: kGradMiddle.withValues(alpha: .3),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(steps.length * 2 - 1, (index) {
              if (index.isOdd) {
                final completed = _currentStep > index ~/ 2;

                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: completed
                          ? const LinearGradient(
                              colors: [kGradStart, kGradMiddle],
                            )
                          : null,
                      color: completed
                          ? null
                          : isDark
                          ? Colors.white.withValues(alpha: .08)
                          : Colors.grey.shade200,
                    ),
                  ),
                );
              }

              final stepIndex = index ~/ 2;
              final step = steps[stepIndex];
              final active = _currentStep == stepIndex;
              final completed = _currentStep > stepIndex;

              return GestureDetector(
                onTap: _isSubmitting
                    ? null
                    : () {
                        if (stepIndex <= _currentStep) {
                          _goToStep(stepIndex);
                        }
                      },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      width: active ? 36 : 30,
                      height: active ? 36 : 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: active || completed
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              )
                            : null,
                        color: active || completed
                            ? null
                            : isDark
                            ? Colors.white.withValues(alpha: .06)
                            : Colors.grey.shade100,
                        border: Border.all(
                          color: active
                              ? Colors.white.withValues(alpha: .3)
                              : Colors.transparent,
                          width: active ? 1.5 : 0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: active
                                ? kGradMiddle.withValues(alpha: .3)
                                : Colors.transparent,
                            blurRadius: active ? 8 : 0,
                            offset: active ? const Offset(0, 3) : Offset.zero,
                          ),
                          BoxShadow(
                            color: active
                                ? kGradStart.withValues(alpha: .15)
                                : Colors.transparent,
                            blurRadius: active ? 3 : 0,
                          ),
                        ],
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Icon(
                          completed ? Icons.check_rounded : step.icon,
                          key: ValueKey(
                            completed ? 'check' : 'icon_$stepIndex',
                          ),
                          size: active ? 17 : 14,
                          color: active || completed
                              ? Colors.white
                              : isDark
                              ? Colors.white38
                              : Colors.grey.shade400,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(
                        fontSize: active ? 9 : 8,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                        color: active
                            ? headerPrimary
                            : completed
                            ? isDark
                                  ? Colors.white54
                                  : Colors.grey.shade600
                            : isDark
                            ? Colors.white30
                            : Colors.grey.shade400,
                      ),
                      child: Text(isArabic ? step.titleAr : step.titleEn),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
  // ── Step 1: Applicant ────────────────────────────────────

  Widget _buildStep1ApplicantInfo(
    dynamic user,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final t = ref.read(languageProvider.notifier);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionCard(
            icon: Icons.person_rounded,
            title: t.t('form.applicantInfo'),
            badge: t.t('form.complete'),
            badgeColor: Colors.green,
            scheme: scheme,
            isDark: isDark,
            children: [
              _readOnlyInfoRow(
                icon: Icons.person_outline_rounded,
                label: t.t('form.nameAr'),
                value: user?.fullNameAr ?? '',
                scheme: scheme,
                isDark: isDark,
              ),
              _readOnlyInfoRow(
                icon: Icons.person_outline_rounded,
                label: t.t('form.nameEn'),
                value: user?.fullNameEn ?? '',
                scheme: scheme,
                isDark: isDark,
              ),
              _readOnlyInfoRow(
                icon: Icons.phone_outlined,
                label: t.t('profile.mobile'),
                value: user?.mobile ?? '',
                scheme: scheme,
                isDark: isDark,
              ),
              _readOnlyInfoRow(
                icon: Icons.email_outlined,
                label: t.t('profile.email'),
                value: user?.email ?? '',
                scheme: scheme,
                isDark: isDark,
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: isDark ? .08 : .04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withValues(alpha: .15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: Colors.blue.shade600,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.t('form.profileLockedHint'),
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.blue.shade700,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _readOnlyInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required ColorScheme scheme,
    required bool isDark,
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: headerPrimary.withValues(alpha: isDark ? .12 : .06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 14, color: headerPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value.isNotEmpty ? value : '—',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 12,
                  color: Colors.green.shade500,
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            color: isDark
                ? Colors.white.withValues(alpha: .04)
                : Colors.grey.shade100,
          ),
      ],
    );
  }

  // ── Step 2: Details ──────────────────────────────────────

  Widget _buildStep2FormDetails(
    GeneralFormState formState,
    GeneralFormNotifier notifier,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final fields = formState.formResponse!.formFields;
    final t = ref.read(languageProvider.notifier);

    if (fields.isEmpty && !_isService9) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green.withValues(alpha: .08),
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
                size: 27,
                color: Colors.green.shade400,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              t.t('form.noFieldsRequired'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t.t('form.proceedNext'),
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    int filled = fields.where((field) {
      final value = formState.fieldValues[field.fieldId];
      return value != null && value.toString().trim().isNotEmpty;
    }).length;

    final total = fields.length + (_isService9 ? 1 : 0);

    if (_isService9 && _hasValidLandCriteria(formState)) {
      filled++;
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      child: _buildSectionCard(
        icon: Icons.edit_note_rounded,
        title: t.t('form.formDetails'),
        badge: '$filled/$total',
        badgeColor: filled == total ? Colors.green : Colors.orange,
        scheme: scheme,
        isDark: isDark,
        children: [
          if (_isService9)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildLandCriteriaField(
                formState,
                scheme,
                isDark,
                isArabic,
              ),
            ),
          for (final field in fields)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildField(
                field,
                formState,
                notifier,
                scheme,
                isDark,
                isArabic,
              ),
            ),
        ],
      ),
    );
  }
  // ── Step 3: Documents ────────────────────────────────────

  Widget _buildStep3Documents(
    GeneralFormState formState,
    GeneralFormNotifier notifier,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final files = formState.formResponse!.requiredFiles;
    final t = ref.read(languageProvider.notifier);

    final attached = files
        .where((file) => formState.fileAttachments[file.fieldId] != null)
        .length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (files.isNotEmpty) ...[
            _buildSectionCard(
              icon: Icons.attach_file_rounded,
              title: t.t('form.requiredAttachments'),
              badge: '$attached/${files.length}',
              badgeColor: attached == files.length
                  ? Colors.green
                  : Colors.orange,
              scheme: scheme,
              isDark: isDark,
              children: [
                for (final file in files)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildFileUpload(
                      file,
                      formState,
                      notifier,
                      scheme,
                      isDark,
                      isArabic,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: isDark ? .08 : .04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withValues(alpha: .15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 13,
                    color: Colors.amber.shade700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.t('form.docRequirements'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.amber.shade800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        t.t('form.docRequirementsDesc'),
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.amber.shade700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (files.isEmpty) ...[
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.cloud_done_rounded,
                    size: 38,
                    color: Colors.green.shade400,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    t.t('form.noAttachments'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
  // ── Bottom navigation ────────────────────────────────────

  Widget _buildBottomNav(
    GeneralFormState formState,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final lastStep = _currentStep == 2;
    final t = ref.read(languageProvider.notifier);

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0A0F1E) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .30 : .08),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: List.generate(3, (index) {
                final active = index == _currentStep;
                final completed = index < _currentStep;
                final highlighted = active || completed;

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: index > 0 ? 3 : 0,
                      right: index < 2 ? 3 : 0,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 3,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: highlighted
                            ? LinearGradient(
                                colors: lastStep
                                    ? const [
                                        Color(0xFF16A34A),
                                        Color(0xFF15803D),
                                      ]
                                    : const [kGradStart, kGradMiddle, kGradEnd],
                              )
                            : null,
                        color: highlighted
                            ? null
                            : isDark
                            ? Colors.white.withValues(alpha: .08)
                            : Colors.grey.shade200,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          Row(
            children: [
              if (_currentStep > 0) ...[
                SizedBox(
                  width: 54,
                  height: 54,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: isDark
                            ? Colors.white.withValues(alpha: .06)
                            : Colors.grey.shade100,
                      ),
                      child: InkWell(
                        onTap: _isSubmitting
                            ? null
                            : () => _goToStep(_currentStep - 1),
                        borderRadius: BorderRadius.circular(16),
                        child: Center(
                          child: Icon(
                            isArabic
                                ? Icons.arrow_forward_rounded
                                : Icons.arrow_back_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: _isSubmitting ? .25 : .65,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: _isSubmitting
                            ? LinearGradient(
                                colors: lastStep
                                    ? const [
                                        Color(0xFF16A34A),
                                        Color(0xFF15803D),
                                      ]
                                    : [
                                        kGradStart.withValues(alpha: .75),
                                        kGradMiddle.withValues(alpha: .75),
                                        kGradEnd.withValues(alpha: .75),
                                      ],
                              )
                            : lastStep
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF16A34A),
                                  Color(0xFF0F8A3A),
                                  Color(0xFF15803D),
                                ],
                              )
                            : const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              ),
                        boxShadow: _isSubmitting
                            ? null
                            : [
                                BoxShadow(
                                  color:
                                      (lastStep
                                              ? const Color(0xFF16A34A)
                                              : kGradMiddle)
                                          .withValues(
                                            alpha: isDark ? .45 : .30,
                                          ),
                                  blurRadius: 20,
                                  offset: const Offset(0, 6),
                                  spreadRadius: -4,
                                ),
                              ],
                      ),
                      child: InkWell(
                        onTap: _isSubmitting
                            ? null
                            : () {
                                if (_currentStep < 2) {
                                  _goToStep(_currentStep + 1);
                                } else {
                                  _submit();
                                }
                              },
                        borderRadius: BorderRadius.circular(16),
                        splashColor: Colors.white.withValues(alpha: .12),
                        highlightColor: Colors.white.withValues(alpha: .05),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: _isSubmitting
                                ? Row(
                                    key: const ValueKey('submitting'),
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(
                                        width: 19,
                                        height: 19,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.5,
                                          strokeCap: StrokeCap.round,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        t.t('form.submitting'),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  )
                                : Row(
                                    key: const ValueKey('normal'),
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        lastStep
                                            ? t.t('common.submit')
                                            : t.t('common.continue'),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          letterSpacing: .3,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: .18,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Icon(
                                          lastStep
                                              ? Icons.check_rounded
                                              : isArabic
                                              ? Icons.arrow_back_rounded
                                              : Icons.arrow_forward_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Loading / error ──────────────────────────────────────

  Widget _buildLoading(ColorScheme scheme, bool isDark, bool isArabic) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [kGradStart, kGradMiddle, kGradEnd],
              ),
              shape: BoxShape.circle,
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
                strokeCap: StrokeCap.round,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            ref.read(languageProvider.notifier).t('form.loadingForm'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(ColorScheme scheme, bool isDark, bool isArabic) {
    final t = ref.read(languageProvider.notifier);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: Colors.red.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            t.t('form.loadFailed'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => ref
                .read(generalFormProvider.notifier)
                .fetchForm(
                  widget.serviceId,
                  languageCode: ref.read(languageProvider).languageCode,
                ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(t.t('common.retry')),
            style: ElevatedButton.styleFrom(
              backgroundColor: headerPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Section card ─────────────────────────────────────────

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required ColorScheme scheme,
    required bool isDark,
    required List<Widget> children,
    String? badge,
    Color? badgeColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: .04) : scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: .06)
              : Colors.grey.shade200,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: .04),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: headerPrimary.withValues(alpha: isDark ? .08 : .04),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: .06)
                      : Colors.grey.shade100,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: headerPrimary.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: headerPrimary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: headerPrimary,
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: (badgeColor ?? Colors.green).withValues(
                        alpha: isDark ? .15 : .08,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: (badgeColor ?? Colors.green).withValues(
                          alpha: .25,
                        ),
                      ),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: badgeColor ?? Colors.green,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceInfoCard(ColorScheme scheme, bool isDark, bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: kGradMiddle.withValues(alpha: isDark ? .08 : .20),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.description_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.serviceName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  ref.read(languageProvider.notifier).t('form.fillBelow'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .55),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Dynamic fields ───────────────────────────────────────

  Widget _buildField(
    model.FormField field,
    GeneralFormState formState,
    GeneralFormNotifier notifier,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final label = field.label(isArabic);

    if (field.isDropdown) {
      return _buildDropdownField(
        field,
        formState,
        notifier,
        label,
        scheme,
        isDark,
        isArabic,
      );
    }

    if (field.isDate) {
      return _buildDateField(field, formState, notifier, label, scheme, isDark);
    }

    if (field.isBoolean) {
      return _buildBooleanField(
        field,
        formState,
        notifier,
        label,
        scheme,
        isDark,
      );
    }

    return _buildTextField(field, notifier, label, scheme, isDark);
  }

  Widget _buildFieldLabel(String label, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          const Text(
            ' *',
            style: TextStyle(
              color: Color(0xFFDC2626),
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    model.FormField field,
    GeneralFormNotifier notifier,
    String label,
    ColorScheme scheme,
    bool isDark,
  ) {
    final controller = _controllerFor(field.fieldId);
    final isReadOnly = _service9ReadOnlyFieldIds.contains(field.fieldId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(label, scheme),
        TextFormField(
          controller: controller,
          readOnly: isReadOnly,
          keyboardType: field.isNumber
              ? TextInputType.number
              : TextInputType.text,
          inputFormatters: field.isNumber
              ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
              : null,
          maxLines: field.dataType.toLowerCase() == 'text' ? 4 : 1,
          onChanged: (value) {
            notifier.setFieldValue(field.fieldId, value);
            _animateProgress();
          },
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Required' : null,
          style: _safeShadowStyle(
            TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: scheme.onSurface,
            ),
          ),
          decoration: _inputDecoration(label, scheme, isDark),
        ),
      ],
    );
  }

  Widget _buildDropdownField(
    model.FormField field,
    GeneralFormState formState,
    GeneralFormNotifier notifier,
    String label,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final selected = formState.fieldValues[field.fieldId]?.toString();

    String? selectedLabel;

    for (final item in field.listValues ?? []) {
      if (item.value.toString() == selected) {
        selectedLabel = item.label(isArabic);
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(label, scheme),
        GestureDetector(
          onTap: () =>
              _showFieldPicker(field, notifier, scheme, isDark, isArabic),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: .05)
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selectedLabel != null
                    ? headerPrimary.withValues(alpha: .2)
                    : isDark
                    ? Colors.white.withValues(alpha: .08)
                    : Colors.grey.shade300,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.list_rounded,
                  size: 16,
                  color: selectedLabel != null
                      ? headerPrimary
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedLabel ?? label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: selectedLabel != null
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                      fontWeight: selectedLabel != null
                          ? FontWeight.w500
                          : FontWeight.w400,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(
    model.FormField field,
    GeneralFormState formState,
    GeneralFormNotifier notifier,
    String label,
    ColorScheme scheme,
    bool isDark,
  ) {
    final value = formState.fieldValues[field.fieldId]?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(label, scheme),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );

            if (!mounted || picked == null) return;

            notifier.setFieldValue(
              field.fieldId,
              '${picked.year}-'
              '${picked.month.toString().padLeft(2, '0')}-'
              '${picked.day.toString().padLeft(2, '0')}',
            );

            _animateProgress();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: .05)
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: .08)
                    : Colors.grey.shade300,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value ?? label,
                    style: TextStyle(
                      fontSize: 13,
                      color: value != null
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBooleanField(
    model.FormField field,
    GeneralFormState formState,
    GeneralFormNotifier notifier,
    String label,
    ColorScheme scheme,
    bool isDark,
  ) {
    final value = formState.fieldValues[field.fieldId] == true;

    return GestureDetector(
      onTap: () {
        notifier.setFieldValue(field.fieldId, !value);
        _animateProgress();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: value
              ? headerPrimary.withValues(alpha: isDark ? .12 : .06)
              : isDark
              ? Colors.white.withValues(alpha: .05)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value
                ? headerPrimary.withValues(alpha: .3)
                : isDark
                ? Colors.white.withValues(alpha: .08)
                : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                value
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                key: ValueKey(value),
                size: 20,
                color: value ? headerPrimary : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileUpload(
    RequiredFile file,
    GeneralFormState formState,
    GeneralFormNotifier notifier,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final hasFile = formState.fileAttachments[file.fieldId] != null;
    final fileName = formState.fileNames[file.fieldId];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: hasFile
            ? Colors.green.withValues(alpha: isDark ? .08 : .04)
            : isDark
            ? Colors.white.withValues(alpha: .04)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasFile
              ? Colors.green.withValues(alpha: .3)
              : isDark
              ? Colors.white.withValues(alpha: .08)
              : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: hasFile
                      ? Colors.green.withValues(alpha: .12)
                      : headerPrimary.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    hasFile
                        ? Icons.check_circle_rounded
                        : Icons.upload_file_rounded,
                    key: ValueKey(hasFile),
                    size: 18,
                    color: hasFile ? Colors.green : headerPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.label(isArabic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (hasFile) ...[
                      const SizedBox(height: 2),
                      Text(
                        fileName ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.green.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasFile)
                GestureDetector(
                  onTap: () {
                    notifier.removeFile(file.fieldId);
                    _animateProgress();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: .08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: Colors.red.shade400,
                    ),
                  ),
                ),
            ],
          ),
          if (!hasFile) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await notifier.pickFile(
                    file.fieldId,
                    languageCode: ref.read(languageProvider).languageCode,
                  );
                  if (!mounted) return;
                  _animateProgress();
                },
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(
                  ref.read(languageProvider.notifier).t('form.chooseFile'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: headerPrimary,
                  side: BorderSide(color: headerPrimary.withValues(alpha: .3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(
    String hint,
    ColorScheme scheme,
    bool isDark,
  ) {
    final borderColor = isDark
        ? Colors.white.withValues(alpha: .08)
        : Colors.grey.shade300;

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
      filled: true,
      fillColor: isDark
          ? Colors.white.withValues(alpha: .05)
          : Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: headerPrimary.withValues(alpha: .5),
          width: 1.5,
        ),
      ),
      errorStyle: TextStyle(fontSize: 10, color: Colors.red.shade600),
    );
  }

  void _showFieldPicker(
    model.FormField field,
    GeneralFormNotifier notifier,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final items = field.listValues;
    if (items == null || items.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Theme(
          data: ThemeData(
            brightness: isDark ? Brightness.dark : Brightness.light,
          ),
          child: Directionality(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .5,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A1F2E) : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      field.label(isArabic),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: isDark ? Colors.white24 : Colors.grey.shade300,
                  ),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: items.length,
                      itemBuilder: (_, index) {
                        final item = items[index];
                        final selected =
                            ref
                                .read(generalFormProvider)
                                .fieldValues[field.fieldId]
                                ?.toString() ==
                            item.value.toString();

                        final text = item.label(isArabic);

                        return InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            notifier.setFieldValue(field.fieldId, item.value);
                            _animateProgress();
                            Navigator.of(sheetContext).pop();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            margin: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? headerPrimary.withValues(
                                      alpha: isDark ? .12 : .06,
                                    )
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 18,
                                  color: selected
                                      ? headerPrimary
                                      : isDark
                                      ? Colors.white38
                                      : Colors.grey.shade400,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    text.isNotEmpty
                                        ? text
                                        : '[Empty - ID: ${item.value}]',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    height: MediaQuery.of(sheetContext).padding.bottom + 8,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StepData {
  final IconData icon;
  final String titleEn;
  final String titleAr;

  const _StepData({
    required this.icon,
    required this.titleEn,
    required this.titleAr,
  });
}
