import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/config/app_config.dart';

import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/push_notification_provider.dart';
import 'package:smartfujairah/providers/theme_provider.dart';
import 'package:smartfujairah/core/translations/app_languages.dart';
import 'package:smartfujairah/services/biometric_service.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const _tutorialShownKey = 'tutorial_shown';

  bool _appTutorialEnabled = true;
  bool _loadingTutorialPreference = true;

  @override
  void initState() {
    super.initState();
    _loadAppTutorialPreference();
  }

  Future<void> _loadAppTutorialPreference() async {
    try {
      final preferences = await SharedPreferences.getInstance();

      if (!mounted) return;

      setState(() {
        _appTutorialEnabled =
            !(preferences.getBool(_tutorialShownKey) ?? false);
        _loadingTutorialPreference = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loadingTutorialPreference = false;
      });
    }
  }

  Color _accentColor(ColorScheme scheme) {
    return scheme.brightness == Brightness.dark
        ? Color.lerp(kGradMiddle, Colors.white, .55)!
        : kGradMiddle;
  }

  Color _cardColor(ColorScheme scheme) {
    return scheme.brightness == Brightness.dark
        ? Color.alphaBlend(Colors.white.withValues(alpha: .10), scheme.surface)
        : scheme.surfaceContainerLowest;
  }

  Color _primaryText(ColorScheme scheme) {
    return scheme.brightness == Brightness.dark
        ? Colors.white.withValues(alpha: .96)
        : scheme.onSurface;
  }

  Color _secondaryText(ColorScheme scheme) {
    return scheme.brightness == Brightness.dark
        ? Colors.white.withValues(alpha: .72)
        : scheme.onSurfaceVariant;
  }

  Color _borderColor(ColorScheme scheme) {
    return scheme.brightness == Brightness.dark
        ? Colors.white.withValues(alpha: .18)
        : scheme.outlineVariant.withValues(alpha: .55);
  }

  Future<void> _setAppTutorial(bool value) async {
    setState(() {
      _appTutorialEnabled = value;
    });

    try {
      final preferences = await SharedPreferences.getInstance();

      await preferences.setBool(_tutorialShownKey, !value);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _appTutorialEnabled = !value;
      });
    }
  }

  Future<void> _setPushNotifications(bool value) async {
    final themeNotifier = ref.read(themeProvider.notifier);

    await themeNotifier.setPushNotifications(value);

    if (value) {
      await ref.read(pushNotificationProvider.notifier).initialize();
    } else {
      await ref.read(pushNotificationProvider.notifier).disable();
    }
  }

  Future<void> _setBiometricAuth(bool value) async {
    final themeNotifier = ref.read(themeProvider.notifier);

    if (!value) {
      await themeNotifier.setBiometricAuth(false);
      return;
    }

    final authenticated = await BiometricService().authenticate();

    if (!mounted) return;

    if (authenticated) {
      await themeNotifier.setBiometricAuth(true);
      return;
    }

    await themeNotifier.setBiometricAuth(false);

    if (!mounted) return;

    final translations = ref.read(languageProvider.notifier);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Semantics(
          liveRegion: true,
          child: Text(translations.t('settings.biometricFailed')),
        ),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);

    final translations = ref.watch(languageProvider.notifier);

    final themeState = ref.watch(themeProvider);

    final themeNotifier = ref.read(themeProvider.notifier);

    final scheme = Theme.of(context).colorScheme;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isArabic = languageState.isRTL;

    final isLargeFontSize = themeState.fontSize > 16.0;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: translations.t('settings.title'),
              subtitle: translations.t('settings.subtitle'),
              category: translations.t('settings.category'),
              icon: Icons.settings_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () => context.pop(),
              onLanguageTap: () => showLanguagePicker(context, ref),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(
                      translations.t('settings.account'),
                      scheme,
                    ),
                    _buildSettingsCard(scheme, isDark, [
                      _buildSettingItem(
                        icon: Icons.lock_outline_rounded,
                        label: translations.t('settings.changePassword'),
                        subtitle: translations.t('settings.changePasswordDesc'),
                        hasArrow: true,
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                        onTap: () => context.push('/wallet/change-password'),
                      ),
                    ]),
                    const SizedBox(height: 16),

                    _buildSectionHeader(
                      translations.t('settings.notifications'),
                      scheme,
                    ),
                    _buildSettingsCard(scheme, isDark, [
                      _buildSettingItem(
                        icon: Icons.notifications_outlined,
                        label: translations.t('settings.pushNotifications'),
                        subtitle: translations.t(
                          'settings.pushNotificationsDesc',
                        ),
                        hasToggle: true,
                        toggleValue: themeState.pushNotifications,
                        onToggleChanged: _setPushNotifications,
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                      ),
                    ]),
                    const SizedBox(height: 16),

                    _buildSectionHeader(
                      translations.t('settings.language'),
                      scheme,
                    ),
                    _buildLanguageSelector(
                      translations,
                      scheme,
                      isDark,
                      isArabic,
                    ),
                    const SizedBox(height: 16),

                    _buildSectionHeader(
                      translations.t('settings.appearance'),
                      scheme,
                    ),
                    _buildThemeModeSelector(
                      translations,
                      scheme,
                      isDark,
                      isArabic,
                      themeState,
                      themeNotifier,
                    ),
                    const SizedBox(height: 16),

                    _buildSectionHeader(
                      translations.t('settings.accessibility'),
                      scheme,
                    ),
                    _buildSettingsCard(scheme, isDark, [
                      _buildSettingItem(
                        icon: Icons.mic_outlined,
                        label: translations.t('settings.voiceAssistance'),
                        subtitle: translations.t(
                          'settings.voiceAssistanceDesc',
                        ),
                        hasToggle: true,
                        toggleValue: themeState.voiceAssistance,
                        onToggleChanged: themeNotifier.setVoiceAssistance,
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                      ),
                      _buildCardDivider(scheme, isDark),
                      _buildSettingItem(
                        icon: Icons.contrast_rounded,
                        label: translations.t('settings.highContrast'),
                        subtitle: translations.t('settings.highContrastDesc'),
                        hasToggle: true,
                        toggleValue: themeState.highContrast,
                        onToggleChanged: themeNotifier.setHighContrast,
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                      ),
                      _buildCardDivider(scheme, isDark),
                      _buildSettingItem(
                        icon: Icons.text_fields_rounded,
                        label: translations.t('settings.largeFontSize'),
                        subtitle: translations.t('settings.largeFontDesc'),
                        hasToggle: true,
                        toggleValue: isLargeFontSize,
                        onToggleChanged: (value) {
                          themeNotifier.setFontSize(value ? 19.0 : 16.0);
                        },
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                      ),
                      _buildCardDivider(scheme, isDark),
                      _buildSettingItem(
                        icon: Icons.touch_app_rounded,
                        label: translations.t('settings.largeButtons'),
                        subtitle: translations.t('settings.largeButtonsDesc'),
                        hasToggle: true,
                        toggleValue: themeState.largeButtons,
                        onToggleChanged: themeNotifier.setLargeButtons,
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                      ),
                    ]),
                    const SizedBox(height: 16),

                    _buildSectionHeader(
                      translations.t('settings.general'),
                      scheme,
                    ),
                    _buildSettingsCard(scheme, isDark, [
                      _buildSettingItem(
                        icon: Icons.tips_and_updates_outlined,
                        label: translations.t('settings.appTutorial'),
                        subtitle: translations.t('settings.appTutorialDesc'),
                        hasToggle: true,
                        toggleValue: _appTutorialEnabled,
                        onToggleChanged: _loadingTutorialPreference
                            ? null
                            : _setAppTutorial,
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                      ),
                      _buildCardDivider(scheme, isDark),
                      _buildSettingItem(
                        icon: Icons.play_circle_outline_rounded,
                        label: translations.t('settings.replayWalkthrough'),
                        subtitle: translations.t(
                          'settings.replayWalkthroughDesc',
                        ),
                        hasArrow: true,
                        onTap: () => context.go('/walkthrough'),
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                      ),
                    ]),
                    const SizedBox(height: 16),

                    _buildSectionHeader(
                      translations.t('settings.security'),
                      scheme,
                    ),
                    _buildSettingsCard(scheme, isDark, [
                      _buildSettingItem(
                        icon: Icons.fingerprint_rounded,
                        label: translations.t('settings.biometricAuth'),
                        subtitle: translations.t('settings.biometricAuthDesc'),
                        hasToggle: true,
                        toggleValue: themeState.biometricAuth,
                        onToggleChanged: _setBiometricAuth,
                        scheme: scheme,
                        isDark: isDark,
                        isArabic: isArabic,
                      ),
                    ]),
                    const SizedBox(height: 28),

                    //    _buildAppVersion(translations, scheme, isDark),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, ColorScheme scheme) {
    final accent = _accentColor(scheme);

    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 2, bottom: 8),
        child: Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: accent,
            fontWeight: FontWeight.w900,
            letterSpacing: .5,
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCard(
    ColorScheme scheme,
    bool isDark,
    List<Widget> children,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _cardColor(scheme),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor(scheme)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .30 : .07),
            blurRadius: isDark ? 20 : 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(children: children),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String label,
    required ColorScheme scheme,
    required bool isDark,
    required bool isArabic,
    String? subtitle,
    bool hasArrow = false,
    bool hasToggle = false,
    bool toggleValue = false,
    VoidCallback? onTap,
    ValueChanged<bool>? onToggleChanged,
  }) {
    final VoidCallback? action;

    final translations = ref.read(languageProvider.notifier);
    final accent = _accentColor(scheme);
    final primaryText = _primaryText(scheme);
    final secondaryText = _secondaryText(scheme);

    if (hasToggle && onToggleChanged != null) {
      action = () {
        onToggleChanged(!toggleValue);
      };
    } else {
      action = onTap;
    }

    return Semantics(
      container: true,
      button: !hasToggle && action != null,
      enabled: action != null,
      toggled: hasToggle ? toggleValue : null,
      label: label,
      value: hasToggle
          ? toggleValue
                ? translations.t('settings.on')
                : translations.t('settings.off')
          : null,
      hint: subtitle,
      onTap: action,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: action,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: ref.watch(themeProvider).largeButtons ? 76 : 64,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 12, 8),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? .20 : .10),
                        borderRadius: BorderRadius.circular(9),
                        border: isDark
                            ? Border.all(color: accent.withValues(alpha: .25))
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Icon(icon, size: 18, color: accent),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.25,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (hasToggle)
                    ExcludeSemantics(
                      child: Switch.adaptive(
                        value: toggleValue,
                        onChanged: onToggleChanged,
                        activeTrackColor: accent,
                        activeThumbColor: isDark
                            ? const Color(0xFF062A2E)
                            : Colors.white,
                        inactiveTrackColor: isDark
                            ? Colors.white.withValues(alpha: .22)
                            : scheme.surfaceContainerHighest,
                        inactiveThumbColor: isDark
                            ? Colors.white.withValues(alpha: .85)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  if (hasArrow)
                    ExcludeSemantics(
                      child: Icon(
                        isArabic
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardDivider(ColorScheme scheme, bool isDark) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 56),
      child: Divider(height: 1, thickness: 1, color: _borderColor(scheme)),
    );
  }

  Widget _buildLanguageSelector(
    LanguageNotifier translations,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final languageState = ref.watch(languageProvider);

    final languageNotifier = ref.read(languageProvider.notifier);

    final current = AppLanguages.byCode(languageState.languageCode);

    final targetLanguage = current.nativeName;

    return _buildSettingsCard(scheme, isDark, [
      Semantics(
        button: true,
        label: targetLanguage,
        hint: translations.t('settings.switchLanguage'),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => showLanguagePicker(context, ref),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: ref.watch(themeProvider).largeButtons ? 76 : 64,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 12, 8),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _accentColor(scheme)
                              .withValues(alpha: isDark ? .18 : .10),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          Icons.language_rounded,
                          color: _accentColor(scheme),
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            targetLanguage,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            translations.t('settings.switchLanguage'),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _accentColor(scheme)
                            .withValues(alpha: isDark ? .18 : .10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        current.code.toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: _accentColor(scheme),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ExcludeSemantics(
                      child: Icon(
                        isArabic
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _buildThemeModeSelector(
    LanguageNotifier translations,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    ThemeState themeState,
    ThemeNotifier themeNotifier,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildThemeOption(
            icon: Icons.light_mode_outlined,
            label: translations.t('settings.light'),
            isSelected: themeState.themeMode == ThemeModeOption.light,
            onTap: () {
              themeNotifier.setThemeMode(ThemeModeOption.light);
            },
            scheme: scheme,
            isDark: isDark,
            isArabic: isArabic,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildThemeOption(
            icon: Icons.dark_mode_outlined,
            label: translations.t('settings.dark'),
            isSelected: themeState.themeMode == ThemeModeOption.dark,
            onTap: () {
              themeNotifier.setThemeMode(ThemeModeOption.dark);
            },
            scheme: scheme,
            isDark: isDark,
            isArabic: isArabic,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildThemeOption(
            icon: Icons.phone_android_outlined,
            label: translations.t('settings.system'),
            isSelected: themeState.themeMode == ThemeModeOption.system,
            onTap: () {
              themeNotifier.setThemeMode(ThemeModeOption.system);
            },
            scheme: scheme,
            isDark: isDark,
            isArabic: isArabic,
          ),
        ),
      ],
    );
  }

  Widget _buildThemeOption({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required ColorScheme scheme,
    required bool isDark,
    required bool isArabic,
  }) {
    final accent = _accentColor(scheme);
    final primaryText = _primaryText(scheme);
    final selectedForeground =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
        ? Colors.white
        : const Color(0xFF062A2E);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      value: isSelected
          ? ref.read(languageProvider.notifier).t('settings.selected')
          : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? accent : _cardColor(scheme),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? accent : _borderColor(scheme),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: .32),
                        blurRadius: 16,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isSelected ? selectedForeground : primaryText,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isSelected ? selectedForeground : primaryText,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: isSelected ? 18 : 0,
                  height: 3,
                  decoration: BoxDecoration(
                    color: selectedForeground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppVersion(
    LanguageNotifier translations,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Semantics(
      label: '${translations.t('settings.version')} ${AppConfig.appVersion}',
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _accentColor(scheme)
                    .withValues(alpha: isDark ? .16 : .08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.account_balance_rounded,
                      size: 16,
                      color: _accentColor(scheme),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Smart Fujairah',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${translations.t('settings.version')} ${AppConfig.appVersion}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
