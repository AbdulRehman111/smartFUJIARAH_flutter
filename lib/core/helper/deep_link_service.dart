import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class DeepLinkService {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  static const EventChannel _channel = EventChannel(
    'gov.ae.fujmun.smartfujairah/deeplink',
  );

  StreamSubscription? _subscription;
  final StreamController<Uri> _deepLinkController =
      StreamController<Uri>.broadcast();

  Stream<Uri> get onDeepLink => _deepLinkController.stream;

  bool _initialized = false;

  void initialize() {
    if (_initialized) return;
    _initialized = true;

    _subscription?.cancel();
    _subscription = _channel.receiveBroadcastStream().listen(
      (dynamic event) {
        if (event is String && event.isNotEmpty) {
          debugPrint('DeepLinkService received: $event');
          final uri = Uri.tryParse(event);
          if (uri != null) {
            _deepLinkController.add(uri);
          }
        }
      },
      onError: (error) {
        debugPrint('DeepLinkService error: $error');
      },
    );
  }

  void dispose() {
    _subscription?.cancel();
    _deepLinkController.close();
    _initialized = false;
  }
}
