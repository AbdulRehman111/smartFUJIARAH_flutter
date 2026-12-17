import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

String getFileNameFromResponse(Response response, String url) {
  final disposition = response.headers.value('content-disposition');

  if (disposition != null) {
    // Support filename="document.pdf"
    final match = RegExp(
      r'filename\s*=\s*"?([^";]+)',
      caseSensitive: false,
    ).firstMatch(disposition);

    if (match != null) {
      final name = match.group(1)?.trim();

      if (name != null && name.isNotEmpty) {
        return p.basename(Uri.decodeComponent(name));
      }
    }

    // Support filename*=UTF-8''document%20name.pdf
    final encodedMatch = RegExp(
      r"filename\*\s*=\s*UTF-8''([^;]+)",
      caseSensitive: false,
    ).firstMatch(disposition);

    if (encodedMatch != null) {
      final name = encodedMatch.group(1)?.trim();

      if (name != null && name.isNotEmpty) {
        return p.basename(Uri.decodeComponent(name));
      }
    }
  }

  final uri = Uri.tryParse(url);

  if (uri != null) {
    final filePath =
        uri.queryParameters['filePath'] ?? uri.queryParameters['FilePath'];

    if (filePath != null && filePath.isNotEmpty) {
      return p.basename(filePath.replaceAll('\\', '/'));
    }

    if (uri.pathSegments.isNotEmpty) {
      final name = Uri.decodeComponent(uri.pathSegments.last);

      if (name.contains('.')) {
        return p.basename(name);
      }
    }
  }

  return 'attachment_${DateTime.now().millisecondsSinceEpoch}';
}
