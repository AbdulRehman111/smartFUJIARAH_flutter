import 'dart:convert';
import 'dart:js_interop';

@JS('smartFujairahTrack')
external void _track(String name, String parametersJson);

void logEvent(String name, Map<String, Object>? parameters) {
  _track(name, jsonEncode(parameters ?? const <String, Object>{}));
}

void logScreenView(String screenName, String? routePath) {
  _track(
    'screen_view',
    jsonEncode({'screen_name': screenName, 'route_path': ?routePath}),
  );
}

void logDiagnosticError(String errorType, String message, bool fatal) {
  _track(
    'exception',
    jsonEncode({'description': '$errorType: $message', 'fatal': fatal}),
  );
}
