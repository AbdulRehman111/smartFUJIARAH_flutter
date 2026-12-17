import 'dart:convert';

dynamic safeDecode(dynamic input) {
  if (input == null) return null;

  if (input is Map<String, dynamic>) return input;

  if (input is String) {
    String data = input.trim();

    try {
      // Case 1: double encoded string
      dynamic first = jsonDecode(data);

      // If still string → decode again
      if (first is String) {
        return jsonDecode(first);
      }

      return first;
    } catch (_) {
      // fallback: extract JSON block
      final start = data.indexOf('{');
      final end = data.lastIndexOf('}');

      if (start == -1 || end == -1) return null;

      try {
        return jsonDecode(data.substring(start, end + 1));
      } catch (_) {
        return null;
      }
    }
  }

  return input;
}
