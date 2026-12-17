import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';

import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/core/theme/app_colors.dart';
import 'package:smartfujairah/providers/fazzah/my_complaints_provider.dart';
import 'package:smartfujairah/screens/fazzah/report_issue_screen.dart';
import 'package:smartfujairah/screens/fazzah/my_incidents.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class FazzahLandingScreen extends ConsumerStatefulWidget {
  const FazzahLandingScreen({super.key});

  @override
  ConsumerState<FazzahLandingScreen> createState() =>
      _FazzahLandingScreenState();
}

class _FazzahLandingScreenState extends ConsumerState<FazzahLandingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedIndex = 0;

  bool get isArabic => ref.read(languageProvider.select((s) => s.isRTL));

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;

      // 🔥 delay sync slightly for smooth animation feel
      Future.delayed(const Duration(milliseconds: 80), () {
        if (mounted) {
          setState(() {
            _selectedIndex = _tabController.index;
          });
        }
      });
    });
  }

  Future<void> _animateTab(int index) async {
    _tabController.animateTo(
      index,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );

    if (mounted) {
      setState(() {
        _selectedIndex = index;
      });
    }

    // 🔥 ONLY CHECK WHEN MY INCIDENTS TAB IS SELECTED
    if (index == 1) {
      _checkUserAndRedirect();
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageNotifier = ref.watch(languageProvider.notifier);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.scheme(context).surface,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [headerDark, headerPrimary, headerSecondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildHeader(languageNotifier),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface(context),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(18),
                      ),
                    ),
                    child: TabBarView(
                      controller: _tabController,
                      physics: const BouncingScrollPhysics(), // 🔥 smooth swipe
                      children: [_buildReportTab(), _buildMyIncidentsTab()],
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

  ////////////////////////////////////////////////////////////
  /// HEADER (SAME STYLE AS IDEAS)
  ////////////////////////////////////////////////////////////
  Widget _buildHeader(LanguageNotifier languageNotifier) {
    return FadeInDown(
      duration: const Duration(milliseconds: 600),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [headerDark, headerPrimary, headerSecondary],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.a(headerDark, 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => context.pop(),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.a(Colors.white, 0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        isArabic
                            ? Icons.arrow_forward_rounded
                            : Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ref
                              .read(languageProvider.notifier)
                              .t('fazzah.suggestionsComplaints'),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ref
                              .read(languageProvider.notifier)
                              .t('fazzah.emergencyReporting'),
                          style: TextStyle(
                            color: AppColors.a(Colors.white, 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),

                  InkWell(
                    onTap: () => showLanguagePicker(context, ref),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.a(Colors.white, 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.language, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),

            _buildTabBar(),
          ],
        ),
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  ////////////////////////////////////////////////////////////
  /// TAB BAR (IDENTICAL TO IDEAS SCREEN)
  ////////////////////////////////////////////////////////////
  Widget _buildTabBar() {
    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        height: 65,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  await _animateTab(0);
                },
                child: _buildTabButton(
                  icon: Icons.report_problem_rounded,
                  label: ref
                      .read(languageProvider.notifier)
                      .t('fazzah.reportIssue'),
                  selected: _selectedIndex == 0,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  await _animateTab(1);
                },
                child: _buildTabButton(
                  icon: Icons.list_alt_rounded,
                  label: ref
                      .read(languageProvider.notifier)
                      .t('fazzah.myIncidents'),
                  selected: _selectedIndex == 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// TAB BUTTON (IDENTICAL STYLE)
  ////////////////////////////////////////////////////////////
  Widget _buildTabButton({
    required IconData icon,
    required String label,
    required bool selected,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      decoration: BoxDecoration(
        gradient: selected
            ? const LinearGradient(
                colors: [headerDark, headerPrimary, headerSecondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: selected ? null : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.a(headerDark, 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          /// ICON CONTAINER (same as Ideas)
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.a(Colors.white, 0.2)
                  : AppColors.a(headerDark, 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 22,
              color: selected ? Colors.white : headerDark,
            ),
          ),

          const SizedBox(width: 8),

          /// TEXT + INDICATOR
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : const Color(0xFF1F2937),
                  letterSpacing: 0.3,
                ),
              ),

              if (selected)
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  width: 16,
                  height: 2,
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  ////////////////////////////////////////////////////////////
  /// TAB 1 → REPORT
  ////////////////////////////////////////////////////////////
  Widget _buildReportTab() {
    return const ReportIssueScreen();
  }

  ////////////////////////////////////////////////////////////
  /// TAB 2 → MY INCIDENTS
  ////////////////////////////////////////////////////////////
  Widget _buildMyIncidentsTab() {
    return const MyIncidentsScreen();
  }

  void _checkUserAndRedirect() async {
    final savedUser = await UserPreferences.getUser();

    if (!mounted) return;

    final isGuest = savedUser == null || savedUser.id.isEmpty;

    if (isGuest) {
      // 1. Reset tab immediately to "Report Issue"
      _tabController.animateTo(0);
      setState(() {
        _selectedIndex = 0;
      });

      // optional if you really use provider
      ref.read(tabIndexProvider.notifier).state = 0;

      // 2. Navigate AFTER UI update
      Future.microtask(() {
        if (mounted) {
          context.push('/login'); // or better: pushReplacement
        }
      });
    }
  }
}
