import 'package:flutter/material.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/permissions/webview_security.dart';

import 'package:webview_flutter/webview_flutter.dart';

class SurveyFullScreenPage extends StatefulWidget {
  final String url;

  const SurveyFullScreenPage({super.key, required this.url});

  @override
  State<SurveyFullScreenPage> createState() => _SurveyFullScreenPageState();
}

class _SurveyFullScreenPageState extends State<SurveyFullScreenPage> {
  WebViewController? _controller;
  bool _urlAllowed = false;

  @override
  void initState() {
    super.initState();

    final uri = Uri.tryParse(widget.url.trim());

    _urlAllowed = uri != null && WebViewSecurity.isAllowedWebUrl(widget.url);

    if (!_urlAllowed || uri == null) {
      return;
    }

    final controller = WebViewController();
    _controller = controller;

    _initializeWebView(controller, uri);
  }

  Future<void> _initializeWebView(WebViewController controller, Uri uri) async {
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);

    await controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) {
          return WebViewSecurity.secureNavigationDecision(request.url);
        },
      ),
    );

    if (!mounted) return;

    await controller.loadRequest(uri);
  }

  @override
  Widget build(BuildContext context) {
    final language = Directionality.of(context) == TextDirection.rtl
        ? 'ar'
        : 'en';

    final controller = _controller;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          Translations.get('survey.pageTitle', language),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _urlAllowed && controller != null
          ? WebViewWidget(controller: controller)
          : const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'This survey address is not permitted.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
    );
  }
}
