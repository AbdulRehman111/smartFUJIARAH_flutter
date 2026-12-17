import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/myland/land_reservation_provider.dart';
import 'package:smartfujairah/providers/login_status_provider.dart';
import 'package:smartfujairah/widgets/executive_sliver_header.dart';
import 'package:smartfujairah/widgets/myland/land_reservation_widgets.dart';

const _govNavy = Color(0xFF0C2340);

class LandReservationScreen extends ConsumerStatefulWidget {
  const LandReservationScreen({super.key});

  @override
  ConsumerState<LandReservationScreen> createState() =>
      _LandReservationScreenState();
}

class _LandReservationScreenState extends ConsumerState<LandReservationScreen>
    with TickerProviderStateMixin {
  final TextEditingController _codeController = TextEditingController();
  late AnimationController _controller;
  late AnimationController _pulseController;
  late FocusNode _focusNode;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (_hasFocus != _focusNode.hasFocus) {
        setState(() => _hasFocus = _focusNode.hasFocus);
      }
    });
    _codeController.addListener(() => setState(() {}));

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Future<void> _runLoginCheck() async {
    final u = await UserPreferences.getUser();
    if (!mounted || u == null) return;
    await ref
        .read(loginStatusProvider.notifier)
        .checkLoginStatus(u.encryptedUserID, context, ref: ref);
  }

  Future<void> _initialize() async {
    final u = await UserPreferences.getUser();
    if (!mounted || u == null) return;
    ref
        .read(loginStatusProvider.notifier)
        .checkLoginStatus(u.encryptedUserID, context, ref: ref);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    _pulseController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _searchReservation() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;
    HapticFeedback.lightImpact();
    await _runLoginCheck();
    if (!mounted) return;
    ref
        .read(landReservationProvider.notifier)
        .getReservationFromApi(code, context, false);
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

    final scaffoldBg = isDark
        ? const Color(0xFF0A0F1E)
        : const Color(0xFFF4F6FA);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: scaffoldBg,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            ExecutiveSliverHeader(
              title: t.t('landReservation.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('landReservation.category'),
              icon: Icons.landscape_rounded,
              isArabic: isArabic,
              bottomWaveColor: scaffoldBg,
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
                    const SizedBox(height: 14),
                    _buildFamilyCheckboxCard(
                      reservationState,
                      ref,
                      scheme,
                      isDark,
                      isArabic,
                      t,
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),

            // ── Loading state
            if (reservationState.isLoadingReservation &&
                reservationState.userPlots.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildLoadingState(t, scheme, isDark),
              )
            // ── Empty state
            else if (reservationState.userPlots.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(t, scheme, isDark),
              )
            // ── Plot list
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kGradMiddle.withValues(
                            alpha: isDark ? .12 : .08,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.history_rounded,
                          color: kGradMiddle,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t.t('landReservation.history'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : _govNavy,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kGradMiddle.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: kGradMiddle.withValues(alpha: .2),
                          ),
                        ),
                        child: Text(
                          '${reservationState.userPlots.length}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: kGradMiddle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((ctx, i) {
                    final plot = reservationState.userPlots[i];
                    return _FadeInItem(
                      delay: i * 60,
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: i < reservationState.userPlots.length - 1
                              ? 10
                              : 0,
                        ),
                        child: buildPlotCard(
                          plot,
                          (plot.status == "RESERVED")
                              ? Colors.orange
                              : Colors.green,
                          plot.status == "RESERVED",
                          (plot.coordinates).split(' ').first,
                          notifier,
                          isArabic,
                          context,
                          ref,
                          false,
                        ),
                      ),
                    );
                  }, childCount: reservationState.userPlots.length),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SEARCH CARD
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildSearchCard(
    bool isLoading,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final hasText = _codeController.text.isNotEmpty;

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
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: kGradMiddle.withValues(alpha: isDark ? .08 : .20),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
            if (!isDark)
              BoxShadow(
                color: kGradStart.withValues(alpha: .08),
                blurRadius: 30,
                spreadRadius: -4,
                offset: const Offset(0, 10),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .10),
                    ),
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
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.t('landReservation.searchHint'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .50),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ── Input field
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: .10)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _hasFocus
                      ? Colors.white.withValues(alpha: .7)
                      : Colors.white.withValues(alpha: isDark ? .12 : .25),
                  width: _hasFocus ? 2 : 1,
                ),
                boxShadow: [
                  if (_hasFocus)
                    BoxShadow(
                      color: Colors.white.withValues(alpha: .08),
                      blurRadius: 12,
                      spreadRadius: 0,
                    ),
                  if (!isDark)
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                ],
              ),
              child: TextField(
                focusNode: _focusNode,
                controller: _codeController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onSubmitted: (_) => _searchReservation(),
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 13,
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
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 14,
                  ),
                  prefixIcon: Container(
                    margin: const EdgeInsets.only(left: 10, right: 6),
                    child: Icon(
                      Icons.tag_rounded,
                      size: 18,
                      color: isDark
                          ? Colors.white.withValues(alpha: .40)
                          : Colors.black.withValues(alpha: .25),
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 0,
                    minHeight: 0,
                  ),
                  suffixIcon: hasText
                      ? Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => _codeController.clear(),
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: .10)
                                    : Colors.black.withValues(alpha: .05),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: 14,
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

            // ── Search button
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isLoading ? null : _searchReservation,
                borderRadius: BorderRadius.circular(14),
                splashColor: kGradMiddle.withValues(alpha: 0.15),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: hasText && !isLoading
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: hasText && !isLoading
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .10),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .04),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            strokeCap: StrokeCap.round,
                            color: kGradMiddle,
                          ),
                        )
                      else ...[
                        Icon(
                          Icons.search_rounded,
                          color: hasText
                              ? kGradMiddle
                              : kGradMiddle.withValues(alpha: 0.5),
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          t.t('landReservation.searchButton'),
                          style: TextStyle(
                            color: hasText
                                ? kGradMiddle
                                : kGradMiddle.withValues(alpha: 0.5),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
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

  // ══════════════════════════════════════════════════════════════════════════
  // FAMILY CHECKBOX CARD
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildFamilyCheckboxCard(
    LandReservationState state,
    WidgetRef ref,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    LanguageNotifier t,
  ) {
    return GestureDetector(
      onTap: () => ref.read(landReservationProvider.notifier).toggleFamily(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: state.showFamily
              ? scheme.primary.withValues(alpha: isDark ? 0.12 : 0.06)
              : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white),
          border: Border.all(
            color: state.showFamily
                ? scheme.primary.withValues(alpha: 0.5)
                : (isDark ? Colors.white12 : Colors.grey.shade200),
            width: state.showFamily ? 1.5 : 1,
          ),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: state.showFamily
                    ? scheme.primary.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Row(
          children: [
            /// ICON
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: state.showFamily
                    ? scheme.primary.withValues(alpha: 0.15)
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.family_restroom_rounded,
                size: 20,
                color: state.showFamily
                    ? scheme.primary
                    : (isDark ? Colors.grey[400] : Colors.grey[500]),
              ),
            ),

            const SizedBox(width: 12),

            /// TEXT
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('landReservation.familySearch'),
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t.t('landReservation.familySearchHint'),
                    style: TextStyle(
                      color: isDark ? Colors.grey[500] : Colors.grey[500],
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),

            /// TOGGLE SWITCH
            Transform.scale(
              scale: 0.85,
              child: Switch.adaptive(
                value: state.showFamily,
                activeColor: scheme.primary,
                onChanged: (_) =>
                    ref.read(landReservationProvider.notifier).toggleFamily(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // LOADING STATE
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLoadingState(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulseController,
              builder: (_, _) {
                final s = 1.0 + (_pulseController.value * 0.08);
                return Transform.scale(
                  scale: s,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [kGradStart, kGradMiddle, kGradEnd],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: kGradMiddle.withValues(
                            alpha: 0.18 + (_pulseController.value * 0.14),
                          ),
                          blurRadius: 24,
                          spreadRadius: 2,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(18),
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Text(
              t.t('landReservation.searching'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isDark ? scheme.onSurface : _govNavy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t.t('landReservation.pleaseWait'),
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? scheme.onSurfaceVariant
                    : const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildEmptyState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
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
                color: kGradMiddle.withValues(alpha: isDark ? .10 : .06),
                border: Border.all(
                  color: kGradMiddle.withValues(alpha: .12),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.landscape_rounded,
                size: 38,
                color: kGradMiddle.withValues(alpha: isDark ? .40 : .28),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('landReservation.noRecords'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: isDark ? scheme.onSurface : _govNavy,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                t.t('landReservation.noRecordsHint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? scheme.onSurfaceVariant
                      : const Color(0xFF94A3B8),
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: isDark ? .08 : .05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kGradMiddle.withValues(alpha: .10)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.arrow_upward_rounded,
                    size: 14,
                    color: kGradMiddle.withValues(alpha: .6),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    t.t('landReservation.enterCodeAbove'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: kGradMiddle.withValues(alpha: .6),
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

// ── Staggered Fade-In ───────────────────────────────────
class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});

  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        child: widget.child,
      ),
    );
  }
}
