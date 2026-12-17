import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/main.dart' show currentUser;
import 'package:smartfujairah/services/uae_pass_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class UAEPassWebViewScreen extends StatefulWidget {
  final String lang;
  final bool returnResultOnSuccess;

  const UAEPassWebViewScreen({
    super.key,
    this.lang = 'en',
    this.returnResultOnSuccess = false,
  });

  @override
  State<UAEPassWebViewScreen> createState() => _UAEPassWebViewScreenState();
}

class _UAEPassWebViewScreenState extends State<UAEPassWebViewScreen> {
  WebViewController? _controller;

  bool isLoading = true;
  double progressValue = 0;
  bool hasError = false;
  String errorMessage = '';

  bool _handledRedirect = false;
  bool _completingLogin = false;
  bool _webViewStopped = false;
  bool _uaePassLaunched = false;
  bool _successResumeInProgress = false;

  String? _originalSuccessUrl;
  String? _originalFailureUrl;
  bool _handlingRedirect = false;
  bool _loginCompletionScheduled = false;
  bool _closingScreen = false;
  int _loginAttempt = 0;

  StreamSubscription<Uri>? _deepLinkSub;

  final String _authorizeUrl = AppConfig.uaePassAuthorizeUrl;
  final String _clientId = AppConfig.uaePassClientId;
  final String _redirectUri = AppConfig.uaePassRedirectUri;

  @override
  void initState() {
    super.initState();

    listenForDeepLinks();

    unawaited(_initializeWebView());
  }

  @override
  void dispose() {
    _deepLinkSub?.cancel();

    super.dispose();
  }

  /// Confirms that a URL has the same URI structure as the configured
  /// OAuth redirect. This is not sufficient by itself to authenticate
  /// a callback; the service must also validate the one-time OAuth state.

  bool _isOurRedirect(String url) {
    final uri = Uri.tryParse(url);
    final expected = Uri.tryParse(_redirectUri);

    if (uri == null || expected == null) {
      debugPrint(
        '[UAE PASS][URL][ERROR] '
        'Received or configured redirect URI is invalid.',
      );
      return false;
    }

    final schemeMatches = uri.scheme == expected.scheme;
    final hostMatches = uri.host == expected.host;
    final pathMatches = uri.path == expected.path;
    final userInfoValid = uri.userInfo.isEmpty;
    final portMatches =
        uri.hasPort == expected.hasPort &&
        (!uri.hasPort || uri.port == expected.port);
    final fragmentValid = uri.fragment.isEmpty;

    // debugPrint(
    //   '[UAE PASS][URL] '
    //   'received=${uri.scheme}://${uri.host}${uri.path} | '
    //   'expected=${expected.scheme}://${expected.host}${expected.path}',
    // );

    // debugPrint(
    //   '[UAE PASS][URL][CHECK] '
    //   'scheme=$schemeMatches | '
    //   'host=$hostMatches | '
    //   'path=$pathMatches | '
    //   'userInfo=$userInfoValid | '
    //   'port=$portMatches | '
    //   'fragment=$fragmentValid | '
    //   'queryKeys=${uri.queryParametersAll.keys.toList()}',
    // );

    return schemeMatches &&
        hostMatches &&
        pathMatches &&
        userInfoValid &&
        portMatches &&
        fragmentValid;
  }

  bool _isSuccessAppCallback(Uri uri) {
    return uri.scheme == 'smartfujairah' &&
        uri.host == 'uaepass-success' &&
        uri.path.isEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasPort &&
        uri.fragment.isEmpty;
  }

  bool _isFailureAppCallback(Uri uri) {
    return uri.scheme == 'smartfujairah' &&
        uri.host == 'uaepass-failure' &&
        uri.path.isEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasPort &&
        uri.fragment.isEmpty;
  }

  void listenForDeepLinks() {
    final appLinks = AppLinks();

    _deepLinkSub = appLinks.uriLinkStream.listen(
      (Uri uri) {
        // These app callbacks only resume the existing WebView flow.
        // They are not proof that UAE PASS authentication succeeded.
        if (_isSuccessAppCallback(uri)) {
          if (!mounted || _webViewStopped) {
            // debugPrint(
            //   '[UAE PASS][RETURN] Success handoff arrived after the '
            //   'login screen was unavailable.',
            // );
            return;
          }
          // debugPrint(
          //   '[UAE PASS][RETURN] Success handoff received; '
          //   'savedContinuationPresent=${_originalSuccessUrl?.isNotEmpty ?? false}',
          // );
          if (!_handledRedirect) {
            _resumeOriginalSuccessUrl();
          }
          return;
        }

        if (_isFailureAppCallback(uri)) {
          if (!mounted || _webViewStopped) return;
          if (!_handledRedirect) {
            _stopWebViewAndShowError(_t('login.uaePassAuthFailed'));
          }
          return;
        }

        // OAuth callbacks must pass the service's state validation.
        if (_isOurRedirect(uri.toString())) {
          // debugPrint(
          //   '[UAE PASS][CALLBACK][WEBVIEW] OAuth deep link received; '
          //   'screenMounted=$mounted | webViewStopped=$_webViewStopped.',
          // );
          unawaited(_handleRedirect(uri.toString()));
        }
      },
      onError: (Object error) {
        // Never log callback URLs, authorization codes, or tokens.
        debugPrint('UAE PASS deep-link listener failed.');
      },
    );
  }

  Uri _buildAuthUrl(String state) {
    final baseUri = Uri.parse(_authorizeUrl);

    // Preserve any existing authorization endpoint query parameters.
    final parameters = Map<String, String>.from(baseUri.queryParameters);

    parameters.addAll({
      'response_type': 'code',
      'scope': AppConfig.uaePassScope,
      'client_id': _clientId,
      'acr_values': AppConfig.uaePassAcrValue,
      'state': state,
      'ui_locales': widget.lang == 'ar' ? 'ar' : 'en',
      'redirect_uri': _redirectUri,
    });

    return baseUri.replace(queryParameters: parameters);
  }

  Future<void> _initializeWebView() async {
    final attempt = _loginAttempt;

    try {
      // The service owns OAuth state creation so the app-wide deep-link
      // handler and this screen validate against the same transaction.
      final state = await UAEPassService.createAuthorizationState();

      if (!mounted || attempt != _loginAttempt || _webViewStopped) {
        return;
      }

      if (state.isEmpty) {
        _stopWebViewAndShowError(_t('login.errorDuringLogin'));
        return;
      }

      final loginUri = _buildAuthUrl(state);
      // debugPrint(
      //   '[UAE PASS][AUTH URL] '
      //   'scheme=${loginUri.scheme} | '
      //   'host=${loginUri.host} | '
      //   'path=${loginUri.path} | '
      //   'queryKeys=${loginUri.queryParametersAll.keys.toList()}',
      // );

      final redirect = Uri.tryParse(_redirectUri);

      if (redirect != null) {
        // debugPrint(
        //   '[UAE PASS][CONFIG] '
        //   'redirect=${redirect.scheme}://${redirect.host}${redirect.path}',
        // );
      }
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..setUserAgent(
          'Mozilla/5.0 (Linux; Android 10; SM-G975F) '
          'AppleWebKit/537.36 (KHTML, like Gecko) '
          'Chrome/91.0.4472.120 Mobile Safari/537.36',
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (value) {
              if (mounted && !_webViewStopped && attempt == _loginAttempt) {
                setState(() => progressValue = value / 100);
              }
            },
            onPageStarted: (url) {
              if (_webViewStopped || attempt != _loginAttempt) return;

              if (_isOurRedirect(url)) {
                unawaited(_handleRedirect(url));
                return;
              }

              if (mounted) {
                setState(() {
                  isLoading = true;
                  hasError = false;
                });
              }
            },
            onPageFinished: (url) {
              if (_webViewStopped || attempt != _loginAttempt) return;

              if (mounted) {
                setState(() => isLoading = false);
              }

              if (_isOurRedirect(url)) {
                unawaited(_handleRedirect(url));
              }
            },
            onNavigationRequest: (request) {
              final url = request.url;

              if (_webViewStopped || attempt != _loginAttempt) {
                return NavigationDecision.prevent;
              }

              if (_isOurRedirect(url)) {
                unawaited(_handleRedirect(url));
                return NavigationDecision.prevent;
              }

              final uri = Uri.tryParse(url);

              if (uri == null) {
                return NavigationDecision.prevent;
              }

              // Only allow the UAE PASS custom scheme to launch externally.
              if (uri.scheme == 'uaepass') {
                unawaited(_launchUAEPassApp(url));
                return NavigationDecision.prevent;
              }

              if (uri.scheme == 'intent') {
                unawaited(_handleIntentUrl(url));
                return NavigationDecision.prevent;
              }

              // Do not let WebView navigate to arbitrary custom schemes.
              if (uri.scheme == 'market' || uri.scheme == 'smartfujairah') {
                return NavigationDecision.prevent;
              }

              // Preserve normal WebView navigation for web URLs.
              if (uri.scheme == 'https' || uri.scheme == 'http') {
                return NavigationDecision.navigate;
              }

              return NavigationDecision.prevent;
            },
            onWebResourceError: (error) {
              if (_webViewStopped || attempt != _loginAttempt) return;

              final errorUrl = error.url;

              if (errorUrl != null) {
                final uri = Uri.tryParse(errorUrl);

                if (uri != null &&
                    (uri.scheme == 'uaepass' ||
                        uri.scheme == 'smartfujairah')) {
                  if (_isOurRedirect(errorUrl)) {
                    unawaited(_handleRedirect(errorUrl));
                  }
                  return;
                }
              }

              if (mounted) {
                setState(() {
                  hasError = true;
                  errorMessage = error.description;
                  isLoading = false;
                });
              }
            },
          ),
        );

      if (!mounted || attempt != _loginAttempt || _webViewStopped) {
        return;
      }

      _controller = controller;

      setState(() {
        isLoading = true;
        hasError = false;
        errorMessage = '';
      });

      await controller.loadRequest(loginUri);
    } catch (_) {
      if (!mounted || attempt != _loginAttempt) return;

      _stopWebViewAndShowError(_t('login.errorDuringLogin'));
    }
  }

  void _resumeOriginalSuccessUrl() {
    if (!mounted ||
        _handledRedirect ||
        _webViewStopped ||
        _successResumeInProgress ||
        _controller == null) {
      return;
    }

    final url = _originalSuccessUrl;
    if (url == null || url.isEmpty) return;

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    // The UAE PASS success callback can resume a web URL or the exact
    // configured OAuth redirect. Reject unrelated custom schemes.
    final isWebUrl = uri.scheme == 'https' || uri.scheme == 'http';
    final isConfiguredRedirect = _isOurRedirect(url);

    // debugPrint(
    //   '[UAE PASS][RETURN] Resuming continuation: '
    //   'web=$isWebUrl | oauthRedirect=$isConfiguredRedirect | '
    //   'host=${uri.host} | path=${uri.path} | '
    //   'queryKeys=${uri.queryParametersAll.keys.toList()}',
    // );

    if (!isWebUrl && !isConfiguredRedirect) {
      _stopWebViewAndShowError(_t('login.errorDuringLogin'));
      return;
    }

    _successResumeInProgress = true;

    unawaited(_controller!.loadRequest(uri));
  }

  Future<void> _launchUAEPassApp(String uaepassUrl) async {
    try {
      final uri = Uri.tryParse(uaepassUrl);

      if (uri == null || uri.scheme != 'uaepass') {
        _stopWebViewAndShowError(_t('login.uaePassOpenError'));
        return;
      }

      final params = Map<String, String>.from(uri.queryParameters);

      final successUrl = params['successurl'];
      final failureUrl = params['failureurl'];

      if (successUrl == null ||
          successUrl.isEmpty ||
          failureUrl == null ||
          failureUrl.isEmpty) {
        _stopWebViewAndShowError(_t('login.uaePassOpenError'));
        return;
      }

      // Retain the continuation URLs but validate them before navigating
      // back to either destination.
      _originalSuccessUrl = successUrl;
      _originalFailureUrl = failureUrl;

      params['successurl'] = 'smartfujairah://uaepass-success';
      params['failureurl'] = 'smartfujairah://uaepass-failure';

      final modifiedUri = uri.replace(queryParameters: params);

      _uaePassLaunched = true;

      final launched = await launchUrl(
        modifiedUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        _uaePassLaunched = false;
        _stopWebViewAndShowError(_t('login.uaePassOpenFailed'));
      }
    } catch (_) {
      _uaePassLaunched = false;

      if (mounted) {
        _stopWebViewAndShowError(_t('login.uaePassOpenError'));
      }
    }
  }

  Future<void> _handleIntentUrl(String intentUrl) async {
    try {
      // Do not launch arbitrary schemes from WebView intent URLs.
      final schemeMatch = RegExp(r'(?:^|;)scheme=([a-zA-Z][a-zA-Z0-9+.-]*)')
          .firstMatch(intentUrl);

      final scheme = schemeMatch?.group(1);
      if (scheme != 'uaepass') return;

      final hostMatch = RegExp(r'^intent://([^#]+)').firstMatch(intentUrl);

      final hostPath = hostMatch?.group(1);
      if (hostPath == null || hostPath.isEmpty) return;

      final directUri = Uri.tryParse('$scheme://$hostPath');

      if (directUri == null || directUri.scheme != 'uaepass') {
        return;
      }

      await launchUrl(directUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      debugPrint('Unable to open UAE PASS application link.');
    }
  }

  Future<void> _handleRedirect(String url) async {
    if (_handlingRedirect || _handledRedirect || _completingLogin) {
      // debugPrint(
      //   '[UAE PASS][CALLBACK][WEBVIEW] Ignored duplicate redirect: '
      //   'handling=$_handlingRedirect | handled=$_handledRedirect | '
      //   'completing=$_completingLogin',
      // );
      return;
    }

    // The app-wide deep-link listener may have completed authentication first.
    if (currentUser.value != null && _uaePassLaunched) {
      await _finishSuccessfulLogin();
      return;
    }

    if (!_isOurRedirect(url)) return;

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    if (!mounted) {
      // debugPrint(
      //   '[UAE PASS][CALLBACK][WEBVIEW] Screen was disposed during callback; '
      //   'continuing validated authentication.',
      // );
    }

    final params = uri.queryParametersAll;
    // debugPrint(
    //   '[UAE PASS][CALLBACK][WEBVIEW] OAuth redirect received: '
    //   'hasCode=${params['code']?.length == 1 && params['code']!.single.isNotEmpty} | '
    //   'hasState=${params['state']?.length == 1 && params['state']!.single.isNotEmpty} | '
    //   'hasOAuthError=${params['error']?.isNotEmpty ?? false}',
    // );

    // Lock immediately, before awaiting asynchronous work.
    _handlingRedirect = true;

    try {
      final accepted = await UAEPassService.handleAuthorizationCallback(uri);

      if (!mounted) {
        // debugPrint(
        //   '[UAE PASS][CALLBACK][WEBVIEW] Callback processing finished '
        //   'after screen disposal: authenticated=$accepted.',
        // );
        return;
      }

      if (!accepted) {
        // debugPrint(
        //   '[UAE PASS][CALLBACK][WEBVIEW] Service rejected callback: '
        //   'currentUserPresent=${currentUser.value != null}',
        // );
        if (currentUser.value != null) {
          await _finishSuccessfulLogin();
          return;
        }
        _handlingRedirect = false;
        _stopWebViewAndShowError('Unable to complete UAE PASS authentication.');
        return;
      }

      _handledRedirect = true;
      _completingLogin = true;
      _webViewStopped = true;
      debugPrint('[UAE PASS][CALLBACK][WEBVIEW] Authentication accepted.');
      await _finishSuccessfulLogin();
    } catch (error, stackTrace) {
      // debugPrint(
      //   '[UAE PASS][CALLBACK] Login completion failed: '
      //   '${error.runtimeType}',
      // );

      debugPrintStack(stackTrace: stackTrace);

      _handlingRedirect = false;

      if (mounted) {
        _stopWebViewAndShowError('Unable to complete UAE PASS authentication.');
      }
    }
  }

  Future<void> _finishSuccessfulLogin() async {
    if (!mounted || _closingScreen || currentUser.value == null) return;

    // Login keeps its existing platform-specific navigation. Flows that
    // started UAE PASS from another screen return a success result instead.
    if (!widget.returnResultOnSuccess &&
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    // The authentication service dismisses its blocking loader after saving
    // the session. Wait for that route to leave before closing this WebView.
    while (mounted && UAEPassService.isAuthenticating.value) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    if (!mounted || _closingScreen || currentUser.value == null) return;

    _closingScreen = true;
    _handledRedirect = true;
    _completingLogin = true;
    _webViewStopped = true;
    if (widget.returnResultOnSuccess) {
      Navigator.of(context).pop(true);
    } else {
      context.go('/');
    }
  }

  void _stopWebViewAndShowError(String message) {
    if (!mounted) return;

    // Invalidate pending initialization and delayed completion callbacks.
    _loginAttempt++;

    _uaePassLaunched = false;
    _successResumeInProgress = false;

    final controller = _controller;
    _controller = null;

    if (controller != null) {
      unawaited(controller.loadRequest(Uri.parse('about:blank')));
    }

    setState(() {
      _webViewStopped = true;
      _completingLogin = false;
      _handledRedirect = true;
      hasError = true;
      isLoading = false;
      errorMessage = message;
    });
  }

  void _retry() {
    _loginAttempt++;

    _handledRedirect = false;
    _handlingRedirect = false;
    _loginCompletionScheduled = false;
    _closingScreen = false;

    _originalSuccessUrl = null;
    _originalFailureUrl = null;

    _uaePassLaunched = false;
    _successResumeInProgress = false;
    _completingLogin = false;
    _webViewStopped = false;
    _controller = null;

    setState(() {
      isLoading = true;
      hasError = false;
      errorMessage = '';
      progressValue = 0;
    });

    unawaited(_initializeWebView());
  }

  String _t(String key) => Translations.get(key, widget.lang);

  @override
  Widget build(BuildContext context) {
    final isRTL = widget.lang == 'ar';
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(110),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [primaryColortheme, Color(0xFF000000)],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  if (!_completingLogin)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: IconButton(
                        icon: Icon(
                          isRTL
                              ? Icons.arrow_forward_ios
                              : Icons.arrow_back_ios,
                          color: Colors.white,
                          size: 18,
                        ),
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _completingLogin
                              ? _t('login.loggingIn')
                              : hasError
                              ? _t('login.authError')
                              : _t('login.uaePassTitle'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _t('login.uaeDigitalIdentity'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasError)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.refresh,
                          color: Colors.white,
                          size: 20,
                        ),
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                        onPressed: _retry,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          if (_controller != null &&
              !_completingLogin &&
              !hasError &&
              !_webViewStopped)
            WebViewWidget(controller: _controller!),

          if (_completingLogin)
            Container(
              color: colorScheme.surface,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 56,
                      height: 56,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: kBrand,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _t('login.completingUaePass'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _t('login.pleaseWait'),
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (isLoading && !_completingLogin && !hasError && !_webViewStopped)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                value: progressValue,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFFFFD700),
                ),
                minHeight: 3,
              ),
            ),

          if (hasError)
            Container(
              color: colorScheme.surface,
              width: double.infinity,
              height: double.infinity,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: Icon(
                          Icons.error_outline_rounded,
                          size: 48,
                          color: colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        _t('login.authFailed'),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        errorMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _retry,
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          label: Text(
                            _t('common.tryAgain'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColortheme,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colorScheme.onSurfaceVariant,
                            side: BorderSide(color: colorScheme.outline),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            _t('login.backToLogin'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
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
