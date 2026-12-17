import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/permissions/webview_security.dart';

import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/fujairah_loader.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:webview_flutter/webview_flutter.dart';

class GeneralWebView extends ConsumerStatefulWidget {
  final String url;
  final String title;

  const GeneralWebView({super.key, required this.url, required this.title});

  @override
  ConsumerState<GeneralWebView> createState() => _GeneralWebViewState();
}

class _GeneralWebViewState extends ConsumerState<GeneralWebView> {
  WebViewController? _controller;

  bool _loading = true;
  bool _canGoBack = false;
  bool _initialUrlValid = false;
  int _loadPercent = 0;

  @override
  void initState() {
    super.initState();

    final rawUrl = widget.url.trim();
    final initialUri = Uri.tryParse(rawUrl);

    _initialUrlValid =
        initialUri != null && WebViewSecurity.isAllowedWebUrl(rawUrl);

    debugPrint('[WEBVIEW] Initial URL: $rawUrl');
    debugPrint('[WEBVIEW] Parsed URI: $initialUri');
    debugPrint('[WEBVIEW] Host: ${initialUri?.host}');
    debugPrint('[WEBVIEW] Validation: $_initialUrlValid');
    if (!_initialUrlValid || initialUri == null) {
      _loading = false;
      return;
    }

    _controller = WebViewController();
    _initializeWebView(initialUri);
  }

  Future<void> _initializeWebView(Uri initialUri) async {
    final controller = _controller;
    if (controller == null) return;

    await controller.setJavaScriptMode(JavaScriptMode.disabled);

    await controller.setNavigationDelegate(
      NavigationDelegate(
        onPageStarted: (_) {
          if (!mounted) return;
          setState(() {
            _loading = true;
            _canGoBack = false;
          });
        },
        onProgress: (progress) {
          if (!mounted) return;
          setState(() => _loadPercent = progress);
        },
        onPageFinished: (_) async {
          final canGoBack = await controller.canGoBack();

          if (!mounted) return;
          setState(() {
            _loading = false;
            _canGoBack = canGoBack;
          });
        },
        onWebResourceError: (error) {
          if (!mounted) return;
          setState(() => _loading = false);
        },
        onNavigationRequest: (request) {
          debugPrint('[WEBVIEW NAV] ${request.url}');

          final decision = WebViewSecurity.secureNavigationDecision(
            request.url,
          );

          debugPrint('[WEBVIEW NAV] Decision: $decision');

          return decision;
        },
      ),
    );

    if (!mounted) return;

    await controller.loadRequest(initialUri);
  }

  Future<void> _goBackOrClose() async {
    final controller = _controller;

    if (controller != null && await controller.canGoBack()) {
      await controller.goBack();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _reload() async {
    final controller = _controller;
    if (!_initialUrlValid || controller == null) return;

    await controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((state) => state.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final controller = _controller;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: PopScope(
          canPop: !_canGoBack,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;

            final currentController = _controller;
            if (currentController != null &&
                await currentController.canGoBack()) {
              await currentController.goBack();
            }
          },
          child: Scaffold(
            backgroundColor: scheme.surface,
            body: Column(
              children: [
                ExecutiveHeader(
                  title: widget.title,
                  subtitle: t.t('notifications.municipality'),
                  category: t.t('webview.browsing'),
                  icon: Icons.language_rounded,
                  isArabic: isArabic,
                  bottomWaveColor: scheme.surface,
                  onBack: _goBackOrClose,
                ),
                if (_loading)
                  LinearProgressIndicator(
                    value: _loadPercent < 100 ? _loadPercent / 100 : null,
                    backgroundColor: scheme.outlineVariant.withValues(
                      alpha: isDark ? .1 : .15,
                    ),
                    color: kGold,
                    minHeight: 2.5,
                  ),
                Expanded(
                  child: !_initialUrlValid || controller == null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'This web address is not permitted.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: scheme.onSurface),
                            ),
                          ),
                        )
                      : Stack(
                          children: [
                            WebViewWidget(controller: controller),
                            if (_loading && _loadPercent < 40)
                              BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        kGradStart.withValues(alpha: .92),
                                        kGradEnd.withValues(alpha: .96),
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const GovLoader(size: 110),
                                        const SizedBox(height: 24),
                                        Text(
                                          t.t('notifications.municipality'),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          t.t('webview.loading'),
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: .65,
                                            ),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 24),
                                        SizedBox(
                                          width: 160,
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: _loadPercent > 0
                                                  ? _loadPercent / 100
                                                  : null,
                                              backgroundColor: Colors.white
                                                  .withValues(alpha: .15),
                                              valueColor:
                                                  const AlwaysStoppedAnimation<
                                                    Color
                                                  >(kGold),
                                              minHeight: 4,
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
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.small(
              onPressed: _reload,
              backgroundColor: kGradMiddle,
              child: const Icon(
                Icons.refresh_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
