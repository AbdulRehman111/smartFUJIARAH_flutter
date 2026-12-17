import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/screens/login/login_shared_widgets.dart';

/// OTP once-a-day storage helpers
class OtpStorage {
  static String _key(String userId) => 'otp_verified_$userId';

  static Future<bool> isVerifiedToday(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(userId);
    final lastOtpDate = prefs.getString(key);
    if (lastOtpDate == null) return false;
    final lastDate = DateTime.tryParse(lastOtpDate);
    if (lastDate == null) return false;
    final now = DateTime.now();
    return lastDate.year == now.year &&
        lastDate.month == now.month &&
        lastDate.day == now.day;
  }

  static Future<void> markVerifiedToday(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(userId);
    final value = DateTime.now().toIso8601String();
    await prefs.setString(key, value);
  }
}

/// Show OTP verification dialog
/// [onVerified] is called after successful verification with the userData
void showOtpDialog({
  required BuildContext context,
  required User userData,
  required String otpSentLabel,
  required String enterOtpLabel,
  required String enterOtpCodeError,
  required String invalidOtpError,
  required String verifyLabel,
  required String cancelLabel,
  required Future<bool> Function(String otp) onVerifyOtp,
  required Future<void> Function() onVerified,
}) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final otpCtr = TextEditingController();
  bool verifying = false;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (_, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        titlePadding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    kGradStart.withValues(alpha: .12),
                    kGradEnd.withValues(alpha: .06),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kGradStart.withValues(alpha: .15)),
              ),
              child: const Icon(Icons.sms_rounded, size: 28, color: kGradStart),
            ),
            const SizedBox(height: 16),
            Text(
              otpSentLabel,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              enterOtpLabel,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: otpCtr,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(
                fontSize: 22,
                letterSpacing: 8,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? .3 : .5,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: kGradMiddle, width: 1.5),
                ),
                hintText: '• • • • • •',
                hintStyle: TextStyle(
                  color: scheme.onSurfaceVariant.withValues(alpha: .25),
                  letterSpacing: 6,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Primary: Verify ──

              GestureDetector(
                onTap: verifying
                    ? null
                    : () async {
                        if (otpCtr.text.trim().isEmpty) {
                          showLoginSnack(
                            context,
                            enterOtpCodeError,
                            isError: true,
                          );
                          return;
                        }

                        setDialogState(() => verifying = true);

                        try {
                          final verified = await onVerifyOtp(
                            otpCtr.text.trim(),
                          );

                          if (!context.mounted) return;

                          if (!verified) {
                            showLoginSnack(
                              context,
                              invalidOtpError,
                              isError: true,
                            );
                            return;
                          }

                          // Save today's date only after successful OTP verification.
                          await OtpStorage.markVerifiedToday(userData.id);

                          if (!context.mounted) return;

                          Navigator.pop(ctx);
                          await onVerified();
                        } catch (e) {
                          if (context.mounted) {
                            showLoginSnack(
                              context,
                              'Unable to verify OTP. Please try again.',
                              isError: true,
                            );
                          }
                        } finally {
                          if (context.mounted) {
                            setDialogState(() => verifying = false);
                          }
                        }
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: verifying
                        ? null
                        : const LinearGradient(
                            colors: [kGradStart, kGradMiddle, kGradEnd],
                          ),
                    color: verifying ? kGradMiddle.withValues(alpha: .4) : null,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: verifying
                        ? null
                        : [
                            BoxShadow(
                              color: kGradMiddle.withValues(alpha: .25),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: Center(
                    child: verifying
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            verifyLabel,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: .3,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // ── Secondary: Cancel ──
              GestureDetector(
                onTap: verifying ? null : () => Navigator.pop(ctx),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: isDark ? .3 : .5,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: .3),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      cancelLabel,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
