import 'dart:convert';

import 'package:xml/xml.dart';

class ApiResponseParser {
  /// Extracts JSON Map from XML-wrapped response
  static Map<String, dynamic> parseXmlJson(String responseBody) {
    try {
      final document = XmlDocument.parse(responseBody);

      final innerText = document.findAllElements('string').first.innerText;

      return jsonDecode(innerText) as Map<String, dynamic>;
    } on FormatException {
      throw const FormatException('Invalid API response format');
    } catch (_) {
      throw const FormatException('Invalid API response format');
    }
  }

  /// Safely get StatusMessage (used for errors everywhere)
  static String getStatusMessage(String responseBody) {
    final data = parseXmlJson(responseBody);
    final message = data['StatusMessage'] ?? data['message'];
    return message is String && message.trim().isNotEmpty
        ? message.trim()
        : 'Unknown error occurred';
  }

  /// Safely get StatusCode
  static String? getStatusCode(String responseBody) {
    final data = parseXmlJson(responseBody);
    return data['StatusCode']?.toString();
  }

  /// Generic success check
  static bool isSuccess(String responseBody) {
    final data = parseXmlJson(responseBody);

    final status = data['StatusCode'];
    final result = data['Results'];

    return status == null || result == 'Success';
  }

  /// Return full decoded map (for models)
  static Map<String, dynamic> decode(String responseBody) {
    return parseXmlJson(responseBody);
  }
}
