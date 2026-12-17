import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/routes/app_routes.dart';
import 'package:smartfujairah/core/permissions/webview_security.dart';

import 'package:smartfujairah/main.dart';
import 'package:smartfujairah/models/uaepass_response_model.dart';
import 'package:smartfujairah/models/user_model.dart' as app_user;
import 'package:smartfujairah/network/api_client.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:smartfujairah/core/store/authentication_repository.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/services/analytics_service.dart';
import 'package:xml/xml.dart' as xml;
import 'package:webview_flutter/webview_flutter.dart';

class _UAEPassLoaderContent extends ConsumerStatefulWidget {
  final bool isDark;

  const _UAEPassLoaderContent({required this.isDark});

  @override
  ConsumerState<_UAEPassLoaderContent> createState() =>
      _UAEPassLoaderContentState();
}

class _UAEPassLoaderContentState extends ConsumerState<_UAEPassLoaderContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulseAnimation;

  static const Color headerPrimary = Color(0xFF12315B);
  static const Color headerSecondary = Color(0xFFC6A15B);
  static const Color successColor = Color(0xFF16834A);

  static const List<Map<String, dynamic>> _steps = [
    {'icon': Icons.verified_user_rounded, 'labelKey': 'auth.verifyingIdentity'},
    {'icon': Icons.person_search_rounded, 'labelKey': 'auth.retrievingProfile'},
    {
      'icon': Icons.admin_panel_settings_rounded,
      'labelKey': 'auth.preparingSession',
    },
  ];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(
      begin: 0.96,
      end: 1.04,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Reactive Riverpod subscription: rebuild when the language changes.
    ref.watch(languageProvider);

    // Use your existing translation API.
    final languageNotifier = ref.read(languageProvider.notifier);
    final t = languageNotifier.t;

    final isDark = widget.isDark;

    final background = isDark ? const Color(0xFF111722) : Colors.white;
    final surface = isDark ? const Color(0xFF192333) : const Color(0xFFF5F7FA);
    final primaryText = isDark
        ? const Color(0xFFF4F7FC)
        : const Color(0xFF172B45);
    final secondaryText = isDark
        ? const Color(0xFFA8B4C5)
        : const Color(0xFF627187);
    final mutedText = isDark
        ? const Color(0xFF78879C)
        : const Color(0xFF98A4B5);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : const Color(0xFFE4EAF1);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 370),
          child: Container(
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.09),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 4,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [headerPrimary, headerSecondary, headerPrimary],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                    child: Column(
                      children: [
                        AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) => Transform.scale(
                            scale: _pulseAnimation.value,
                            child: child,
                          ),
                          child: Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: headerPrimary.withValues(
                                alpha: isDark ? 0.22 : 0.07,
                              ),
                              border: Border.all(
                                color: headerSecondary.withValues(alpha: 0.65),
                                width: 1.4,
                              ),
                            ),
                            child: const Icon(
                              Icons.shield_rounded,
                              size: 34,
                              color: headerPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 19),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: headerPrimary.withValues(
                              alpha: isDark ? 0.20 : 0.07,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: headerSecondary.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            'UAE PASS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              color: isDark
                                  ? const Color(0xFFE1C486)
                                  : headerPrimary,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          t('auth.signingIn'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          t('auth.waitMessage'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.55,
                            color: secondaryText,
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 25),
                        ValueListenableBuilder<int>(
                          valueListenable:
                              UAEPassService.authenticationStepNotifier,
                          builder: (context, currentStep, _) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: borderColor),
                            ),
                            child: Column(
                              children: List.generate(_steps.length, (i) {
                                final step = _steps[i];
                                final isActive = i == currentStep;
                                final isDone = i < currentStep;

                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: i == _steps.length - 1 ? 0 : 3,
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeOut,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? headerPrimary.withValues(
                                              alpha: isDark ? 0.22 : 0.06,
                                            )
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 28,
                                          height: 28,
                                          child: isDone
                                              ? const DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    color: successColor,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    Icons.check_rounded,
                                                    size: 17,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : isActive
                                              ? const Padding(
                                                  padding: EdgeInsets.all(5),
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2.2,
                                                        color: headerSecondary,
                                                      ),
                                                )
                                              : Icon(
                                                  step['icon'] as IconData,
                                                  size: 19,
                                                  color: mutedText,
                                                ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            t(step['labelKey'] as String),
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              height: 1.3,
                                              decoration: TextDecoration.none,
                                              fontWeight: isActive || isDone
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                              color: isDone
                                                  ? (isDark
                                                        ? const Color(
                                                            0xFF65D69A,
                                                          )
                                                        : successColor)
                                                  : isActive
                                                  ? primaryText
                                                  : mutedText,
                                            ),
                                          ),
                                        ),
                                        if (isActive)
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: const BoxDecoration(
                                              color: headerSecondary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                        const SizedBox(height: 19),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.035)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 16,
                                color: successColor,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  t('auth.secureAuthentication'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: secondaryText,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          t('auth.keepScreenOpen'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: mutedText,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UAEPassLogoutDialog extends StatefulWidget {
  final String logoutUrl;
  final VoidCallback onDone;

  const _UAEPassLogoutDialog({required this.logoutUrl, required this.onDone});

  @override
  State<_UAEPassLogoutDialog> createState() => _UAEPassLogoutDialogState();
}

class _UAEPassLogoutDialogState extends State<_UAEPassLogoutDialog> {
  late final WebViewController _webViewController;
  bool _completed = false;

  void _finishLogout() {
    if (_completed) return;
    _completed = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void initState() {
    super.initState();

    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;

            if (_isLogoutCallback(uri)) {
              _finishLogout();
              return NavigationDecision.prevent;
            }

            return WebViewSecurity.secureNavigationDecision(request.url);
          },
          onPageFinished: (_) {
            debugPrint('UAE PASS logout page finished');
          },
          onWebResourceError: (error) {
            debugPrint('UAE PASS logout WebView error: ${error.errorCode}');
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.logoutUrl));
  }

  bool _isLogoutCallback(Uri uri) {
    return uri.scheme == 'smartfujairah' &&
        uri.host == 'uaepass' &&
        uri.path == '/' &&
        !uri.hasPort &&
        uri.userInfo.isEmpty &&
        uri.fragment.isEmpty &&
        uri.queryParameters['logout'] == '1';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Container(
        width: 300,
        margin: const EdgeInsets.symmetric(horizontal: 32),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1D23) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: headerPrimary.withValues(alpha: 0.08),
              blurRadius: 40,
              spreadRadius: 4,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 4,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [headerPrimary, headerSecondary],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: headerPrimary.withValues(alpha: 0.08),
                      border: Border.all(
                        color: headerPrimary.withValues(alpha: 0.15),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      size: 28,
                      color: headerPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'UAE PASS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.5,
                      color: headerPrimary.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Signing out',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF1B2A3D),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Clearing your session securely',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? const Color(0xFF9CA3AF)
                          : const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: headerPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Secured by UAE PASS',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFF4B5563)
                          : const Color(0xFFD1D5DB),
                    ),
                  ),
                ],
              ),
            ),
            ClipRect(
              child: SizedBox(
                width: 1,
                height: 1,
                child: WebViewWidget(controller: _webViewController),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class UAEPassService {
  static final String _clientId = AppConfig.uaePassClientId;
  static final String _clientSecret = AppConfig.uaePassClientSecret;
  static final String _redirectUri = AppConfig.uaePassRedirectUri;
  static const String _baseUrl = AppConfig.uaePassBaseUrl;

  static const String _tokenUrl = '${_baseUrl}token';
  static const String _userInfoUrl = '${_baseUrl}userinfo';
  static const String _pendingStateKey = 'uae_pass_oauth_state';

  static final ValueNotifier<bool> isAuthenticating = ValueNotifier(false);
  static final ValueNotifier<Uri?> deepLinkNotifier = ValueNotifier(null);
  static final ValueNotifier<int> authenticationStepNotifier = ValueNotifier(0);

  static final String _userLogout =
      '${_baseUrl}logout?redirect_uri=${Uri.encodeComponent('smartfujairah://uaepass/?logout=1')}';

  static bool pendingAutoLogin = false;

  static bool _processingCode = false;
  static bool _callbackClaimed = false;
  static Uri? _claimedCallbackUri;
  static Completer<bool>? _callbackCompleter;
  static StreamSubscription<Uri>? _deepLinkSubscription;

  static BuildContext? _loaderDialogContext;
  static Future<void>? _loaderDialogFuture;

  static void _showLoader() {
    final ctx = navigatorKey.currentContext;
    if (ctx == null || _loaderDialogFuture != null) return;

    _loaderDialogFuture = showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (dialogCtx) {
        _loaderDialogContext = dialogCtx;
        return PopScope(
          canPop: false,
          child: _UAEPassLoaderContent(
            isDark: Theme.of(dialogCtx).brightness == Brightness.dark,
          ),
        );
      },
    );

    authenticationStepNotifier.value = 0;
    isAuthenticating.value = true;
  }

  static Future<void> _hideLoader() async {
    final dialogFuture = _loaderDialogFuture;

    try {
      if (_loaderDialogContext?.mounted ?? false) {
        Navigator.of(_loaderDialogContext!, rootNavigator: true).pop();
      }
    } catch (_) {
      // The dialog may already have been dismissed by navigation.
    }

    if (dialogFuture != null) {
      await dialogFuture;
    }

    _loaderDialogContext = null;
    _loaderDialogFuture = null;
    isAuthenticating.value = false;
  }

  /// Creates and persists a fresh OAuth state before starting authentication.
  ///
  /// The WebView authorization URL must use the returned value as its state.
  static Future<String> createAuthorizationState() async {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final state = base64UrlEncode(bytes).replaceAll('=', '');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingStateKey, state);

    _callbackClaimed = false;
    _claimedCallbackUri = null;
    _callbackCompleter = null;

    return state;
  }

  /// Logs URL structure only. Never logs query values, codes, state, or tokens.
  static void _logSafeUri(String label, Uri uri) {
    // debugPrint(
    //   '[UAE PASS][URL] $label | '
    //   'scheme=${uri.scheme} | '
    //   'host=${uri.host} | '
    //   'path="${uri.path}" | '
    //   'hasPort=${uri.hasPort} | '
    //   'hasQuery=${uri.hasQuery} | '
    //   'queryKeys=${uri.queryParametersAll.keys.toList()}',
    // );
  }

  static bool _isAuthorizationRedirect(Uri uri) {
    final expected = Uri.tryParse(_redirectUri);

    _logSafeUri('Received callback', uri);

    if (expected == null) {
      debugPrint('[UAE PASS][URL][ERROR] Configured redirect URI is invalid.');
      return false;
    }

    _logSafeUri('Configured redirect URI', expected);

    final schemeMatches = uri.scheme == expected.scheme;
    final hostMatches = uri.host == expected.host;
    final pathMatches = uri.path == expected.path;
    final noUserInfo = uri.userInfo.isEmpty;
    final noPort = !uri.hasPort;
    final noFragment = uri.fragment.isEmpty;

    // debugPrint(
    //   '[UAE PASS][URL][CHECK] '
    //   'scheme=$schemeMatches | '
    //   'host=$hostMatches | '
    //   'path=$pathMatches | '
    //   'noUserInfo=$noUserInfo | '
    //   'noPort=$noPort | '
    //   'noFragment=$noFragment',
    // );

    final valid =
        schemeMatches &&
        hostMatches &&
        pathMatches &&
        noUserInfo &&
        noPort &&
        noFragment;

    if (!valid) {
      debugPrint(
        '[UAE PASS][URL][REJECTED] Callback URI does not match '
        'the configured redirect URI.',
      );
    } else {
      debugPrint('[UAE PASS][URL][ACCEPTED] Redirect URI matches.');
    }

    return valid;
  }

  /// Validates the callback before any code exchange takes place.
  ///
  /// Duplicate delivery of the same callback is treated as already handled.
  /// A different callback is rejected while another callback is being handled.
  static Future<bool> handleAuthorizationCallback(Uri uri) async {
    if (!_isAuthorizationRedirect(uri)) return false;

    if (_callbackClaimed || _processingCode) {
      if (_claimedCallbackUri == uri) {
        debugPrint(
          '[UAE PASS][CALLBACK] Duplicate callback joined in-flight work.',
        );
        final pending = _callbackCompleter;
        if (pending != null) return pending.future;
        return _processingCode;
      }
      debugPrint(
        '[UAE PASS][CALLBACK] Ignored a different callback while processing.',
      );
      return false;
    }

    debugPrint(
      '[UAE PASS][CALLBACK] Processing validated redirect parameters.',
    );
    _callbackClaimed = true;
    _claimedCallbackUri = uri;
    final completer = Completer<bool>();
    _callbackCompleter = completer;

    try {
      final allParams = uri.queryParametersAll;
      final states = allParams['state'] ?? const <String>[];
      final codes = allParams['code'] ?? const <String>[];
      final errors = allParams['error'] ?? const <String>[];

      // debugPrint(
      //   '[UAE PASS][CALLBACK] Parameter check: '
      //   'stateCount=${states.length} | codeCount=${codes.length} | '
      //   'hasError=${errors.isNotEmpty}',
      // );

      // Reject missing/duplicated state, missing/duplicated code, and OAuth
      // error callbacks. Do not log any values from the callback URI.
      if (states.length != 1 ||
          states.single.isEmpty ||
          codes.length != 1 ||
          codes.single.isEmpty ||
          errors.isNotEmpty) {
        debugPrint('[UAE PASS][CALLBACK] Rejected malformed OAuth callback.');
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      final expectedState = prefs.getString(_pendingStateKey);

      final stateMatches =
          expectedState != null &&
          expectedState.isNotEmpty &&
          constantTimeEquals(states.single, expectedState);
      // debugPrint(
      //   '[UAE PASS][CALLBACK] State check: '
      //   'savedStatePresent=${expectedState?.isNotEmpty ?? false} | '
      //   'matches=$stateMatches',
      // );

      if (!stateMatches) {
        debugPrint(
          '[UAE PASS][CALLBACK] Rejected callback with invalid state.',
        );
        return false;
      }

      // Consume the state before starting the token exchange so it cannot
      // be reused by a later callback.
      await prefs.remove(_pendingStateKey);

      _processingCode = true;
      final authenticated = await _processValidatedCode(codes.single);
      // debugPrint(
      //   '[UAE PASS][CALLBACK] Authentication pipeline completed: '
      //   'authenticated=$authenticated',
      // );
      if (!completer.isCompleted) completer.complete(authenticated);
      return authenticated;
    } catch (e) {
      // debugPrint('[UAE PASS][CALLBACK] Processing failed: ${e.runtimeType}');
      if (!completer.isCompleted) completer.complete(false);
      return false;
    } finally {
      if (!completer.isCompleted) completer.complete(false);
      _processingCode = false;
      _callbackClaimed = false;
      _claimedCallbackUri = null;
      _callbackCompleter = null;
    }
  }

  /// Constant-time comparison for OAuth state strings.
  static bool constantTimeEquals(String a, String b) {
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);

    var difference = aBytes.length ^ bBytes.length;
    final maxLength = max(aBytes.length, bBytes.length);

    for (var i = 0; i < maxLength; i++) {
      final av = i < aBytes.length ? aBytes[i] : 0;
      final bv = i < bBytes.length ? bBytes[i] : 0;
      difference |= av ^ bv;
    }

    return difference == 0;
  }

  /// Called during app initialization. Both initial and live links use the
  /// same validated callback handler.
  static void initDeepLinkListener(WidgetRef ref) {
    unawaited(_deepLinkSubscription?.cancel());
    final appLinks = AppLinks();

    unawaited(
      appLinks
          .getInitialLink()
          .then((uri) async {
            if (uri == null) return;

            deepLinkNotifier.value = uri;

            if (_isLogoutCallback(uri)) {
              return;
            }

            if (_isFailureCallback(uri)) {
              _showLoginCancelledMessage();
              return;
            }

            if (_isUaePassAppReturn(uri)) return;

            debugPrint(
              '[UAE PASS][CALLBACK][LINK] Initial OAuth callback received.',
            );
            await handleAuthorizationCallback(uri);
          })
          .catchError((Object error) {
            debugPrint('UAE PASS initial deep-link handling failed.');
          }),
    );

    _deepLinkSubscription = appLinks.uriLinkStream.listen(
      (uri) async {
        deepLinkNotifier.value = uri;

        if (_isLogoutCallback(uri)) return;

        if (_isFailureCallback(uri)) {
          _showLoginCancelledMessage();
          return;
        }

        if (_isUaePassAppReturn(uri)) return;

        debugPrint(
          '[UAE PASS][CALLBACK][LINK] Stream OAuth callback received.',
        );
        await handleAuthorizationCallback(uri);
      },
      onError: (Object error) {
        debugPrint('UAE PASS deep-link listener failed.');
      },
    );
  }

  static bool _isLogoutCallback(Uri uri) {
    return uri.scheme == 'smartfujairah' &&
        uri.host == 'uaepass' &&
        uri.path == '/' &&
        !uri.hasPort &&
        uri.userInfo.isEmpty &&
        uri.fragment.isEmpty &&
        uri.queryParameters['logout'] == '1';
  }

  static bool _isFailureCallback(Uri uri) {
    if (uri.scheme != 'smartfujairah' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        uri.fragment.isNotEmpty) {
      return false;
    }

    return uri.host == 'uaepass-failure' ||
        (uri.host == 'uaepass' &&
            (uri.queryParameters.containsKey('error') ||
                uri.queryParameters['status'] == 'failure'));
  }

  static bool _isUaePassAppReturn(Uri uri) {
    return uri.scheme == 'smartfujairah' &&
        uri.host == 'uaepass-success' &&
        uri.path.isEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasPort &&
        uri.fragment.isEmpty;
  }

  static void _showLoginCancelledMessage() {
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Login cancelled')));
  }

  static Future<void> disposeDeepLinkListener() async {
    await _deepLinkSubscription?.cancel();
    _deepLinkSubscription = null;
  }

  /// Legacy token-exchange method retained for existing callers.
  ///
  /// Prefer handleAuthorizationCallback() for OAuth callbacks so state
  /// validation cannot be bypassed by a raw deep-link code.
  static Future<void> exchangeCodeForToken(
    BuildContext context,
    WidgetRef ref,
    String code,
  ) async {
    _showLoader();

    try {
      final authHeader =
          'Basic ${base64Encode(utf8.encode('$_clientId:$_clientSecret'))}';

      final response = await http.post(
        Uri.parse(_tokenUrl),
        headers: {
          'Authorization': authHeader,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'grant_type': 'authorization_code',
          'code': code,
          'redirect_uri': _redirectUri,
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final token = json['access_token'];

        if (token is String && token.isNotEmpty) {
          await fetchUserInfo(ref, token);
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Failed to get token')));
        }
        debugPrint('UAE PASS token exchange failed: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('UAE PASS token exchange failed.');
    } finally {
      await _hideLoader();
    }
  }

  static Future<void> fetchUserInfo(WidgetRef ref, String accessToken) async {
    try {
      final response = await http.post(
        Uri.parse(_userInfoUrl),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      );

      if (response.statusCode != 200) {
        debugPrint('UAE PASS user-info request failed: ${response.statusCode}');
        return;
      }

      final userData = jsonDecode(response.body) as Map<String, dynamic>;
      final user = UAEPassUser.fromJson(userData);
      await UserPreferences.saveUaePassUser(user);

      final String userType = userData['userType']?.toString() ?? '';

      if (userType == 'SOP1') {
        DialogUtils.showAlert(
          context: ref.context,
          ref: ref,
          messageKey: '_spscontactDetails',
          titleKey: AppConfig.appName,
          type: DialogType.error,
          onOkPressed: () => logoutUAEPass(ref.context),
        );
      } else {
        final router = ref.read(routerProvider);
        await UserPreferences.saveUaePassUser(user);
        await loginSSOuser(ref, router);
      }
    } catch (e) {
      debugPrint('UAE PASS user-info processing failed.');
    }
  }

  Future<UAEPassUser> loadUaePassUser() async {
    Future<String> read(String key) async {
      return await UserPreferences.getSecureValue(key) ?? '';
    }

    return UAEPassUser(
      idn: await read('UAEPASSidn'),
      email: await read('UAEPASSemail'),
      dob: await read('UAEPASSdob'),
      fullnameAR: await read('UAEPASSfullnameAR'),
      fullnameEN: await read('UAEPASSfullnameEN'),
      gender: await read('gender'),
      idCardExpiryDate: await read('UAEPASSeidExpiry'),
      mobile: await read('UAEPASSmobile'),
      nationalityAR: await read('UAEPASSnationalityAR'),
      nationalityEN: await read('UAEPASSnationalityEN'),
      passportNumber: await read('UAEPASSpassportNumber'),
      passportExpiryDate: await read('UAEPASSpassportExpiry'),
      residencyExpiryDate: await read('UAEPASSresidencyExpiryDate'),
      residencyNumber: await read('residencyNumber'),
      residencyType: await read('residencyType'),
      uuid: await read('uuid'),
      userType: await read('userType'),
      homeAddressEmirateCode: await read('UAEPASShomeAddressEmirateCode'),
      homeAddressCityCode: await read('UAEPASShomeAddressCityCode'),
      homeAddressPOBox: await read('homeAddressPOBox'),
      idnNotVerified: await read('UAEPASSidnNotVerified'),
      spuuid: await read('UAEPASSspuuid'),
    );
  }

  static Future<void> loginSSOuser(WidgetRef ref, GoRouter router) async {
    final isRTL = ref.read(languageProvider).isRTL;

    try {
      final prefs = await SharedPreferences.getInstance();

      final idn = await UserPreferences.getSecureValue('UAEPASSidn') ?? '';
      final uuid = await UserPreferences.getSecureValue('uuid') ?? '';

      if (uuid.isEmpty || idn.isEmpty) {
        if (ref.context.mounted) router.go('/login');
        return;
      }

      final response = await ApiClient.request(
        url: Urls.checkFedID,
        method: 'GET',
        query: {'uuid': uuid, 'idn': idn},
      );

      debugPrint('UAE PASS CheckFedID status: ${response.statusCode}');

      if (response.statusCode != 200) {
        router.go('/login');
        return;
      }

      final body = response.data.toString();
      final jsonString = body.trimLeft().startsWith('<')
          ? xml.XmlDocument.parse(body)
                .findAllElements('string')
                .first
                .text
                .trim()
          : body.trim();

      final decoded = jsonDecode(jsonString);
      Map<String, dynamic>? fedData;

      if (decoded is Map<String, dynamic>) {
        fedData = decoded;
      } else if (decoded is List && decoded.isNotEmpty) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            fedData = item;
            break;
          }
        }
      }

      if (fedData == null) {
        debugPrint('UAE PASS CheckFedID response format was invalid.');
        router.go('/login');
        return;
      }

      if ((fedData['Id'] ?? -1) == -1) {
        DialogUtils.showConfirm(
          context: ref.context,
          ref: ref,
          messageKey: '_youDontHaveAccount',
          titleKey: 'confirm',
          type: DialogType.warning,
          yesButtonColor: Colors.red,
          noButtonColor: Colors.grey,
          onYesPressed: () async {
            final created =
                await AuthenticationRepository.createCustomerFromUaePass(
                  ref.context,
                );

            if (created) {
              DialogUtils.showAlert(
                context: ref.context,
                ref: ref,
                messageKey: '_accountCreated',
                titleKey: AppConfig.appName,
                type: DialogType.success,
                onOkPressed: () => router.go('/'),
              );
            }
          },
          onNoPressed: () => logoutUAEPass(ref.context),
        );
        return;
      }

      final customerId = fedData['Id'].toString();
      final deviceID = await getAppDeviceId();
      final encryptedId = await Apis.encryptCustomerId(customerId);

      final user = app_user.User(
        id: customerId,
        username: toSafeString(fedData['LoginName']),
        password: '2121',
        fullNameEn: toSafeString(fedData['FullNameEn']),
        fullNameAr: toSafeString(fedData['FullNameAr']),
        mobile: toSafeString(fedData['Mobile']),
        picture: toSafeString(fedData['Picture'] ?? ''),
        isCustomer: true,
        customerType: 'Customer',
        loginType: '2',
        nationalityId: toSafeString(fedData['NationalityId'] ?? ''),
        familyBookNo: toSafeString(fedData['FamilyBookNo'] ?? ''),
        cityNo: toSafeString(fedData['CityNo'] ?? ''),
        familyNo: toSafeString(fedData['FamilyNo'] ?? ''),
        familyNameEn: toSafeString(fedData['LastNameEn'] ?? ''),
        familyNameAr: toSafeString(fedData['LastNameAr'] ?? ''),
        idn: idn,
        uuid: uuid,
        email: toSafeString(fedData['Email']),
        customerTypeInt: '1',
        encryptedUserID: encryptedId.toString(),
        bioAccess: '',
        lastPasswordUpdateDate: '',
      );

      // After successfully constructing `user`:
      final seen = await UserPreferences.isWalkthroughSeen();

      final loginUpdated = await Apis.updateLoginStatusApi(
        customerID: encryptedId.toString(),
        deviceID: deviceID,
        loginStatus: true,
      );

      if (!loginUpdated) {
        router.go('/login');
        return;
      }

      await UserPreferences.saveUser(user);
      await prefs.setBool('isLoggedIn', true);

      if (!ref.context.mounted) return;

      // Update the authoritative authentication state first.
      ref.read(authProvider.notifier).setUser(user);
      unawaited(Apis.bindDeviceAfterLogin(userId: user.id));

      // Synchronize GoRouter's listenable state.
      currentUser.value = user;

      AnalyticsService.logEvent(
        'login_success',
        params: {'method': 'uae_pass'},
      );

      // Do not also call router.go() here.
      // The GoRouter redirect should choose the destination.
    } catch (e, stackTrace) {
      // debugPrint('[UAE PASS] Login processing failed: $e');
      debugPrintStack(stackTrace: stackTrace);

      // Do not automatically send an already-authenticated user
      // back to login because a later operation failed.
      if (ref.context.mounted && currentUser.value == null) {
        router.go('/login');
      }
    }
  }

  static Future<void> _clearAllUAEPassData() async {
    final prefs = await SharedPreferences.getInstance();

    const uaePassKeys = [
      'UAEPASSidn',
      'UAEPASSemail',
      'UAEPASSdob',
      'UAEPASSfullnameAR',
      'UAEPASSfullnameEN',
      'gender',
      'UAEPASSeidExpiry',
      'UAEPASSmobile',
      'UAEPASSnationalityAR',
      'UAEPASSnationalityEN',
      'UAEPASSpassportNumber',
      'UAEPASSpassportExpiry',
      'UAEPASSresidencyExpiryDate',
      'residencyNumber',
      'residencyType',
      'uuid',
      'userType',
      'UAEPASShomeAddressEmirateCode',
      'UAEPASShomeAddressCityCode',
      'homeAddressPOBox',
      'UAEPASSidnNotVerified',
      'UAEPASSspuuid',
    ];

    const authKeys = [
      'uae_pass_code',
      'uae_pass_oauth_state',
      'uae_pass_token',
      'uae_pass_access_token',
      'access_token',
      'refresh_token',
      'token',
      'isLoggedIn',
      'userData',
      'userId',
    ];

    for (final key in uaePassKeys) {
      await UserPreferences.removeSecureValue(key);
    }

    for (final key in authKeys) {
      await prefs.remove(key);
      await UserPreferences.removeSecureValue(key);
    }

    _callbackClaimed = false;
    _claimedCallbackUri = null;
    _callbackCompleter = null;
  }

  static Future<void> logoutUAEPass(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final partialUserJson = prefs.getString('partialUser');
      final biometricEnabled = prefs.getBool('biometricAuthEnabled');
      final biometricAuth = prefs.getBool('biometricAuth');

      await UserPreferences.logout();
      await UserPreferences.setWalkthroughSeen(false);
      await _clearAllUAEPassData();
      await prefs.remove('tutorial_shown');

      if (partialUserJson != null) {
        await prefs.setString('partialUser', partialUserJson);
      }
      if (biometricEnabled != null) {
        await prefs.setBool('biometricAuthEnabled', biometricEnabled);
      }
      if (biometricAuth != null) {
        await prefs.setBool('biometricAuth', biometricAuth);
      }

      currentUser.value = null;

      if (!context.mounted) return;

      final logoutUri = Uri.parse(_userLogout);
      var dialogClosed = false;

      void closeDialog(BuildContext dialogCtx) {
        if (dialogClosed) return;
        dialogClosed = true;

        if (dialogCtx.mounted) {
          Navigator.of(dialogCtx, rootNavigator: true).pop();
        }
      }

      await showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.5),
        builder: (dialogCtx) {
          Future.delayed(const Duration(seconds: 6), () {
            closeDialog(dialogCtx);
          });

          return PopScope(
            canPop: false,
            child: _UAEPassLogoutDialog(
              logoutUrl: logoutUri.toString(),
              onDone: () => closeDialog(dialogCtx),
            ),
          );
        },
      );

      await Future.delayed(const Duration(milliseconds: 200));

      if (!context.mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) GoRouter.of(context).go('/login');
      });
    } catch (e) {
      debugPrint('UAE PASS logout failed.');

      if (!context.mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) GoRouter.of(context).go('/login');
      });
    }
  }

  /// Processes only an authorization code that has passed state validation.
  static Future<bool> _processValidatedCode(String code) async {
    _showLoader();

    try {
      final ctx = navigatorKey.currentContext;
      if (ctx == null) return false;

      authenticationStepNotifier.value = 0;

      final authHeader =
          'Basic ${base64Encode(utf8.encode('$_clientId:$_clientSecret'))}';

      final tokenResponse = await http.post(
        Uri.parse(_tokenUrl),
        headers: {
          'Authorization': authHeader,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'grant_type': 'authorization_code',
          'code': code,
          'redirect_uri': _redirectUri,
        },
      );

      debugPrint('UAE PASS token response status: ${tokenResponse.statusCode}');

      if (tokenResponse.statusCode != 200) return false;

      final tokenData = jsonDecode(tokenResponse.body);
      final accessToken = tokenData['access_token'];

      if (accessToken is! String || accessToken.isEmpty) {
        debugPrint('UAE PASS token response did not contain an access token.');
        return false;
      }

      authenticationStepNotifier.value = 1;
      final userInfoResponse = await http.post(
        Uri.parse(_userInfoUrl),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      );

      debugPrint(
        'UAE PASS user-info response status: ${userInfoResponse.statusCode}',
      );

      if (userInfoResponse.statusCode != 200) return false;

      final userData = jsonDecode(userInfoResponse.body);
      if (userData is! Map<String, dynamic>) return false;

      final uaePassUser = UAEPassUser.fromJson(userData);
      await UserPreferences.saveUaePassUser(uaePassUser);

      final userType = userData['userType']?.toString() ?? '';

      if (userType == 'SOP1') {
        final currentContext = navigatorKey.currentContext;
        if (currentContext != null) {
          final container = ProviderScope.containerOf(currentContext);
          final router = container.read(routerProvider);
          router.go('/login');
        }
        return false;
      }

      authenticationStepNotifier.value = 2;
      await _loginSSOuserStandalone();
      final authenticated = currentUser.value != null;
      if (authenticated) authenticationStepNotifier.value = 3;
      return authenticated;
    } catch (e) {
      debugPrint('UAE PASS authentication processing failed.');
      return false;
    } finally {
      await _hideLoader();
    }
  }

  /// Standalone SSO login for callbacks delivered while the app is launching.
  static Future<void> _loginSSOuserStandalone() async {
    try {
      final ctx = navigatorKey.currentContext;
      if (ctx == null) return;

      final container = ProviderScope.containerOf(ctx);
      final languageState = container.read(languageProvider);
      final router = container.read(routerProvider);

      final prefs = await SharedPreferences.getInstance();

      final idn = await UserPreferences.getSecureValue('UAEPASSidn') ?? '';
      final uuid = await UserPreferences.getSecureValue('uuid') ?? '';

      if (uuid.isEmpty || idn.isEmpty) {
        router.go('/login');
        return;
      }

      final response = await ApiClient.request(
        url: Urls.checkFedID,
        method: 'GET',
        query: {'uuid': uuid, 'idn': idn},
      );

      if (response.statusCode != 200) {
        router.go('/login');
        return;
      }

      final body = response.data.toString();
      final jsonString = body.trimLeft().startsWith('<')
          ? xml.XmlDocument.parse(body)
                .findAllElements('string')
                .first
                .text
                .trim()
          : body.trim();

      final decoded = jsonDecode(jsonString);
      Map<String, dynamic>? fedData;

      if (decoded is Map<String, dynamic>) {
        fedData = decoded;
      } else if (decoded is List && decoded.isNotEmpty) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            fedData = item;
            break;
          }
        }
      }

      if (fedData == null) {
        router.go('/login');
        return;
      }

      if ((fedData['Id'] ?? -1) == -1) {
        router.go('/login');
        return;
      }

      final customerId = fedData['Id'].toString();
      final deviceID = await getAppDeviceId();
      final encryptedId = await Apis.encryptCustomerId(customerId);

      final user = app_user.User(
        id: customerId,
        username: toSafeString(fedData['LoginName']),
        password: '2121',
        fullNameEn: toSafeString(fedData['FullNameEn']),
        fullNameAr: toSafeString(fedData['FullNameAr']),
        mobile: toSafeString(fedData['Mobile']),
        picture: toSafeString(fedData['Picture'] ?? ''),
        isCustomer: true,
        customerType: 'Customer',
        loginType: '2',
        nationalityId: toSafeString(fedData['NationalityId'] ?? ''),
        familyBookNo: toSafeString(fedData['FamilyBookNo'] ?? ''),
        cityNo: toSafeString(fedData['CityNo'] ?? ''),
        familyNo: toSafeString(fedData['FamilyNo'] ?? ''),
        familyNameEn: toSafeString(fedData['LastNameEn'] ?? ''),
        familyNameAr: toSafeString(fedData['LastNameAr'] ?? ''),
        idn: idn,
        uuid: uuid,
        email: toSafeString(fedData['Email']),
        customerTypeInt: '1',
        encryptedUserID: encryptedId.toString(),
        bioAccess: '',
        lastPasswordUpdateDate: '',
      );

      final loginUpdated = await Apis.updateLoginStatusApi(
        customerID: encryptedId.toString(),
        deviceID: deviceID,
        loginStatus: true,
      );

      if (!loginUpdated) {
        router.go('/login');
        return;
      }

      await UserPreferences.saveUser(user);
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString(
        'last_login_${user.id}',
        DateTime.now().toIso8601String(),
      );

      container.read(authProvider.notifier).setUser(user);
      unawaited(Apis.bindDeviceAfterLogin(userId: user.id));
      currentUser.value = user;

      AnalyticsService.logEvent(
        'login_success',
        params: {'method': 'uae_pass'},
      );
    } catch (e) {
      debugPrint('UAE PASS standalone login failed.');

      final ctx = navigatorKey.currentContext;
      if (ctx != null) {
        final container = ProviderScope.containerOf(ctx);
        container.read(routerProvider).go('/login');
      }
    }
  }
}
