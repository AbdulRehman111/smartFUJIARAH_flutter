import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/my_history_thinkgreen.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class MyHistoryScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const MyHistoryScreen({super.key, this.onBack});

  @override
  ConsumerState<MyHistoryScreen> createState() => _CleaningHistoryScreenState();
}

class _CleaningHistoryScreenState extends ConsumerState<MyHistoryScreen> {
  List<myRequestThinkgreenModel> _requests = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = 'All';
  final _searchController = TextEditingController();
  String _searchQuery = '';

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  String _t(String key) => ref.read(languageProvider.notifier).t(key);

  @override
  void initState() {
    super.initState();
    fetchCleaningRequests();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchCleaningRequests() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final user = ref.read(authProvider).user;
      final result = await Apis.getMyRequestsThinkGreen(
        custID: user!.encryptedUserID,
        customerType: user.customerType,
      );

      if (result == null) {
        throw Exception("API returned null");
      }

      final bool isSuccess = result['IsSucsess'] == true;

      if (!isSuccess) {
        setState(() {
          _isLoading = false;
          _errorMessage = result['Message'] ?? "Failed to fetch data";
        });
        return;
      }

      final typeList = result['TypeList'];

      if (typeList == null || typeList is! List) {
        throw Exception("Invalid data format");
      }

      List<myRequestThinkgreenModel> parsedRequests = [];
      for (var item in typeList) {
        parsedRequests.add(myRequestThinkgreenModel.fromJson(item));
      }

      setState(() {
        _requests = parsedRequests;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error: $e");
      setState(() {
        _isLoading = false;
        _errorMessage = "An error occurred: ${e.toString()}";
      });
    }
  }

  List<myRequestThinkgreenModel> get _filteredRequests {
    List<myRequestThinkgreenModel> list = _requests;

    if (_selectedFilter != 'All') {
      list = list.where((request) {
        switch (_selectedFilter) {
          case 'Furniture':
            return request.wasteName.toLowerCase().contains('furniture');
          case 'Recyclable':
            return request.wasteName.toLowerCase().contains('recyclable');
          case 'Food':
            return request.wasteName.toLowerCase().contains('food');
          case 'Oil':
            return request.wasteName.toLowerCase().contains('oil');
          default:
            return true;
        }
      }).toList();
    }

    if (_searchQuery.isNotEmpty) {
      list = list.where((r) {
        final q = _searchQuery.toLowerCase();
        return r.refNo.toLowerCase().contains(q) ||
            r.wasteName.toLowerCase().contains(q) ||
            r.customerName.toLowerCase().contains(q) ||
            r.requestTypeStr.toLowerCase().contains(q);
      }).toList();
    }

    return list;
  }

  Map<String, int> get _statistics {
    return {
      'total': _requests.length,
      'furniture': _requests
          .where((r) => r.wasteName.toLowerCase().contains('furniture'))
          .length,
      'recyclable': _requests
          .where((r) => r.wasteName.toLowerCase().contains('recyclable'))
          .length,
      'food': _requests
          .where((r) => r.wasteName.toLowerCase().contains('food'))
          .length,
    };
  }

  @override
  Widget build(BuildContext context) {
    final languageStatus = ref.watch(languageProvider);
    final isArabic = languageStatus.isRTL;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF090E1A)
              : const Color(0xFFF5F7FA),
          body: RefreshIndicator(
            onRefresh: fetchCleaningRequests,
            color: kGradMiddle,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                _buildAppBar(isArabic),
                SliverToBoxAdapter(child: _buildBody(isArabic)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // APP BAR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildAppBar(bool isAr) {
    return SliverToBoxAdapter(
      child: ExecutiveHeader(
        title: _t('myhistory.title'),
        subtitle: _t('thinkgreen.title'),
        category: _t('myhistory.summary'),
        icon: Icons.history_rounded,
        isArabic: isAr,
        bottomWaveColor: Theme.of(context).colorScheme.surface,
        onBack: widget.onBack ?? () => Navigator.pop(context),
        actions: [
          if (!_isLoading)
            IconButton(
              tooltip: _t('common.retry'),
              onPressed: fetchCleaningRequests,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BODY
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildBody(bool isAr) {
    if (_isLoading) return _buildLoadingState(isAr);
    if (_errorMessage != null) return _buildErrorState(isAr);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        children: [
          _buildFilterChips(isAr),
          const SizedBox(height: 14),
          _buildStatsBar(isAr),
          const SizedBox(height: 18),
          if (_filteredRequests.isEmpty)
            _buildEmptyState(isAr)
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _filteredRequests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) =>
                  _buildRequestCard(_filteredRequests[i], i, isAr),
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FILTER CHIPS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildFilterChips(bool isAr) {
    final filters = [
      {
        'key': 'All',
        'label': _t('myhistory.filterAll'),
        'icon': Icons.grid_view_rounded,
      },
      {
        'key': 'Furniture',
        'label': _t('myhistory.filterFurniture'),
        'icon': Icons.chair_rounded,
      },
      {
        'key': 'Recyclable',
        'label': _t('myhistory.filterRecyclable'),
        'icon': Icons.recycling_rounded,
      },
      {
        'key': 'Food',
        'label': _t('myhistory.filterFood'),
        'icon': Icons.restaurant_rounded,
      },
      {
        'key': 'Oil',
        'label': _t('myhistory.filterOil'),
        'icon': Icons.water_drop_rounded,
      },
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final f = filters[i];
          final isSelected = _selectedFilter == f['key'];
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = f['key'] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(colors: [kGradStart, kGradMiddle])
                    : null,
                color: isSelected
                    ? null
                    : (isDark ? const Color(0xFF1A2235) : Colors.white),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? kGradMiddle
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.07)
                            : const Color(0xFFE2E8F4)),
                  width: 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: kGradStart.withValues(alpha: 0.30),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    f['icon'] as IconData,
                    size: 14,
                    color: isSelected
                        ? Colors.white
                        : (isDark
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF6B7280)),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    f['label'] as String,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white
                          : (isDark
                                ? const Color(0xFF9CA3AF)
                                : const Color(0xFF6B7280)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // STATS BAR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildStatsBar(bool isAr) {
    final stats = _statistics;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2235) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : const Color(0xFFE8EDF5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kGradStart.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: kGradStart.withValues(alpha: 0.18),
                width: 1,
              ),
            ),
            child: const Icon(Icons.eco_rounded, color: kGradStart, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('myhistory.summary'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF111827),
                  ),
                ),
                Text(
                  '${_filteredRequests.length} ${_t('myhistory.requestCountLower')}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? const Color(0xFF9CA3AF)
                        : const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          _statChip(stats['total']!, _t('myhistory.statTotal'), kGradMiddle),
          const SizedBox(width: 6),
          _statChip(
            stats['furniture']!,
            _t('myhistory.statFurniture'),
            const Color(0xFF8B5CF6),
          ),
          const SizedBox(width: 6),
          _statChip(
            stats['recyclable']!,
            _t('myhistory.statRecyclable'),
            const Color(0xFF10B981),
          ),
        ],
      ),
    );
  }

  Widget _statChip(int n, String label, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: c.withValues(alpha: isDark ? 0.15 : 0.08),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: c.withValues(alpha: 0.22), width: 1),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$n',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: c),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: c),
        ),
      ],
    ),
  );

  // ══════════════════════════════════════════════════════════════════════════
  // REQUEST CARD
  // ══════════════════════════════════════════════════════════════════════════

  static const _cardShades = [
    (g1: Color(0xFF062040), g2: Color(0xFF094A88)),
    (g1: Color(0xFF094A88), g2: Color(0xFF0D3B6E)),
    (g1: Color(0xFF0D3B6E), g2: Color(0xFF062040)),
    (g1: Color(0xFF083358), g2: Color(0xFF0A5AA0)),
    (g1: Color(0xFF0A5AA0), g2: Color(0xFF062040)),
    (g1: Color(0xFF062040), g2: Color(0xFF0A5AA0)),
  ];

  Widget _buildRequestCard(
    myRequestThinkgreenModel request,
    int index,
    bool isAr,
  ) {
    final statusColor = _getStatusColor(request.statusNameEn);
    final shade = _cardShades[index % _cardShades.length];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2235) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : const Color(0xFFE2E8F4),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: kGradStart.withValues(alpha: isDark ? 0.15 : 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Left navy panel ──
              Container(
                width: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [shade.g1, shade.g2],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 2.5,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF8B6000),
                              kGold,
                              Color(0xFF8B6000),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -14,
                      right: -14,
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.05),
                        ),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _getRequestIcon(request.wasteName),
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: kGold.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: kGold.withValues(alpha: 0.45),
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              (index + 1).toString().padLeft(2, '0'),
                              style: const TextStyle(
                                color: kGold,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Right content ──
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: Ref badge + Status
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: kGoldLight,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: kGold.withValues(alpha: 0.40),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.tag_rounded,
                                  color: kGold,
                                  size: 8,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  request.refNo,
                                  style: const TextStyle(
                                    color: Color(0xFFD4861A),
                                    fontSize: 7.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.25),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.circle, color: statusColor, size: 6),
                                const SizedBox(width: 3),
                                Text(
                                  isAr
                                      ? request.statusNameAr
                                      : request.statusNameEn,
                                  style: TextStyle(
                                    fontSize: 7.5,
                                    fontWeight: FontWeight.w800,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Request type name
                      Text(
                        request.requestTypeStr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF111827),
                          height: 1.3,
                          letterSpacing: -0.2,
                        ),
                      ),

                      const SizedBox(height: 2),

                      // Waste name
                      Text(
                        request.wasteName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF6B7280),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Info row
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 10,
                            color: isDark
                                ? const Color(0xFF9CA3AF)
                                : const Color(0xFF6B7280),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            request.submitTimeStr,
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : const Color(0xFF6B7280),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Icon(
                            Icons.person_rounded,
                            size: 10,
                            color: isDark
                                ? const Color(0xFF9CA3AF)
                                : const Color(0xFF6B7280),
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              request.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark
                                    ? const Color(0xFF9CA3AF)
                                    : const Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _showRequestDetails(request, isAr),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.06)
                                      : kGradStart.withValues(alpha: 0.07),
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: kGradStart.withValues(alpha: 0.18),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.info_outline_rounded,
                                      size: 13,
                                      color: kGradStart,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _t('myhistory.details'),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: kGradStart,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => _showLocationOnMap(request, isAr),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [kGradStart, kGradMiddle],
                                ),
                                borderRadius: BorderRadius.circular(9),
                                boxShadow: [
                                  BoxShadow(
                                    color: kGradStart.withValues(alpha: 0.30),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DETAILS BOTTOM SHEET
  // ══════════════════════════════════════════════════════════════════════════
  void _showRequestDetails(myRequestThinkgreenModel request, bool isAr) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A2235) : Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.2)
                      : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 20,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t('myhistory.requestDetails'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            request.refNo,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        Icons.confirmation_number_rounded,
                        _t('myhistory.refNo'),
                        request.refNo,
                      ),
                      _buildDetailRow(
                        Icons.person_rounded,
                        _t('myhistory.customerName'),
                        request.customerName,
                      ),
                      _buildDetailRow(
                        Icons.phone_rounded,
                        _t('myhistory.mobile'),
                        request.customerMobile,
                      ),
                      _buildDetailRow(
                        Icons.assignment_rounded,
                        _t('myhistory.requestType'),
                        request.requestTypeStr,
                      ),
                      _buildDetailRow(
                        Icons.delete_rounded,
                        _t('myhistory.wasteType'),
                        request.wasteName,
                      ),
                      _buildDetailRow(
                        Icons.inbox_rounded,
                        _t('myhistory.binType'),
                        request.binTypeName,
                      ),
                      _buildDetailRow(
                        Icons.info_rounded,
                        _t('myhistory.status'),
                        isAr ? request.statusNameAr : request.statusNameEn,
                        valueColor: _getStatusColor(request.statusNameEn),
                      ),
                      _buildDetailRow(
                        Icons.access_time_rounded,
                        _t('myhistory.submitTime'),
                        request.submitTimeStr,
                      ),
                      if (request.comments.isNotEmpty)
                        _buildDetailRow(
                          Icons.comment_rounded,
                          _t('myhistory.comments'),
                          request.comments,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F1629) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFFE8EDF5),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kGradStart.withValues(alpha: isDark ? 0.20 : 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: kGradMiddle, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    color: isDark
                        ? const Color(0xFF9CA3AF)
                        : const Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color:
                        valueColor ??
                        (isDark ? Colors.white : const Color(0xFF111827)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════════════════════
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'submitted':
        return const Color(0xFF3B82F6);
      case 'approved':
        return const Color(0xFF10B981);
      case 'in progress':
        return const Color(0xFFF59E0B);
      case 'completed':
        return const Color(0xFF8B5CF6);
      case 'rejected':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6B7280);
    }
  }

  IconData _getRequestIcon(String wasteName) {
    final name = wasteName.toLowerCase();
    if (name.contains('furniture')) return Icons.chair_rounded;
    if (name.contains('recyclable')) return Icons.recycling_rounded;
    if (name.contains('food')) return Icons.restaurant_rounded;
    if (name.contains('oil')) return Icons.water_drop_rounded;
    return Icons.delete_rounded;
  }

  void _showLocationOnMap(myRequestThinkgreenModel request, bool isAr) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.location_on_rounded,
              color: Colors.white,
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _t('myhistory.location')
                    .replaceAll('{x}', '${request.locationX}')
                    .replaceAll('{y}', '${request.locationY}'),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: kGradStart,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // STATES: LOADING / ERROR / EMPTY
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLoadingState(bool isAr) {
    return SizedBox(
      height: 420,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: kGradStart.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: kGradStart.withValues(alpha: 0.20),
                  width: 2,
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(
                  color: kGradMiddle,
                  strokeWidth: 2.5,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _t('myhistory.loading'),
              style: TextStyle(
                fontSize: 14,
                color: isDark
                    ? const Color(0xFF9CA3AF)
                    : const Color(0xFF6B7280),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _t('thinkgreen.title'),
              style: TextStyle(
                fontSize: 11,
                color: kGradMiddle.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(bool isAr) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFFF1F2),
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              size: 36,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _t('myhistory.failedToLoad'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2235) : const Color(0xFFF4F7FB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE8EDF5)),
            ),
            child: Text(
              _errorMessage ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: isDark
                    ? const Color(0xFF9CA3AF)
                    : const Color(0xFF6B7280),
              ),
            ),
          ),
          const SizedBox(height: 22),
          GestureDetector(
            onTap: fetchCleaningRequests,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: kGradStart.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.refresh_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _t('myhistory.tryAgain'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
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

  Widget _buildEmptyState(bool isAr) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradStart.withValues(alpha: 0.08),
              border: Border.all(
                color: kGradStart.withValues(alpha: 0.20),
                width: 2,
              ),
            ),
            child: Icon(
              _searchQuery.isNotEmpty
                  ? Icons.search_off_rounded
                  : Icons.inbox_rounded,
              size: 36,
              color: kGradMiddle,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            _t('myhistory.noRequests'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? _t('myhistory.tryDifferent')
                : _t('myhistory.noRequestsFilter'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
