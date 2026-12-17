import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/inspector/inspector_manjami_model.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/inspector_manjami_provider.dart';
import 'package:smartfujairah/screens/thinkgreen/inspector/manjami_collection_detail_screen.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';

class ManjamiInspectorProceedScreen extends ConsumerStatefulWidget {
  const ManjamiInspectorProceedScreen({super.key});

  @override
  ConsumerState<ManjamiInspectorProceedScreen> createState() =>
      _ManjamiInspectorProceedScreenState();
}

final TextEditingController _searchController = TextEditingController();

class _ManjamiInspectorProceedScreenState
    extends ConsumerState<ManjamiInspectorProceedScreen> {
  String selectedYear = DateTime.now().year.toString();

  DateTime? startDate;
  DateTime? endDate;
  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {});
    });
    Future.microtask(() {
      ref
          .read(inspectorManjamiProvider.notifier)
          .loadInspectorProceedList(year: selectedYear);
    });
  }

  Future<void> _selectDateRange() async {
    final selectedYearInt = int.parse(selectedYear);

    final yearStart = DateTime(selectedYearInt, 1, 1);
    final yearEnd = selectedYearInt == DateTime.now().year
        ? DateTime.now()
        : DateTime(selectedYearInt, 12, 31);

    final result = await showDateRangePicker(
      context: context,

      firstDate: yearStart,

      lastDate: yearEnd,

      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(start: startDate!, end: endDate!)
          : DateTimeRange(start: yearStart, end: yearEnd),

      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(primary: kGradStart),
          ),
          child: child!,
        );
      },
    );

    if (result != null) {
      setState(() {
        startDate = result.start;
        endDate = result.end;
      });

      ref
          .read(inspectorManjamiProvider.notifier)
          .filterProceedByDate(startDate, endDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final notifier = ref.read(languageProvider.notifier);

    final isArabic = lang.isRTL;
    final manjamiState = ref.watch(inspectorManjamiProvider);

    final data = manjamiState.items;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xff090E1A)
            : const Color(0xffF4F7FC),

        body: Column(
          children: [
            ExecutiveHeader(
              title: notifier.t('inspector.completedRequests'),
              subtitle: notifier
                  .t('inspector.requestCount')
                  .replaceAll('{count}', '${data.length}'),
              category: notifier.t('inspector.title'),
              icon: Icons.assignment_turned_in_outlined,
              isArabic: isArabic,
              bottomWaveColor: Theme.of(context).colorScheme.surface,
              onBack: () => Navigator.pop(context),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              decoration: BoxDecoration(
                color: ThinkGreenScreenColors.cardSurface(context),
                border: Border(
                  bottom: BorderSide(
                    color: ThinkGreenScreenColors.border(context),
                  ),
                ),
              ),

              child: Column(
                children: [
                  /// Search Bar
                  Container(
                    height: 48,

                    decoration: BoxDecoration(
                      color: ThinkGreenScreenColors.inputSurface(context),
                      borderRadius: BorderRadius.circular(25),
                    ),

                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        ref
                            .read(inspectorManjamiProvider.notifier)
                            .search(value);
                      },
                      decoration: InputDecoration(
                        hintText: notifier.t('inspector.searchHint'),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  ref
                                      .read(inspectorManjamiProvider.notifier)
                                      .search("");
                                  setState(() {});
                                },
                              )
                            : null,
                        border: InputBorder.none,
                      ),
                    ),
                  ),

                  /// FILTER SECTION
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(12),

                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .15),

                      borderRadius: BorderRadius.circular(20),

                      border: Border.all(
                        color: Colors.white.withValues(alpha: .2),
                      ),
                    ),

                    child: Column(
                      children: [
                        Row(
                          children: [
                            /// YEAR FILTER
                            Expanded(
                              child: Container(
                                height: 45,

                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),

                                decoration: BoxDecoration(
                                  color: Colors.white,

                                  borderRadius: BorderRadius.circular(16),
                                ),

                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedYear,

                                    icon: const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: kGradStart,
                                    ),

                                    isExpanded: true,

                                    items: [
                                      for (
                                        int year = DateTime.now().year;
                                        year >= 2018;
                                        year--
                                      )
                                        DropdownMenuItem(
                                          value: year.toString(),

                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.calendar_today,
                                                size: 16,
                                                color: kGradStart,
                                              ),

                                              const SizedBox(width: 8),

                                              Text(
                                                year.toString(),

                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],

                                    onChanged: (value) {
                                      if (value == null) return;

                                      setState(() {
                                        selectedYear = value;

                                        startDate = null;

                                        endDate = null;
                                      });

                                      ref
                                          .read(
                                            inspectorManjamiProvider.notifier,
                                          )
                                          .loadInspectorProceedList(
                                            year: selectedYear,
                                          );
                                    },
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 10),

                            /// DATE RANGE BUTTON
                            InkWell(
                              onTap: _selectDateRange,

                              borderRadius: BorderRadius.circular(16),

                              child: Container(
                                height: 45,

                                width: 52,

                                decoration: BoxDecoration(
                                  color: Colors.white,

                                  borderRadius: BorderRadius.circular(16),
                                ),

                                child: const Icon(
                                  Icons.date_range_rounded,

                                  color: kGradStart,
                                ),
                              ),
                            ),

                            if (startDate != null || endDate != null)
                              const SizedBox(width: 8),

                            /// CLEAR FILTER
                            if (startDate != null || endDate != null)
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    startDate = null;

                                    endDate = null;
                                  });

                                  ref
                                      .read(inspectorManjamiProvider.notifier)
                                      .filterProceedByDate(null, null);
                                },

                                borderRadius: BorderRadius.circular(16),

                                child: Container(
                                  height: 45,

                                  width: 45,

                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: .15),

                                    borderRadius: BorderRadius.circular(16),
                                  ),

                                  child: const Icon(
                                    Icons.clear,

                                    color: Colors.red,
                                  ),
                                ),
                              ),
                          ],
                        ),

                        /// SELECTED DATE DISPLAY
                        if (startDate != null && endDate != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),

                            child: Container(
                              width: double.infinity,

                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),

                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .9),

                                borderRadius: BorderRadius.circular(14),
                              ),

                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.filter_alt,
                                    size: 18,
                                    color: kGradStart,
                                  ),

                                  const SizedBox(width: 8),

                                  Expanded(
                                    child: Text(
                                      "${startDate!.day}/${startDate!.month}/${startDate!.year}"
                                      "  -  "
                                      "${endDate!.day}/${endDate!.month}/${endDate!.year}",

                                      style: const TextStyle(
                                        color: kGradStart,

                                        fontWeight: FontWeight.bold,

                                        fontSize: 13,
                                      ),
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

            /// LIST
            Expanded(
              child: manjamiState.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () {
                        return ref
                            .read(inspectorManjamiProvider.notifier)
                            .loadInspectorProceedList(year: selectedYear);
                      },

                      child: data.isEmpty
                          ? Center(
                              child: Text(notifier.t('inspector.noRequests')),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),

                              itemCount: data.length,

                              itemBuilder: (_, index) {
                                return _buildCard(
                                  data[index],
                                  isDark,
                                  isArabic,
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

  Widget _buildCard(InspectorManjamiItem item, bool isDark, bool isArabic) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),

      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                InspectorManjamiDetailScreen(item: item, isProceed: true),
          ),
        );
      },

      child: Container(
        margin: const EdgeInsets.only(bottom: 16),

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: isDark ? const Color(0xff182235) : Colors.white,

          borderRadius: BorderRadius.circular(22),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // User Header
            Row(
              children: [
                Container(
                  height: 55,
                  width: 55,

                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle],
                    ),

                    shape: BoxShape.circle,
                  ),

                  child: Center(
                    child: Text(
                      item.empName.isNotEmpty
                          ? item.empName.characters.first
                          : "U",

                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        item.empName,

                        maxLines: 2,

                        overflow: TextOverflow.ellipsis,

                        style: TextStyle(
                          fontSize: 16,

                          fontWeight: FontWeight.w800,

                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Row(
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 14,
                            color: Colors.grey,
                          ),

                          const SizedBox(width: 5),

                          Text(
                            item.empMobile,

                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: .15),

                    borderRadius: BorderRadius.circular(20),
                  ),

                  child: const Text(
                    "Completed",

                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Request Information
            Container(
              padding: const EdgeInsets.all(12),

              decoration: BoxDecoration(
                color: isDark ? Colors.black12 : const Color(0xffF6F8FC),

                borderRadius: BorderRadius.circular(14),
              ),

              child: Row(
                children: [
                  Expanded(
                    child: _miniItem(
                      Icons.confirmation_number_outlined,
                      "REF",
                      item.refNo,
                      isDark,
                    ),
                  ),

                  Expanded(
                    child: _miniItem(
                      Icons.delete_outline,
                      "BIN",
                      item.binTagID,
                      isDark,
                    ),
                  ),

                  Expanded(
                    child: _miniItem(
                      Icons.calendar_today_outlined,
                      "DATE",
                      item.requestDate,
                      isDark,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                const Icon(Icons.comment_outlined, size: 16, color: kGradStart),

                const SizedBox(width: 6),

                Expanded(
                  child: Text(
                    item.comments,

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      fontSize: 12,

                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: Colors.grey,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniItem(IconData icon, String title, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: kGradStart),

            const SizedBox(width: 4),

            Text(
              title,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),

        const SizedBox(height: 4),

        Text(
          value,

          maxLines: 1,

          overflow: TextOverflow.ellipsis,

          style: TextStyle(
            fontSize: 12,

            fontWeight: FontWeight.bold,

            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }
}
