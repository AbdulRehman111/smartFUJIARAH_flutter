import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/providers/thinkgreen/inspector_manjami_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/location_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/manjami_provider.dart';
import 'package:smartfujairah/widgets/common/bottom_sheet_response.dart';

import 'package:smartfujairah/models/inspector/inspector_manjami_model.dart';

class InspectorManjamiDetailScreen extends ConsumerStatefulWidget {
  final InspectorManjamiItem item;
  final bool isProceed;

  const InspectorManjamiDetailScreen({
    super.key,
    required this.item,
    this.isProceed = false,
  });

  @override
  ConsumerState<InspectorManjamiDetailScreen> createState() =>
      _InspectorManjamiDetailScreenState();
}

class _InspectorManjamiDetailScreenState
    extends ConsumerState<InspectorManjamiDetailScreen> {
  final quantityController = TextEditingController();

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(currentLocationProvider.notifier).getLocation();
      // Load manjami data so empBinDetails & financeNo are available
      ref.read(manjamiProvider.notifier).init();
    });
  }

  @override
  void dispose() {
    RouteTracker.popScreen();
    quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    final lang = ref.watch(languageProvider);
    final langNotifier = ref.read(languageProvider.notifier);
    final isArabic = lang.isRTL;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xff090E1A)
            : const Color(0xffF5F7FB),
        body: Column(
          children: [
            ExecutiveHeader(
              title: langNotifier.t('inspector.details'),
              subtitle: langNotifier.t('inspector.collectionLocation'),
              category: langNotifier.t('inspector.title'),
              icon: Icons.assignment_rounded,
              isArabic: isArabic,
              bottomWaveColor: Theme.of(context).colorScheme.surface,
            ),
            Expanded(child: _buildBody(item, isDark, isArabic)),
          ],
        ),
      ),
    );
  }

  Widget _locationCard(InspectorManjamiItem item, bool isDark, bool isArabic) {
    final langNotifier = ref.read(languageProvider.notifier);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [headerDark, headerPrimary, headerSecondary],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: headerPrimary.withValues(alpha: .30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 45,
                width: 45,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      langNotifier.t('inspector.collectionLocation'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      langNotifier.t('inspector.gpsCoordinates'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  langNotifier.t('inspector.gps'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _locationValue(
                  icon: Icons.north,
                  title: "Latitude",
                  value: item.locationX.toString(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _locationValue(
                  icon: Icons.east,
                  title: "Longitude",
                  value: item.locationY.toString(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.navigation_outlined, size: 20),
              label: Text(
                langNotifier.t('inspector.getDirection'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: headerPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              onPressed: () {
                openDirection(item.locationX, item.locationY);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationValue({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: Colors.white70),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _simpleCard(bool isDark, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xff182235) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark
            ? []
            : [const BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: child,
    );
  }

  Widget _employeeCard(InspectorManjamiItem item, bool isDark, bool isArabic) {
    final langNotifier = ref.read(languageProvider.notifier);
    return _simpleCard(
      isDark,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xffE3F2FD), Color(0xffBBDEFB)],
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: headerPrimary.withValues(alpha: .2),
                width: 2,
              ),
            ),
            child: Center(
              child: Text(
                item.empName.isNotEmpty ? item.empName.substring(0, 1) : "U",
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: headerPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.isProceed
                                ? Icons.check_circle_rounded
                                : Icons.pending_actions,
                            size: 14,
                            color: widget.isProceed
                                ? const Color(0xFF16A34A)
                                : Colors.orange,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            widget.isProceed
                                ? langNotifier.t('requests.completed')
                                : langNotifier.t('requests.pending'),
                            style: TextStyle(
                              color: widget.isProceed
                                  ? const Color(0xFF16A34A)
                                  : Colors.orange,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.empName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: headerPrimary.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.phone_outlined,
                        size: 15,
                        color: headerPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.empMobile,
                      style: TextStyle(
                        color: isDark ? Colors.white70 : Colors.grey[700],
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: headerPrimary.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.person_outline,
              color: headerPrimary,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(IconData icon, String title, bool isDark) {
    return Row(
      children: [
        Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [headerPrimary, headerSecondary],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _cardContainer(bool isDark, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xff182235) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .05),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: child,
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String title,
    required String value,
    required bool isDark,
    bool multiline = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xff222E43) : const Color(0xffF7F9FD),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: headerPrimary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: headerPrimary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value.isEmpty ? "-" : value,
                  maxLines: multiline ? 4 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _requestInfoCard(
    InspectorManjamiItem item,
    bool isDark,
    bool isArabic,
  ) {
    return _cardContainer(
      isDark,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            Icons.assignment_outlined,
            ref.read(languageProvider.notifier).t('inspector.requestInfo'),
            isDark,
          ),
          const SizedBox(height: 16),
          _infoRow(
            icon: Icons.confirmation_number_outlined,
            title: ref.read(languageProvider.notifier).t('inspector.reference'),
            value: item.refNo,
            isDark: isDark,
          ),
          _infoRow(
            icon: Icons.delete_outline,
            title: ref.read(languageProvider.notifier).t('inspector.bin'),
            value: item.binTagID,
            isDark: isDark,
          ),
          _infoRow(
            icon: Icons.calendar_today_outlined,
            title: ref.read(languageProvider.notifier).t('inspector.date'),
            value: item.requestDate,
            isDark: isDark,
          ),
          _infoRow(
            icon: Icons.comment_outlined,
            title: ref.read(languageProvider.notifier).t('inspector.comments'),
            value: item.comments,
            isDark: isDark,
            multiline: true,
          ),
        ],
      ),
    );
  }

  Widget _quantityCard(bool isDark, bool isArabic) {
    final item = widget.item;
    final qty = double.tryParse('${item.collectedQuantity}') ?? 0;

    return _cardContainer(
      isDark,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            Icons.scale_outlined,
            ref.read(languageProvider.notifier).t('inspector.collectedQty'),
            isDark,
          ),
          const SizedBox(height: 16),
          if (widget.isProceed)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xff222E43)
                    : const Color(0xffF7F9FD),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: qty > 0
                      ? const Color(0xFF16A34A).withValues(alpha: .3)
                      : Colors.orange.withValues(alpha: .3),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: qty > 0
                          ? const Color(0xFF16A34A).withValues(alpha: .12)
                          : Colors.orange.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      qty > 0
                          ? Icons.check_circle_rounded
                          : Icons.info_outline_rounded,
                      color: qty > 0 ? const Color(0xFF16A34A) : Colors.orange,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${item.collectedQuantity} KG',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
            )
          else
            TextField(
              controller: quantityController,
              keyboardType: TextInputType.number,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: ref
                    .read(languageProvider.notifier)
                    .t('inspector.enterCollectedQty'),
                prefixIcon: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: headerPrimary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.delete_outline, color: headerPrimary),
                ),
                filled: true,
                fillColor: isDark
                    ? const Color(0xff222E43)
                    : const Color(0xffF7F9FD),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: headerPrimary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _closeButton(InspectorManjamiItem item, bool isArabic) {
    // Watch the manjami provider so button reacts when data loads
    final manjamiState = ref.watch(manjamiProvider);

    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        icon: manjamiState.isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check_circle_outline),
        label: Text(
          manjamiState.isLoading
              ? ref.read(languageProvider.notifier).t('common.loading')
              : ref.read(languageProvider.notifier).t('inspector.closeRequest'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: headerPrimary,
          foregroundColor: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: (manjamiState.isLoading)
            ? null
            : () async {
                if (quantityController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('inspector.enterCollectedQty'),
                      ),
                    ),
                  );
                  return;
                }

                final confirmed = await DialogUtils.showCustomConfirmDialog(
                  message: ref
                      .read(languageProvider.notifier)
                      .t('inspector.confirmCloseRequest'),
                  context: context,
                  ref: ref,
                );

                if (confirmed != true) return;

                BuildContext? loaderContext;

                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (dialogContext) {
                    loaderContext = dialogContext;
                    return const Center(child: CircularProgressIndicator());
                  },
                );

                try {
                  final user = await UserPreferences.getUser();
                  final locationState = ref.read(currentLocationProvider);
                  final position = locationState.position;

                  // Read manjami state for financeNo
                  final currentManjamiState = ref.read(manjamiProvider);
                  final employeeData = currentManjamiState.data;

                  // If data still not loaded, try loading again
                  if (employeeData == null) {
                    await ref.read(manjamiProvider.notifier).init();
                    // Re-read after loading
                    final refreshedState = ref.read(manjamiProvider);
                    if (refreshedState.data == null) {
                      if (loaderContext != null) {
                        Navigator.of(loaderContext!).pop();
                      }
                      DialogUtils.showErrorSnackbar(
                        ref
                            .read(languageProvider.notifier)
                            .t('inspector.unableLoadEmployee'),
                        context,
                      );
                      return;
                    }
                  }

                  // Re-read to get latest state
                  final finalState = ref.read(manjamiProvider);
                  final empData = finalState.data;

                  final String? financeNo =
                      empData?.empBinDetails?.isNotEmpty == true
                      ? empData!.empBinDetails!.first.encryptedFinanceNo
                      : null;

                  if (financeNo == null || financeNo.isEmpty) {
                    if (loaderContext != null) {
                      Navigator.of(loaderContext!).pop();
                    }

                    DialogUtils.showErrorSnackbar(
                      ref
                          .read(languageProvider.notifier)
                          .t('inspector.financeNoUnavailable'),
                      context,
                    );
                    return;
                  }

                  if (position == null) {
                    if (loaderContext != null) {
                      Navigator.of(loaderContext!).pop();
                    }

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ref
                              .read(languageProvider.notifier)
                              .t('inspector.unableGetLocation'),
                        ),
                      ),
                    );
                    return;
                  }

                  final response = await ref
                      .read(inspectorManjamiProvider.notifier)
                      .closeManjamiRequest(
                        userId: user!.encryptedUserID,
                        locX: position.latitude.toString(),
                        locY: position.longitude.toString(),
                        locX1: item.locationX.toString(),
                        locY1: item.locationY.toString(),
                        quantity: quantityController.text.trim(),
                        reqId: item.reqID,
                        financialNo: financeNo,
                      );

                  if (response != null) {
                    if (loaderContext != null) {
                      Navigator.of(loaderContext!).pop();
                    }

                    await Future.delayed(const Duration(milliseconds: 300));

                    await showSuccessBottomSheet(
                      context,
                      message: ref
                          .read(languageProvider.notifier)
                          .t('inspector.requestClosed'),
                      refNo: item.refNo,
                      isAr: isArabic,
                    );

                    await ref
                        .read(inspectorManjamiProvider.notifier)
                        .loadInspectorCollectionManjami();

                    if (mounted) {
                      Navigator.pop(context);
                    }
                  } else {
                    if (loaderContext != null) {
                      Navigator.of(loaderContext!).pop();
                    }

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: Colors.red,
                        content: Text(
                          ref
                              .read(languageProvider.notifier)
                              .t('inspector.closeFailed'),
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (loaderContext != null) {
                    Navigator.of(loaderContext!).pop();
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.red,
                      content: Text(e.toString()),
                    ),
                  );
                }
              },
      ),
    );
  }

  Widget _buildBody(InspectorManjamiItem item, bool isDark, bool isArabic) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _locationCard(item, isDark, isArabic),
          const SizedBox(height: 16),
          _employeeCard(item, isDark, isArabic),
          const SizedBox(height: 16),
          _requestInfoCard(item, isDark, isArabic),
          const SizedBox(height: 20),
          _quantityCard(isDark, isArabic),
          const SizedBox(height: 25),
          if (!widget.isProceed) _closeButton(item, isArabic),
        ],
      ),
    );
  }
}
