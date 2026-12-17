import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/theme_provider.dart';

class AccessibilityScreen extends ConsumerWidget {
  const AccessibilityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider);
    final translations = ref.watch(languageProvider.notifier);
    final themeState = ref.watch(themeProvider);
    final themeNotifier = ref.read(themeProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(translations.t('settings.accessibilityTitle')),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Text(
              translations.t('settings.fontSize'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Slider(
              value: themeState.fontSize,
              min: 14,
              max: 22,
              divisions: 8,
              label: '${themeState.fontSize.round()}',
              onChanged: themeNotifier.setFontSize,
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              title: Text(translations.t('settings.highContrast')),
              subtitle: Text(translations.t('settings.highContrastDesc')),
              value: themeState.highContrast,
              onChanged: themeNotifier.setHighContrast,
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              title: Text(translations.t('settings.largeButtons')),
              subtitle: Text(translations.t('settings.largeButtonsDesc')),
              value: themeState.largeButtons,
              onChanged: themeNotifier.setLargeButtons,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(translations.t('settings.saveSettings')),
            ),
          ],
        ),
      ),
    );
  }
}
