import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/language_provider.dart';

class VoiceRouteCommand {
  final String id;
  final String route;
  final List<String> englishKeywords;
  final List<String> arabicKeywords;
  final String englishResponse;
  final String arabicResponse;

  const VoiceRouteCommand({
    required this.id,
    required this.route,
    required this.englishKeywords,
    required this.arabicKeywords,
    required this.englishResponse,
    required this.arabicResponse,
  });
}

class VoiceServiceCommand {
  final String englishName;
  final String arabicName;
  final Map<String, dynamic> service;

  /// Arguments required by your named `service-apply` route.
  final Map<String, dynamic>? applyArguments;

  const VoiceServiceCommand({
    required this.englishName,
    required this.arabicName,
    required this.service,
    this.applyArguments,
  });

  factory VoiceServiceCommand.fromMap(
    Map<String, dynamic> service, {
    Map<String, dynamic>? applyArguments,
  }) {
    String getValue(List<String> keys) {
      for (final key in keys) {
        final value = service[key]?.toString().trim();
        if (value != null && value.isNotEmpty) {
          return value;
        }
      }

      return '';
    }

    return VoiceServiceCommand(
      englishName: getValue([
        'serviceNameEn',
        'serviceNameEnglish',
        'nameEn',
        'englishName',
        'serviceName',
        'name',
      ]),
      arabicName: getValue([
        'serviceNameAr',
        'serviceNameArabic',
        'nameAr',
        'arabicName',
      ]),
      service: service,
      applyArguments: applyArguments,
    );
  }
}

class VoiceAssistantOverlay {
  static Future<void> show(
    BuildContext context,
    WidgetRef ref, {
    List<VoiceServiceCommand> services = const [],
    List<VoiceRouteCommand> additionalRoutes = const [],
  }) async {
    final languageState = ref.read(languageProvider);
    // final isArabic = languageState.languageCode == 'ar';
    final languageCode = languageState.languageCode
        .replaceAll('-', '_')
        .toLowerCase();

    final isArabic = languageCode.startsWith('ar');

    final permission = await Permission.microphone.request();

    if (!context.mounted) return;

    if (!permission.isGranted) {
      final permanentlyDenied = permission.isPermanentlyDenied;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Translations.get(
              permanentlyDenied ? 'voice.micSettings' : 'voice.micRequired',
              isArabic ? 'ar' : 'en',
            ),
          ),
          action: permanentlyDenied
              ? SnackBarAction(
                  label: Translations.get(
                    'settings.title',
                    isArabic ? 'ar' : 'en',
                  ),
                  onPressed: openAppSettings,
                )
              : null,
        ),
      );

      return;
    }

    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: .65),
      builder: (_) {
        return _VoiceAssistantDialog(
          isArabic: isArabic,
          parentContext: context,
          services: services,
          routeCommands: [...defaultVoiceRoutes, ...additionalRoutes],
        );
      },
    );
  }
}

const List<VoiceRouteCommand> defaultVoiceRoutes = [
  VoiceRouteCommand(
    id: 'home',
    route: '/',
    englishKeywords: ['home', 'home page', 'main page', 'dashboard'],
    arabicKeywords: ['الرئيسية', 'الصفحة الرئيسية', 'الرئيسي'],
    englishResponse: 'Opening home',
    arabicResponse: 'فتح الشاشة الرئيسية',
  ),
  VoiceRouteCommand(
    id: 'login',
    route: '/login',
    englishKeywords: ['login', 'sign in', 'log in'],
    arabicKeywords: ['تسجيل الدخول', 'دخول'],
    englishResponse: 'Opening login',
    arabicResponse: 'فتح تسجيل الدخول',
  ),
  VoiceRouteCommand(
    id: 'services',
    route: '/service-categories',
    englishKeywords: [
      'services',
      'service categories',
      'available services',
      'categories',
      'all categories',
    ],
    arabicKeywords: [
      'الخدمات',
      'خدمات',
      'فئات الخدمات',
      'الخدمات المتاحة',
      'الفئات',
      'كل الفئات',
    ],
    englishResponse: 'Opening services',
    arabicResponse: 'فتح الخدمات',
  ),
  VoiceRouteCommand(
    id: 'quick-pay',
    route: '/quickpay',
    englishKeywords: ['quick pay', 'quick payment', 'payment'],
    arabicKeywords: ['الدفع السريع', 'دفع سريع', 'الدفع'],
    englishResponse: 'Opening quick pay',
    arabicResponse: 'فتح الدفع السريع',
  ),
  VoiceRouteCommand(
    id: 'wallet',
    route: '/wallet',
    englishKeywords: ['wallet', 'my wallet'],
    arabicKeywords: ['المحفظة', 'محفظتي'],
    englishResponse: 'Opening wallet',
    arabicResponse: 'فتح المحفظة',
  ),
  VoiceRouteCommand(
    id: 'requests',
    route: '/wallet/my-requests',
    englishKeywords: ['my requests', 'requests', 'applications'],
    arabicKeywords: ['طلباتي', 'الطلبات', 'طلباتي السابقة'],
    englishResponse: 'Opening my requests',
    arabicResponse: 'فتح طلباتي',
  ),
  VoiceRouteCommand(
    id: 'old-requests',
    route: '/wallet/old-request-search',
    englishKeywords: ['old request', 'old requests', 'search old request'],
    arabicKeywords: ['الطلبات القديمة', 'طلب قديم', 'البحث عن طلب قديم'],
    englishResponse: 'Opening old request search',
    arabicResponse: 'فتح البحث عن الطلبات القديمة',
  ),
  VoiceRouteCommand(
    id: 'my-land',
    route: '/myland',
    englishKeywords: ['my land', 'land services', 'land'],
    arabicKeywords: ['أرضي', 'أراضي', 'خدمات الأراضي'],
    englishResponse: 'Opening my land',
    arabicResponse: 'فتح خدمات الأراضي',
  ),
  VoiceRouteCommand(
    id: 'suggestions',
    route: '/suggestions&complaints',
    englishKeywords: [
      'suggestions and complaints',
      'suggestions',
      'complaints',
    ],
    arabicKeywords: ['الاقتراحات والشكاوى', 'الاقتراحات', 'الشكاوى'],
    englishResponse: 'Opening suggestions and complaints',
    arabicResponse: 'فتح الاقتراحات والشكاوى',
  ),
  VoiceRouteCommand(
    id: 'tawasul',
    route: '/tawasul',
    englishKeywords: ['tawasul', 'communication', 'contact municipality'],
    arabicKeywords: ['تواصل', 'التواصل', 'التواصل مع البلدية'],
    englishResponse: 'Opening Tawasul',
    arabicResponse: 'فتح تواصل',
  ),
  VoiceRouteCommand(
    id: 'settings',
    route: '/more/settings',
    englishKeywords: ['settings', 'preferences', 'application settings'],
    arabicKeywords: ['الإعدادات', 'اعدادات', 'إعدادات التطبيق'],
    englishResponse: 'Opening settings',
    arabicResponse: 'فتح الإعدادات',
  ),
  VoiceRouteCommand(
    id: 'address',
    route: '/more/my-address',
    englishKeywords: ['my address', 'address', 'my location'],
    arabicKeywords: ['عنواني', 'العنوان', 'موقعي', 'عنواني الشخصي'],
    englishResponse: 'Opening my address',
    arabicResponse: 'فتح عنواني',
  ),
  VoiceRouteCommand(
    id: 'notifications',
    route: '/more/user-notifications',
    englishKeywords: ['notifications', 'my notifications', 'alerts'],
    arabicKeywords: ['الإشعارات', 'اشعاراتي', 'التنبيهات'],
    englishResponse: 'Opening notifications',
    arabicResponse: 'فتح الإشعارات',
  ),
  VoiceRouteCommand(
    id: 'favorites',
    route: '/more/favorites',
    englishKeywords: ['favorites', 'my favorites', 'saved services'],
    arabicKeywords: ['المفضلة', 'مفضلتي', 'الخدمات المحفوظة'],
    englishResponse: 'Opening favorites',
    arabicResponse: 'فتح المفضلة',
  ),
  VoiceRouteCommand(
    id: 'tracking',
    route: '/more/tracking-request',
    englishKeywords: ['track request', 'request tracking', 'tracking'],
    arabicKeywords: ['تتبع الطلب', 'متابعة الطلب', 'تتبع'],
    englishResponse: 'Opening request tracking',
    arabicResponse: 'فتح تتبع الطلب',
  ),
  VoiceRouteCommand(
    id: 'contact',
    route: '/more/contact_us',
    englishKeywords: ['contact us', 'contact', 'customer support'],
    arabicKeywords: ['اتصل بنا', 'تواصل معنا', 'دعم العملاء'],
    englishResponse: 'Opening contact us',
    arabicResponse: 'فتح اتصل بنا',
  ),
  VoiceRouteCommand(
    id: 'about',
    route: '/more/about-us',
    englishKeywords: ['about us', 'about municipality', 'about the app'],
    arabicKeywords: ['من نحن', 'عن البلدية', 'عن التطبيق'],
    englishResponse: 'Opening about us',
    arabicResponse: 'فتح من نحن',
  ),
  VoiceRouteCommand(
    id: 'faq',
    route: '/more/faq',
    englishKeywords: ['frequently asked questions', 'questions', 'faq', 'help'],
    arabicKeywords: ['الأسئلة الشائعة', 'الاسئلة الشائعة', 'مساعدة'],
    englishResponse: 'Opening frequently asked questions',
    arabicResponse: 'فتح الأسئلة الشائعة',
  ),
  VoiceRouteCommand(
    id: 'news',
    route: '/more/media_news',
    englishKeywords: ['news', 'media', 'media and news'],
    arabicKeywords: ['الأخبار', 'الاخبار', 'الإعلام والأخبار'],
    englishResponse: 'Opening news',
    arabicResponse: 'فتح الأخبار',
  ),
  VoiceRouteCommand(
    id: 'rate-service',
    route: '/more/rate-service',
    englishKeywords: ['rate service', 'service rating', 'feedback'],
    arabicKeywords: ['تقييم الخدمة', 'قيم الخدمة', 'التقييم'],
    englishResponse: 'Opening service rating',
    arabicResponse: 'فتح تقييم الخدمة',
  ),
  VoiceRouteCommand(
    id: 'incidents',
    route: '/more/my-incidents',
    englishKeywords: ['my incidents', 'incidents', 'reports'],
    arabicKeywords: ['بلاغاتي', 'الحوادث', 'البلاغات'],
    englishResponse: 'Opening my incidents',
    arabicResponse: 'فتح بلاغاتي',
  ),
  VoiceRouteCommand(
    id: 'think-green',
    route: '/more/thinkgreen',
    englishKeywords: ['think green', 'environment', 'recycling services'],
    arabicKeywords: ['فكر أخضر', 'البيئة', 'خدمات إعادة التدوير'],
    englishResponse: 'Opening Think Green',
    arabicResponse: 'فتح فكر أخضر',
  ),
  VoiceRouteCommand(
    id: 'manjami',
    route: '/more/manjami',
    englishKeywords: ['manjami'],
    arabicKeywords: ['منجمي'],
    englishResponse: 'Opening Manjami',
    arabicResponse: 'فتح منجمي',
  ),
  VoiceRouteCommand(
    id: 'recycle',
    route: '/more/howToRecycle',
    englishKeywords: ['how to recycle', 'recycling guide', 'recycle'],
    arabicKeywords: [
      'كيفية إعادة التدوير',
      'دليل إعادة التدوير',
      'إعادة التدوير',
    ],
    englishResponse: 'Opening the recycling guide',
    arabicResponse: 'فتح دليل إعادة التدوير',
  ),
  VoiceRouteCommand(
    id: 'nearest-bins',
    route: '/more/findNearestBins',
    englishKeywords: ['nearest bins', 'find bins', 'recycling bins'],
    arabicKeywords: ['أقرب حاوية', 'الحاويات القريبة', 'ابحث عن حاوية'],
    englishResponse: 'Opening nearest bins',
    arabicResponse: 'فتح أقرب الحاويات',
  ),
  VoiceRouteCommand(
    id: 'nearest-refrigerator',
    route: '/more/findNearestRefrigerator',
    englishKeywords: [
      'nearest refrigerator',
      'food refrigerator',
      'find refrigerator',
    ],
    arabicKeywords: ['أقرب ثلاجة', 'ثلاجة الطعام', 'ابحث عن ثلاجة'],
    englishResponse: 'Opening nearest refrigerator',
    arabicResponse: 'فتح أقرب ثلاجة',
  ),
  VoiceRouteCommand(
    id: 'ideas',
    route: '/more/ideas',
    englishKeywords: ['ideas', 'my ideas', 'submit idea'],
    arabicKeywords: ['الأفكار', 'افكاري', 'تقديم فكرة'],
    englishResponse: 'Opening ideas',
    arabicResponse: 'فتح الأفكار',
  ),
];

class _VoiceAssistantDialog extends ConsumerStatefulWidget {
  final bool isArabic;
  final BuildContext parentContext;
  final List<VoiceServiceCommand> services;
  final List<VoiceRouteCommand> routeCommands;

  const _VoiceAssistantDialog({
    required this.isArabic,
    required this.parentContext,
    required this.services,
    required this.routeCommands,
  });

  @override
  ConsumerState<_VoiceAssistantDialog> createState() =>
      _VoiceAssistantDialogState();
}

class _VoiceAssistantDialogState extends ConsumerState<_VoiceAssistantDialog>
    with SingleTickerProviderStateMixin {
  late final stt.SpeechToText _speech;
  late final FlutterTts _tts;
  late final AnimationController _pulseController;
  bool _handlingUnknownCommand = false;

  Timer? _autoCloseTimer;

  bool _isListening = false;
  bool _commandHandled = false;
  bool _closing = false;
  bool _animationStarted = false;

  String _lastWords = '';
  String? _statusMessage;

  String get _locale => widget.isArabic ? 'ar_AE' : 'en_US';

  @override
  void initState() {
    super.initState();

    _speech = stt.SpeechToText();
    _tts = FlutterTts();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
      lowerBound: .92,
      upperBound: 1.08,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _configureAndStart();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_animationStarted) return;
    _animationStarted = true;

    final media = MediaQuery.of(context);

    if (!media.disableAnimations && !media.accessibleNavigation) {
      _pulseController.repeat(reverse: true);
    }
  }

  Future<void> _configureAndStart() async {
    await _tts.setLanguage(_locale);
    await _tts.setSpeechRate(.46);
    await _tts.awaitSpeakCompletion(true);

    await startListening();
  }

  Future<void> _handleUnknownCommand() async {
    if (!mounted || _closing || _commandHandled || _handlingUnknownCommand) {
      return;
    }

    _handlingUnknownCommand = true;
    _autoCloseTimer?.cancel();

    final message = Translations.get(
      'voice.unknownCommand',
      widget.isArabic ? 'ar' : 'en',
    );

    try {
      await _speech.stop();

      if (!mounted) return;

      setState(() {
        _isListening = false;
        _statusMessage = message;
        _lastWords = '';
      });

      await _tts.speak(message);

      if (!mounted || _closing || _commandHandled) {
        return;
      }

      await Future<void>.delayed(const Duration(milliseconds: 300));

      if (!mounted || _closing || _commandHandled) {
        return;
      }

      setState(() {
        _statusMessage = null;
      });

      await startListening();
    } catch (error) {
      debugPrint(
        '[Voice] unknown command handling '
        'failed: $error',
      );
    } finally {
      _handlingUnknownCommand = false;
    }
  }

  Future<void> startListening() async {
    if (_closing || _commandHandled) return;

    _autoCloseTimer?.cancel();

    final available = await _speech.initialize(
      debugLogging: true,
      onStatus: (status) {
        debugPrint(
          '[Voice] status=$status '
          'locale=$_locale',
        );

        if (!mounted || _closing || _commandHandled) {
          return;
        }

        if (status == 'notListening' || status == 'done') {
          setState(() {
            _isListening = false;
          });

          _startAutoCloseTimer();
        }
      },
      onError: (error) {
        debugPrint(
          '[Voice] error=${error.errorMsg} '
          'permanent=${error.permanent}',
        );

        if (!mounted || _closing) return;

        setState(() {
          _isListening = false;
          _statusMessage = Translations.get(
            'voice.recognitionError',
            widget.isArabic ? 'ar' : 'en',
          );
        });
      },
    );

    if (!mounted || _closing) return;

    if (!available) {
      setState(() {
        _statusMessage = Translations.get(
          'voice.unavailableSpeech',
          widget.isArabic ? 'ar' : 'en',
        );
      });

      _startAutoCloseTimer();
      return;
    }

    setState(() {
      _isListening = true;
      _statusMessage = null;
      _lastWords = '';
    });

    _startAutoCloseTimer();

    await _speech.listen(
      localeId: _locale,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5),
      partialResults: true,
      cancelOnError: true,
      onResult: (result) {
        if (!mounted || _closing || _commandHandled) {
          return;
        }

        final words = result.recognizedWords.trim();

        debugPrint(
          '[Voice] raw="$words" '
          'final=${result.finalResult} '
          'confidence=${result.confidence}',
        );

        setState(() {
          _lastWords = words;
        });

        _resetAutoCloseTimer();

        if (result.finalResult && words.isNotEmpty) {
          unawaited(_processCommand(words));
        }
      },
    );
  }

  String _removeCommandWords(String value) {
    final normalized = _normalize(value);

    final ignoredWords = widget.isArabic
        ? {
            'افتح',
            'فتح',
            'روح',
            'اذهب',
            'انتقل',
            'اعرض',
            'شاشه',
            'صفحه',
            'لي',
            'لو',
            'سمحت',
            'ابي',
            'ابغى',
            'اريد',
          }
        : {
            'open',
            'go',
            'show',
            'take',
            'navigate',
            'page',
            'screen',
            'please',
            'me',
            'to',
          };

    return normalized
        .split(' ')
        .where((word) => word.isNotEmpty && !ignoredWords.contains(word))
        .join(' ');
  }

  int _keywordMatchScore(String command, String keyword) {
    final normalizedCommand = _removeCommandWords(command);

    final normalizedKeyword = _removeCommandWords(keyword);

    if (normalizedCommand.isEmpty || normalizedKeyword.isEmpty) {
      return -1;
    }

    // Exact phrase is always strongest.
    if (normalizedCommand == normalizedKeyword) {
      return 10000 + normalizedKeyword.length;
    }

    // Full keyword appears in command.
    if (normalizedCommand.contains(normalizedKeyword)) {
      return 7000 + normalizedKeyword.length;
    }

    final commandTokens = normalizedCommand
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toSet();

    final keywordTokens = normalizedKeyword
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toSet();

    // Single-word keywords must match a full token.
    if (keywordTokens.length == 1) {
      return commandTokens.contains(keywordTokens.first)
          ? 5000 + normalizedKeyword.length
          : -1;
    }

    final matchedTokens = keywordTokens.where(commandTokens.contains).length;

    final coverage = matchedTokens / keywordTokens.length;

    if (coverage == 1) {
      return 4000 + normalizedKeyword.length;
    }

    if (coverage >= .75) {
      return 2000 + matchedTokens * 100;
    }

    return -1;
  }

  Future<void> _processCommand(String command) async {
    if (_commandHandled || _closing) return;

    final normalized = _normalize(command);

    debugPrint('[Voice] raw="$command"');

    debugPrint('[Voice] normalized="$normalized"');

    if (normalized.isEmpty) {
      await _handleUnknownCommand();
      return;
    }

    final service = _findMatchingService(command);

    if (service != null) {
      final wantsApplication = _containsApplyIntent(normalized);

      if (wantsApplication && service.applyArguments != null) {
        await _openNamedRoute(
          routeName: 'service-apply',
          extra: service.applyArguments,
          message:
              Translations.get(
                'voice.startingService',
                widget.isArabic ? 'ar' : 'en',
              ).replaceAll(
                '{name}',
                widget.isArabic ? service.arabicName : service.englishName,
              ),
        );
      } else {
        await _openNamedRoute(
          routeName: 'service-detail',
          extra: {'service': service.service},
          message:
              Translations.get(
                'voice.openingService',
                widget.isArabic ? 'ar' : 'en',
              ).replaceAll(
                '{name}',
                widget.isArabic ? service.arabicName : service.englishName,
              ),
        );
      }

      return;
    }

    final route = _findMatchingRoute(command);

    if (route != null) {
      await _openPath(
        route.route,
        widget.isArabic ? route.arabicResponse : route.englishResponse,
      );

      return;
    }

    await _handleUnknownCommand();
  }

  VoiceRouteCommand? _findMatchingRoute(String command) {
    VoiceRouteCommand? bestMatch;
    var bestScore = -1;

    debugPrint(
      '[Voice] route search raw="$command" '
      'clean="${_removeCommandWords(command)}"',
    );

    for (final route in widget.routeCommands) {
      final keywords = widget.isArabic
          ? route.arabicKeywords
          : route.englishKeywords;

      for (final keyword in keywords) {
        final score = _keywordMatchScore(command, keyword);

        if (score < 0) continue;

        debugPrint(
          '[Voice] candidate=${route.id} '
          'keyword="$keyword" score=$score',
        );

        if (score > bestScore) {
          bestScore = score;
          bestMatch = route;
        }
      }
    }

    debugPrint(
      bestMatch == null
          ? '[Voice] no route matched'
          : '[Voice] selected=${bestMatch.id} '
                'path=${bestMatch.route} '
                'score=$bestScore',
    );

    return bestMatch;
  }

  VoiceServiceCommand? _findMatchingService(String command) {
    VoiceServiceCommand? bestMatch;
    var bestScore = -1;

    for (final service in widget.services) {
      for (final name in [service.arabicName, service.englishName]) {
        if (name.trim().isEmpty) continue;

        final score = _keywordMatchScore(command, name);

        if (score > bestScore) {
          bestScore = score;
          bestMatch = service;
        }
      }
    }

    if (bestMatch != null) {
      debugPrint(
        '[Voice] selected service='
        '${widget.isArabic ? bestMatch.arabicName : bestMatch.englishName} '
        'score=$bestScore',
      );
    }

    return bestMatch;
  }

  bool _containsApplyIntent(String command) {
    final keywords = widget.isArabic
        ? ['تقديم', 'قدم', 'ابدأ', 'بدء', 'اطلب']
        : ['apply', 'start', 'submit', 'request'];

    return keywords.any((keyword) => command.contains(_normalize(keyword)));
  }

  String _normalize(String value) {
    var normalized = value.toLowerCase().trim();

    // Single backslashes are required in raw
    // regular-expression strings.
    normalized = normalized.replaceAll(
      RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'),
      '',
    );

    normalized = normalized
        .replaceAll('ـ', '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ک', 'ك')
        .replaceAll('گ', 'ك')
        .replaceAll('ی', 'ي')
        .replaceAll(RegExp(r'[^\w\u0600-\u06FF\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return normalized;
  }

  bool _matchesKeyword(String command, String keyword) {
    final normalizedCommand = _normalize(command);

    final normalizedKeyword = _normalize(keyword);

    if (normalizedCommand.isEmpty || normalizedKeyword.isEmpty) {
      return false;
    }

    if (normalizedCommand.contains(normalizedKeyword) ||
        normalizedKeyword.contains(normalizedCommand)) {
      return true;
    }

    final commandTokens = normalizedCommand
        .split(' ')
        .where((token) => token.isNotEmpty)
        .toSet();

    final keywordTokens = normalizedKeyword
        .split(' ')
        .where((token) => token.isNotEmpty)
        .toSet();

    return keywordTokens.every(commandTokens.contains);
  }

  Future<void> _openPath(String route, String message) async {
    if (_commandHandled || _closing) return;

    _commandHandled = true;
    _autoCloseTimer?.cancel();

    final router = GoRouter.of(widget.parentContext);

    await _speech.stop();
    await _tts.speak(message);

    if (!mounted) return;

    _closing = true;

    Navigator.of(context, rootNavigator: true).pop();

    await Future<void>.delayed(const Duration(milliseconds: 200));

    router.go(route);
  }

  Future<void> _openNamedRoute({
    required String routeName,
    required Object? extra,
    required String message,
  }) async {
    if (_commandHandled || _closing) return;

    _commandHandled = true;
    _autoCloseTimer?.cancel();

    final router = GoRouter.of(widget.parentContext);

    await _speech.stop();
    await _tts.speak(message);

    if (!mounted) return;

    _closing = true;

    Navigator.of(context, rootNavigator: true).pop();

    await Future<void>.delayed(const Duration(milliseconds: 200));

    router.pushNamed(routeName, extra: extra);
  }

  void _startAutoCloseTimer() {
    _autoCloseTimer?.cancel();

    _autoCloseTimer = Timer(const Duration(seconds: 8), () {
      if (mounted && !_commandHandled && !_closing) {
        _close();
      }
    });
  }

  void _resetAutoCloseTimer() {
    _startAutoCloseTimer();
  }

  Future<void> _close() async {
    if (_closing) return;

    _closing = true;
    _autoCloseTimer?.cancel();

    await _speech.stop();

    if (!mounted) return;

    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  void dispose() {
    _autoCloseTimer?.cancel();
    _speech.stop();
    _tts.stop();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final listeningColor = scheme.primary;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Semantics(
        container: true,
        label: Translations.get(
          'voice.assistant',
          widget.isArabic ? 'ar' : 'en',
        ),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .25),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _pulseController,
                child: Semantics(
                  button: true,
                  label: Translations.get(
                    _isListening
                        ? 'voice.stopListening'
                        : 'voice.startListening',
                    widget.isArabic ? 'ar' : 'en',
                  ),
                  child: Material(
                    color: listeningColor,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _isListening ? _close : startListening,
                      child: SizedBox(
                        width: 88,
                        height: 88,
                        child: Icon(
                          _isListening
                              ? Icons.mic_rounded
                              : Icons.mic_none_rounded,
                          size: 40,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                Translations.get(
                  _isListening ? 'voice.listening' : 'voice.assistant',
                  widget.isArabic ? 'ar' : 'en',
                ),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _statusMessage ??
                    (_lastWords.isEmpty
                        ? Translations.get(
                            'voice.sayPage',
                            widget.isArabic ? 'ar' : 'en',
                          )
                        : _lastWords),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant, height: 1.4),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _close,
                icon: const Icon(Icons.close_rounded),
                label: Text(
                  Translations.get(
                    'common.close',
                    widget.isArabic ? 'ar' : 'en',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
