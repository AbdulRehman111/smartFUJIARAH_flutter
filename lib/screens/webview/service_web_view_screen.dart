import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/permissions/webview_security.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/fujairah_loader.dart';
import 'package:webview_flutter/webview_flutter.dart';

class ServiceWebViewScreen extends StatefulWidget {
  final String baseUrl;
  final String userId;
  final String customerType;
  final String userName;
  final String lang;

  // Optional: overrides serviceId if it is already present in baseUrl.
  final String? serviceId;

  final String? title;
  final String? serviceName;
  final String? serviceIcon;

  const ServiceWebViewScreen({
    super.key,
    required this.baseUrl,
    required this.userId,
    required this.customerType,
    required this.userName,
    this.lang = 'en',
    this.serviceId,
    this.title,
    this.serviceName,
    this.serviceIcon,
  });

  @override
  State<ServiceWebViewScreen> createState() => _ServiceWebViewScreenState();
}

class _ServiceWebViewScreenState extends State<ServiceWebViewScreen>
    with SingleTickerProviderStateMixin {
  late final WebViewController _controller;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  bool _initialLoad = true;
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _securityRejected = false;
  double _progress = 0;

  bool get isArabic => widget.lang.toLowerCase() == 'ar';

  String get _displayTitle {
    final serviceName = widget.serviceName?.trim();

    if (serviceName != null && serviceName.isNotEmpty) {
      return serviceName;
    }

    final title = widget.title?.trim();

    if (title != null && title.isNotEmpty) {
      return title;
    }

    return Translations.get('service.requestTitle', widget.lang);
  }

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _fadeController.forward();

    _controller = WebViewController();

    final fullUri = _buildServiceUri();

    if (fullUri == null) {
      _showInitialError();
      return;
    }

    unawaited(_initializeWebView(fullUri));
  }

  // ------------------------------------------------------------
  // DEBUG HELPERS
  // ------------------------------------------------------------

  void _debugPrint(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }

  void _debugPrintUri(String label, Uri? uri) {
    if (!kDebugMode || uri == null) return;

    debugPrint('========== $label ==========');
    debugPrint('[WEBVIEW] Scheme: ${uri.scheme}');
    debugPrint('[WEBVIEW] Host: ${uri.host}');
    debugPrint('[WEBVIEW] Path: ${uri.path}');
    debugPrint('[WEBVIEW] Port: ${uri.hasPort ? uri.port : "default"}');
    debugPrint('[WEBVIEW] Encoded query: ${uri.query}');

    debugPrint('[WEBVIEW] Query parameter values:');

    uri.queryParameters.forEach((key, value) {
      debugPrint('  $key = $value');
    });

    debugPrint('========================================');
  }

  // ------------------------------------------------------------
  // BUILD SERVICE URL
  // ------------------------------------------------------------

  Uri? _buildServiceUri() {
    try {
      final baseUri = Uri.parse(widget.baseUrl.trim());

      if (!baseUri.hasAuthority || baseUri.host.isEmpty) {
        throw FormatException('Invalid service URL: missing host');
      }

      final cleanUserId = widget.userId.replaceAll('"', '').trim();

      final cleanUserName = widget.userName.trim();
      final cleanCustomerType = widget.customerType.trim();
      final cleanLanguage = widget.lang.trim();

      // Preserve existing query parameters, including serviceId.
      final queryParameters = <String, String>{
        ...baseUri.queryParameters,
        'mobile': '1',
        'lang': cleanLanguage,
        'CustomerID': cleanUserId,
        'customerType': cleanCustomerType,
        'UserName': cleanUserName,
      };

      // Override serviceId only when explicitly supplied.
      final suppliedServiceId = widget.serviceId?.trim();

      if (suppliedServiceId != null && suppliedServiceId.isNotEmpty) {
        queryParameters['serviceId'] = suppliedServiceId;
      }

      final fullUri = baseUri.replace(queryParameters: queryParameters);

      final allowed = WebViewSecurity.isAllowedWebUrl(fullUri.toString());

      _debugPrint('[WEBVIEW] Allowed by security: $allowed');

      _debugPrint('============================================');

      if (!allowed) {
        _securityRejected = true;

        _debugPrint(
          '[WEBVIEW] SECURITY REJECTION: '
          'The requested service URL is not in the approved domain allowlist.',
        );

        return null;
      }
      if (fullUri.queryParameters['serviceId']?.isNotEmpty != true) {
        _debugPrint(
          '[WEBVIEW] WARNING: serviceId is missing from the final URL.',
        );
      }

      return fullUri;
    } catch (error, stackTrace) {
      _debugPrint('[WEBVIEW] URL construction failed: $error');
      _debugPrint('$stackTrace');
      return null;
    }
  }

  // ------------------------------------------------------------
  // INITIALIZE WEBVIEW
  // ------------------------------------------------------------

  Future<void> _initializeWebView(Uri fullUri) async {
    try {
      _debugPrint('[WEBVIEW] Initializing controller...');

      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);

      await _controller.setBackgroundColor(const Color(0xFFF4F6FA));

      await _controller.enableZoom(false);

      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onProgress: _onProgress,
          onPageStarted: _onPageStarted,
          onPageFinished: _onPageFinished,
          onNavigationRequest: _onNavigationRequest,
          onWebResourceError: _onWebResourceError,
          onHttpError: _onHttpError,
        ),
      );

      _debugPrint('[WEBVIEW] Controller configured.');

      _debugPrint('[WEBVIEW] Sending initial request...');
      _debugPrintUri('REQUEST BEING SUBMITTED', fullUri);

      await _controller.loadRequest(fullUri);

      _debugPrint('[WEBVIEW] Initial request submitted.');
    } catch (error, stackTrace) {
      _debugPrint('[WEBVIEW] INITIALIZATION FAILED: $error');
      _debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });

      await _finishInitialLoader();
    }
  }

  // ------------------------------------------------------------
  // PAGE PROGRESS
  // ------------------------------------------------------------

  void _onProgress(int progress) {
    if (!mounted) return;

    setState(() {
      _progress = progress / 100;
    });

    _debugPrint('[WEBVIEW] Progress: $progress%');
  }

  // ------------------------------------------------------------
  // PAGE STARTED
  // ------------------------------------------------------------

  void _onPageStarted(String url) {
    final uri = Uri.tryParse(url);

    _debugPrintUri('PAGE STARTED', uri);

    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _loadFailed = false;
      _progress = 0;
    });
  }

  // ------------------------------------------------------------
  // PAGE FINISHED
  // ------------------------------------------------------------

  Future<void> _onPageFinished(String url) async {
    final uri = Uri.tryParse(url);

    _debugPrintUri('PAGE FINISHED', uri);

    if (!mounted) return;

    await _injectViewport();

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _progress = 1;
      _loadFailed = false;
    });

    await _finishInitialLoader();
  }

  // ------------------------------------------------------------
  // NAVIGATION SECURITY
  // ------------------------------------------------------------

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);

    final allowed = WebViewSecurity.isAllowedWebUrl(request.url);

    _debugPrintUri('NAVIGATION REQUEST', uri);

    _debugPrint('[WEBVIEW] Main frame: ${request.isMainFrame}');

    _debugPrint(
      '[WEBVIEW] Navigation decision: '
      '${allowed ? "ALLOW" : "BLOCK"}',
    );

    if (!allowed) {
      _debugPrint('[WEBVIEW] BLOCKED URL HOST: ${uri?.host}');
    }

    return allowed ? NavigationDecision.navigate : NavigationDecision.prevent;
  }

  // ------------------------------------------------------------
  // RESOURCE ERRORS
  // ------------------------------------------------------------

  void _onWebResourceError(WebResourceError error) {
    _debugPrint('[WEBVIEW] RESOURCE ERROR');
    _debugPrint('[WEBVIEW] Description: ${error.description}');
    _debugPrint('[WEBVIEW] Error code: ${error.errorCode}');
    _debugPrint('[WEBVIEW] Error type: ${error.errorType}');
    _debugPrint('[WEBVIEW] Main frame: ${error.isForMainFrame}');

    if (!mounted || error.isForMainFrame != true) {
      return;
    }

    setState(() {
      _isLoading = false;
      _loadFailed = true;
    });

    unawaited(_finishInitialLoader());
  }

  // ------------------------------------------------------------
  // HTTP ERRORS
  // ------------------------------------------------------------

  void _onHttpError(HttpResponseError error) {
    final uri = Uri.tryParse(error.request?.uri.toString() ?? '');

    if (uri?.path.toLowerCase().endsWith('/favicon.ico') == true) {
      debugPrint('[WEBVIEW] Ignoring favicon HTTP error.');
      return;
    }

    debugPrint('========== WEBVIEW HTTP ERROR ==========');
    debugPrint('[WEBVIEW] Status: ${error.response?.statusCode}');
    debugPrint('[WEBVIEW] URL: ${uri?.toString()}');
    debugPrint(
      '[WEBVIEW] Is main service page: '
      '${uri?.path.toLowerCase().endsWith('/service.aspx')}',
    );
    debugPrint('========================================');
  }
  // ------------------------------------------------------------
  // INITIAL LOADER
  // ------------------------------------------------------------

  Future<void> _finishInitialLoader() async {
    if (!_initialLoad || !mounted) return;

    try {
      await _fadeController.reverse();
    } catch (error) {
      _debugPrint('[WEBVIEW] Loader animation error: $error');
    }

    if (!mounted) return;

    setState(() {
      _initialLoad = false;
    });
  }

  void _showInitialError() {
    _initialLoad = false;
    _isLoading = false;
    _loadFailed = true;
  }

  // ------------------------------------------------------------
  // VIEWPORT INJECTION
  // ------------------------------------------------------------

  Future<void> _injectViewport() async {
    try {
      await _controller.runJavaScript('''
        (() => {
          let viewport = document.querySelector(
            'meta[name="viewport"]'
          );

          if (!viewport) {
            viewport = document.createElement('meta');
            viewport.name = 'viewport';
            document.head.appendChild(viewport);
          }

          viewport.content =
            'width=device-width, '
            + 'initial-scale=1, '
            + 'maximum-scale=1';
        })();
      ''');
    } catch (error) {
      _debugPrint('[WEBVIEW] Viewport injection failed: $error');
    }
  }

  // ------------------------------------------------------------
  // BACK NAVIGATION
  // ------------------------------------------------------------

  Future<void> _goBack() async {
    try {
      if (await _controller.canGoBack()) {
        await _controller.goBack();
        return;
      }
    } catch (error) {
      _debugPrint('[WEBVIEW] Back navigation error: $error');
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  // ------------------------------------------------------------
  // RELOAD
  // ------------------------------------------------------------

  Future<void> _reload() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _loadFailed = false;
      _progress = 0;
    });

    try {
      await _controller.reload();
    } catch (error) {
      _debugPrint('[WEBVIEW] Reload failed: $error');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  // ------------------------------------------------------------
  // DISPOSE
  // ------------------------------------------------------------

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background = isDark
        ? const Color(0xFF0A0F1E)
        : const Color(0xFFF4F6FA);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: background,
        body: Column(
          children: [
            ExecutiveHeader(
              title: _displayTitle,
              subtitle: Translations.get('home.municipality', widget.lang),
              category: Translations.get('serviceDetail.category', widget.lang),
              icon: Icons.description_rounded,
              isArabic: isArabic,
              bottomWaveColor: background,
              onBack: _goBack,
              onLanguageTap: null,
            ),
            Expanded(
              child: Stack(
                children: [
                  if (!_loadFailed) WebViewWidget(controller: _controller),

                  if (_loadFailed && !_initialLoad) _buildErrorView(scheme),

                  if (_initialLoad)
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildInitialLoader(scheme, isDark),
                    ),

                  if (_isLoading && !_initialLoad)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(
                        value: _progress > 0 ? _progress : null,
                        minHeight: 3,
                        color: kGold,
                        backgroundColor: headerPrimary.withValues(alpha: 0.10),
                      ),
                    ),

                  PositionedDirectional(
                    end: 16,
                    bottom: 16,
                    child: _buildReloadButton(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // ERROR VIEW
  // ------------------------------------------------------------

  Widget _buildErrorView(ColorScheme scheme) {
    final isSecurityError = _securityRejected;

    final title = Translations.get(
      isSecurityError ? 'service.accessRestricted' : 'service.unableToLoad',
      widget.lang,
    );

    final message = Translations.get(
      isSecurityError ? 'service.securityBlocked' : 'service.connectionError',
      widget.lang,
    );
    return Container(
      width: double.infinity,
      color: scheme.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSecurityError
                    ? Icons.gpp_bad_rounded
                    : Icons.cloud_off_rounded,
                size: 55,
                color: isSecurityError ? scheme.error : scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),

              if (!isSecurityError)
                FilledButton.icon(
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(
                    Translations.get(
                      isSecurityError ? 'service.goBack' : 'service.tryAgain',
                      widget.lang,
                    ),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(
                    Translations.get(
                      isSecurityError ? 'service.goBack' : 'service.tryAgain',
                      widget.lang,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  // ------------------------------------------------------------
  // RELOAD BUTTON
  // ------------------------------------------------------------

  Widget _buildReloadButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _reload,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [headerDark, headerPrimary, headerSecondary],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: headerPrimary.withValues(alpha: 0.30),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Center(
            child: _isLoading && !_initialLoad
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(
                    Icons.refresh_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // INITIAL LOADER
  // ------------------------------------------------------------

  Widget _buildInitialLoader(ColorScheme scheme, bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF0A0F1E) : const Color(0xFFF4F6FA),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GovLoader(size: 105),
            const SizedBox(height: 22),
            Text(
              Translations.get('service.loading', widget.lang),
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 180,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  color: headerPrimary,
                  backgroundColor: scheme.outlineVariant,
                  minHeight: 4,
                ),
              ),
            ),
            if (_progress > 0) ...[
              const SizedBox(height: 8),
              Text(
                '${(_progress * 100).toInt()}%',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
