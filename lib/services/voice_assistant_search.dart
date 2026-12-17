import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';

class VoiceAssistantSearch extends StatefulWidget {
  final bool isArabic;
  const VoiceAssistantSearch({super.key, this.isArabic = false});

  @override
  State<VoiceAssistantSearch> createState() => _VoiceAssistantSearchState();
}

class _VoiceAssistantSearchState extends State<VoiceAssistantSearch>
    with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  late AnimationController _pulseController;
  bool _isListening = false;
  bool _hasError = false;
  String _recognizedText = "";

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _startListening();
  }

  Future<void> _startListening() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == "done") {
          setState(() => _isListening = false);
          if (_recognizedText.trim().isNotEmpty) {
            Navigator.pop(context, _recognizedText.trim());
          }
        }
      },
      onError: (error) {
        debugPrint("Speech error: $error");
        setState(() {
          _isListening = false;
          _hasError = true;
        });
      },
    );

    if (available) {
      setState(() {
        _isListening = true;
        _hasError = false;
      });
      _speech.listen(
        localeId: widget.isArabic ? 'ar_AE' : 'en_US',
        onResult: (result) {
          setState(() {
            _recognizedText = result.recognizedWords;
          });
        },
      );
    } else {
      setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF141D30) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0C2340);
    final subtextColor = isDark
        ? Colors.white.withValues(alpha: 0.50)
        : const Color(0xFF64748B);

    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        margin: const EdgeInsets.only(top: 100),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.15)
                    : const Color(0xFFDDE3EC),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title
                  Text(
                    Translations.get(
                      _hasError
                          ? 'voice.unavailable'
                          : _isListening
                          ? 'voice.listeningSearch'
                          : 'voice.doneListening',
                      widget.isArabic ? 'ar' : 'en',
                    ),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Translations.get(
                      _hasError ? 'voice.micDenied' : 'voice.speakToSearch',
                      widget.isArabic ? 'ar' : 'en',
                    ),
                    style: TextStyle(fontSize: 13, color: subtextColor),
                  ),

                  const SizedBox(height: 32),

                  // Mic button with pulse animation
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (_, child) {
                      final scale = _isListening
                          ? 1.0 + (_pulseController.value * 0.12)
                          : 1.0;
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: GestureDetector(
                      onTap: () {
                        if (_hasError || !_isListening) {
                          setState(() {
                            _hasError = false;
                            _recognizedText = "";
                          });
                          _startListening();
                        } else {
                          _speech.stop();
                          setState(() => _isListening = false);
                        }
                      },
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: _hasError
                                ? [
                                    const Color(0xFFB91C1C),
                                    const Color(0xFFDC2626),
                                  ]
                                : _isListening
                                ? [kGradStart, kGradMiddle]
                                : [
                                    const Color(0xFF94A3B8),
                                    const Color(0xFFCBD5E1),
                                  ],
                          ),
                          boxShadow: [
                            if (_isListening)
                              BoxShadow(
                                color: kGradStart.withValues(alpha: 0.35),
                                blurRadius: 20,
                                offset: const Offset(0, 6),
                              ),
                          ],
                        ),
                        child: Icon(
                          _hasError
                              ? Icons.mic_off_rounded
                              : _isListening
                              ? Icons.mic_rounded
                              : Icons.mic_none_rounded,
                          size: 36,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Recognized text display
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 56),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0A0F1E)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _recognizedText.isNotEmpty
                            ? kGradStart.withValues(alpha: 0.25)
                            : (isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : const Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: Text(
                      _recognizedText.isEmpty
                          ? Translations.get(
                              'voice.saySomething',
                              widget.isArabic ? 'ar' : 'en',
                            )
                          : _recognizedText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: _recognizedText.isEmpty ? 14 : 16,
                        fontWeight: _recognizedText.isEmpty
                            ? FontWeight.w400
                            : FontWeight.w600,
                        color: _recognizedText.isEmpty
                            ? subtextColor
                            : textColor,
                        height: 1.4,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Action buttons
                  Row(
                    children: [
                      // Cancel button
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context, null),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: subtextColor,
                              side: BorderSide(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : const Color(0xFFDDE3EC),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              Translations.get(
                                'common.cancel',
                                widget.isArabic ? 'ar' : 'en',
                              ),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Use text button
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 50,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: _recognizedText.trim().isEmpty
                                    ? [
                                        kGradStart.withValues(alpha: 0.4),
                                        kGradMiddle.withValues(alpha: 0.4),
                                      ]
                                    : [kGradStart, kGradMiddle],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: _recognizedText.trim().isNotEmpty
                                  ? [
                                      BoxShadow(
                                        color: kGradStart.withValues(
                                          alpha: 0.30,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: ElevatedButton.icon(
                              onPressed: _recognizedText.trim().isEmpty
                                  ? null
                                  : () => Navigator.pop(
                                      context,
                                      _recognizedText.trim(),
                                    ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: Colors.transparent,
                                disabledForegroundColor: Colors.white
                                    .withValues(alpha: 0.6),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.search_rounded, size: 18),
                              label: Text(
                                Translations.get(
                                  'common.search',
                                  widget.isArabic ? 'ar' : 'en',
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Retry hint
                  if (!_isListening && !_hasError && _recognizedText.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: GestureDetector(
                        onTap: _startListening,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.refresh_rounded,
                              size: 16,
                              color: isDark ? kGradMiddle : kGradStart,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              Translations.get(
                                'voice.tryAgain',
                                widget.isArabic ? 'ar' : 'en',
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark ? kGradMiddle : kGradStart,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
