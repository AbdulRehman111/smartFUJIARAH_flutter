import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/language_provider.dart';

/// Resolves [key] to the active UI language by reading the nearest
/// [ProviderScope] language state. Falls back to English when unavailable.
String l10n(BuildContext context, String key) {
  try {
    final code = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(languageProvider).languageCode;
    return Translations.get(key, code);
  } catch (_) {
    return Translations.get(key, 'en');
  }
}
