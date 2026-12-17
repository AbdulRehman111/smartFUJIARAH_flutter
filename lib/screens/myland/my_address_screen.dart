import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/wallet/my_address_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/myland/land_plot_card.dart';
import 'package:smartfujairah/core/helper/location_helper.dart';
import 'package:smartfujairah/providers/language_provider.dart';

const _navy = Color(0xFF0C2340);

class MyAddressScreen extends ConsumerStatefulWidget {
  const MyAddressScreen({super.key});

  @override
  ConsumerState<MyAddressScreen> createState() => _MyAddressScreenState();
}

class _MyAddressScreenState extends ConsumerState<MyAddressScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _plotNumberController = TextEditingController();
  final GlobalKey _resultKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    Future.microtask(() async {
      final notifier = ref.read(myAddressProvider.notifier);
      final lang = ref.read(languageProvider);
      notifier.resetDropdown();
      await Future.delayed(const Duration(milliseconds: 10));
      if (!mounted) return;
      notifier.fetchAreas(lang.languageCode);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _plotNumberController.dispose();
    super.dispose();
  }

  void _scrollToResult() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _resultKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _handleSearch() async {
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    final state = ref.read(myAddressProvider);
    final notifier = ref.read(myAddressProvider.notifier);
    final lang = ref.read(languageProvider);
    final t = ref.read(languageProvider.notifier);

    if (state.selectedArea == null ||
        state.selectedBlock == null ||
        _plotNumberController.text.trim().isEmpty) {
      _showSnack(t.t('myAddress.fillAllFields'), isError: true);
      return;
    }

    await notifier.searchPlot(
      lang: lang.languageCode,
      area: state.selectedArea!,
      block: state.selectedBlock!,
      plotNo: _plotNumberController.text.trim(),
    );
    if (!mounted) return;
    if (ref.read(myAddressProvider).searchResult == null) {
      _showSnack(t.t('myAddress.noResults'), isError: true);
    }
    _scrollToResult();
  }

  Future<void> _handleWhereAmI(BuildContext context) async {
    HapticFeedback.lightImpact();
    final notifier = ref.read(myAddressProvider.notifier);
    final lang = ref.read(languageProvider);
    final t = ref.read(languageProvider.notifier);

    try {
      final pos = await LocationHelper.getCurrentPosition();
      if (pos == null) return;

      final result = await notifier.detectWhereAmI(
        latitude: pos.latitude,
        longitude: pos.longitude,
        lang: lang.languageCode,
      );

      if (result == null || result["kmlUrl"] == null) {
        _showSnack(t.t('myAddress.noLocationFound'));
        return;
      }

      if (!context.mounted) return;

      context.push(
        '/more/where-am-i',
        extra: {
          'lat': result["lat"],
          'lng': result["lng"],
          'kmlUrl': result["kmlUrl"],
        },
      );
    } catch (e) {
      _showSnack(t.t('myAddress.locationFailed'), isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (isError)
              const Padding(
                padding: EdgeInsets.only(right: 10),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? const Color(0xFFDC2626) : null,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myAddressProvider);
    final lang = ref.watch(languageProvider);
    final t = ref.read(languageProvider.notifier);
    final isArabic = lang.isRTL;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final scaffoldBg = isDark
        ? const Color(0xFF0A0F1E)
        : const Color(0xFFF4F6FA);

    ref.listen<MyAddressState>(myAddressProvider, (prev, next) {
      if (prev?.searchResult != next.searchResult &&
          next.searchResult != null) {
        _scrollToResult();
      }
    });

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scaffoldBg,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('myAddress.title'),
              subtitle: t.t('myAddress.subtitle'),
              category: t.t('myAddress.category'),
              icon: Icons.maps_home_work_outlined,
              isArabic: isArabic,
              bottomWaveColor: scaffoldBg,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            ),
            _buildTabBar(t, scheme, isDark),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  SingleChildScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    child: _buildSearch(state, lang, t, scheme, isDark),
                  ),
                  _buildWhereAmI(state, lang, t, scheme, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TAB BAR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildTabBar(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : scheme.surfaceContainerHighest.withValues(alpha: .45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(11),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? .15 : .06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: scheme.onSurface,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        dividerColor: Colors.transparent,
        tabs: [
          Tab(
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.search_rounded, size: 15),
                const SizedBox(width: 6),
                Text(t.t('common.search')),
              ],
            ),
          ),
          Tab(
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.my_location_rounded, size: 15),
                const SizedBox(width: 6),
                Text(t.t('myAddress.WhereAmI')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // WHERE AM I TAB
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildWhereAmI(
    MyAddressState state,
    dynamic lang,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    const accent = Color(0xFF43D6AE);
    final cardColor = isDark ? const Color(0xFF111C2D) : scheme.surface;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF102B4B),
                  Color(0xFF0B5262),
                  Color(0xFF087E78),
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0B5262).withValues(alpha: .24),
                  blurRadius: 26,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -70,
                  right: -45,
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .07),
                        width: 28,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 24,
                  right: 28,
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: .07),
                    ),
                    child: const Icon(
                      Icons.near_me_rounded,
                      color: Colors.white,
                      size: 47,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .14),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              t.t('myAddress.category'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: .4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 92),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 230),
                        child: Text(
                          t.t('myAddress.WhereAmI'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            height: 1.08,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 275),
                        child: Text(
                          t.t('myAddress.whereAmIDesc'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .76),
                            fontSize: 12,
                            height: 1.55,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: state.isDetectingLocation
                              ? null
                              : () => _handleWhereAmI(context),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF0B5262),
                            disabledBackgroundColor: Colors.white70,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17),
                            ),
                          ),
                          icon: state.isDetectingLocation
                              ? const SizedBox.square(
                                  dimension: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF0B5262),
                                  ),
                                )
                              : const Icon(Icons.my_location_rounded, size: 19),
                          label: Text(
                            state.isDetectingLocation
                                ? t.t('myAddress.detectingLocation')
                                : t.t('myAddress.getMyLocation'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: .07)
                    : scheme.outlineVariant.withValues(alpha: .35),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? .12 : .045),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('myAddress.searchDetails'),
                  style: TextStyle(
                    color: isDark ? scheme.onSurface : _navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _featureRow(
                  Icons.gps_fixed_rounded,
                  t.t('myAddress.gpsFeature'),
                  scheme,
                  isDark,
                ),
                const SizedBox(height: 8),
                _featureRow(
                  Icons.map_outlined,
                  t.t('myAddress.mapFeature'),
                  scheme,
                  isDark,
                ),
                const SizedBox(height: 8),
                _featureRow(
                  Icons.layers_outlined,
                  t.t('myAddress.areaFeature'),
                  scheme,
                  isDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureRow(
    IconData icon,
    String text,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: const Color(0xFF16A34A).withValues(alpha: .10),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 13, color: const Color(0xFF16A34A)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BOTTOM SHEET PICKER
  // ══════════════════════════════════════════════════════════════════════════
  void _showBottomSheetPicker({
    required String title,
    required IconData icon,
    required List<Map<String, String>> items,
    required String? selectedValue,
    required Function(String?) onChanged,
    required ColorScheme scheme,
    required bool isArabic,
    required bool isDark,
    required LanguageNotifier t,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered = items.where((item) {
              if (query.isEmpty) return true;
              return (item['label'] ?? '').toLowerCase().contains(
                query.toLowerCase(),
              );
            }).toList();

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.6,
              ),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  /// Handle
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  /// Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: headerPrimary.withValues(alpha: .10),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(icon, size: 16, color: headerPrimary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                '${items.length} ${t.t('myAddress.options')}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => Navigator.pop(ctx),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// Search
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: TextField(
                      autofocus: false,
                      onChanged: (val) => setSheetState(() => query = val),
                      textDirection: isArabic
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: TextStyle(fontSize: 13, color: scheme.onSurface),
                      decoration: InputDecoration(
                        hintText: t.t('common.search'),
                        hintStyle: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : scheme.surfaceContainerHighest.withValues(
                                alpha: .4,
                              ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: headerPrimary.withValues(alpha: .4),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : scheme.outlineVariant.withValues(alpha: .4),
                  ),

                  /// List
                  Flexible(
                    child: filtered.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 36),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.search_off_rounded,
                                  size: 36,
                                  color: scheme.outlineVariant,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  t.t('myAddress.noResults'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final item = filtered[i];
                              final isSelected = item['value'] == selectedValue;
                              return InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onChanged(item['value']);
                                  Navigator.pop(ctx);
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 2,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? headerPrimary.withValues(alpha: .08)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: isSelected
                                        ? Border.all(
                                            color: headerPrimary.withValues(
                                              alpha: .20,
                                            ),
                                          )
                                        : null,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? headerPrimary.withValues(
                                                  alpha: .10,
                                                )
                                              : isDark
                                              ? Colors.white.withValues(
                                                  alpha: 0.06,
                                                )
                                              : scheme.surfaceContainerHighest
                                                    .withValues(alpha: .5),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            (item['label'] ?? '').isNotEmpty
                                                ? (item['label']!)
                                                      .characters
                                                      .first
                                                : '',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: isSelected
                                                  ? headerPrimary
                                                  : scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          item['label'] ?? '',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isSelected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? headerPrimary
                                                : scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      if (isSelected)
                                        Container(
                                          width: 22,
                                          height: 22,
                                          decoration: const BoxDecoration(
                                            color: headerPrimary,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DROPDOWN SELECTOR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _dropdown({
    required String? value,
    required String hint,
    required List<DropdownMenuItem<String>> items,
    required Function(String?) onChanged,
    required IconData prefixIcon,
    required ColorScheme scheme,
    required bool isDark,
    String? sheetTitle,
  }) {
    final lang = ref.read(languageProvider);
    final t = ref.read(languageProvider.notifier);

    String? displayLabel;
    final pickerItems = <Map<String, String>>[];
    for (final item in items) {
      final itemValue = item.value;
      final label = (item.child is Text) ? (item.child as Text).data ?? '' : '';
      pickerItems.add({'value': itemValue ?? '', 'label': label});
      if (itemValue == value) displayLabel = label;
    }

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        _showBottomSheetPicker(
          title: sheetTitle ?? hint,
          icon: prefixIcon,
          items: pickerItems,
          selectedValue: value,
          onChanged: onChanged,
          scheme: scheme,
          isArabic: lang.isRTL,
          isDark: isDark,
          t: t,
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : scheme.surfaceContainerHighest.withValues(alpha: .25),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: displayLabel != null
                ? headerPrimary.withValues(alpha: 0.2)
                : (isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : scheme.outlineVariant.withValues(alpha: .4)),
          ),
        ),
        child: Row(
          children: [
            Icon(
              prefixIcon,
              size: 16,
              color: displayLabel != null
                  ? headerPrimary
                  : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                displayLabel ?? hint,
                style: TextStyle(
                  color: displayLabel != null
                      ? scheme.onSurface
                      : scheme.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: displayLabel != null
                      ? FontWeight.w500
                      : FontWeight.w400,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FORM HELPERS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLabel(
    String text, {
    required bool required,
    required ColorScheme scheme,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
            letterSpacing: 0.1,
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              color: Color(0xFFDC2626),
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    ColorScheme scheme,
    bool isDark, {
    IconData? prefixIcon,
  }) {
    return TextField(
      controller: controller,
      style: TextStyle(
        color: scheme.onSurface,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 16, color: scheme.onSurfaceVariant)
            : null,
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : scheme.surfaceContainerHighest.withValues(alpha: .25),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : scheme.outlineVariant.withValues(alpha: .4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : scheme.outlineVariant.withValues(alpha: .4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: headerPrimary.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SEARCH TAB
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildSearch(
    MyAddressState state,
    dynamic lang,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final notifier = ref.read(myAddressProvider.notifier);

    final areaItems = state.areas.map<DropdownMenuItem<String>>((e) {
      return DropdownMenuItem<String>(
        value: e['code']?.toString(),
        child: Text(e['name'] ?? '', overflow: TextOverflow.ellipsis),
      );
    }).toList();

    final selectedBlocks = state.selectedArea == null
        ? <String>[]
        : List<String>.from(state.blocks[state.selectedArea!] ?? []);

    final blockItems = selectedBlocks
        .map(
          (b) => DropdownMenuItem<String>(
            value: b,
            child: Text(b, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 8),

          /// Info banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: headerPrimary.withValues(alpha: isDark ? .08 : .05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: headerPrimary.withValues(alpha: isDark ? .15 : .08),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: headerPrimary.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color: headerPrimary,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    t.t('myAddress.searchInfo'),
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          /// Search form card
          Container(
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : scheme.outlineVariant.withValues(alpha: .3),
              ),
              boxShadow: [
                if (!isDark)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// Form header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: headerPrimary.withValues(alpha: isDark ? .08 : .04),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                    ),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : scheme.outlineVariant.withValues(alpha: .2),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: headerPrimary.withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.manage_search_rounded,
                          size: 14,
                          color: headerPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.t('myAddress.searchDetails'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: headerPrimary,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),

                /// Form fields
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel(
                        t.t('myAddress.areaName'),
                        required: true,
                        scheme: scheme,
                      ),
                      const SizedBox(height: 6),
                      _dropdown(
                        value: state.selectedArea,
                        hint: t.t('myAddress.selectArea'),
                        items: areaItems,
                        prefixIcon: Icons.location_city_rounded,
                        scheme: scheme,
                        isDark: isDark,
                        sheetTitle: t.t('myAddress.areaName'),
                        onChanged: (val) {
                          notifier.setSelectedArea(val);
                          notifier.setSelectedBlock(null);
                          if (val != null) notifier.fetchBlocks(val);
                        },
                      ),
                      const SizedBox(height: 14),
                      _buildLabel(
                        t.t('myAddress.blockNumber'),
                        required: true,
                        scheme: scheme,
                      ),
                      const SizedBox(height: 6),
                      _dropdown(
                        value: state.selectedBlock,
                        hint: t.t('myAddress.selectBlock'),
                        items: blockItems,
                        prefixIcon: Icons.grid_view_rounded,
                        scheme: scheme,
                        isDark: isDark,
                        sheetTitle: t.t('myAddress.blockNumber'),
                        onChanged: notifier.setSelectedBlock,
                      ),
                      const SizedBox(height: 14),
                      _buildLabel(
                        t.t('myAddress.plotNumber'),
                        required: true,
                        scheme: scheme,
                      ),
                      const SizedBox(height: 6),
                      _buildTextField(
                        _plotNumberController,
                        t.t('myAddress.insertPlotNo'),
                        scheme,
                        isDark,
                        prefixIcon: Icons.tag_rounded,
                      ),
                      const SizedBox(height: 20),

                      /// Search button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: Material(
                          borderRadius: BorderRadius.circular(14),
                          color: Colors.transparent,
                          child: Ink(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: state.isLoading
                                    ? [
                                        headerPrimary.withValues(alpha: 0.5),
                                        headerPrimary.withValues(alpha: 0.4),
                                      ]
                                    : [
                                        headerPrimary,
                                        headerPrimary.withValues(alpha: 0.85),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                if (!state.isLoading)
                                  BoxShadow(
                                    color: headerPrimary.withValues(
                                      alpha: isDark ? 0.15 : 0.25,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                              ],
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: state.isLoading ? null : _handleSearch,
                              child: Center(
                                child: state.isLoading
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2,
                                              strokeCap: StrokeCap.round,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            t.t('myAddress.searching'),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.search_rounded,
                                            size: 18,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            t.t('myAddress.searchButton'),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          /// Search result
          if (state.searchResult != null)
            Container(
              key: _resultKey,
              child: LandPlotCard(
                landInfo: state.searchResult!,
                isCurrentLocation: false,
                isRTL: lang.isRTL,
                kmlUrl: state.kmlUrl ?? '',
              ),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
