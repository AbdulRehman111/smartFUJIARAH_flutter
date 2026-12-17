import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smartfujairah/models/user_model.dart';

DateTime? parsePasswordUpdateDate(String? raw) {
  if (raw == null) return null;

  final value = raw.trim();

  if (value.isEmpty || value.toLowerCase() == 'null') {
    return null;
  }

  // ISO: 2026-09-14 or 2026-09-14T10:30:00
  final isoDate = DateTime.tryParse(value);

  if (isoDate != null) {
    return isoDate.toLocal();
  }

  // API format: 9/14/2026
  final formats = [
    'M/d/yyyy',
    'MM/dd/yyyy',
    'M/d/yyyy h:mm:ss a',
    'MM/dd/yyyy hh:mm:ss a',
  ];

  for (final format in formats) {
    try {
      return DateFormat(format, 'en_US').parseStrict(value);
    } catch (_) {
      // Try next format.
    }
  }

  // Microsoft JSON date: /Date(1789362224089)/
  final match = RegExp(r'Date\((\d+)\)').firstMatch(value);

  if (match != null) {
    final milliseconds = int.tryParse(match.group(1) ?? '');

    if (milliseconds != null) {
      return DateTime.fromMillisecondsSinceEpoch(milliseconds).toLocal();
    }
  }

  return null;
}

bool requiresPasswordUpdate(User user) {
  // UAE Pass has no municipality password expiry.
  if (user.loginType == '2') return false;

  final updatedAt = parsePasswordUpdateDate(user.lastPasswordUpdateDate);

  // Null/invalid date requires an update.
  if (updatedAt == null) {
    debugPrint(
      '⚠️ Invalid password date: '
      '${user.lastPasswordUpdateDate}',
    );
    return true;
  }

  final expiresAt = updatedAt.add(const Duration(days: 90));

  final expired = !DateTime.now().isBefore(expiresAt);

  debugPrint('🔐 Password updated: $updatedAt');
  debugPrint('🔐 Password expires: $expiresAt');
  debugPrint('🔐 Password expired: $expired');

  return expired;
}

DateTime addThreeMonths(DateTime date) {
  final totalMonths = date.month - 1 + 3;
  final year = date.year + totalMonths ~/ 12;
  final month = totalMonths % 12 + 1;
  final lastDayOfMonth = DateTime(year, month + 1, 0).day;
  final day = date.day > lastDayOfMonth ? lastDayOfMonth : date.day;

  return DateTime(year, month, day, date.hour, date.minute, date.second);
}
