import 'dart:convert';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class FaqScreen extends ConsumerStatefulWidget {
  const FaqScreen({super.key});

  @override
  ConsumerState<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends ConsumerState<FaqScreen> {
  List<Map<String, dynamic>> _faqs = [];
  bool _loading = true;
  String? _error;
  final Set<int> _expandedIds = {};

  bool get _isAr => ref.read(languageProvider).isRTL;

  @override
  void initState() {
    super.initState();
    _loadFaqs();
  }

  Future<void> _loadFaqs() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(minutes: 5),
        ),
      );
      await remoteConfig.fetchAndActivate();

      final faqsJson = remoteConfig.getString('faqs_list');
      if (faqsJson.isEmpty) {
        setState(() {
          _faqs = [];
          _loading = false;
        });
        return;
      }

      final decoded = jsonDecode(faqsJson);
      final List<dynamic> faqList = decoded is Map
          ? (decoded['faqs'] ?? [])
          : (decoded is List ? decoded : []);

      setState(() {
        _faqs = faqList.cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (e) {
      debugPrint('FAQ load error: $e');
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _toggleExpandAll() {
    setState(() {
      if (_expandedIds.length == _faqs.length) {
        _expandedIds.clear();
      } else {
        _expandedIds.clear();
        for (final faq in _faqs) {
          _expandedIds.add(faq['id'] ?? _faqs.indexOf(faq));
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(languageProvider.notifier);

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('faq.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('faq.category'),
              icon: Icons.quiz_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack: () => Navigator.pop(context),
            ),

            // Count bar
            if (!_loading && _error == null && _faqs.isNotEmpty)
              _buildCountBar(t, scheme, isDark),

            // Body
            Expanded(
              child: _loading
                  ? _buildLoading(t, scheme, isDark)
                  : _error != null
                  ? _buildError(t, scheme, isDark)
                  : _faqs.isEmpty
                  ? _buildEmpty(t, scheme, isDark)
                  : RefreshIndicator(
                      color: kGradMiddle,
                      onRefresh: _loadFaqs,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                        itemCount: _faqs.length,
                        itemBuilder: (context, index) {
                          final faq = _faqs[index];
                          final id = faq['id'] ?? index;
                          final question = _isAr
                              ? (faq['question_ar'] ?? faq['question_en'] ?? '')
                              : (faq['question_en'] ?? '');
                          final answer = _isAr
                              ? (faq['answer_ar'] ?? faq['answer_en'] ?? '')
                              : (faq['answer_en'] ?? '');
                          final isExpanded = _expandedIds.contains(id);

                          return _buildFaqItem(
                            id: id,
                            index: index + 1,
                            question: question,
                            answer: answer,
                            isExpanded: isExpanded,
                            scheme: scheme,
                            isDark: isDark,
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── COUNT BAR ────────────────────────────────────────────
  Widget _buildCountBar(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    final allExpanded = _expandedIds.length == _faqs.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.quiz_outlined,
              size: 16,
              color: kGradMiddle,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${_faqs.length} ${t.t('faq.questionsAvailable')}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: _toggleExpandAll,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    allExpanded
                        ? Icons.unfold_less_rounded
                        : Icons.unfold_more_rounded,
                    size: 14,
                    color: kGradMiddle,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    allExpanded ? t.t('faq.collapseAll') : t.t('faq.expandAll'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: kGradMiddle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── FAQ ITEM ─────────────────────────────────────────────
  Widget _buildFaqItem({
    required int id,
    required int index,
    required String question,
    required String answer,
    required bool isExpanded,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isExpanded
                ? kGradMiddle.withValues(alpha: isDark ? .4 : .3)
                : scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
            width: isExpanded ? 1.5 : 1,
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: isExpanded
                        ? kGradMiddle.withValues(alpha: .08)
                        : Colors.black.withValues(alpha: .03),
                    blurRadius: isExpanded ? 12 : 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          children: [
            // Question row
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedIds.remove(id);
                  } else {
                    _expandedIds.add(id);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: isExpanded
                            ? const LinearGradient(
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              )
                            : null,
                        color: isExpanded
                            ? null
                            : kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$index',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isExpanded ? Colors.white : kGradMiddle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          question,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isExpanded
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: isExpanded ? kGradMiddle : scheme.onSurface,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isExpanded
                                ? kGradMiddle.withValues(alpha: .15)
                                : scheme.surfaceContainerHighest.withValues(
                                    alpha: isDark ? .3 : .5,
                                  ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: isExpanded
                                ? kGradMiddle
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Answer section
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: _buildAnswerSection(answer, scheme, isDark),
              crossFadeState: isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 250),
            ),
          ],
        ),
      ),
    );
  }

  // ─── ANSWER SECTION ───────────────────────────────────────
  Widget _buildAnswerSection(String answer, ColorScheme scheme, bool isDark) {
    return Column(
      children: [
        Divider(
          height: 1,
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 3,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: _buildAnswerText(answer, scheme, isDark),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAnswerText(String answer, ColorScheme scheme, bool isDark) {
    final raw = answer.replaceAll('\\n', '\n');
    final lines = raw.split('\n');

    final widgets = <Widget>[];
    bool firstLine = true;

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      if (trimmed.startsWith('•')) {
        final bulletText = trimmed.substring(1).trim();
        final parts = bulletText.split(':');

        widgets.add(
          Padding(
            padding: EdgeInsets.only(top: firstLine ? 0 : 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: isDark ? .06 : .03),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: kGradMiddle,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: parts.length >= 2
                        ? RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: '${parts[0].trim()}: ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurface,
                                    height: 1.5,
                                  ),
                                ),
                                TextSpan(
                                  text: parts.sublist(1).join(':').trim(),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: scheme.onSurfaceVariant,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Text(
                            bulletText,
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        widgets.add(
          Padding(
            padding: EdgeInsets.only(top: firstLine ? 0 : 6),
            child: Text(
              trimmed,
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurfaceVariant,
                height: 1.6,
              ),
            ),
          ),
        );
      }
      firstLine = false;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  // ─── LOADING STATE ────────────────────────────────────────
  Widget _buildLoading(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              color: kGradMiddle,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.t('faq.loading'),
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ─── ERROR STATE ──────────────────────────────────────────
  Widget _buildError(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red.withValues(alpha: isDark ? .1 : .06),
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: Colors.red.shade400,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('faq.loadError'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                t.t('faq.loadErrorHint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _loadFaqs,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.t('faq.retry'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── EMPTY STATE ──────────────────────────────────────────
  Widget _buildEmpty(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGradMiddle.withValues(alpha: isDark ? .08 : .06),
              ),
              child: Icon(
                Icons.quiz_outlined,
                size: 40,
                color: kGradMiddle.withValues(alpha: .4),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('faq.noFaqs'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.t('faq.noFaqsHint'),
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
