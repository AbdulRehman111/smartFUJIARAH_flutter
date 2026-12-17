import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:smartfujairah/services/global_shake_detector.dart';
import 'package:smartfujairah/services/uae_pass_service.dart';
import 'package:smartfujairah/services/app_integrity_service.dart';
import 'package:smartfujairah/core/routes/app_routes.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/theme/app_theme.dart';
import 'package:smartfujairah/core/translations/app_languages.dart';
import 'package:smartfujairah/main.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/login_status_provider.dart';
import 'package:smartfujairah/providers/theme_provider.dart';
import 'package:smartfujairah/providers/voice_services_provider.dart';
import 'package:smartfujairah/screens/splash_screen.dart';
import 'package:smartfujairah/services/analytics_service.dart';
import 'package:smartfujairah/services/app_update_service.dart';
import 'package:smartfujairah/widgets/voice_assistant.dart';

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  final AppUpdateService _appUpdateService = AppUpdateService();

  StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;

  StreamSubscription<RemoteMessage>? _openedMessageSubscription;

  bool _hasCheckedForUpdate = false;
  bool _isAppReady = false;
  bool _splashDone = false;
  bool _isVoiceAssistantOpen = false;
  bool _hasInitializedUaePassDeepLinks = false;

  @override
  void initState() {
    super.initState();

    // Direct Google Play Integrity warm-up.
    // Runs independently of splash and session restoration.
    unawaited(_warmUpAndroidIntegrity());

    _configureNotifications();
    unawaited(_initializeApp());
  }

  @override
  void dispose() {
    _foregroundMessageSubscription?.cancel();
    _openedMessageSubscription?.cancel();
    super.dispose();
  }

  // ── Direct Play Integrity ────────────────────────────────

  Future<void> _warmUpAndroidIntegrity() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await AppIntegrityService.ensureAndroidPrepared();
    } on PlatformException catch (error) {
      if (kDebugMode) {
        debugPrint('Play Integrity preparation failed: ${error.code}');
      }
    } catch (_) {
      if (kDebugMode) {
        debugPrint(
          'Play Integrity preparation unavailable. '
          'Check configuration and device setup.',
        );
      }
    }

    // A warm-up failure does not block the whole app.
    // Protected requests must call ensureAndroidPrepared()
    // and must not proceed without a valid verified proof.
  }

  // ── Startup ─────────────────────────────────────────────

  Future<void> _initializeApp() async {
    try {
      await _loadUser();

      await Future<void>.delayed(const Duration(milliseconds: 800));
    } catch (error, stackTrace) {
      debugPrint('Application initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      if (mounted) {
        setState(() {
          _isAppReady = true;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(_checkForForceUpdate());
        });
      }
    }
  }

  void _initializeUaePassDeepLinksAfterRouter() {
    if (kIsWeb || _hasInitializedUaePassDeepLinks) {
      return;
    }

    _hasInitializedUaePassDeepLinks = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      UAEPassService.initDeepLinkListener(ref);
    });
  }

  void _configureNotifications() {
    _foregroundMessageSubscription = FirebaseMessaging.onMessage.listen(
      (message) {
        debugPrint('Foreground notification received');
      },
      onError: (Object error) {
        debugPrint('Foreground notification error: $error');
      },
    );

    _openedMessageSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) {
        debugPrint('Notification opened the application');
      },
      onError: (Object error) {
        debugPrint('Opened notification error: $error');
      },
    );
  }

  void _onSplashComplete() {
    if (!mounted) return;

    setState(() {
      _splashDone = true;
    });
  }

  bool get _showSplash => !_isAppReady || !_splashDone;

  Future<void> _loadUser() async {
    try {
      final savedUser = await UserPreferences.getUser();

      currentUser.value = savedUser;

      await AnalyticsService.setUserContext(savedUser);

      AnalyticsService.logEvent(
        'session_restore',
        params: {'is_logged_in': savedUser != null},
      );

      if (savedUser == null) return;

      Future<void>.delayed(const Duration(seconds: 1), () {
        if (!mounted) return;

        ref
            .read(loginStatusProvider.notifier)
            .checkLoginStatus(savedUser.encryptedUserID, context, ref: ref);
      });
    } catch (error, stackTrace) {
      debugPrint('Unable to restore user session: $error');
      debugPrintStack(stackTrace: stackTrace);

      currentUser.value = null;
    }
  }

  // ── Voice assistant ──────────────────────────────────────

  Future<void> _toggleVoiceAssistant({
    required bool isArabic,
    required List<VoiceServiceCommand> services,
  }) async {
    final navContext = navigatorKey.currentContext;

    if (navContext == null || !navContext.mounted) {
      return;
    }

    if (_isVoiceAssistantOpen) {
      await Navigator.of(navContext, rootNavigator: true).maybePop();

      return;
    }

    setState(() {
      _isVoiceAssistantOpen = true;
    });

    try {
      await VoiceAssistantOverlay.show(navContext, ref, services: services);
    } finally {
      if (mounted) {
        setState(() {
          _isVoiceAssistantOpen = false;
        });
      }
    }
  }

  // ── Updates ──────────────────────────────────────────────

  Future<void> _checkForForceUpdate() async {
    if (_hasCheckedForUpdate) return;

    _hasCheckedForUpdate = true;

    try {
      final updateInfo = await _appUpdateService.checkForUpdate();

      if (!mounted || updateInfo == null) {
        return;
      }

      final dialogContext = navigatorKey.currentContext;

      if (dialogContext == null || !dialogContext.mounted) {
        _hasCheckedForUpdate = false;

        Future<void>.delayed(const Duration(milliseconds: 400), () {
          if (!mounted) return;

          unawaited(_checkForForceUpdate());
        });

        return;
      }

      await showDialog<void>(
        context: dialogContext,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (dialogContext) {
          final translations = ref.read(languageProvider.notifier);

          final scheme = Theme.of(dialogContext).colorScheme;

          final title = translations.t('update.required');

          final message = translations.t('update.message');

          final versionText = translations
              .t('update.version')
              .replaceAll('{current}', updateInfo.currentVersion)
              .replaceAll('{latest}', updateInfo.latestVersion);

          return PopScope(
            canPop: false,
            child: AlertDialog(
              backgroundColor: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      Icons.system_update_alt_rounded,
                      color: scheme.onErrorContainer,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    versionText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      try {
                        await _appUpdateService.openStore(updateInfo.storeUrl);
                      } catch (_) {
                        if (!dialogContext.mounted) {
                          return;
                        }

                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(translations.t('update.storeError')),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text(translations.t('update.now')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      debugPrint('Update check failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ── Themes ───────────────────────────────────────────────

  ThemeData _buildLightTheme(bool isRtl) {
    final base = AppTheme.lightTheme(
      color: primaryColorNotifier.value,
      secondaryColor: secondaryColorNotifier.value,
    );

    return base.copyWith(
      textTheme: isRtl
          ? GoogleFonts.cairoTextTheme(base.textTheme)
          : GoogleFonts.poppinsTextTheme(base.textTheme),
    );
  }

  ThemeData _buildDarkTheme(bool isRtl) {
    final base = AppTheme.darkTheme(
      color: primaryColorNotifier.value,
      secondaryColor: secondaryColorNotifier.value,
    );

    return base.copyWith(
      textTheme: isRtl
          ? GoogleFonts.cairoTextTheme(base.textTheme)
          : GoogleFonts.poppinsTextTheme(base.textTheme),
    );
  }

  ThemeData _accessibilityTheme(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    final background = isDark ? const Color(0xFF050708) : Colors.white;

    final surface = isDark ? const Color(0xFF171B1E) : Colors.white;

    final elevatedSurface = isDark
        ? const Color(0xFF22282C)
        : const Color(0xFFF2F4F5);

    final textColor = isDark ? Colors.white : Colors.black;

    final secondaryText = isDark
        ? const Color(0xFFE0E4E7)
        : const Color(0xFF292929);

    final borderColor = isDark
        ? Colors.white.withValues(alpha: .42)
        : Colors.black.withValues(alpha: .35);

    final accessibleScheme = theme.colorScheme.copyWith(
      surface: background,
      onSurface: textColor,
      onSurfaceVariant: secondaryText,
      outline: borderColor,
      outlineVariant: borderColor,
      surfaceContainerLowest: surface,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: elevatedSurface,
      surfaceContainerHighest: elevatedSurface,
    );

    return theme.copyWith(
      colorScheme: accessibleScheme,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      dividerColor: borderColor,
      textTheme: theme.textTheme.apply(
        bodyColor: textColor,
        displayColor: textColor,
      ),
      primaryTextTheme: theme.primaryTextTheme.apply(
        bodyColor: textColor,
        displayColor: textColor,
      ),
      iconTheme: theme.iconTheme.copyWith(color: textColor),
      cardTheme: theme.cardTheme.copyWith(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1.5),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: elevatedSurface,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: borderColor, width: 1.5),
          borderRadius: BorderRadius.circular(10),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: accessibleScheme.primary, width: 2),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      switchTheme: theme.switchTheme.copyWith(
        trackOutlineColor: WidgetStatePropertyAll(borderColor),
      ),
    );
  }

  ThemeData _largeTapTargetTheme(ThemeData theme) {
    const minSize = Size(48, 48);

    ButtonStyle enlarge(ButtonStyle? style) {
      return (style ?? const ButtonStyle()).copyWith(
        minimumSize: const WidgetStatePropertyAll(minSize),
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      );
    }

    return theme.copyWith(
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: enlarge(theme.elevatedButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: enlarge(theme.outlinedButtonTheme.style),
      ),
      textButtonTheme: TextButtonThemeData(
        style: enlarge(theme.textButtonTheme.style),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: enlarge(theme.filledButtonTheme.style),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: (theme.iconButtonTheme.style ?? const ButtonStyle()).copyWith(
          minimumSize: const WidgetStatePropertyAll(minSize),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }

  ThemeData _applyAccessibility(ThemeData theme, ThemeState themeState) {
    var result = theme;

    if (themeState.highContrast) {
      result = _accessibilityTheme(result);
    }

    if (themeState.largeButtons) {
      result = _largeTapTargetTheme(result);
    }

    return result;
  }

  // ── Voice assistant button ───────────────────────────────

  Widget _buildVoiceAssistantButton({
    required BuildContext context,
    required bool isArabic,
    required List<VoiceServiceCommand> services,
    required bool isActive,
  }) {
    final scheme = Theme.of(context).colorScheme;

    final inactiveColor = Color.lerp(scheme.primary, scheme.secondary, .65)!;

    final activeColor = scheme.brightness == Brightness.dark
        ? const Color(0xFFFF8585)
        : const Color(0xFFB42318);

    final buttonColor = isActive ? activeColor : inactiveColor;

    final translations = ref.read(languageProvider.notifier);

    return Semantics(
      button: true,
      toggled: isActive,
      label: translations.t(
        isActive ? 'voice.closeAssistant' : 'voice.openAssistant',
      ),
      hint: translations.t('voice.toggleHint'),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: buttonColor.withValues(alpha: isActive ? .52 : .38),
              blurRadius: isActive ? 18 : 14,
              spreadRadius: isActive ? 2 : 1,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: FloatingActionButton.small(
          heroTag: null,
          elevation: 0,
          highlightElevation: 0,
          backgroundColor: buttonColor,
          foregroundColor: Colors.white,
          shape: CircleBorder(
            side: BorderSide(
              color: Colors.white.withValues(alpha: .65),
              width: 1.5,
            ),
          ),
          onPressed: () {
            _toggleVoiceAssistant(isArabic: isArabic, services: services);
          },
          child: ExcludeSemantics(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Icon(
                isActive ? Icons.close_rounded : Icons.mic_rounded,
                key: ValueKey(isActive),
                size: 21,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);

    final themeState = ref.watch(themeProvider);

    final isArabic = languageState.isRTL;
    final locale = languageState.locale;

    final lightTheme = _buildLightTheme(isArabic);

    final darkTheme = _buildDarkTheme(isArabic);

    final highContrastLight = _accessibilityTheme(lightTheme);

    final highContrastDark = _accessibilityTheme(darkTheme);

    final accessibleLight = _applyAccessibility(lightTheme, themeState);

    final accessibleDark = _applyAccessibility(darkTheme, themeState);

    if (_showSplash) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: AppLanguages.supportedLocales,
        localizationsDelegates: context.localizationDelegates,
        theme: accessibleLight,
        darkTheme: accessibleDark,
        highContrastTheme: highContrastLight,
        highContrastDarkTheme: highContrastDark,
        themeMode: themeState.themeMode.toThemeMode(),
        home: SplashScreen(onComplete: _onSplashComplete),
      );
    }

    final router = ref.watch(routerProvider);

    final voiceServices = ref.watch(voiceServicesProvider);

    return GlobalShakeHandler.wrapWithScreenshot(
      MaterialApp.router(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: AppLanguages.supportedLocales,
        localizationsDelegates: context.localizationDelegates,
        theme: accessibleLight,
        darkTheme: accessibleDark,
        highContrastTheme: highContrastLight,
        highContrastDarkTheme: highContrastDark,
        themeMode: themeState.themeMode.toThemeMode(),
        routerConfig: router,
        builder: (context, child) {
          _initializeUaePassDeepLinksAfterRouter();

          final mediaQuery = MediaQuery.of(context);

          final systemScale = mediaQuery.textScaler.scale(16.0) / 16.0;

          final appScale = themeState.fontSize / 16.0;

          final effectiveScale = (systemScale * appScale)
              .clamp(.8, 2.5)
              .toDouble();

          final effectiveHighContrast =
              mediaQuery.highContrast || themeState.highContrast;

          final content = MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: TextScaler.linear(effectiveScale),
              highContrast: effectiveHighContrast,
              disableAnimations:
                  mediaQuery.disableAnimations ||
                  mediaQuery.accessibleNavigation,
            ),
            child: child ?? const SizedBox.shrink(),
          );

          if (!themeState.voiceAssistance) {
            return content;
          }

          return Stack(
            children: [
              content,
              PositionedDirectional(
                end: 18,
                bottom: 150,
                child: SafeArea(
                  child: Builder(
                    builder: (buttonContext) {
                      return _buildVoiceAssistantButton(
                        context: buttonContext,
                        isArabic: isArabic,
                        services: voiceServices,
                        isActive: _isVoiceAssistantOpen,
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
