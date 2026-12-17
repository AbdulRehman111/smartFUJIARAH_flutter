import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';

enum TrackingResultType { success, invalidReference, notFound, error }

class ChatTrackingHistoryItem {
  final String status;
  final String? date;

  const ChatTrackingHistoryItem({required this.status, this.date});
}

class ChatTrackingResult {
  final TrackingResultType type;
  final String referenceNumber;
  final String transactionReference;
  final String? serviceName;
  final String? status;
  final String? submissionDate;
  final String? message;
  final List<ChatTrackingHistoryItem> history;

  const ChatTrackingResult({
    required this.type,
    this.referenceNumber = '',
    this.transactionReference = '',
    this.serviceName,
    this.status,
    this.submissionDate,
    this.message,
    this.history = const [],
  });
}

class ChatRequestTrackingService {
  bool isValidReference(String value) {
    final reference = value.trim();

    if (reference.length < 3 || reference.length > 50) {
      return false;
    }

    return RegExp(r'^[a-zA-Z0-9\-_/]+$').hasMatch(reference);
  }

  Future<ChatTrackingResult> trackRequest({
    required String referenceNumber,
    required String customerId,
    required String customerType,
    required bool isArabic,
  }) async {
    final reference = referenceNumber.trim();

    if (!isValidReference(reference)) {
      return const ChatTrackingResult(
        type: TrackingResultType.invalidReference,
      );
    }

    try {
      final response = await Apis.requestStatusDetails(
        requestId: reference,
        customerType: customerType,
        userId: customerId,
      );

      if (response == null || response.isEmpty) {
        return ChatTrackingResult(
          type: TrackingResultType.notFound,
          referenceNumber: reference,
        );
      }

      final resultStatus = response['Results']?.toString().trim().toLowerCase();

      // This API uses Results=Success as the authoritative value.
      // Do not use response['Success'] because it can be false
      // even when valid request data is returned.
      if (resultStatus != 'success') {
        return ChatTrackingResult(
          type: TrackingResultType.notFound,
          referenceNumber: reference,
          message: isArabic
              ? response['StatusMessageAr']?.toString()
              : response['StatusMessage']?.toString(),
        );
      }

      final requests = _decodeList(response['ReserveCodeRequest']);

      if (requests.isEmpty || requests.first is! Map) {
        return ChatTrackingResult(
          type: TrackingResultType.notFound,
          referenceNumber: reference,
        );
      }

      final request = Map<String, dynamic>.from(requests.first as Map);

      final logs = _decodeList(response['RequestLog']);

      final history = logs
          .whereType<Map>()
          .map((rawLog) {
            final log = Map<String, dynamic>.from(rawLog);

            final status = isArabic
                ? _firstNonEmpty([log['TranStatusAr'], log['TranStatus']])
                : _firstNonEmpty([log['TranStatus'], log['TranStatusAr']]);

            return ChatTrackingHistoryItem(
              status: status ?? '',
              date: _formatMicrosoftDate(log['logDate']?.toString()),
            );
          })
          .where((item) => item.status.isNotEmpty)
          .toList(growable: false);

      final serviceName = isArabic
          ? _firstNonEmpty([request['NameAr'], request['NameEn']])
          : _firstNonEmpty([request['NameEn'], request['NameAr']]);

      final status = isArabic
          ? _firstNonEmpty([
              request['Online_StatusAr'],
              request['Online_Status'],
              request['status'],
            ])
          : _firstNonEmpty([
              request['Online_Status'],
              request['status'],
              request['Online_StatusAr'],
            ]);

      final localizedMessage = isArabic
          ? _firstNonEmpty([
              response['StatusMessageAr'],
              response['StatusMessage'],
            ])
          : _firstNonEmpty([
              response['StatusMessage'],
              response['StatusMessageAr'],
            ]);

      return ChatTrackingResult(
        type: TrackingResultType.success,
        referenceNumber: request['RefNumber']?.toString() ?? reference,
        transactionReference: request['TranRefID']?.toString() ?? '',
        serviceName: serviceName,
        status: status,
        submissionDate: _formatMicrosoftDate(request['TranDate']?.toString()),
        message: localizedMessage,
        history: history,
      );
    } catch (error) {
      return ChatTrackingResult(
        type: TrackingResultType.error,
        referenceNumber: reference,
        message: error.toString(),
      );
    }
  }

  List<dynamic> _decodeList(dynamic value) {
    if (value == null) return [];

    if (value is List) {
      return value;
    }

    if (value is String) {
      final text = value.trim();

      if (text.isEmpty || text.toLowerCase() == 'null') {
        return [];
      }

      try {
        final decoded = jsonDecode(text);
        return decoded is List ? decoded : [];
      } catch (_) {
        return [];
      }
    }

    return [];
  }

  String? _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final text = value?.toString().trim();

      if (text != null && text.isNotEmpty && text.toLowerCase() != 'null') {
        return text;
      }
    }

    return null;
  }

  String? _formatMicrosoftDate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    // Supports /Date(1388649261780)/
    final match = RegExp(r'Date\((-?\d+)').firstMatch(value);

    if (match == null) {
      return value;
    }

    final milliseconds = int.tryParse(match.group(1) ?? '');

    if (milliseconds == null) {
      return value;
    }

    final date = DateTime.fromMillisecondsSinceEpoch(milliseconds).toLocal();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}

final chatRequestTrackingServiceProvider = Provider<ChatRequestTrackingService>(
  (ref) {
    return ChatRequestTrackingService();
  },
);
