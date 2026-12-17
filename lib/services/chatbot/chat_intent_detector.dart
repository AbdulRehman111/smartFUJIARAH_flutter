enum ChatIntentType { general, possibleTracking }

class ChatIntentResult {
  final ChatIntentType type;
  final String? referenceNumber;
  final int confidence;

  const ChatIntentResult({
    required this.type,
    this.referenceNumber,
    this.confidence = 0,
  });

  bool get mayBeTracking => type == ChatIntentType.possibleTracking;
}

class ChatIntentDetector {
  const ChatIntentDetector();

  ChatIntentResult detect(String input) {
    final text = input.trim();

    if (text.isEmpty) {
      return const ChatIntentResult(type: ChatIntentType.general);
    }

    final normalized = text.toLowerCase();
    final reference = extractReference(text);

    var score = 0;

    final strongTrackingWords = <String>[
      'track',
      'tracking',
      'trak',
      'trck',
      'status',
      'follow up',
      'follow-up',
      'progress',
      'تتبع',
      'متابعة',
      'تابع',
      'حالة',
      'استعلام',
      'تحقق',
      'وين وصل',
      'اين وصل',
      'أين وصل',
    ];

    final requestWords = <String>[
      'request',
      'requests',
      'req',
      'reference',
      'ref',
      'application',
      'transaction',
      'case',
      'ticket',
      'طلب',
      'الطلب',
      'طلبات',
      'معاملة',
      'المعاملة',
      'مرجع',
      'المرجع',
    ];

    for (final word in strongTrackingWords) {
      if (normalized.contains(word)) {
        score += 2;
        break;
      }
    }

    for (final word in requestWords) {
      if (normalized.contains(word)) {
        score += 1;
        break;
      }
    }

    if (reference != null) {
      score += 1;
    }

    // A single relevant word is enough to ask for confirmation.
    if (score >= 1) {
      return ChatIntentResult(
        type: ChatIntentType.possibleTracking,
        referenceNumber: reference,
        confidence: score,
      );
    }

    return const ChatIntentResult(type: ChatIntentType.general);
  }

  String? extractReference(String text) {
    final labelledPatterns = <RegExp>[
      RegExp(
        r'(?:reference|ref|request|req|application|transaction|case|ticket)'
        r'(?:\s*(?:number|no|id))?'
        r'\s*[:#\-]?\s*'
        r'([a-zA-Z0-9][a-zA-Z0-9_/\-]{2,49})',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:رقم\s*(?:الطلب|المعاملة|المرجع)|'
        r'الرقم\s*المرجعي|مرجع|طلب)'
        r'\s*[:#\-]?\s*'
        r'([a-zA-Z0-9][a-zA-Z0-9_/\-]{2,49})',
        caseSensitive: false,
      ),
    ];

    for (final pattern in labelledPatterns) {
      final match = pattern.firstMatch(text);
      final value = match?.group(1)?.trim();

      if (value != null && value.isNotEmpty && !_isIgnoredWord(value)) {
        return value;
      }
    }

    // Standalone numeric references.
    final numericMatch = RegExp(r'\b(\d{3,30})\b').firstMatch(text);

    return numericMatch?.group(1);
  }

  bool _isIgnoredWord(String value) {
    return const {
      'request',
      'reference',
      'application',
      'transaction',
      'number',
      'status',
      'track',
      'tracking',
      'service',
    }.contains(value.toLowerCase());
  }
}
