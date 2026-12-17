import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';

import 'package:smartfujairah/screens/login/login_shared_widgets.dart';

class ForgotUsernameForm extends ConsumerStatefulWidget {
  final String customerType;
  final VoidCallback onBack;
  final ValueChanged<String> onUsernameSelected;

  const ForgotUsernameForm({
    super.key,
    required this.customerType,
    required this.onBack,
    required this.onUsernameSelected,
  });

  @override
  ConsumerState<ForgotUsernameForm> createState() => _ForgotUsernameFormState();
}

class _ForgotUsernameFormState extends ConsumerState<ForgotUsernameForm> {
  static const String _logTag = '👤 [ForgotUsername]';

  final TextEditingController _mobileController = TextEditingController();

  bool _loading = false;
  String _prefix = '971';
  String? _error;

  List<String> _usernames = [];

  @override
  void dispose() {
    _mobileController.dispose();
    super.dispose();
  }

  void _log(String event, [Map<String, dynamic>? data]) {
    final details = data == null
        ? ''
        : ' | ${data.entries.map((entry) => '${entry.key}=${entry.value}').join(', ')}';

    debugPrint('$_logTag $event$details');
  }

  String _normalizeMobile(String value) {
    var mobile = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (mobile.startsWith('00971')) {
      mobile = mobile.substring(5);
    } else if (mobile.startsWith('971')) {
      mobile = mobile.substring(3);
    }

    if (mobile.startsWith('0')) {
      mobile = mobile.substring(1);
    }

    return mobile;
  }

  Future<void> _searchUsernames() async {
    final language = ref.read(languageProvider);
    final t = ref.read(languageProvider.notifier);

    final rawMobile = _mobileController.text.trim();

    final mobile = _normalizeMobile(rawMobile);

    setState(() {
      _error = null;
      _usernames = [];
    });

    if (mobile.length < 7 || mobile.length > 10) {
      setState(() {
        _error = t.t('login.validMobile');
      });
      return;
    }

    if (_loading) return;

    setState(() {
      _loading = true;
    });

    final startedAt = DateTime.now();

    _log('Username search started', {
      'customerType': widget.customerType,
      'language': language.languageCode,
      'prefix': _prefix,
      'mobileLength': mobile.length,
    });

    try {
      final results = await Apis.getUsernamesByMobile(
        mobile: mobile,
        customerType: widget.customerType,
        language: language.languageCode,
        prefix: _prefix,
      );

      _log('Username search response', {
        'count': results.length,
        'durationMs': DateTime.now().difference(startedAt).inMilliseconds,
      });

      if (!mounted) return;

      final usernames = results
          .map((username) => username.trim())
          .where((username) => username.isNotEmpty)
          .toSet()
          .toList();

      setState(() {
        _usernames = usernames;

        if (usernames.isEmpty) {
          _error = t.t('login.noUsernamesFound');
        }
      });
    } catch (error, stack) {
      _log('Username search exception', {'errorType': error.runtimeType});

      debugPrintStack(stackTrace: stack);

      if (!mounted) return;

      setState(() {
        _error = t.t('login.usernameSearchFailed');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _selectUsername(String username) {
    _log('Username selected', {'usernameLength': username.length});

    widget.onUsernameSelected(username);
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);
    final t = ref.watch(languageProvider.notifier);

    final isArabic = language.isRTL;

    final scheme = Theme.of(context).colorScheme;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return loginCardWrap(
      scheme,
      isDark,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kGradStart, kGradMiddle, kGradEnd],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: kGradMiddle.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.person_search_rounded,
            color: Colors.white,
            size: 29,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          t.t('login.forgotUsernameTitle'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          t.t('login.forgotUsernameHint'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 12,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),

        if (_usernames.isEmpty) ...[
          _buildMobileField(isArabic: isArabic, scheme: scheme, isDark: isDark),
          if (_error != null) ...[
            const SizedBox(height: 12),
            _buildError(_error!, scheme, isDark),
          ],
          const SizedBox(height: 16),
          loginGradientBtn(
            label: _loading
                ? t.t('login.searching')
                : t.t('login.findUsername'),
            isLoading: _loading,
            onTap: _loading ? null : _searchUsernames,
          ),
        ] else ...[
          _buildResults(isArabic: isArabic, scheme: scheme, isDark: isDark),
        ],

        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: widget.onBack,
          icon: Icon(
            isArabic ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
          ),
          label: Text(t.t('login.backToLogin')),
        ),
      ],
    );
  }

  Widget _buildMobileField({
    required bool isArabic,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    final t = ref.read(languageProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.t('login.mobileNumber'),
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _mobileController,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
            LengthLimitingTextInputFormatter(15),
          ],
          onSubmitted: (_) {
            _searchUsernames();
          },
          decoration: InputDecoration(
            hintText: '50 123 4567',
            filled: true,
            fillColor: scheme.surfaceContainerHighest.withValues(
              alpha: isDark ? 0.30 : 0.50,
            ),
            prefixIcon: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: kGradStart.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _prefix,
                  isDense: true,
                  items: const [
                    DropdownMenuItem(
                      value: '971',
                      child: Text('+971', textDirection: TextDirection.ltr),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _prefix = value;
                    });
                  },
                ),
              ),
            ),
            suffixIcon: const Icon(
              Icons.phone_android_rounded,
              color: kGradStart,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.60),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kGradMiddle, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResults({
    required bool isArabic,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    final t = ref.read(languageProvider.notifier);
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: isDark ? 0.10 : 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.green,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t
                      .t('login.usernamesFound')
                      .replaceAll('{count}', '${_usernames.length}'),
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._usernames.map(
          (username) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _selectUsername(username),
                borderRadius: BorderRadius.circular(13),
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? scheme.surfaceContainerHighest
                        : Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: kGradMiddle.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [kGradStart, kGradMiddle],
                          ),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          username,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Icon(
                        isArabic
                            ? Icons.arrow_back_ios_new_rounded
                            : Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: kGradMiddle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: () {
            setState(() {
              _usernames = [];
              _error = null;
            });
          },
          icon: const Icon(Icons.search_rounded),
          label: Text(t.t('login.searchAnotherNumber')),
        ),
      ],
    );
  }

  Widget _buildError(String message, ColorScheme scheme, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: isDark ? 0.10 : 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.red, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
