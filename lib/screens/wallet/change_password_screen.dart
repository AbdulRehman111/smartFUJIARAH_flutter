import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/password_policy.dart';
import 'package:smartfujairah/core/helper/sound_helper.dart';

import 'package:smartfujairah/providers/wallet/change_password_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/login/policy_info_row.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureOld = true;
  bool _obscurNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool get _isAr => ref.read(languageProvider).isRTL;

  String? _validateOldPassword(String? value, LanguageNotifier t) {
    if (value == null || value.trim().isEmpty) {
      return t.t('changePassword.oldPasswordRequired');
    }
    return null;
  }

  String? _validateNewPassword(String? value, LanguageNotifier t) {
    final password = value?.trim() ?? '';

    if (password.isEmpty) {
      return t.t('changePassword.newPasswordRequired');
    }

    if (!PasswordPolicy.hasMinimumLength(password)) {
      return t.t('changePassword.minLength');
    }

    if (!PasswordPolicy.hasUppercase(password)) {
      return t.t('changePassword.needUppercase');
    }

    if (!PasswordPolicy.hasLowercase(password)) {
      return t.t('changePassword.needLowercase');
    }

    if (!PasswordPolicy.hasNumber(password)) {
      return t.t('changePassword.needNumber');
    }

    if (!PasswordPolicy.hasSpecialCharacter(password)) {
      return t.t('changePassword.needSpecial');
    }

    if (password == _oldPasswordController.text.trim()) {
      return t.t('changePassword.sameAsOld');
    }

    return null;
  }

  String? _validateConfirmPassword(String? value, LanguageNotifier t) {
    if (value == null || value.trim().isEmpty) {
      return t.t('changePassword.confirmRequired');
    }
    if (value != _newPasswordController.text) {
      return t.t('changePassword.mismatch');
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    await ref
        .read(changePasswordProvider.notifier)
        .changePassword(
          oldPassword: _oldPasswordController.text,
          newPassword: _newPasswordController.text,
          language: _isAr ? 'ar' : 'en',
        );
  }

  void _showSuccessSheet(LanguageNotifier t) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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
                t.t('changePassword.successTitle'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.t('changePassword.successMessage'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    t.t('changePassword.done'),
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.read(languageProvider.notifier);
    final passwordState = ref.watch(changePasswordProvider);

    // Listen for state changes
    ref.listen<ChangePasswordState>(changePasswordProvider, (prev, next) {
      if (next.isSuccess && !(prev?.isSuccess ?? false)) {
        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        SoundHelper.playSuccess();
        _showSuccessSheet(t);
      }

      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    next.errorMessage!,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    });

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('changePassword.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('changePassword.category'),
              icon: Icons.lock_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildInfoCard(t, scheme, isDark),
                      const SizedBox(height: 20),
                      _buildRequirements(t, scheme, isDark),
                      const SizedBox(height: 20),
                      _buildPasswordField(
                        controller: _oldPasswordController,
                        label: t.t('changePassword.oldPassword'),
                        hint: t.t('changePassword.oldPasswordHint'),
                        icon: Icons.lock_outline_rounded,
                        obscure: _obscureOld,
                        onToggle: () =>
                            setState(() => _obscureOld = !_obscureOld),
                        validator: (v) => _validateOldPassword(v, t),
                        scheme: scheme,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 14),
                      _buildPasswordField(
                        controller: _newPasswordController,
                        label: t.t('changePassword.newPassword'),
                        hint: t.t('changePassword.newPasswordHint'),
                        icon: Icons.lock_reset_rounded,
                        obscure: _obscurNew,
                        onToggle: () =>
                            setState(() => _obscurNew = !_obscurNew),
                        validator: (v) => _validateNewPassword(v, t),
                        scheme: scheme,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 14),
                      _buildPasswordField(
                        controller: _confirmPasswordController,
                        label: t.t('changePassword.confirmPassword'),
                        hint: t.t('changePassword.confirmPasswordHint'),
                        icon: Icons.lock_clock_rounded,
                        obscure: _obscureConfirm,
                        onToggle: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                        validator: (v) => _validateConfirmPassword(v, t),
                        scheme: scheme,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 28),
                      _buildSubmitButton(
                        t,
                        scheme,
                        isDark,
                        passwordState.isSubmitting,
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

  Widget _buildInfoCard(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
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
              Icons.shield_rounded,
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
                  t.t('changePassword.securityUpdate'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.t('changePassword.securityHint'),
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
    );
  }

  Widget _buildRequirements(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    final checks = [
      _ReqCheck(
        t.t('password.atLeast8'),
        PasswordPolicy.hasMinimumLength(newPassword),
      ),
      _ReqCheck(
        t.t('password.oneUpper'),
        PasswordPolicy.hasUppercase(newPassword),
      ),
      _ReqCheck(
        t.t('password.oneLower'),
        PasswordPolicy.hasLowercase(newPassword),
      ),
      _ReqCheck(
        t.t('password.oneNumeric'),
        PasswordPolicy.hasNumber(newPassword),
      ),
      _ReqCheck(
        t.t('password.oneSpecial'),
        PasswordPolicy.hasSpecialCharacter(newPassword),
      ),
      _ReqCheck(
        t.t('password.different'),
        newPassword.isNotEmpty &&
            newPassword != _oldPasswordController.text.trim(),
      ),
      _ReqCheck(
        t.t('password.match'),
        newPassword.isNotEmpty && newPassword == confirmPassword,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: kGradMiddle.withValues(alpha: isDark ? .18 : .12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: kGradMiddle.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.policy_rounded,
                  size: 16,
                  color: kGradMiddle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  t.t('password.policy'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          ...checks.map(
            (check) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      check.met
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      key: ValueKey(check.met),
                      size: 15,
                      color: check.met
                          ? Colors.green.shade600
                          : scheme.onSurfaceVariant.withValues(alpha: .4),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      check.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: check.met
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: check.met
                            ? Colors.green.shade600
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Divider(
            height: 22,
            color: scheme.outlineVariant.withValues(alpha: .3),
          ),

          policyInfoRow(
            Icons.history_rounded,
            ref.read(languageProvider.notifier).t('login.noReuseLast5'),
            scheme,
          ),
          policyInfoRow(
            Icons.event_repeat_rounded,
            ref.read(languageProvider.notifier).t('login.expires90Days'),
            scheme,
          ),
          policyInfoRow(
            Icons.notifications_active_outlined,
            ref.read(languageProvider.notifier).t('login.expiryNotice'),
            scheme,
          ),
          policyInfoRow(
            Icons.lock_clock_rounded,
            ref.read(languageProvider.notifier).t('login.locksAfter5'),
            scheme,
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool obscure,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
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
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        validator: validator,
        onChanged: (_) => setState(() {}),
        style: TextStyle(
          fontSize: 15,
          color: scheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: TextStyle(
            fontSize: 13,
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: TextStyle(
            fontSize: 13,
            color: scheme.onSurfaceVariant.withValues(alpha: .4),
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: kGradMiddle, size: 18),
          ),
          suffixIcon: IconButton(
            onPressed: onToggle,
            icon: Icon(
              obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              color: scheme.onSurfaceVariant.withValues(alpha: .5),
              size: 20,
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 16,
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

  Widget _buildSubmitButton(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isSubmitting,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isSubmitting ? null : _submit,
          borderRadius: BorderRadius.circular(16),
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
              borderRadius: BorderRadius.circular(16),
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
              children: [
                if (isSubmitting) ...[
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
                    t.t('changePassword.submitting'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ] else ...[
                  const Icon(
                    Icons.lock_reset_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    t.t('changePassword.submit'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReqCheck {
  final String label;
  final bool met;
  const _ReqCheck(this.label, this.met);
}
