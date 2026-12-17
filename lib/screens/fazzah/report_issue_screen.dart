// ================================
// Report Issue Screen (Riverpod Refactor)
// ================================
// UI kept same, logic moved to Riverpod

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/theme/app_colors.dart';

import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/models/category_model.dart';

import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/fazzah/complaint_suggestion_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';

// =====================================================
// STATE
// =====================================================

class ReportIssueScreen extends ConsumerStatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  ConsumerState createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends ConsumerState<ReportIssueScreen> {
  final TextEditingController subjectController = TextEditingController();
  final TextEditingController emiratesIdController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController mobController = TextEditingController();
  final TextEditingController commentsController = TextEditingController();
  final TextEditingController referenceController = TextEditingController();

  final FocusNode referenceFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      final n = ref.read(reportIssueProvider.notifier);

      n.resetForm(); // 🔥 CLEAR OLD DROPDOWNS

      n.fetchLocation();
      n.fetchCategories();
      n.fetchMainCategories();
      n.fetchBranches();
    });
  }

  Future<bool> showOtpDialog(BuildContext context, String mobile) async {
    final controller = TextEditingController();
    final notifier = ref.read(reportIssueProvider.notifier);

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            return Consumer(
              builder: (context, ref, _) {
                final state = ref.watch(reportIssueProvider);

                final minutes = state.otpRemainingSeconds ~/ 60;
                final seconds = (state.otpRemainingSeconds % 60)
                    .toString()
                    .padLeft(2, '0');

                final isExpired = state.otpRemainingSeconds <= 0;
                final attemptsLeft = 3 - state.otpAttempts;

                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text("OTP Verification"),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("Sent to $mobile"),
                      const SizedBox(height: 12),

                      TextField(
                        controller: controller,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Enter OTP",
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        isExpired
                            ? "OTP Expired"
                            : "Time left: $minutes:$seconds",
                        style: TextStyle(
                          color: isExpired ? Colors.red : Colors.green,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        "Attempts left: $attemptsLeft",
                        style: TextStyle(
                          color: attemptsLeft <= 1 ? Colors.red : Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: (isExpired || attemptsLeft <= 0)
                          ? null
                          : () {
                              final ok = notifier.verifyOtp(
                                controller.text.trim(),
                              );

                              if (ok) {
                                Navigator.of(dialogContext).pop(true);
                                return;
                              }

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Wrong OTP"),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            },
                      child: const Text("Verify"),
                    ),
                  ],
                );
              },
            );
          },
        ) ??
        false;
  }

  // ================= LOCATION CARD =================
  Widget _buildLocationCard(bool isArabic) {
    final state = ref.watch(reportIssueProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final languageNotifier = ref.read(languageProvider.notifier);

    final lat = state.lat;
    final lng = state.lng;

    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      delay: const Duration(milliseconds: 200),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [
                    AppColors.a(Colors.green, 0.25),
                    AppColors.a(Colors.teal, 0.15),
                  ]
                : [
                    AppColors.a(Colors.green, 0.1),
                    AppColors.a(Colors.teal, 0.05),
                  ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark
                ? AppColors.a(Colors.green, 0.5)
                : AppColors.a(Colors.green, 0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.location_on,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    languageNotifier.t("common.yourlocation"),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    (lat != null && lng != null)
                        ? "${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}"
                        : (languageNotifier.t("common.fetchingLocation")),
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.textTheme.bodySmall?.color?.withValues(
                        alpha: 0.7,
                      ),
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

  Widget _buildFormCard(bool isArabic) {
    final state = ref.watch(reportIssueProvider);
    final notifier = ref.read(reportIssueProvider.notifier);
    final languageNotifier = ref.read(languageProvider.notifier);
    final auth = ref.watch(authProvider);
    final isLoggedIn = auth.isAuthenticated;
    final user = auth.user;

    // ⚠️ Auto-fill safely (only once per frame)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isLoggedIn) {
        nameController.text = user?.fullNameEn ?? '';
        mobController.text = user?.mobile ?? '';
      }
    });

    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      delay: const Duration(milliseconds: 400),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bgCard(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= REFERENCE MODE =================
            if (state.isReferenceMode) ...[
              _buildEnhancedField(
                controller: referenceController,
                label: languageNotifier.t("common.referenceNumber"),
                icon: Icons.confirmation_number,
                focusNode: referenceFocusNode,
              ),

              const SizedBox(height: 10),

              if (!isLoggedIn)
                _buildLoginButton(isArabic)
              else
                _buildDropdown<ComplaintCategory>(
                  label: languageNotifier.t("lblCategory"),
                  value: state.selectedCategory,
                  items: state.categories,
                  loading: state.loadingCategories,
                  isArabic: isArabic,
                  getId: (c) => c.id,
                  getLabelAr: (c) => c.nameAr,
                  getLabelEn: (c) => c.nameEn,
                  onChanged: (val) => notifier.setCategory(val),
                ),
            ]
            // ================= NORMAL MODE =================
            else ...[
              _buildDropdown<Branches>(
                label: languageNotifier.t("lblselectBranch"),
                value: state.selectedBranch,
                items: state.branches,
                loading: state.loadingBranches,
                isArabic: isArabic,
                getId: (b) => b.id,
                getLabelAr: (b) => b.nameAr,
                getLabelEn: (b) => b.nameEn,
                onChanged: (val) => notifier.setBranch(val),
              ),

              const SizedBox(height: 10),
              _buildDropdown<ComplaintMainCategory>(
                label: languageNotifier.t("lblselectMainCategory"),
                value: state.selectedMainCategory,
                items: state.mainCategories,
                loading: state.loadingMainCategory,
                isArabic: isArabic,
                getId: (c) => c.id,
                getLabelAr: (c) => c.nameAr,
                getLabelEn: (c) => c.nameEn,
                onChanged: (val) {
                  notifier.setMainCategory(val);
                },
              ),

              const SizedBox(height: 10),

              _buildDropdown<SubCategory>(
                label: languageNotifier.t("lblselectSubCategory"),
                value: state.selectedSubCategory,
                items: state.subCategories,
                loading: state.loadingSubCategory,
                isArabic: isArabic,
                getId: (c) => c.id,
                getLabelAr: (c) => c.nameAr,
                getLabelEn: (c) => c.nameEn,
                onChanged: (val) => notifier.setSubCategory(val),
              ),
            ],

            const SizedBox(height: 10),

            // ================= EID =================
            Row(
              children: [
                if (isLoggedIn) ...[
                  Expanded(
                    child: _buildEnhancedField(
                      controller: emiratesIdController,
                      label: languageNotifier.t("common.emiratesId"),
                      icon: Icons.credit_card,
                    ),
                  ),
                  const SizedBox(width: 8),

                  SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () {
                        ref
                            .read(reportIssueProvider.notifier)
                            .checkCustomerByEID(
                              context: context,
                              ref: ref,
                              emiratesIdController: emiratesIdController,
                              mobController: mobController,
                              nameController: nameController,
                              clickStatus: true,
                              callbackProceed: () {},
                            );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: headerPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        languageNotifier.t("common.search"),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            // ================= FIELDS =================
            _buildEnhancedField(
              controller: subjectController,
              label: languageNotifier.t("common.subject"),
              icon: Icons.subject,
            ),
            const SizedBox(height: 10),

            _buildEnhancedField(
              controller: nameController,
              label: languageNotifier.t("common.fullName"),
              icon: Icons.person,
            ),
            const SizedBox(height: 10),

            _buildEnhancedField(
              controller: mobController,
              label: languageNotifier.t("lblMobile"),
              icon: Icons.phone,
              keyboard: TextInputType.phone,
            ),
            const SizedBox(height: 10),

            _buildEnhancedField(
              controller: commentsController,
              label: languageNotifier.t("common.comments"),
              icon: Icons.comment,
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required String? value,
    required List<T?> items,
    required bool loading,
    required bool isArabic,
    required String Function(T item) getId,
    required String Function(T item) getLabelAr,
    required String Function(T item) getLabelEn,
    required Function(String?) onChanged,
  }) {
    final theme = Theme.of(context);
    // final isDark = theme.brightness == Brightness.dark;
    // final notifier = ref.read(reportIssueProvider.notifier);
    final languageNotifier = ref.read(languageProvider.notifier);
    if (loading) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: headerPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              languageNotifier.t("common.loading"),
              style: TextStyle(
                fontSize: 14,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ],
        ),
      );
    }

    final safeItems = items.whereType<T>().toList();

    final isValueValid = safeItems.any((item) => getId(item) == value);
    final safeValue = isValueValid ? value : null;

    return DropdownButtonFormField<String>(
      initialValue: safeValue,
      isExpanded: true,
      dropdownColor: theme.cardColor, // ✅ dropdown background

      style: TextStyle(
        fontSize: 14,
        color: AppColors.secondaryText(context), // ✅ selected text color
      ),

      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          fontSize: 12,
          color: AppColors.secondaryText(context),
        ),

        prefixIcon: const Icon(Icons.category, color: headerPrimary, size: 18),

        filled: true,
        fillColor: AppColors.scheme(context).surface,

        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.dividerColor),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
        ),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),

      items: safeItems.map((item) {
        return DropdownMenuItem<String>(
          value: getId(item),
          child: Text(
            isArabic ? getLabelAr(item) : getLabelEn(item),
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.secondaryText(context),
            ),
          ),
        );
      }).toList(),

      onChanged: onChanged,
    );
  }

  Widget _buildLoginButton(bool isArabic) {
    final languageNotifier = ref.read(languageProvider.notifier);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          RouteTracker.currentScreenName = "LoginScreen";
          context.push('/login');
        },

        icon: const Icon(Icons.login),
        label: Text(
          languageNotifier.t("report.loginToContinue"),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: headerPrimary,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
    FocusNode? focusNode,
  }) {
    final theme = Theme.of(context);
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboard,
      maxLines: maxLines,
      style: TextStyle(
        fontSize: 13,
        color: AppColors.scheme(context).onSurface,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          fontSize: 12,
          color: AppColors.secondaryText(context),
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: headerPrimary, size: 18),
        ),
        filled: true,
        fillColor: AppColors.scheme(context).surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.dividerColor, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: headerPrimary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10, // ↓ reduced height
        ),
      ),
    );
  }

  // ================= COMPLAINT TYPE CARD =================
  Widget _buildComplaintTypeCard(bool isArabic) {
    final isLoggedIn = ref.watch(authProvider).isAuthenticated;
    final languageNotifier = ref.read(languageProvider.notifier);
    return FadeInUp(
      duration: const Duration(milliseconds: 400),
      delay: const Duration(milliseconds: 250),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bgCard(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.a(headerPrimary, 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.description_rounded,
                    color: headerSecondary,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  languageNotifier.t("lblcomplaintType"),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryText(context),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            /// Segmented Control Container
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildTypeOption(
                      languageNotifier.t("common.general"),
                      false,
                      true,
                      isArabic,
                      ref,
                    ),
                  ),
                  Expanded(
                    child: _buildTypeOption(
                      languageNotifier.t("report.reference"),
                      true,
                      isLoggedIn,
                      isArabic,
                      ref,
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

  Widget _buildTypeOption(
    String title,
    bool value,
    bool enabled,
    bool isArabic,
    WidgetRef ref,
  ) {
    final state = ref.watch(reportIssueProvider);
    final notifier = ref.read(reportIssueProvider.notifier);
    final languageNotifier = ref.read(languageProvider.notifier);
    final isSelected = state.isReferenceMode == value;

    return GestureDetector(
      onTap: () {
        if (!enabled && value == true) {
          DialogUtils.showInfo(
            context,
            languageNotifier.t("loginCompliantByReference"),
            title: languageNotifier.t("common.loginRequired"),
            onOk: () {
              context.push('/login');
            },
          );
          return;
        }

        if (enabled) {
          notifier.toggleReferenceMode(value);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? headerPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected
                  ? Icons.check_circle
                  : (enabled ? Icons.circle_outlined : Icons.lock_outline),
              size: 16,
              color: isSelected
                  ? Colors.white
                  : enabled
                  ? const Color(0xFF6B7280)
                  : Colors.grey,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : enabled
                      ? const Color(0xFF374151)
                      : Colors.grey,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= ATTACHMENTS CARD =================
  Widget _buildAttachmentsCard(bool isArabic, WidgetRef ref) {
    final state = ref.watch(reportIssueProvider);
    final notifier = ref.read(reportIssueProvider.notifier);
    final languageNotifier = ref.read(languageProvider.notifier);
    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      delay: const Duration(milliseconds: 500),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.scheme(context).surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: AppColors.a(Colors.black, 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.a(Colors.blue, 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.attach_file, color: Colors.blue),
                ),
                const SizedBox(width: 12),
                Text(
                  languageNotifier.t("lblAttachments"),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryText(context),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _buildAttachButton(
                    icon: Icons.camera_alt,
                    label: languageNotifier.t("report.image"),
                    color: Colors.green,
                    done: state.imageDone,
                    onTap: () => notifier.captureImage(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildAttachButton(
                    icon: Icons.videocam,
                    label: languageNotifier.t("report.video"),
                    color: headerPrimary,
                    done: state.videoDone,
                    onTap: () => notifier.captureVideo(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildAttachButton(
                    icon: Icons.mic,
                    label: languageNotifier.t("report.voice"),
                    color: const Color.fromARGB(255, 151, 24, 15),
                    done: state.audioDone,
                    onTap: () {
                      state.isRecording
                          ? notifier.stopRecording(context)
                          : notifier.startRecording();
                    },
                  ),
                ),
              ],
            ),

            if (state.isRecording) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.a(Colors.red, 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.mic, color: Colors.red),
                    const SizedBox(width: 8),
                    Text(languageNotifier.t("report.recording")),
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAttachButton({
    required IconData icon,
    required String label,
    required Color color,
    required bool done,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.a(color, 0.1), AppColors.a(color, 0.05)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: done ? color : AppColors.a(color, 0.3),
            width: done ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: done ? color : AppColors.a(color, 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                done ? Icons.check : icon,
                color: done ? Colors.white : color,
                size: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: done ? color : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= SUBMIT BUTTON =================
  Widget _buildSubmitButton(bool isArabic) {
    final notifier = ref.read(reportIssueProvider.notifier);
    final state = ref.read(reportIssueProvider);
    final auth = ref.read(authProvider);
    final user = auth.user;
    final languageNotifier = ref.read(languageProvider.notifier);
    final isLoggedIn = user != null;
    final isGeneral = state.isReferenceMode == false; // or your real field

    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      delay: const Duration(milliseconds: 600),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: state.submitting
              ? null
              : () async {
                  final languageNotifier = ref.read(languageProvider.notifier);

                  final notifier = ref.read(reportIssueProvider.notifier);

                  final auth = ref.read(authProvider);
                  final user = auth.user;

                  final mobile = mobController.text.trim();

                  final isGeneral = !state.isReferenceMode;

                  // ================= VALIDATION =================
                  List<String> missingFields = [];

                  if (!state.isReferenceMode) {
                    if (state.selectedBranch == null ||
                        state.selectedBranch!.isEmpty) {
                      missingFields.add(languageNotifier.t("lblselectBranch"));
                    }
                    if (state.selectedMainCategory == null ||
                        state.selectedMainCategory!.isEmpty) {
                      missingFields.add(
                        languageNotifier.t("lblselectMainCategory"),
                      );
                    }
                    if (state.selectedSubCategory == null ||
                        state.selectedSubCategory!.isEmpty) {
                      missingFields.add(
                        languageNotifier.t("lblselectSubCategory"),
                      );
                    }
                  } else {
                    if (referenceController.text.trim().isEmpty) {
                      missingFields.add(
                        languageNotifier.t("common.referenceNumber"),
                      );
                    }
                    if (state.selectedCategory == null ||
                        state.selectedCategory!.isEmpty) {
                      missingFields.add(languageNotifier.t("lblCategory"));
                    }
                  }

                  if (subjectController.text.trim().isEmpty) {
                    missingFields.add(languageNotifier.t("common.subject"));
                  }
                  if (nameController.text.trim().isEmpty) {
                    missingFields.add(languageNotifier.t("common.fullName"));
                  }
                  if (mobile.isEmpty) {
                    missingFields.add(languageNotifier.t("lblMobile"));
                  }
                  if (commentsController.text.trim().isEmpty) {
                    missingFields.add(languageNotifier.t("common.comments"));
                  }

                  if (missingFields.isNotEmpty) {
                    DialogUtils.showValidation(
                      context,
                      languageNotifier.t("common.validationMsg"),
                      title: languageNotifier.t("common.missingFields"),
                      missingFields: missingFields,
                    );
                    return;
                  }
                  final confirmed = await DialogUtils.showConfirmation(
                    context,
                    languageNotifier.t("common.confirmText"),
                  );

                  if (confirmed != true) return;
                  // ================= OTP FLOW (ONLY GENERAL) =================
                  final sent = await notifier.sendOtp(mobile);

                  if (!sent) {
                    DialogUtils.showError(context, "Failed to send OTP");
                    return;
                  }

                  final otpVerified = await showOtpDialog(context, mobile);

                  if (otpVerified != true) {
                    DialogUtils.showError(context, "OTP verification failed");
                    return;
                  }
                  // ================= SUBMIT =================
                  await notifier.submitComplaint(
                    context: context,
                    referenceController: referenceController,
                    subjectController: subjectController,
                    nameController: nameController,
                    mobController: mobController,
                    commentsController: commentsController,
                    user: user,
                    attachments: state.attachments,
                  );
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: headerPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: state.submitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      languageNotifier.t("common.submitComplaint"),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageNotifier = ref.read(languageProvider);
    final isArabic = languageNotifier.isRTL;
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.scheme(context).surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18), // smaller radius
                  topRight: Radius.circular(18),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _buildLocationCard(isArabic),
                    const SizedBox(height: 12),
                    _buildComplaintTypeCard(isArabic),
                    const SizedBox(height: 12),
                    _buildFormCard(isArabic),
                    const SizedBox(height: 12),
                    _buildAttachmentsCard(isArabic, ref),
                    const SizedBox(height: 16),
                    _buildSubmitButton(isArabic),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
