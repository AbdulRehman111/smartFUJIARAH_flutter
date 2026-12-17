// import 'package:file_picker/file_picker.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:go_router/go_router.dart';

// import 'package:smartfujairah/core/constants/colors.dart';
// import 'package:smartfujairah/core/theme/app_colors.dart';
// import 'package:smartfujairah/models/complaint_type_report_to_us.dart';
// import 'package:smartfujairah/models/report_to_us_model.dart';
// import 'package:smartfujairah/providers/home_provider.dart';
// import 'package:smartfujairah/providers/language_provider.dart';
// import 'package:smartfujairah/providers/info/report_to_us_provider.dart';
// import 'package:smartfujairah/widgets/common/language_picker.dart';

// class ReportToUsScreen extends ConsumerStatefulWidget {
//   const ReportToUsScreen({super.key});

//   @override
//   ConsumerState<ReportToUsScreen> createState() => _ReportToUsScreenState();
// }

// class _ReportToUsScreenState extends ConsumerState<ReportToUsScreen> {
//   final List<GlobalKey<FormState>> _formKeys = [
//     GlobalKey<FormState>(),
//     GlobalKey<FormState>(),
//   ];

//   final _nameCtr = TextEditingController();
//   final _emailCtr = TextEditingController();
//   final _emiratesCtr = TextEditingController();
//   final _mobileCtr = TextEditingController();
//   final _otherTypeCtr = TextEditingController();
//   final _witnessCtr = TextEditingController();
//   final _detailsCtr = TextEditingController();
//   final _suggestionCtr = TextEditingController();

//   ComplaintTypeModel? _selectedComplaintType;

//   bool _isOtherSelected = false;
//   bool _isPickingFiles = false;

//   int _currentStep = 0;

//   // 1 = next (slide from right), -1 = previous (slide from left).
//   int _stepDirection = 1;

//   final List<String> _witnesses = [];
//   final List<PlatformFile> _files = [];

//   static const int _totalSteps = 4;

//   bool get _isArabic => ref.read(languageProvider).isRTL;

//   @override
//   void initState() {
//     super.initState();

//     _prefillUserData();

//     Future.microtask(() {
//       if (mounted) {
//         ref.read(complaintTypesProvider.notifier).fetchComplaintTypes();
//       }
//     });
//   }

//   void _prefillUserData() {
//     final user = ref.read(userProvider);

//     if (user != null) {
//       _nameCtr.text = user.fullNameEn ?? '';
//       _emailCtr.text = user.email ?? '';
//       _emiratesCtr.text = user.idn ?? '';
//       _mobileCtr.text = user.mobile ?? '';
//     }
//   }

//   @override
//   void dispose() {
//     _nameCtr.dispose();
//     _emailCtr.dispose();
//     _emiratesCtr.dispose();
//     _mobileCtr.dispose();
//     _otherTypeCtr.dispose();
//     _witnessCtr.dispose();
//     _detailsCtr.dispose();
//     _suggestionCtr.dispose();
//     super.dispose();
//   }

//   // ---------------------------------------------------------
//   // STEP VALIDATION
//   // ---------------------------------------------------------

//   bool _validatePersonalDetails() {
//     return _formKeys[0].currentState?.validate() ?? false;
//   }

//   bool _validateComplaintDetails() {
//     final t = ref.read(languageProvider.notifier).t;

//     final formValid = _formKeys[1].currentState?.validate() ?? false;

//     if (!formValid) return false;

//     if (_selectedComplaintType == null) {
//       _showSnack(context, t('report.selectType'), isError: true);
//       return false;
//     }

//     if (_isOtherSelected && _otherTypeCtr.text.trim().isEmpty) {
//       _showSnack(context, t('report.specifyType'), isError: true);
//       return false;
//     }

//     if (_detailsCtr.text.trim().isEmpty) {
//       _showSnack(context, t('report.enterDetails'), isError: true);
//       return false;
//     }

//     return true;
//   }

//   bool _validateCurrentStep() {
//     if (_currentStep == 0) {
//       return _validatePersonalDetails();
//     }

//     if (_currentStep == 1) {
//       return _validateComplaintDetails();
//     }

//     // Suggestions, attachments and review are optional.
//     return true;
//   }

//   // ---------------------------------------------------------
//   // STEP NAVIGATION
//   // ---------------------------------------------------------

//   void _nextStep() {
//     FocusScope.of(context).unfocus();

//     if (!_validateCurrentStep()) return;

//     if (_currentStep < _totalSteps - 1) {
//       setState(() {
//         _stepDirection = 1;
//         _currentStep++;
//       });
//     }
//   }

//   void _previousStep() {
//     FocusScope.of(context).unfocus();

//     if (_currentStep > 0) {
//       setState(() {
//         _stepDirection = -1;
//         _currentStep--;
//       });
//     }
//   }

//   void _goToStep(int step) {
//     if (step < 0 || step >= _totalSteps || step >= _currentStep) {
//       return;
//     }

//     FocusScope.of(context).unfocus();

//     setState(() {
//       _stepDirection = -1;
//       _currentStep = step;
//     });
//   }

//   // ---------------------------------------------------------
//   // FINAL VALIDATION
//   // ---------------------------------------------------------

//   bool _validateAllBeforeSubmit() {
//     final langN = ref.read(languageProvider.notifier);

//     final name = _nameCtr.text.trim();
//     final email = _emailCtr.text.trim();
//     final emiratesId = _emiratesCtr.text.trim();
//     final mobile = _mobileCtr.text.trim();

//     final emailValid = RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$')
//         .hasMatch(email);

//     final emiratesIdValid = RegExp(r'^784\d{12}$').hasMatch(emiratesId);

//     if (name.isEmpty || !emailValid || !emiratesIdValid || mobile.isEmpty) {
//       setState(() {
//         _stepDirection = -1;
//         _currentStep = 0;
//       });

//       return false;
//     }

//     if (_selectedComplaintType == null) {
//       setState(() {
//         _stepDirection = -1;
//         _currentStep = 1;
//       });

//       _showSnack(context, langN.t('report.selectType'), isError: true);

//       return false;
//     }

//     if (_isOtherSelected && _otherTypeCtr.text.trim().isEmpty) {
//       setState(() {
//         _stepDirection = -1;
//         _currentStep = 1;
//       });

//       _showSnack(context, langN.t('report.specifyType'), isError: true);

//       return false;
//     }

//     if (_detailsCtr.text.trim().isEmpty) {
//       setState(() {
//         _stepDirection = -1;
//         _currentStep = 1;
//       });

//       _showSnack(context, langN.t('report.enterDetails'), isError: true);

//       return false;
//     }

//     return true;
//   }

//   // ---------------------------------------------------------
//   // WITNESSES
//   // ---------------------------------------------------------

//   void _addWitness() {
//     final name = _witnessCtr.text.trim();

//     if (name.isEmpty) return;

//     setState(() {
//       _witnesses.add(name);
//       _witnessCtr.clear();
//     });
//   }

//   void _removeWitness(int index) {
//     setState(() {
//       _witnesses.removeAt(index);
//     });
//   }

//   // ---------------------------------------------------------
//   // ATTACHMENTS
//   // ---------------------------------------------------------

//   Future<void> _pickFiles() async {
//     if (_isPickingFiles) return;

//     setState(() => _isPickingFiles = true);

//     try {
//       final List<PlatformFile> result = await FilePicker.pickFiles();

//       if (!mounted || result.isEmpty) return;

//       setState(() {
//         // Avoid adding the same file more than once.
//         for (final file in result) {
//           final alreadyExists = _files.any(
//             (existing) =>
//                 existing.name == file.name && existing.path == file.path,
//           );

//           if (!alreadyExists) {
//             _files.add(file);
//           }
//         }
//       });
//     } catch (e) {
//       if (mounted) {
//         _showSnack(
//           context,
//           'Unable to select files. Please try again.',
//           isError: true,
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() => _isPickingFiles = false);
//       }
//     }
//   }

//   void _removeFile(int index) {
//     setState(() {
//       _files.removeAt(index);
//     });
//   }

//   // ---------------------------------------------------------
//   // SUBMISSION
//   // ---------------------------------------------------------

//   Future<void> _submit() async {
//     FocusScope.of(context).unfocus();

//     if (!_validateAllBeforeSubmit()) return;

//     final isAr = _isArabic;
//     final langN = ref.read(languageProvider.notifier);

//     final user = ref.read(userProvider);

//     final complaintTypeValue = _isOtherSelected
//         ? _otherTypeCtr.text.trim()
//         : (isAr
//               ? _selectedComplaintType!.nameAr
//               : _selectedComplaintType!.nameEn);

//     final customerId = int.tryParse('${user?.id ?? 0}') ?? 0;

//     final request = ReportToUsRequest(
//       name: _nameCtr.text.trim(),
//       email: _emailCtr.text.trim(),
//       phoneNumber: _mobileCtr.text.trim(),
//       complaintText: _detailsCtr.text.trim(),
//       complaintSubject: complaintTypeValue,
//       notes: _suggestionCtr.text.trim(),
//       witnessName: _witnesses.isNotEmpty ? _witnesses.join(', ') : '',
//       witnessCount: _witnesses.length,
//       complaintAgainst: complaintTypeValue,
//       customerType: user?.customerType ?? 'Customer',
//       customerId: customerId,
//       userId: 157,
//       files: _files,
//     );

//     final notifier = ref.read(reportSubmissionProvider.notifier);

//     final success = await notifier.submit(request);

//     if (!mounted) return;

//     if (success) {
//       final refNo = ref.read(reportSubmissionProvider).successRefNo ?? '';

//       _showSnack(
//         context,
//         langN.t('report.submitSuccess').replaceAll('{ref}', refNo),
//       );

//       context.pop();
//     } else {
//       final error = ref.read(reportSubmissionProvider).error ?? '';

//       _showSnack(context, _getErrorMessage(error, isAr), isError: true);
//     }
//   }

//   String _getErrorMessage(String error, bool isAr) {
//     final langN = ref.read(languageProvider.notifier);

//     if (error.startsWith('status_')) {
//       final code = error.replaceFirst('status_', '');

//       return langN.t('report.submitFailedCode').replaceAll('{code}', code);
//     }

//     if (error == 'connection_error') {
//       return langN.t('report.connectionError');
//     }

//     if (error == 'unexpected_error') {
//       return langN.t('report.unexpectedError');
//     }

//     if (error.isNotEmpty) return error;

//     return langN.t('report.submitFailed');
//   }

//   void _showSnack(BuildContext ctx, String message, {bool isError = false}) {
//     ScaffoldMessenger.of(ctx).showSnackBar(
//       SnackBar(
//         content: Text(
//           message,
//           style: const TextStyle(fontWeight: FontWeight.w700),
//         ),
//         backgroundColor: isError
//             ? const Color(0xFFDC2626)
//             : const Color(0xFF16A34A),
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // MAIN BUILD
//   // ---------------------------------------------------------

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));

//     final langN = ref.read(languageProvider.notifier);

//     final reportState = ref.watch(reportSubmissionProvider);
//     final complaintTypesState = ref.watch(complaintTypesProvider);

//     String t(String key) => langN.t(key);

//     final scaffoldBg = isDark
//         ? const Color(0xFF0F172A)
//         : const Color(0xFFF0F4F8);

//     return Directionality(
//       textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
//       child: Scaffold(
//         backgroundColor: scaffoldBg,
//         body: Column(
//           children: [
//             _buildHeader(context, isArabic, langN, t, isDark),
//             Expanded(
//               child: Column(
//                 children: [
//                   _buildStepIndicator(isArabic, isDark, t),
//                   Expanded(
//                     child: ClipRect(
//                       child: AnimatedSwitcher(
//                         duration: const Duration(milliseconds: 350),
//                         reverseDuration: const Duration(milliseconds: 350),
//                         switchInCurve: Curves.easeOutCubic,
//                         switchOutCurve: Curves.easeInCubic,
//                         transitionBuilder: (child, animation) {
//                           final isIncoming =
//                               child.key == ValueKey(_currentStep);

//                           final beginOffset = isIncoming
//                               ? Offset(_stepDirection.toDouble(), 0)
//                               : Offset(-_stepDirection.toDouble(), 0);

//                           return SlideTransition(
//                             position: Tween<Offset>(
//                               begin: beginOffset,
//                               end: Offset.zero,
//                             ).animate(animation),
//                             child: FadeTransition(
//                               opacity: animation,
//                               child: child,
//                             ),
//                           );
//                         },
//                         child: _buildCurrentStep(
//                           key: ValueKey(_currentStep),
//                           context: context,
//                           isArabic: isArabic,
//                           isDark: isDark,
//                           t: t,
//                           langN: langN,
//                           complaintTypesState: complaintTypesState,
//                         ),
//                       ),
//                     ),
//                   ),
//                   _buildBottomNavigation(
//                     isArabic,
//                     isDark,
//                     t,
//                     reportState.isSubmitting,
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // HEADER
//   // ---------------------------------------------------------

//   Widget _buildHeader(
//     BuildContext context,
//     bool isArabic,
//     LanguageNotifier langN,
//     String Function(String) t,
//     bool isDark,
//   ) {
//     final scaffoldBg = isDark
//         ? const Color(0xFF0F172A)
//         : const Color(0xFFF0F4F8);

//     return Container(
//       decoration: const BoxDecoration(
//         gradient: LinearGradient(
//           colors: [headerDark, headerPrimary, headerSecondary],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//       ),
//       child: SafeArea(
//         bottom: false,
//         child: Stack(
//           clipBehavior: Clip.none,
//           children: [
//             Positioned(
//               top: -20,
//               right: isArabic ? null : -20,
//               left: isArabic ? -20 : null,
//               child: Container(
//                 width: 120,
//                 height: 120,
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   border: Border.all(
//                     color: Colors.white.withValues(alpha: 0.06),
//                     width: 28,
//                   ),
//                 ),
//               ),
//             ),
//             Column(
//               children: [
//                 Padding(
//                   padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
//                   child: Row(
//                     children: [
//                       _HBtn(
//                         icon: isArabic
//                             ? Icons.arrow_forward_rounded
//                             : Icons.arrow_back_rounded,
//                         onTap: () {
//                           if (_currentStep > 0) {
//                             _previousStep();
//                           } else {
//                             context.pop();
//                           }
//                         },
//                       ),
//                       const Spacer(),
//                       GestureDetector(
//                         onTap: () => showLanguagePicker(context, ref),
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 7,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.white.withValues(alpha: 0.12),
//                             borderRadius: BorderRadius.circular(10),
//                             border: Border.all(
//                               color: Colors.white.withValues(alpha: 0.22),
//                             ),
//                           ),
//                           child: Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               const Icon(
//                                 Icons.language_rounded,
//                                 color: Colors.white,
//                                 size: 13,
//                               ),
//                               const SizedBox(width: 4),
//                               Text(
//                                 isArabic ? 'EN' : 'ع',
//                                 style: const TextStyle(
//                                   color: Colors.white,
//                                   fontSize: 11,
//                                   fontWeight: FontWeight.w700,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Padding(
//                   padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
//                   child: Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.all(11),
//                         decoration: BoxDecoration(
//                           color: Colors.white.withValues(alpha: 0.15),
//                           borderRadius: BorderRadius.circular(14),
//                           border: Border.all(
//                             color: Colors.white.withValues(alpha: 0.2),
//                           ),
//                         ),
//                         child: const Icon(
//                           Icons.mark_email_read_rounded,
//                           color: Colors.white,
//                           size: 24,
//                         ),
//                       ),
//                       const SizedBox(width: 14),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Row(
//                               children: [
//                                 const Icon(
//                                   Icons.verified_rounded,
//                                   color: Colors.amber,
//                                   size: 12,
//                                 ),
//                                 const SizedBox(width: 4),
//                                 Text(
//                                   t('report.municipalityOfficial'),
//                                   style: const TextStyle(
//                                     color: Colors.amber,
//                                     fontSize: 10,
//                                     fontWeight: FontWeight.w700,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                             const SizedBox(height: 4),
//                             Text(
//                               langN.t('report_to_us_lbl'),
//                               style: const TextStyle(
//                                 fontSize: 20,
//                                 fontWeight: FontWeight.w900,
//                                 color: Colors.white,
//                               ),
//                             ),
//                             Text(
//                               t('report.confidential'),
//                               style: TextStyle(
//                                 color: Colors.white.withValues(alpha: 0.7),
//                                 fontSize: 11.5,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 18),
//                 Container(
//                   height: 20,
//                   decoration: BoxDecoration(
//                     color: scaffoldBg,
//                     borderRadius: const BorderRadius.only(
//                       topLeft: Radius.circular(22),
//                       topRight: Radius.circular(22),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // STEP INDICATOR
//   // ---------------------------------------------------------

//   Widget _buildStepIndicator(
//     bool isArabic,
//     bool isDark,
//     String Function(String) t,
//   ) {
//     final labels = [
//       t('report.reportingDetails'),
//       t('report.complaintData'),
//       t('report.attachments'),
//       t('report.submitReport'),
//     ];

//     final descriptions = isArabic
//         ? [
//             'بيانات مقدم البلاغ',
//             'تفاصيل الشكوى',
//             'المرفقات والاقتراحات',
//             'مراجعة وإرسال',
//           ]
//         : [
//             'Your information',
//             'Complaint information',
//             'Supporting documents',
//             'Review your report',
//           ];

//     final textColor = isDark
//         ? const Color(0xFFF1F5F9)
//         : const Color(0xFF1F2937);

//     final mutedColor = isDark
//         ? const Color(0xFF64748B)
//         : const Color(0xFF9CA3AF);

//     final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;

//     return Container(
//       color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF0F4F8),
//       padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
//       child: Container(
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           color: cardColor,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(
//             color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
//           ),
//         ),
//         child: Column(
//           children: [
//             Row(
//               children: List.generate(_totalSteps, (index) {
//                 final completed = index < _currentStep;
//                 final active = index == _currentStep;

//                 return Expanded(
//                   child: Row(
//                     children: [
//                       Expanded(
//                         child: AnimatedContainer(
//                           duration: const Duration(milliseconds: 250),
//                           height: 5,
//                           decoration: BoxDecoration(
//                             color: completed || active
//                                 ? headerPrimary
//                                 : mutedColor.withValues(alpha: 0.25),
//                             borderRadius: BorderRadius.circular(10),
//                           ),
//                         ),
//                       ),
//                       if (index != _totalSteps - 1) const SizedBox(width: 5),
//                     ],
//                   ),
//                 );
//               }),
//             ),
//             const SizedBox(height: 14),
//             Row(
//               children: [
//                 Container(
//                   width: 36,
//                   height: 36,
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                       colors: [headerDark, headerPrimary],
//                     ),
//                     borderRadius: BorderRadius.circular(11),
//                   ),
//                   child: Center(
//                     child: Text(
//                       '${_currentStep + 1}',
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontWeight: FontWeight.w900,
//                         fontSize: 15,
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         labels[_currentStep],
//                         style: TextStyle(
//                           fontSize: 13,
//                           fontWeight: FontWeight.w800,
//                           color: textColor,
//                         ),
//                       ),
//                       const SizedBox(height: 2),
//                       Text(
//                         descriptions[_currentStep],
//                         style: TextStyle(fontSize: 10.5, color: mutedColor),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Text(
//                   '${_currentStep + 1}/$_totalSteps',
//                   style: const TextStyle(
//                     color: headerPrimary,
//                     fontWeight: FontWeight.w900,
//                     fontSize: 12,
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // CURRENT STEP CONTENT
//   // ---------------------------------------------------------

//   Widget _buildCurrentStep({
//     required Key key,
//     required BuildContext context,
//     required bool isArabic,
//     required bool isDark,
//     required String Function(String) t,
//     required LanguageNotifier langN,
//     required ComplaintTypesState complaintTypesState,
//   }) {
//     return ListView(
//       key: key,
//       padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
//       children: [
//         if (_currentStep == 0) _buildPersonalStep(isArabic, isDark, t, langN),
//         if (_currentStep == 1)
//           _buildComplaintStep(isArabic, isDark, t, complaintTypesState),
//         if (_currentStep == 2)
//           _buildAttachmentsStep(context, isArabic, isDark, t),
//         if (_currentStep == 3) _buildReviewStep(isArabic, isDark, t),
//       ],
//     );
//   }

//   // ---------------------------------------------------------
//   // STEP 1: REPORTING DETAILS
//   // ---------------------------------------------------------

//   Widget _buildPersonalStep(
//     bool isArabic,
//     bool isDark,
//     String Function(String) t,
//     LanguageNotifier langN,
//   ) {
//     return Form(
//       key: _formKeys[0],
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildInfoBanner(langN, isDark),
//           const SizedBox(height: 16),
//           _buildSectionCard(
//             icon: Icons.person_outline_rounded,
//             title: t('report.reportingDetails'),
//             isDark: isDark,
//             children: [
//               _GovField(
//                 label: t('report.fullName'),
//                 controller: _nameCtr,
//                 icon: Icons.badge_outlined,
//                 isDark: isDark,
//                 validator: (value) => (value?.trim().isEmpty ?? true)
//                     ? t('common.required')
//                     : null,
//                 inputFormatters: [
//                   FilteringTextInputFormatter.allow(
//                     RegExp(r'[a-zA-Z\u0600-\u06FF\s]'),
//                   ),
//                 ],
//               ),
//               _GovField(
//                 label: t('report.email'),
//                 controller: _emailCtr,
//                 icon: Icons.email_outlined,
//                 isDark: isDark,
//                 keyboardType: TextInputType.emailAddress,
//                 validator: (value) {
//                   if (value?.trim().isEmpty ?? true) {
//                     return t('common.required');
//                   }

//                   if (!RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$')
//                       .hasMatch(value!.trim())) {
//                     return t('report.invalidEmail');
//                   }

//                   return null;
//                 },
//               ),
//               _GovField(
//                 label: t('report.emiratesId'),
//                 controller: _emiratesCtr,
//                 icon: Icons.credit_card_outlined,
//                 hint: '784xxxxxxxxxxxx',
//                 isDark: isDark,
//                 maxLength: 15,
//                 keyboardType: TextInputType.number,
//                 inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//                 validator: (value) {
//                   if (value?.isEmpty ?? true) {
//                     return t('common.required');
//                   }

//                   if (!RegExp(r'^784\d{12}$').hasMatch(value!)) {
//                     return t('report.invalidEid');
//                   }

//                   return null;
//                 },
//               ),
//               _GovField(
//                 label: t('report.mobileNumber'),
//                 controller: _mobileCtr,
//                 icon: Icons.phone_outlined,
//                 isDark: isDark,
//                 maxLength: 10,
//                 keyboardType: TextInputType.phone,
//                 inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//                 validator: (value) =>
//                     (value?.isEmpty ?? true) ? t('common.required') : null,
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // STEP 2: COMPLAINT INFORMATION
//   // ---------------------------------------------------------

//   Widget _buildComplaintStep(
//     bool isArabic,
//     bool isDark,
//     String Function(String) t,
//     ComplaintTypesState complaintTypesState,
//   ) {
//     return Form(
//       key: _formKeys[1],
//       child: _buildSectionCard(
//         icon: Icons.report_outlined,
//         title: t('report.complaintData'),
//         isDark: isDark,
//         children: [
//           _GovLabel(
//             label: t('report.complaintType'),
//             icon: Icons.category_outlined,
//             isDark: isDark,
//           ),
//           const SizedBox(height: 6),
//           _buildDropdown(isArabic, t, isDark, complaintTypesState),
//           const SizedBox(height: 14),
//           if (_isOtherSelected) ...[
//             _GovField(
//               label: t('report.specifyOther'),
//               controller: _otherTypeCtr,
//               icon: Icons.edit_outlined,
//               isDark: isDark,
//               validator: (value) =>
//                   (value?.trim().isEmpty ?? true) ? t('common.required') : null,
//             ),
//           ],
//           Row(
//             children: [
//               Flexible(
//                 child: _GovLabel(
//                   label: t('report.witnessName'),
//                   icon: Icons.person_search_outlined,
//                   isDark: isDark,
//                 ),
//               ),
//               const SizedBox(width: 7),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
//                 decoration: BoxDecoration(
//                   color: isDark
//                       ? const Color(0xFF334155)
//                       : const Color(0xFFE5E7EB),
//                   borderRadius: BorderRadius.circular(5),
//                 ),
//                 child: Text(
//                   t('report.optional'),
//                   style: TextStyle(
//                     fontSize: 9,
//                     fontWeight: FontWeight.w700,
//                     color: isDark
//                         ? const Color(0xFF94A3B8)
//                         : const Color(0xFF6B7280),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 6),
//           _buildWitnessInput(isDark, t),
//           if (_witnesses.isNotEmpty) ...[
//             const SizedBox(height: 10),
//             _buildWitnessList(isDark),
//           ],
//           const SizedBox(height: 14),
//           _GovField(
//             label: t('report.complaintDetails'),
//             controller: _detailsCtr,
//             icon: Icons.notes_rounded,
//             isDark: isDark,
//             maxLines: 5,
//             validator: (value) =>
//                 (value?.trim().isEmpty ?? true) ? t('common.required') : null,
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // STEP 3: SUGGESTIONS AND ATTACHMENTS
//   // ---------------------------------------------------------

//   Widget _buildAttachmentsStep(
//     BuildContext context,
//     bool isArabic,
//     bool isDark,
//     String Function(String) t,
//   ) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         _buildSectionCard(
//           icon: Icons.lightbulb_outline_rounded,
//           title: t('report.suggestionsAvoid'),
//           isDark: isDark,
//           children: [
//             _GovField(
//               label: t('report.suggestionsAvoid'),
//               controller: _suggestionCtr,
//               icon: Icons.lightbulb_outline_rounded,
//               isDark: isDark,
//               maxLines: 5,
//             ),
//           ],
//         ),
//         const SizedBox(height: 14),
//         _buildSectionCard(
//           icon: Icons.attach_file_rounded,
//           title: t('report.attachments'),
//           isDark: isDark,
//           children: [
//             _buildFileZone(context, t, isDark),
//             if (_files.isNotEmpty) ...[
//               const SizedBox(height: 12),
//               _buildFileList(isDark),
//             ],
//           ],
//         ),
//       ],
//     );
//   }

//   // ---------------------------------------------------------
//   // STEP 4: REVIEW
//   // ---------------------------------------------------------

//   Widget _buildReviewStep(
//     bool isArabic,
//     bool isDark,
//     String Function(String) t,
//   ) {
//     final complaintType = _selectedComplaintType == null
//         ? ''
//         : _isOtherSelected
//         ? _otherTypeCtr.text.trim()
//         : isArabic
//         ? _selectedComplaintType!.nameAr
//         : _selectedComplaintType!.nameEn;

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         _buildSectionCard(
//           icon: Icons.person_outline_rounded,
//           title: t('report.reportingDetails'),
//           isDark: isDark,
//           children: [
//             _reviewItem(t('report.fullName'), _nameCtr.text, isDark),
//             _reviewItem(t('report.email'), _emailCtr.text, isDark),
//             _reviewItem(t('report.emiratesId'), _emiratesCtr.text, isDark),
//             _reviewItem(t('report.mobileNumber'), _mobileCtr.text, isDark),
//             _editStepButton(isArabic, isDark, onTap: () => _goToStep(0)),
//           ],
//         ),
//         const SizedBox(height: 14),
//         _buildSectionCard(
//           icon: Icons.report_outlined,
//           title: t('report.complaintData'),
//           isDark: isDark,
//           children: [
//             _reviewItem(t('report.complaintType'), complaintType, isDark),
//             if (_witnesses.isNotEmpty)
//               _reviewItem(
//                 t('report.witnessName'),
//                 _witnesses.join(', '),
//                 isDark,
//               ),
//             _reviewItem(t('report.complaintDetails'), _detailsCtr.text, isDark),
//             _editStepButton(isArabic, isDark, onTap: () => _goToStep(1)),
//           ],
//         ),
//         const SizedBox(height: 14),
//         _buildSectionCard(
//           icon: Icons.attach_file_rounded,
//           title: t('report.attachments'),
//           isDark: isDark,
//           children: [
//             _reviewItem(
//               t('report.suggestionsAvoid'),
//               _suggestionCtr.text.isEmpty ? '-' : _suggestionCtr.text,
//               isDark,
//             ),
//             _reviewItem(
//               t('report.attachments'),
//               '${_files.length} ${isArabic ? 'ملف' : 'file(s)'}',
//               isDark,
//             ),
//             if (_files.isNotEmpty) ...[
//               const SizedBox(height: 8),
//               ..._files.map(
//                 (file) => Padding(
//                   padding: const EdgeInsets.only(bottom: 5),
//                   child: Row(
//                     children: [
//                       const Icon(
//                         Icons.insert_drive_file_outlined,
//                         size: 15,
//                         color: headerPrimary,
//                       ),
//                       const SizedBox(width: 7),
//                       Expanded(
//                         child: Text(
//                           file.name,
//                           style: TextStyle(
//                             fontSize: 11.5,
//                             color: isDark
//                                 ? const Color(0xFFCBD5E1)
//                                 : const Color(0xFF4B5563),
//                           ),
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//             _editStepButton(isArabic, isDark, onTap: () => _goToStep(2)),
//           ],
//         ),
//         const SizedBox(height: 14),
//         Container(
//           padding: const EdgeInsets.all(14),
//           decoration: BoxDecoration(
//             color: isDark
//                 ? const Color(0xFF263548)
//                 : AppColors.a(headerPrimary, 0.06),
//             borderRadius: BorderRadius.circular(14),
//             border: Border.all(color: AppColors.a(headerPrimary, 0.25)),
//           ),
//           child: Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Icon(
//                 Icons.verified_user_outlined,
//                 color: headerPrimary,
//                 size: 20,
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   t('report.confidential'),
//                   style: TextStyle(
//                     fontSize: 12,
//                     height: 1.5,
//                     color: isDark
//                         ? const Color(0xFFCBD5E1)
//                         : const Color(0xFF475569),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _reviewItem(String label, String value, bool isDark) {
//     final textColor = isDark
//         ? const Color(0xFFF1F5F9)
//         : const Color(0xFF374151);

//     final mutedColor = isDark
//         ? const Color(0xFF94A3B8)
//         : const Color(0xFF6B7280);

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             label,
//             style: TextStyle(
//               fontSize: 11,
//               fontWeight: FontWeight.w700,
//               color: mutedColor,
//             ),
//           ),
//           const SizedBox(height: 4),
//           SizedBox(
//             width: double.infinity,
//             child: Text(
//               value.isEmpty ? '-' : value,
//               style: TextStyle(
//                 fontSize: 13,
//                 fontWeight: FontWeight.w600,
//                 color: textColor,
//                 height: 1.4,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _editStepButton(
//     bool isArabic,
//     bool isDark, {
//     required VoidCallback onTap,
//   }) {
//     return Align(
//       alignment: isArabic ? Alignment.centerLeft : Alignment.centerRight,
//       child: TextButton.icon(
//         onPressed: onTap,
//         icon: const Icon(Icons.edit_outlined, size: 15),
//         label: Text(
//           isArabic ? 'تعديل' : 'Edit',
//           style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
//         ),
//         style: TextButton.styleFrom(
//           foregroundColor: headerPrimary,
//           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//         ),
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // BOTTOM NAVIGATION
//   // ---------------------------------------------------------

//   Widget _buildBottomNavigation(
//     bool isArabic,
//     bool isDark,
//     String Function(String) t,
//     bool isSubmitting,
//   ) {
//     final isLastStep = _currentStep == _totalSteps - 1;

//     return Container(
//       padding: EdgeInsets.fromLTRB(
//         16,
//         12,
//         16,
//         12 + MediaQuery.of(context).padding.bottom,
//       ),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF1E293B) : Colors.white,
//         border: Border(
//           top: BorderSide(
//             color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
//           ),
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.04),
//             blurRadius: 12,
//             offset: const Offset(0, -3),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           if (_currentStep > 0) ...[
//             Expanded(
//               flex: 1,
//               child: OutlinedButton(
//                 onPressed: isSubmitting ? null : _previousStep,
//                 style: OutlinedButton.styleFrom(
//                   foregroundColor: headerPrimary,
//                   side: const BorderSide(color: headerPrimary),
//                   padding: const EdgeInsets.symmetric(vertical: 15),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                 ),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(
//                       isArabic
//                           ? Icons.arrow_forward_rounded
//                           : Icons.arrow_back_rounded,
//                       size: 17,
//                     ),
//                     const SizedBox(width: 6),
//                     Text(
//                       isArabic ? 'السابق' : 'Back',
//                       style: const TextStyle(fontWeight: FontWeight.w800),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//             const SizedBox(width: 10),
//           ],
//           Expanded(
//             flex: 2,
//             child: ElevatedButton(
//               onPressed: isSubmitting
//                   ? null
//                   : isLastStep
//                   ? _submit
//                   : _nextStep,
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: headerPrimary,
//                 foregroundColor: Colors.white,
//                 disabledBackgroundColor: AppColors.a(headerPrimary, 0.5),
//                 padding: const EdgeInsets.symmetric(vertical: 15),
//                 elevation: 0,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//               ),
//               child: isSubmitting
//                   ? const SizedBox(
//                       height: 21,
//                       width: 21,
//                       child: CircularProgressIndicator(
//                         color: Colors.white,
//                         strokeWidth: 2.5,
//                       ),
//                     )
//                   : Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         if (isLastStep) ...[
//                           const Icon(Icons.send_rounded, size: 17),
//                           const SizedBox(width: 7),
//                         ],
//                         Text(
//                           isLastStep
//                               ? t('report.submitReport')
//                               : isArabic
//                               ? 'التالي'
//                               : 'Next',
//                           style: const TextStyle(
//                             fontSize: 14,
//                             fontWeight: FontWeight.w800,
//                           ),
//                         ),
//                         if (!isLastStep) ...[
//                           const SizedBox(width: 7),
//                           Icon(
//                             isArabic
//                                 ? Icons.arrow_back_rounded
//                                 : Icons.arrow_forward_rounded,
//                             size: 17,
//                           ),
//                         ],
//                       ],
//                     ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // INFO BANNER
//   // ---------------------------------------------------------

//   Widget _buildInfoBanner(LanguageNotifier langN, bool isDark) {
//     final textColor = isDark
//         ? const Color(0xFF94A3B8)
//         : AppColors.a(headerDark, 0.8);

//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF1E293B) : null,
//         gradient: isDark
//             ? null
//             : LinearGradient(
//                 colors: [
//                   AppColors.a(headerDark, 0.06),
//                   AppColors.a(headerPrimary, 0.03),
//                 ],
//               ),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(
//           color: isDark
//               ? const Color(0xFF334155)
//               : AppColors.a(headerPrimary, 0.18),
//         ),
//       ),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 colors: [headerDark, headerPrimary],
//               ),
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: const Icon(
//               Icons.security_rounded,
//               color: Colors.white,
//               size: 18,
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Text(
//               langN.t('report_to_us'),
//               style: TextStyle(
//                 fontSize: 12.5,
//                 height: 1.5,
//                 color: textColor,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // SECTION CARD
//   // ---------------------------------------------------------

//   Widget _buildSectionCard({
//     required IconData icon,
//     required String title,
//     required bool isDark,
//     required List<Widget> children,
//   }) {
//     final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;

//     final borderClr = isDark
//         ? const Color(0xFF334155)
//         : const Color(0xFFE5E7EB);

//     final headerBg = isDark
//         ? const Color(0xFF263548)
//         : AppColors.a(headerPrimary, 0.04);

//     final titleColor = isDark
//         ? const Color(0xFFF1F5F9)
//         : const Color(0xFF374151);

//     return Container(
//       decoration: BoxDecoration(
//         color: cardBg,
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(color: borderClr),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.03),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
//             decoration: BoxDecoration(
//               color: headerBg,
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(18),
//                 topRight: Radius.circular(18),
//               ),
//               border: Border(bottom: BorderSide(color: borderClr)),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(7),
//                   decoration: BoxDecoration(
//                     color: AppColors.a(headerPrimary, isDark ? 0.20 : 0.10),
//                     borderRadius: BorderRadius.circular(9),
//                   ),
//                   child: Icon(icon, size: 15, color: headerPrimary),
//                 ),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     title,
//                     style: TextStyle(
//                       fontSize: 13.5,
//                       fontWeight: FontWeight.w800,
//                       color: titleColor,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: children,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // COMPLAINT TYPE DROPDOWN
//   // ---------------------------------------------------------

//   Widget _buildDropdown(
//     bool isArabic,
//     String Function(String) t,
//     bool isDark,
//     ComplaintTypesState complaintTypesState,
//   ) {
//     final bg = isDark ? const Color(0xFF263548) : const Color(0xFFF9FAFB);

//     final border = isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);

//     final txtClr = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF111827);

//     final hintClr = isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF);

//     final errorClr = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);

//     if (complaintTypesState.isLoading) {
//       return Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
//         decoration: BoxDecoration(
//           color: bg,
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(color: border),
//         ),
//         child: Row(
//           children: [
//             const SizedBox(
//               width: 16,
//               height: 16,
//               child: CircularProgressIndicator(
//                 strokeWidth: 2,
//                 color: headerPrimary,
//               ),
//             ),
//             const SizedBox(width: 10),
//             Text(
//               t('report.loadingTypes'),
//               style: TextStyle(fontSize: 13, color: hintClr),
//             ),
//           ],
//         ),
//       );
//     }

//     if (complaintTypesState.error != null &&
//         complaintTypesState.types.isEmpty) {
//       return Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//         decoration: BoxDecoration(
//           color: bg,
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(color: errorClr.withValues(alpha: 0.3)),
//         ),
//         child: Row(
//           children: [
//             Icon(Icons.error_outline_rounded, size: 18, color: errorClr),
//             const SizedBox(width: 8),
//             Expanded(
//               child: Text(
//                 t('report.failedLoadTypes'),
//                 style: TextStyle(fontSize: 12.5, color: errorClr),
//               ),
//             ),
//             TextButton.icon(
//               onPressed: () {
//                 ref.read(complaintTypesProvider.notifier).fetchComplaintTypes();
//               },
//               icon: const Icon(Icons.refresh_rounded, size: 14),
//               label: Text(t('report.retry')),
//               style: TextButton.styleFrom(
//                 foregroundColor: headerPrimary,
//                 textStyle: const TextStyle(
//                   fontSize: 11,
//                   fontWeight: FontWeight.w700,
//                 ),
//               ),
//             ),
//           ],
//         ),
//       );
//     }

//     final selectedId =
//         complaintTypesState.types.any(
//           (type) => type.id == _selectedComplaintType?.id,
//         )
//         ? _selectedComplaintType?.id
//         : null;

//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 12),
//       decoration: BoxDecoration(
//         color: bg,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: border),
//       ),
//       child: DropdownButtonHideUnderline(
//         child: DropdownButton<int>(
//           value: selectedId,
//           isExpanded: true,
//           dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
//           hint: Text(
//             t('report.pleaseSelect'),
//             style: TextStyle(fontSize: 13, color: hintClr),
//           ),
//           items: complaintTypesState.types.map((type) {
//             return DropdownMenuItem<int>(
//               value: type.id,
//               child: Text(
//                 isArabic ? type.nameAr : type.nameEn,
//                 style: TextStyle(fontSize: 13.5, color: txtClr),
//               ),
//             );
//           }).toList(),
//           onChanged: (id) {
//             if (id == null) return;

//             final selected = complaintTypesState.types.firstWhere(
//               (type) => type.id == id,
//             );

//             setState(() {
//               _selectedComplaintType = selected;

//               _isOtherSelected =
//                   selected.nameEn.toLowerCase() == 'other' ||
//                   selected.nameAr == 'أخرى';

//               if (!_isOtherSelected) {
//                 _otherTypeCtr.clear();
//               }
//             });
//           },
//           icon: Icon(
//             Icons.keyboard_arrow_down_rounded,
//             color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
//           ),
//         ),
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // WITNESS INPUT
//   // ---------------------------------------------------------

//   Widget _buildWitnessInput(bool isDark, String Function(String) t) {
//     final bg = isDark ? const Color(0xFF263548) : const Color(0xFFF9FAFB);

//     final border = isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);

//     final txtClr = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF111827);

//     final hintClr = isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF);

//     return Row(
//       children: [
//         Expanded(
//           child: Container(
//             decoration: BoxDecoration(
//               color: bg,
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: border),
//             ),
//             child: Row(
//               children: [
//                 const SizedBox(width: 10),
//                 Icon(Icons.person_add_outlined, size: 16, color: hintClr),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: TextField(
//                     controller: _witnessCtr,
//                     style: TextStyle(fontSize: 13.5, color: txtClr),
//                     textInputAction: TextInputAction.done,
//                     onSubmitted: (_) => _addWitness(),
//                     decoration: InputDecoration(
//                       hintText: t('report.witnessHint'),
//                       hintStyle: TextStyle(fontSize: 12.5, color: hintClr),
//                       border: InputBorder.none,
//                       contentPadding: const EdgeInsets.symmetric(vertical: 12),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//         const SizedBox(width: 8),
//         GestureDetector(
//           onTap: _addWitness,
//           child: Container(
//             width: 44,
//             height: 44,
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 colors: [headerDark, headerPrimary],
//               ),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
//           ),
//         ),
//       ],
//     );
//   }

//   // ---------------------------------------------------------
//   // WITNESS LIST
//   // ---------------------------------------------------------

//   Widget _buildWitnessList(bool isDark) {
//     final bg = isDark
//         ? const Color(0xFF263548)
//         : AppColors.a(headerPrimary, 0.04);

//     final border = isDark
//         ? const Color(0xFF334155)
//         : AppColors.a(headerPrimary, 0.15);

//     final txtClr = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF374151);

//     final removeBg = isDark ? const Color(0xFF3B1219) : const Color(0xFFFEE2E2);

//     return Container(
//       padding: const EdgeInsets.all(10),
//       decoration: BoxDecoration(
//         color: bg,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: border),
//       ),
//       child: Column(
//         children: _witnesses.asMap().entries.map((entry) {
//           return Padding(
//             padding: const EdgeInsets.only(bottom: 6),
//             child: Row(
//               children: [
//                 Container(
//                   width: 22,
//                   height: 22,
//                   decoration: const BoxDecoration(
//                     color: headerPrimary,
//                     shape: BoxShape.circle,
//                   ),
//                   child: Center(
//                     child: Text(
//                       '${entry.key + 1}',
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 10,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     entry.value,
//                     style: TextStyle(fontSize: 13, color: txtClr),
//                   ),
//                 ),
//                 GestureDetector(
//                   onTap: () => _removeWitness(entry.key),
//                   child: Container(
//                     padding: const EdgeInsets.all(4),
//                     decoration: BoxDecoration(
//                       color: removeBg,
//                       borderRadius: BorderRadius.circular(7),
//                     ),
//                     child: const Icon(
//                       Icons.close_rounded,
//                       size: 14,
//                       color: Color(0xFFDC2626),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           );
//         }).toList(),
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // FILE PICKER ZONE
//   // ---------------------------------------------------------

//   Widget _buildFileZone(
//     BuildContext context,
//     String Function(String) t,
//     bool isDark,
//   ) {
//     final bg = isDark
//         ? const Color(0xFF263548)
//         : AppColors.a(headerPrimary, 0.04);

//     final border = isDark
//         ? const Color(0xFF334155)
//         : AppColors.a(headerPrimary, 0.25);

//     final subClr = isDark ? const Color(0xFF94A3B8) : const Color(0xFF9CA3AF);

//     return GestureDetector(
//       onTap: _isPickingFiles ? null : _pickFiles,
//       child: Container(
//         width: double.infinity,
//         padding: const EdgeInsets.symmetric(vertical: 22),
//         decoration: BoxDecoration(
//           color: bg,
//           borderRadius: BorderRadius.circular(14),
//           border: Border.all(color: border),
//         ),
//         child: Column(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: AppColors.a(headerPrimary, isDark ? 0.20 : 0.10),
//                 shape: BoxShape.circle,
//               ),
//               child: _isPickingFiles
//                   ? const SizedBox(
//                       width: 28,
//                       height: 28,
//                       child: CircularProgressIndicator(
//                         strokeWidth: 2.5,
//                         color: headerPrimary,
//                       ),
//                     )
//                   : const Icon(
//                       Icons.cloud_upload_outlined,
//                       color: headerPrimary,
//                       size: 28,
//                     ),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               _isPickingFiles
//                   ? t('report.loadingTypes')
//                   : t('report.tapToAddFiles'),
//               style: const TextStyle(
//                 fontSize: 13.5,
//                 fontWeight: FontWeight.w700,
//                 color: headerPrimary,
//               ),
//             ),
//             const SizedBox(height: 3),
//             Text(
//               t('report.pdfImagesDocs'),
//               style: TextStyle(fontSize: 11.5, color: subClr),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ---------------------------------------------------------
//   // FILE LIST
//   // ---------------------------------------------------------

//   Widget _buildFileList(bool isDark) {
//     final tileBg = isDark ? const Color(0xFF263548) : const Color(0xFFF9FAFB);

//     final border = isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);

//     final txtClr = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF374151);

//     final removeBg = isDark ? const Color(0xFF3B1219) : const Color(0xFFFEE2E2);

//     return Column(
//       children: _files.asMap().entries.map((entry) {
//         final file = entry.value;
//         final ext = file.extension?.toUpperCase() ?? 'FILE';

//         return Container(
//           margin: const EdgeInsets.only(bottom: 8),
//           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//           decoration: BoxDecoration(
//             color: tileBg,
//             borderRadius: BorderRadius.circular(10),
//             border: Border.all(color: border),
//           ),
//           child: Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: AppColors.a(headerPrimary, isDark ? 0.20 : 0.10),
//                   borderRadius: BorderRadius.circular(6),
//                 ),
//                 child: Text(
//                   ext,
//                   style: const TextStyle(
//                     fontSize: 9,
//                     fontWeight: FontWeight.w900,
//                     color: headerPrimary,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   file.name,
//                   style: TextStyle(
//                     fontSize: 12.5,
//                     color: txtClr,
//                     fontWeight: FontWeight.w600,
//                   ),
//                   overflow: TextOverflow.ellipsis,
//                 ),
//               ),
//               GestureDetector(
//                 onTap: () => _removeFile(entry.key),
//                 child: Container(
//                   padding: const EdgeInsets.all(4),
//                   decoration: BoxDecoration(
//                     color: removeBg,
//                     borderRadius: BorderRadius.circular(7),
//                   ),
//                   child: const Icon(
//                     Icons.close_rounded,
//                     size: 14,
//                     color: Color(0xFFDC2626),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         );
//       }).toList(),
//     );
//   }
// }

// // =============================================================
// // REUSABLE GOVERNMENT FIELD
// // =============================================================

// class _GovField extends StatelessWidget {
//   final String label;
//   final TextEditingController controller;
//   final IconData icon;
//   final bool isDark;
//   final String? hint;
//   final int? maxLength;
//   final int maxLines;
//   final TextInputType? keyboardType;
//   final List<TextInputFormatter>? inputFormatters;
//   final String? Function(String?)? validator;

//   const _GovField({
//     required this.label,
//     required this.controller,
//     required this.icon,
//     required this.isDark,
//     this.hint,
//     this.maxLength,
//     this.maxLines = 1,
//     this.keyboardType,
//     this.inputFormatters,
//     this.validator,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final fillColor = isDark
//         ? const Color(0xFF263548)
//         : const Color(0xFFF9FAFB);

//     final borderClr = isDark
//         ? const Color(0xFF334155)
//         : const Color(0xFFE5E7EB);

//     final txtClr = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF111827);

//     final hintClr = isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF);

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 14),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _GovLabel(label: label, icon: icon, isDark: isDark),
//           const SizedBox(height: 6),
//           TextFormField(
//             controller: controller,
//             maxLength: maxLength,
//             maxLines: maxLines,
//             keyboardType: keyboardType,
//             inputFormatters: inputFormatters,
//             validator: validator,
//             style: TextStyle(fontSize: 13.5, color: txtClr),
//             decoration: InputDecoration(
//               hintText: hint,
//               hintStyle: TextStyle(fontSize: 12.5, color: hintClr),
//               counterText: '',
//               filled: true,
//               fillColor: fillColor,
//               contentPadding: const EdgeInsets.symmetric(
//                 horizontal: 14,
//                 vertical: 12,
//               ),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(12),
//                 borderSide: BorderSide(color: borderClr),
//               ),
//               enabledBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(12),
//                 borderSide: BorderSide(color: borderClr),
//               ),
//               focusedBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(12),
//                 borderSide: const BorderSide(color: headerPrimary, width: 1.5),
//               ),
//               errorBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(12),
//                 borderSide: const BorderSide(color: Color(0xFFDC2626)),
//               ),
//               focusedErrorBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(12),
//                 borderSide: const BorderSide(
//                   color: Color(0xFFDC2626),
//                   width: 1.5,
//                 ),
//               ),
//               errorStyle: TextStyle(
//                 color: isDark
//                     ? const Color(0xFFF87171)
//                     : const Color(0xFFDC2626),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // =============================================================
// // REUSABLE FIELD LABEL
// // =============================================================

// class _GovLabel extends StatelessWidget {
//   final String label;
//   final IconData icon;
//   final bool isDark;

//   const _GovLabel({
//     required this.label,
//     required this.icon,
//     this.isDark = false,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final iconClr = isDark ? const Color(0xFF64748B) : const Color(0xFF6B7280);

//     final txtClr = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF374151);

//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Icon(icon, size: 13, color: iconClr),
//         const SizedBox(width: 5),
//         Flexible(
//           child: Text(
//             label,
//             style: TextStyle(
//               fontSize: 12,
//               fontWeight: FontWeight.w700,
//               color: txtClr,
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }

// // =============================================================
// // HEADER BUTTON
// // =============================================================

// class _HBtn extends StatelessWidget {
//   final IconData icon;
//   final VoidCallback onTap;

//   const _HBtn({required this.icon, required this.onTap});

//   @override
//   Widget build(BuildContext context) {
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(12),
//       child: Container(
//         padding: const EdgeInsets.all(9),
//         decoration: BoxDecoration(
//           color: Colors.white.withValues(alpha: 0.16),
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
//         ),
//         child: Icon(icon, color: Colors.white, size: 20),
//       ),
//     );
//   }
// }
