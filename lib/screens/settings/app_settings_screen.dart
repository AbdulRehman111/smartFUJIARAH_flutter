import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/providers/language_provider.dart';

class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends ConsumerState<AppSettingsScreen> {
  bool tutorialEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadTutorialPreference();
  }

  Future<void> _loadTutorialPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final shown = prefs.getBool('tutorialShown') ?? false;
    setState(() {
      tutorialEnabled = !shown;
    });
  }

  Future<void> _toggleTutorial(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value) {
      await prefs.setBool('tutorial_shown', false);
    } else {
      await prefs.setBool('tutorial_shown', true);
    }
    setState(() => tutorialEnabled = value);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final translations = ref.watch(languageProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(translations.t('settings.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text(translations.t('settings.showTutorial')),
            subtitle: Text(translations.t('settings.showTutorialDesc')),
            value: tutorialEnabled,
            onChanged: _toggleTutorial,
          ),
        ],
      ),
    );
  }
}
