import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:animate_do/animate_do.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class FoodSafetyInfoScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const FoodSafetyInfoScreen({super.key, this.onBack});

  @override
  ConsumerState<FoodSafetyInfoScreen> createState() =>
      _FoodSafetyInfoScreenState();
}

class _FoodSafetyInfoScreenState extends ConsumerState<FoodSafetyInfoScreen>
{
  int? _expandedIndex;
  late final languageNotifier = ref.watch(languageProvider.notifier);

  String _translate(String key) {
    const mapped = {
      '_savingFood': 'food.savingFood',
      'savingFoodInfoMsg1': 'food.savingFoodInfoMsg1',
      'savingFoodInfoMsg2': 'food.savingFoodInfoMsg2',
      'healthInstruction': 'food.healthInstruction',
      'foodInfoHeading': 'food.infoHeading',
      'foodMsg_1': 'food.msg1',
      'foodMsg_2': 'food.msg2',
      'foodMsg_3': 'food.msg3',
      'foodMsg_4': 'food.msg4',
      'foodMsg_5': 'food.msg5',
      'foodMsg_6': 'food.msg6',
    };
    return languageNotifier.t(mapped[key] ?? key);
  }

  @override
  Widget build(BuildContext context) {
    final languageNotifier = ref.read(languageProvider.notifier);
    final languageState = ref.watch(languageProvider);
    final isArabic = languageState.isRTL;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [headerDark, headerPrimary, headerSecondary],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildModernHeader(languageNotifier, isArabic),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: ThinkGreenScreenColors.pageSurface(context),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(25),
                        topRight: Radius.circular(25),
                      ),
                    ),
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(14),
                      children: [
                        _buildAccordionCard(
                          index: 0,
                          icon: 'img/foodsafety.png',
                          iconWidget: Icons.restaurant_menu,
                          title: _translate('_savingFood'),
                          color: const Color(0xFF10B981),
                          isArabic: isArabic,
                          content: _buildSavingFoodContent(isArabic),
                        ),
                        const SizedBox(height: 14),
                        _buildAccordionCard(
                          index: 1,
                          icon: 'img/healthSafety.png',
                          iconWidget: Icons.health_and_safety,
                          title: _translate('healthInstruction'),
                          color: const Color(0xFFEF4444),
                          isArabic: isArabic,
                          content: _buildHealthInstructionContent(isArabic),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernHeader(LanguageNotifier languageNotifier, bool isArabic) {
    return ExecutiveHeader(
      title: languageNotifier.t('food.safetyInfo'),
      subtitle: languageNotifier.t('food.guidelines'),
      category: languageNotifier.t('thinkgreen.title'),
      icon: Icons.health_and_safety_rounded,
      isArabic: isArabic,
      useSafeArea: false,
      bottomWaveColor: Theme.of(context).colorScheme.surface,
      onBack: widget.onBack ?? () => Navigator.pop(context),
    );
  }

  Widget _buildAccordionCard({
    required int index,
    required String icon,
    required IconData iconWidget,
    required String title,
    required Color color,
    required bool isArabic,
    required Widget content,
  }) {
    final isExpanded = _expandedIndex == index;

    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: Duration(milliseconds: 100 + (index * 100)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 0),
        decoration: BoxDecoration(
          color: ThinkGreenScreenColors.cardSurface(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isExpanded ? color : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isExpanded
                  ? color.withValues(alpha: 0.2)
                  : Colors.black.withValues(alpha: 0.08),
              blurRadius: isExpanded ? 25 : 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  setState(() {
                    _expandedIndex = isExpanded ? null : index;
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      // Icon
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [color, color.withValues(alpha: 0.8)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(iconWidget, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 14),

                      // Title
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: isExpanded
                                ? color
                                : ThinkGreenScreenColors.primaryText(context),
                            height: 1.3,
                          ),
                        ),
                      ),

                      // Chevron
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isExpanded
                                ? color.withValues(alpha: 0.1)
                                : ThinkGreenScreenColors.inputSurface(context),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.keyboard_arrow_down,
                            color: isExpanded
                                ? color
                                : ThinkGreenScreenColors.secondaryText(
                                    context,
                                  ),
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Content
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            color.withValues(alpha: 0.1),
                            color.withValues(alpha: 0.5),
                            color.withValues(alpha: 0.1),
                          ],
                        ),
                      ),
                    ),
                    content,
                  ],
                ),
              ),
              crossFadeState: isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 300),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavingFoodContent(bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoMessage(
          _translate('savingFoodInfoMsg1'),
          const Color(0xFF10B981),
        ),
        const SizedBox(height: 14),
        Container(
          height: 1,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF10B981).withValues(alpha: 0.1),
                const Color(0xFF10B981).withValues(alpha: 0.3),
                const Color(0xFF10B981).withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _buildInfoMessage(
          _translate('savingFoodInfoMsg2'),
          const Color(0xFF10B981),
        ),
      ],
    );
  }

  Widget _buildHealthInstructionContent(bool isArabic) {
    final healthMessages = [
      'foodMsg_1',
      'foodMsg_2',
      'foodMsg_3',
      'foodMsg_4',
      'foodMsg_5',
      'foodMsg_6',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Heading
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [headerDark, headerPrimary, headerSecondary],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _translate('foodInfoHeading'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Numbered list
        ...healthMessages.asMap().entries.map((entry) {
          final index = entry.key;
          final key = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildNumberedListItem(
              number: index + 1,
              text: _translate(key),
              color: const Color(0xFFEF4444),
              isArabic: isArabic,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildInfoMessage(String message, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ThinkGreenScreenColors.primaryText(context),
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberedListItem({
    required int number,
    required String text,
    required Color color,
    required bool isArabic,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withValues(alpha: 0.8)],
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ThinkGreenScreenColors.primaryText(context),
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
