import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:animate_do/animate_do.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/theme/app_colors.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class TopParticipantsScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  final String customerRole;

  const TopParticipantsScreen({
    super.key,
    this.onBack,
    required this.customerRole,
  });

  @override
  ConsumerState<TopParticipantsScreen> createState() =>
      _TopParticipantsScreenState();
}

class _TopParticipantsScreenState extends ConsumerState<TopParticipantsScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _glowController;
  late AnimationController _rotateController;
  late TabController _tabController;

  bool _isLoadingAll = false;
  bool _isLoadingWeekly = false;
  bool _isLoadingAllTop5 = false;
  bool _isLoadingWeeklyTop5 = false;

  TopParticipantData? _allTimeData;
  TopParticipantData? _weeklyData;
  List<Top5Participant> _allTimeTop5 = [];
  List<Top5Participant> _weeklyTop5 = [];

  bool _showAllTimeTop5 = false;
  bool _showWeeklyTop5 = false;
  User? user;

  bool _hasInternet = true;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  final Connectivity _connectivity = Connectivity();

  @override
  void initState() {
    super.initState();
    user = ref.read(userProvider);
    _tabController = TabController(length: 2, vsync: this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _initializeConnectivity();

    /// ✅ Delay context-dependent work
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAllTimeData();
    });
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _pulseController.dispose();
    _glowController.dispose();
    _rotateController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initializeConnectivity() async {
    await _checkConnectivity();
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      results,
    ) {
      _handleConnectivityChange(results);
    });
  }

  Future<void> _checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _handleConnectivityChange(results);
    } catch (e) {
      if (mounted) setState(() => _hasInternet = false);
    }
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final bool wasConnected = _hasInternet;
    final bool isConnected =
        results.isNotEmpty &&
        (results.contains(ConnectivityResult.mobile) ||
            results.contains(ConnectivityResult.wifi) ||
            results.contains(ConnectivityResult.ethernet));
    if (mounted) setState(() => _hasInternet = isConnected);
    if (!wasConnected && isConnected && _allTimeData == null) {
      _loadAllTimeData();
    }
  }

  String _t(String key) => ref.read(languageProvider.notifier).t(key);

  Future<void> _loadAllTimeData() async {
    if (!_hasInternet) {
      _showErrorSnackbar(_t('participants.noInternet'));
      return;
    }

    setState(() => _isLoadingAll = true);
    try {
      // final id = await encryptCustomerId(user?.customerId ?? '');
      // if (id == null) throw Exception('Failed to encrypt customer ID');

      final result = await Apis.getCollectionTotalStats(
        custID: user!.encryptedUserID,
        customerType: widget.customerRole,
      );
      debugPrint('🔍 All Time API Response: $result');

      if (result == null) throw Exception('API returned null');

      final bool isSuccess = result['IsSucsess'] == true;
      if (!isSuccess) throw Exception('API returned error');

      final typeList = result['TypeList'];
      if (typeList == null) throw Exception('Invalid data format');

      if (mounted) {
        setState(() {
          _allTimeData = TopParticipantData.fromJson(typeList);
          _isLoadingAll = false;
        });
      }
    } catch (e) {
      debugPrint('🚨 All Time Load Error: $e');
      if (mounted) {
        setState(() => _isLoadingAll = false);
        _showErrorSnackbar(_t('participants.loadError'));
      }
    }
  }

  Future<void> _loadWeeklyData() async {
    if (!_hasInternet) {
      _showErrorSnackbar(_t('participants.noInternet'));
      return;
    }

    if (_weeklyData != null) return;

    setState(() => _isLoadingWeekly = true);
    try {
      final id = await Apis.encryptCustomerId(user?.id ?? '');
      if (id == null) throw Exception('Failed to encrypt customer ID');

      final result = await Apis.getCollectionTotalStatsWeekly(
        customerType: widget.customerRole,
      );
      debugPrint('🔍 Weekly API Response: $result');

      if (result == null) throw Exception('API returned null');

      final bool isSuccess = result['IsSucsess'] == true;
      if (!isSuccess) throw Exception('API returned error');

      final typeList = result['TypeList'];
      if (typeList == null) throw Exception('Invalid data format');

      if (mounted) {
        setState(() {
          _weeklyData = TopParticipantData.fromJson(typeList);
          _isLoadingWeekly = false;
        });
      }
    } catch (e) {
      debugPrint('🚨 Weekly Load Error: $e');
      if (mounted) {
        setState(() => _isLoadingWeekly = false);
        _showErrorSnackbar(_t('participants.loadError'));
      }
    }
  }

  Future<void> _loadAllTimeTop5() async {
    if (!_hasInternet) {
      _showErrorSnackbar(_t('participants.noInternet'));
      return;
    }

    if (_allTimeTop5.isNotEmpty) return;

    setState(() => _isLoadingAllTop5 = true);

    try {
      final result = await Apis.getCountsMain(role: '2');
      debugPrint('🔍 getCountsMain API Response: $result');

      if (result == null) throw Exception('API returned null');
      if (result['IsSucsess'] != true) throw Exception('API returned error');

      final typeList = result['TypeList'];
      if (typeList == null) throw Exception('Invalid data format');

      final contributors =
          typeList['ContributorsDetailsType'] as List<dynamic>? ?? [];

      // Helper to safely parse numbers
      double parseContribution(dynamic value) {
        if (value == null) return 0;
        if (value is num) return value.toDouble();
        if (value is String) return double.tryParse(value) ?? 0;
        return 0;
      }

      // Sort contributors descending by contribution
      contributors.sort((a, b) {
        final contribA = parseContribution(a['TotalContribution']);
        final contribB = parseContribution(b['TotalContribution']);
        return contribB.compareTo(contribA);
      });

      // Take top 5
      final top5 = contributors.take(5).map((c) {
        return Top5Participant(
          rank: contributors.indexOf(c) + 1,
          name: c['EmployeeName'] ?? '',
          nameAr: c['EmployeeName'] ?? '',
          collection: parseContribution(c['TotalContribution']),
          picture: '', // Add picture if available from API
        );
      }).toList();

      if (mounted) {
        setState(() {
          _allTimeTop5 = top5;
          _isLoadingAllTop5 = false;
        });
      }
    } catch (e) {
      debugPrint('🚨 Top 5 All Time Load Error: $e');
      if (mounted) {
        setState(() => _isLoadingAllTop5 = false);
        _showErrorSnackbar(_t('participants.loadError'));
      }
    }
  }

  Future<void> _loadWeeklyTop5() async {
    if (!_hasInternet) {
      _showErrorSnackbar(_t('participants.noInternet'));
      return;
    }

    if (_weeklyTop5.isNotEmpty) return;

    setState(() => _isLoadingWeeklyTop5 = true);

    try {
      final result = await Apis.getCountsMainWeekly(role: '2');
      debugPrint('🔍 getCountsMainWeekly API Response: $result');

      if (result == null) throw Exception('API returned null');
      if (result['IsSucsess'] != true) throw Exception('API returned error');

      final typeList = result['TypeList'];
      if (typeList == null) throw Exception('Invalid data format');

      final contributors =
          typeList['ContributorsDetailsType'] as List<dynamic>? ?? [];

      // Parse contributions safely as double
      double parseContribution(dynamic value) {
        if (value == null) return 0;
        if (value is num) return value.toDouble();
        if (value is String) return double.tryParse(value) ?? 0;
        return 0;
      }

      // Sort contributors by TotalContribution descending
      contributors.sort((a, b) {
        final contribA = parseContribution(a['TotalContribution']);
        final contribB = parseContribution(b['TotalContribution']);
        return contribB.compareTo(contribA);
      });

      // Take top 5
      final top5 = contributors.take(5).map((c) {
        return Top5Participant(
          rank: contributors.indexOf(c) + 1,
          name: c['EmployeeName'] ?? '',
          nameAr: c['EmployeeName'] ?? '',
          collection: parseContribution(c['TotalContribution']),
          picture: '', // Add picture if API provides
        );
      }).toList();

      if (mounted) {
        setState(() {
          _weeklyTop5 = top5;
          _isLoadingWeeklyTop5 = false;
        });
      }
    } catch (e) {
      debugPrint('🚨 Top 5 Weekly Load Error: $e');
      if (mounted) {
        setState(() => _isLoadingWeeklyTop5 = false);
        _showErrorSnackbar(_t('participants.loadError'));
      }
    }
  }

  void _toggleAllTimeTop5() {
    setState(() {
      _showAllTimeTop5 = !_showAllTimeTop5;
      if (_showAllTimeTop5 && _allTimeTop5.isEmpty) {
        _loadAllTimeTop5();
      }
    });
  }

  void _toggleWeeklyTop5() {
    setState(() {
      _showWeeklyTop5 = !_showWeeklyTop5;
      if (_showWeeklyTop5 && _weeklyTop5.isEmpty) {
        _loadWeeklyTop5();
      }
    });
  }

  void _showErrorSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
              size: 18,
              semanticLabel: 'Error Icon',
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);

    final languageNotifier = ref.read(languageProvider.notifier);
    final isArabic = languageState.isRTL;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.scheme(context).surface,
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
                _buildHeader(languageNotifier, isArabic),
                _buildTabBar(isArabic),

                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: ThinkGreenScreenColors.pageSurface(context),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(25),
                        topRight: Radius.circular(25),
                      ),
                    ),
                    child: _buildTabBarView(isArabic),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(LanguageNotifier languageNotifier, bool isArabic) {
    return ExecutiveHeader(
      title: languageNotifier.t('participants.title'),
      subtitle: languageNotifier.t('participants.environmental'),
      category: languageNotifier.t('thinkgreen.title'),
      icon: Icons.emoji_events_rounded,
      isArabic: isArabic,
      useSafeArea: false,
      bottomWaveColor: Theme.of(context).colorScheme.surface,
      onBack: widget.onBack ?? () => Navigator.pop(context),
      actions: [
        GestureDetector(
          onTap: () {
            _loadAllTimeData();
            if (_weeklyData != null) _loadWeeklyData();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: (_hasInternet ? Colors.green : Colors.red).withValues(
                alpha: 0.2,
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _hasInternet ? Colors.greenAccent : Colors.redAccent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _hasInternet ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  color: _hasInternet ? Colors.greenAccent : Colors.redAccent,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  _hasInternet
                      ? languageNotifier.t('participants.online')
                      : languageNotifier.t('participants.offline'),
                  style: TextStyle(
                    color: _hasInternet ? Colors.greenAccent : Colors.redAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar(bool isArabic) {
    return Container(
      margin: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ThinkGreenScreenColors.cardSurface(context),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        onTap: (index) {
          if (index == 1 && _weeklyData == null) {
            _loadWeeklyData();
          }
        },
        indicator: BoxDecoration(
          gradient: const LinearGradient(
            colors: [headerDark, headerPrimary, headerSecondary],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: ThinkGreenScreenColors.secondaryText(context),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.all(4),
        tabs: [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 18,
                  semanticLabel: 'Star_rounded Icon',
                ),
                const SizedBox(width: 6),
                Text(
                  ref.read(languageProvider.notifier).t('participants.allTime'),
                ),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  semanticLabel: 'calendar_today Icon',
                ),
                const SizedBox(width: 6),
                Text(
                  ref.read(languageProvider.notifier).t('participants.weekly'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBarView(bool isArabic) {
    return TabBarView(
      controller: _tabController,
      children: [_buildAllTimeTab(isArabic), _buildWeeklyTab(isArabic)],
    );
  }

  Widget _buildAllTimeTab(bool isArabic) {
    if (_isLoadingAll) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: kBrand, strokeWidth: 3),
            const SizedBox(height: 16),
            Text(
              ref.read(languageProvider.notifier).t('common.loading'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ThinkGreenScreenColors.secondaryText(context),
              ),
            ),
          ],
        ),
      );
    }

    if (_allTimeData == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: ThinkGreenScreenColors.inputSurface(context),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.emoji_events_outlined,
                size: 64,
                color: ThinkGreenScreenColors.secondaryText(context),
                semanticLabel: 'emoji_events Icon',
              ),
            ),
            const SizedBox(height: 20),
            Text(
              ref.read(languageProvider.notifier).t('participants.noData'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ThinkGreenScreenColors.primaryText(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ref.read(languageProvider.notifier).t('participants.noDataFound'),
              style: TextStyle(
                fontSize: 13,
                color: ThinkGreenScreenColors.secondaryText(context),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAllTimeData,
      color: kBrand,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Column(
          children: [
            const SizedBox(height: 12),
            _buildStatisticsCards(_allTimeData!, isArabic),
            const SizedBox(height: 16),
            _buildTopContributor(
              _allTimeData!,
              isArabic,
              isWeekly: false,
              onTap: _toggleAllTimeTop5,
              isExpanded: _showAllTimeTop5,
            ),
            if (_showAllTimeTop5) ...[
              const SizedBox(height: 16),
              _buildPremiumTop5Display(
                _allTimeTop5,
                isArabic,
                _isLoadingAllTop5,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyTab(bool isArabic) {
    if (_isLoadingWeekly) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: kBrand, strokeWidth: 3),
            const SizedBox(height: 16),
            Text(
              ref.read(languageProvider.notifier).t('common.loading'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ThinkGreenScreenColors.secondaryText(context),
              ),
            ),
          ],
        ),
      );
    }

    if (_weeklyData == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: ThinkGreenScreenColors.inputSurface(context),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.calendar_today_outlined,
                size: 64,
                color: ThinkGreenScreenColors.secondaryText(context),
                semanticLabel: 'calender_today Icon',
              ),
            ),
            const SizedBox(height: 20),
            Text(
              ref.read(languageProvider.notifier).t('participants.noData'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ThinkGreenScreenColors.primaryText(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ref
                  .read(languageProvider.notifier)
                  .t('participants.noWeeklyData'),
              style: TextStyle(
                fontSize: 13,
                color: ThinkGreenScreenColors.secondaryText(context),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadWeeklyData,
      color: kBrand,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Column(
          children: [
            const SizedBox(height: 12),
            _buildStatisticsCards(_weeklyData!, isArabic),
            const SizedBox(height: 16),
            _buildTopContributor(
              _weeklyData!,
              isArabic,
              isWeekly: true,
              onTap: _toggleWeeklyTop5,
              isExpanded: _showWeeklyTop5,
            ),
            if (_showWeeklyTop5) ...[
              const SizedBox(height: 16),
              _buildPremiumTop5Display(
                _weeklyTop5,
                isArabic,
                _isLoadingWeeklyTop5,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsCards(TopParticipantData data, bool isArabic) {
    return FadeInDown(
      duration: const Duration(milliseconds: 500),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              icon: Icons.recycling_rounded,
              label: ref
                  .read(languageProvider.notifier)
                  .t('participants.total'),
              value: '${data.totalCollection.toStringAsFixed(1)} kg',
              color: const Color(0xFF10B981),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              icon: Icons.people_rounded,
              label: ref
                  .read(languageProvider.notifier)
                  .t('participants.users'),
              value: '${data.totalContributors}',
              color: const Color(0xFF3B82F6),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              icon: Icons.person_add_rounded,
              label: ref.read(languageProvider.notifier).t('participants.new'),
              value: '${data.newContributors}',
              color: const Color(0xFF8B5CF6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ThinkGreenScreenColors.cardSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: color, semanticLabel: ' Icon'),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: ThinkGreenScreenColors.secondaryText(context),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: ThinkGreenScreenColors.primaryText(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTopContributor(
    TopParticipantData data,
    bool isArabic, {
    required bool isWeekly,
    required VoidCallback onTap,
    required bool isExpanded,
  }) {
    final hasImage = data.topContributorPicture.isNotEmpty;
    final gold = const Color(0xFFFBBF24);
    final darkGold = const Color(0xFFD97706);
    final t = ref.read(languageProvider.notifier);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              ThinkGreenScreenColors.cardSurface(context),
              gold.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            /// 👑 Small Champion Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isWeekly
                    ? (t.t('participants.weeklyChampion'))
                    : (t.t('participants.overallChampion')),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: darkGold,
                ),
              ),
            ),

            const SizedBox(height: 18),

            /// 🥇 Avatar (Smaller)
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 95,
                  height: 95,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        gold.withValues(alpha: 0.25),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 42,
                  backgroundColor: ThinkGreenScreenColors.inputSurface(context),
                  backgroundImage: hasImage
                      ? NetworkImage(data.topContributorPicture)
                      : null,
                  child: !hasImage
                      ? Icon(
                          Icons.person,
                          size: 40,
                          color: ThinkGreenScreenColors.secondaryText(context),
                          semanticLabel: 'person Icon',
                        )
                      : null,
                ),
                Positioned(
                  top: 0,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [gold, darkGold]),
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      "#1",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            /// 👤 Name
            Text(
              isArabic ? data.topContributorNameAr : data.topContributorName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ThinkGreenScreenColors.primaryText(context),
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 4),

            Text(
              t.t('participants.topContributor'),
              style: TextStyle(
                fontSize: 11,
                color: ThinkGreenScreenColors.secondaryText(context),
              ),
            ),

            const SizedBox(height: 18),

            /// 📊 Contribution (Compact)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: gold.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    t.t('participants.totalContribution'),

                    style: TextStyle(
                      fontSize: 11,
                      color: ThinkGreenScreenColors.secondaryText(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: data.topContributorCollection.toStringAsFixed(
                            1,
                          ),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: darkGold,
                          ),
                        ),
                        const TextSpan(
                          text: " kg",
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            /// 🔽 Compact Button
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isExpanded
                      ? [const Color(0xFF7F1D1D), const Color(0xFF991B1B)]
                      : [gold, darkGold],
                ),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.white,
                    size: 18,
                    semanticLabel: 'expand_less_more Icon',
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isExpanded
                        ? (t.t('participants.hide'))
                        : (t.t('participants.viewTop5')),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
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

  Widget _buildPremiumTop5Display(
    List<Top5Participant> participants,
    bool isArabic,
    bool isLoading,
  ) {
    if (isLoading) {
      return FadeIn(
        child: Container(
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: ThinkGreenScreenColors.cardSurface(context),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: CircularProgressIndicator(color: kBrand, strokeWidth: 3),
          ),
        ),
      );
    }

    if (participants.isEmpty) {
      return FadeIn(
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: ThinkGreenScreenColors.cardSurface(context),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.leaderboard_outlined,
                  size: 48,
                  color: ThinkGreenScreenColors.secondaryText(context),
                  semanticLabel: 'leaderboard_outlined Icon',
                ),
                const SizedBox(height: 12),
                Text(
                  ref
                      .read(languageProvider.notifier)
                      .t('participants.noDataAvailable'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ThinkGreenScreenColors.secondaryText(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      child: Column(
        children: [
          // Podium for Top 3
          if (participants.length >= 3) ...[
            _buildPodiumDisplay(participants.take(3).toList(), isArabic),
            const SizedBox(height: 16),
          ],
          // Rank 4 & 5 Cards
          if (participants.length > 3)
            ...participants.skip(3).map((participant) {
              final index = participants.indexOf(participant);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildRankedCard(participant, isArabic, index),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildPodiumDisplay(List<Top5Participant> top3, bool isArabic) {
    if (top3.length < 3) return const SizedBox.shrink();

    final rank1 = top3[0];
    final rank2 = top3[1];
    final rank3 = top3[2];

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFBBF24).withValues(alpha: 0.08),
            ThinkGreenScreenColors.cardSurface(context),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // 🎉 Winner Podium Title
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [headerDark, headerPrimary, headerSecondary],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              ref.read(languageProvider.notifier).t('participants.top5'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _buildModernPodiumItem(
                  rank2,
                  2,
                  95,
                  ThinkGreenScreenColors.secondaryText(context),
                  isArabic,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildModernPodiumItem(
                  rank1,
                  1,
                  120,
                  const Color(0xFFFBBF24),
                  isArabic,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildModernPodiumItem(
                  rank3,
                  3,
                  85,
                  const Color(0xFFCD7F32),
                  isArabic,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModernPodiumItem(
    Top5Participant participant,
    int rank,
    double height,
    Color color,
    bool isArabic,
  ) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Avatar
            CircleAvatar(
              radius: rank == 1 ? 30 : 26,
              backgroundColor: ThinkGreenScreenColors.inputSurface(context),
              backgroundImage: participant.picture.isNotEmpty
                  ? NetworkImage(participant.picture)
                  : null,
              child: participant.picture.isEmpty
                  ? Icon(
                      Icons.person,
                      size: 24,
                      color: ThinkGreenScreenColors.secondaryText(context),
                      semanticLabel: 'person Icon',
                    )
                  : null,
            ),

            // Floating Rank Badge
            Positioned(
              bottom: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.8)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Text(
                  "#$rank",
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Name with background for better readability
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: ThinkGreenScreenColors.cardSurface(context)
                .withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            isArabic ? participant.nameAr : participant.name,
            style: TextStyle(
              fontSize: rank == 1 ? 12 : 11,
              fontWeight: FontWeight.w800,
              color: ThinkGreenScreenColors.primaryText(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),

        const SizedBox(height: 6),

        // Podium Block
        Container(
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0.9), color],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  participant.collection.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const Text(
                  "kg",
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRankedCard(
    Top5Participant participant,
    bool isArabic,
    int index,
  ) {
    final color = const Color(0xFF10B981); // modern green accent

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ThinkGreenScreenColors.cardSurface(context),
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Text(
              '#${participant.rank}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),

          CircleAvatar(
            radius: 22,
            backgroundColor: ThinkGreenScreenColors.inputSurface(context),
            backgroundImage: participant.picture.isNotEmpty
                ? NetworkImage(participant.picture)
                : null,
            child: participant.picture.isEmpty
                ? Icon(
                    Icons.person,
                    size: 18,
                    color: ThinkGreenScreenColors.secondaryText(context),
                    semanticLabel: 'Person Icon',
                  )
                : null,
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? participant.nameAr : participant.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "${participant.collection.toStringAsFixed(1)} kg",
                  style: TextStyle(
                    fontSize: 11,
                    color: ThinkGreenScreenColors.secondaryText(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Top Participant Data Model
class TopParticipantData {
  final double totalCollection;
  final int totalContributors;
  final int newContributors;
  final String topContributorName;
  final double topContributorCollection;
  final String topContributorPicture;
  final String topContributorNameAr;

  TopParticipantData({
    required this.totalCollection,
    required this.totalContributors,
    required this.newContributors,
    required this.topContributorName,
    required this.topContributorCollection,
    required this.topContributorPicture,
    required this.topContributorNameAr,
  });

  factory TopParticipantData.fromJson(Map<String, dynamic> json) {
    return TopParticipantData(
      totalCollection: _parseDouble(json['TotalCollection']),
      totalContributors: _parseInt(json['TotalContributors']),
      newContributors: _parseInt(json['NewContributors']),
      topContributorName: json['TopContributorName']?.toString() ?? '',
      topContributorCollection: _parseDouble(json['TopContributorCollection']),
      topContributorPicture: json['TopContributorPicture']?.toString() ?? '',
      topContributorNameAr: json['TopContributorNameAr']?.toString() ?? '',
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    return 0;
  }

  Map<String, dynamic> toJson() {
    return {
      'TotalCollection': totalCollection,
      'TotalContributors': totalContributors,
      'NewContributors': newContributors,
      'TopContributorName': topContributorName,
      'TopContributorCollection': topContributorCollection,
      'TopContributorPicture': topContributorPicture,
      'TopContributorNameAr': topContributorNameAr,
    };
  }
}

// Top 5 Participant Model
class Top5Participant {
  final int rank;
  final String name;
  final String nameAr;
  final double collection;
  final String picture;

  Top5Participant({
    required this.rank,
    required this.name,
    required this.nameAr,
    required this.collection,
    required this.picture,
  });

  factory Top5Participant.fromJson(Map<String, dynamic> json, int rank) {
    return Top5Participant(
      rank: rank,
      name: json['name']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? '',
      collection: TopParticipantData._parseDouble(json['collection']),
      picture: json['picture']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rank': rank,
      'name': name,
      'nameAr': nameAr,
      'collection': collection,
      'picture': picture,
    };
  }
}
