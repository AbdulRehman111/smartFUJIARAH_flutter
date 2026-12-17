import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/myland/land_reservation_provider.dart';
import 'package:smartfujairah/widgets/executive_sliver_header.dart';
import 'package:smartfujairah/widgets/myland/land_reservation_widgets.dart';

class LandReservationSimulator extends ConsumerStatefulWidget {
  const LandReservationSimulator({super.key});

  @override
  ConsumerState<LandReservationSimulator> createState() =>
      _LandReservationSimulatorState();
}

class _LandReservationSimulatorState
    extends ConsumerState<LandReservationSimulator>
    with SingleTickerProviderStateMixin {
  final TextEditingController _codeController = TextEditingController();
  late AnimationController _controller;
  late FocusNode _focusNode;
  final bool _hasFocus = false;

  @override
  void initState() {
    _focusNode = FocusNode();
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _searchReservation() {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    ref
        .read(landReservationProvider.notifier)
        .getReservationFromApi(code, context, true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final languageState = ref.watch(languageProvider);
    final t = ref.read(languageProvider.notifier);
    final reservationState = ref.watch(landReservationProvider);
    final notifier = ref.read(landReservationProvider.notifier);
    final isArabic = languageState.isRTL;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: scheme.surface,
        body: CustomScrollView(
          slivers: [
            ExecutiveSliverHeader(
              title: t.t('landReservation.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('_landSimulator'),
              icon: Icons.landscape_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  children: [
                    _buildSearchCard(
                      reservationState.isLoadingReservation,
                      t,
                      scheme,
                      isDark,
                    ),
                    const SizedBox(height: 12),
                    buildFamilyCheckbox(reservationState, ref, context),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyState(t, scheme),
            ),
          ],
        ),
      ),
    );
  }

  // ── Search Card ──
  Widget _buildSearchCard(
    bool isLoading,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return ScaleTransition(
      scale: Tween<double>(
        begin: 0.96,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOut)).animate(_controller),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [kGradStart, kGradMiddle, kGradEnd],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: .15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title row
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.confirmation_number_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.t('landReservation.searchTitle'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          t.t('landReservation.searchHint'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .55),
                            fontSize: 10,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Full-width input field
            Container(
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: .10)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _hasFocus
                      ? Colors.white.withValues(alpha: .6)
                      : Colors.white.withValues(alpha: isDark ? .12 : .25),
                  width: _hasFocus ? 1.5 : 1,
                ),
                boxShadow: !isDark
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .04),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [],
              ),
              child: TextField(
                focusNode: _focusNode,
                controller: _codeController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                ),
                cursorColor: isDark ? Colors.white : kGradMiddle,
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: t.t('landReservation.enterCode'),
                  hintStyle: TextStyle(
                    color: isDark
                        ? Colors.white.withValues(alpha: .30)
                        : Colors.black.withValues(alpha: .30),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 16,
                  ),
                  prefixIcon: Container(
                    margin: const EdgeInsets.only(left: 12, right: 8),
                    child: Icon(
                      Icons.tag_rounded,
                      size: 22,
                      color: isDark
                          ? Colors.white.withValues(alpha: .40)
                          : Colors.black.withValues(alpha: .25),
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 0,
                    minHeight: 0,
                  ),
                  suffixIcon: _codeController.text.isNotEmpty
                      ? Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => _codeController.clear(),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: .10)
                                    : Colors.black.withValues(alpha: .05),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: isDark ? Colors.white54 : Colors.black38,
                              ),
                            ),
                          ),
                        )
                      : null,
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: 0,
                    minHeight: 0,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Full-width search button
            GestureDetector(
              onTap: isLoading ? null : _searchReservation,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: kGradMiddle,
                        ),
                      )
                    else ...[
                      const Icon(
                        Icons.search_rounded,
                        color: kGradMiddle,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.t('landReservation.searchButton'),
                        style: const TextStyle(
                          color: kGradMiddle,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty State ──
  Widget _buildEmptyState(LanguageNotifier t, ColorScheme scheme) {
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
                color: kGradMiddle.withValues(alpha: .08),
              ),
              child: const Icon(
                Icons.landscape_rounded,
                size: 40,
                color: kGradMiddle,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('landReservation.noRecords'),
              textAlign: TextAlign.center,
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
                t.t('landReservation.noRecordsHint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
