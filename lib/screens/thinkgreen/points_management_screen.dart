import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:animate_do/animate_do.dart';
import 'package:smartfujairah/core/constants/colors.dart';

import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class PointsManagementScreen extends ConsumerStatefulWidget {
  final double totalPoints;
  final VoidCallback? onBack;
  final String username;
  final String userType;
  final String userMobile;
  final String userId;

  const PointsManagementScreen({
    super.key,
    required this.totalPoints,
    this.onBack,
    required this.username,
    required this.userType,
    required this.userMobile,
    required this.userId,
  });

  @override
  ConsumerState<PointsManagementScreen> createState() =>
      _PointsManagementScreenState();
}

class _PointsManagementScreenState
    extends ConsumerState<PointsManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otherServiceController = TextEditingController();

  String _t(String key) => ref.read(languageProvider.notifier).t(key);

  int? _selectedRedeemTypeId;
  bool _isSubmitting = false;

  // 4 Redeem Types with 100 points each
  final List<Map<String, dynamic>> _redeemTypes = [
    {
      'id': 1,
      'nameEn': 'Morjan Visit',
      'nameAr': 'زيارة المرجان',
      'descEn': 'Request Morgan Visit',
      'descAr': 'طلب زيارة المرجان',
      'icon': Icons.apartment_rounded,
      'color': Color(0xFFEF4444),
      'pointsRequired': 100,
    },
    {
      'id': 2,
      'nameEn': 'Voluntary Hours',
      'nameAr': 'ساعات التطوع',
      'descEn': 'Volunteer time contribution',
      'descAr': 'مساهمة وقت التطوع',
      'icon': Icons.volunteer_activism,
      'color': Color(0xFF3B82F6),
      'pointsRequired': 100,
    },
    {
      'id': 3,
      'nameEn': 'Events and Programs',
      'nameAr': 'الفعاليات والبرامج',
      'descEn': 'Events and Programs cooperation',
      'descAr': 'التعاون في الفعاليات والبرامج',
      'icon': Icons.event,
      'color': Color(0xFF10B981),
      'pointsRequired': 100,
    },
    {
      'id': 4,
      'nameEn': 'Others',
      'nameAr': 'أخرى',
      'descEn': 'Other services (please specify)',
      'descAr': 'خدمات أخرى (يرجى التحديد)',
      'icon': Icons.more_horiz,
      'color': Color(0xFFF59E0B),
      'pointsRequired': 100,
    },
  ];

  @override
  void dispose() {
    _otherServiceController.dispose();
    super.dispose();
  }

  void _submitRedeemRequest() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedRedeemTypeId == null) {
        _showErrorSnackbar('Please select a redeem type');
        return;
      }

      // Check if "Others" is selected and field is empty
      if (_selectedRedeemTypeId == 4 &&
          _otherServiceController.text.trim().isEmpty) {
        _showErrorSnackbar('Please specify other service details');
        return;
      }

      final selectedType = _redeemTypes.firstWhere(
        (type) => type['id'] == _selectedRedeemTypeId,
      );
      final pointsRequired = selectedType['pointsRequired'];

      // Validate if user has enough points
      if (widget.totalPoints < pointsRequired) {
        _showErrorSnackbar(
          'Insufficient points. Required: $pointsRequired points, Available: ${widget.totalPoints} points',
        );
        return;
      }

      setState(() {
        _isSubmitting = true;
      });

      try {
        // Prepare other service text
        final String deviceID = await getAppDeviceId();
        final otherService = _selectedRedeemTypeId == 4
            ? _otherServiceController.text.trim()
            : '';

        // Print debug info
        debugPrint("📋 ===== POINTS REDEEM REQUEST =====");
        debugPrint("📌 Redeem Type ID: $_selectedRedeemTypeId");
        debugPrint("📌 Redeem Type: ${selectedType['nameEn']}");
        debugPrint("📌 Points Required: $pointsRequired");
        if (_selectedRedeemTypeId == 4) {
          debugPrint("📌 Other Service: $otherService");
        }
        debugPrint("📌 Total Points Available: ${widget.totalPoints}");
        debugPrint("📋 ==================================");
        final redeemTypeId = _selectedRedeemTypeId?.toString() ?? "";
        final result = await Apis.applyForIncentive(
          userId: widget.userId,
          customerMobile: widget.userMobile,
          customerType: widget.userType,
          deviceId: deviceID,
          others: otherService ?? "",
          incentiveType: redeemTypeId,
          customerName: widget.username,
        );

        debugPrint("❌ API call result: $result");
        // ✅ Show thanks dialog if API succeeded
        if (result != null && (result['IsSucsess'] ?? false)) {
          await Future.delayed(const Duration(seconds: 2));
          setState(() {
            _isSubmitting = false;
          });

          // Convert Result to String safely
          final refNo = result['Result']?.toString();

          _showSuccessDialog(pointsRequired, refNo);
        } else {
          debugPrint("❌ Feedback API failed or returned null");
        }
      } catch (e) {
        setState(() {
          _isSubmitting = false;
        });
        _showErrorSnackbar('Failed to submit request: $e');
        debugPrint("❌ Error: $e");
      }
    }
  }

  void _showSuccessDialog(int redeemedPoints, String? referenceNumber) {
    final successMessage = referenceNumber != null
        ? _t('points.redeemSuccessRef')
              .replaceAll('{points}', '$redeemedPoints')
              .replaceAll('{ref}', referenceNumber)
        : _t('points.redeemSuccess').replaceAll('{points}', '$redeemedPoints');

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 48,
                  semanticLabel: 'Icon',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                ref
                    .read(languageProvider.notifier)
                    .t('points.requestSubmitted'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: ThinkGreenScreenColors.primaryText(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                successMessage,
                style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kBrand,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    ref.read(languageProvider.notifier).t('common.ok'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageStatus = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final isArabic = languageStatus.isRTL;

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
                        topLeft: Radius.circular(30),
                        topRight: Radius.circular(30),
                      ),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          _buildPointsBalanceSection(isArabic),
                          const SizedBox(height: 16),
                          _buildRedeemTypesSection(isArabic),
                          const SizedBox(height: 16),
                          _buildFormSection(isArabic),
                        ],
                      ),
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
      title: languageNotifier.t('points.title'),
      subtitle: languageNotifier.t('points.rewardPoints'),
      category: languageNotifier.t('thinkgreen.title'),
      icon: Icons.loyalty_rounded,
      isArabic: isArabic,
      useSafeArea: false,
      bottomWaveColor: Theme.of(context).colorScheme.surface,
      onBack: widget.onBack ?? () => Navigator.pop(context),
    );
  }

  Widget _buildPointsBalanceSection(bool isArabic) {
    return FadeInUp(
      duration: const Duration(milliseconds: 500),
      delay: const Duration(milliseconds: 100),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: ZoomIn(
          duration: const Duration(milliseconds: 600),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [headerDark, headerPrimary, headerSecondary],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: kBrand.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.diamond,
                          color: Color(0xFFFBBF24),
                          size: 24,
                          semanticLabel: 'diamond Icon',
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
                                  .t('points.balance'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBBF24),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.verified,
                                    color: Colors.white,
                                    size: 10,
                                    semanticLabel: 'verified Icon',
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _t('points.rewardPoints'),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Points Display
                  Column(
                    children: [
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('points.available'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFFBBF24),
                              size: 28,
                              semanticLabel: 'star Icon',
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.totalPoints.toString(),
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              ref
                                  .read(languageProvider.notifier)
                                  .t('points.pts'),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Info Banner
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Color(0xFFFBBF24),
                          size: 18,
                          semanticLabel: 'info Icon',
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _t('points.usePoints'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRedeemTypesSection(bool isArabic) {
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 200),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                ref.read(languageProvider.notifier).t('points.selectType'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ThinkGreenScreenColors.primaryText(context),
                ),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.85,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _redeemTypes.length,
              itemBuilder: (context, index) {
                final type = _redeemTypes[index];
                return _buildRedeemTypeCard(
                  context: context,
                  type: type,
                  isArabic: isArabic,
                  index: index,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRedeemTypeCard({
    required BuildContext context,
    required Map<String, dynamic> type,
    required bool isArabic,
    required int index,
  }) {
    final isSelected = _selectedRedeemTypeId == type['id'];

    return FadeIn(
      duration: Duration(milliseconds: 600 + (index * 100)),
      delay: Duration(milliseconds: 300 + (index * 50)),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedRedeemTypeId = type['id'];
          });
          debugPrint(
            "📌 Selected Redeem Type: ${type['id']} - ${type['nameEn']}",
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      type['color'],
                      type['color'].withValues(alpha: 0.8),
                    ],
                  )
                : null,
            color: isSelected
                ? null
                : ThinkGreenScreenColors.cardSurface(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? type['color']
                  : ThinkGreenScreenColors.border(context),
              width: isSelected ? 3 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? type['color'].withValues(alpha: 0.3)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: isSelected ? 16 : 8,
                offset: Offset(0, isSelected ? 6 : 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.2)
                        : type['color'].withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.3)
                          : type['color'].withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    type['icon'],
                    color: isSelected ? Colors.white : type['color'],
                    size: 24,
                    semanticLabel: 'Icon',
                  ),
                ),
                const SizedBox(height: 5),

                // Title
                Text(
                  isArabic ? type['nameAr'] : type['nameEn'],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isSelected
                        ? Colors.white
                        : ThinkGreenScreenColors.primaryText(context),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),

                // Description
                Text(
                  isArabic ? type['descAr'] : type['descEn'],
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.9)
                        : const Color(0xFF6B7280),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),

                // Points Required Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.2)
                        : type['color'].withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.3)
                          : type['color'].withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star,
                        color: isSelected ? Colors.white : type['color'],
                        size: 10,
                        semanticLabel: 'star Icon',
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${type['pointsRequired']}',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : type['color'],
                        ),
                      ),
                    ],
                  ),
                ),

                // Selection Indicator
                if (isSelected) ...[
                  const SizedBox(height: 3),
                  const Icon(
                    Icons.check_circle,
                    color: Colors.white,
                    size: 16,
                    semanticLabel: 'check_circle Icon',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormSection(bool isArabic) {
    final isOthersSelected = _selectedRedeemTypeId == 4;

    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 400),
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ThinkGreenScreenColors.cardSurface(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ref.read(languageProvider.notifier).t('points.details'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ThinkGreenScreenColors.primaryText(context),
                ),
              ),
              const SizedBox(height: 20),

              // Show "Other Service" field only when "Others" is selected
              if (isOthersSelected) ...[
                _buildOtherServiceField(isArabic),
                const SizedBox(height: 20),
              ],

              // Info box showing points cost
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kBrand.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: kBrand.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: kBrand.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.info_outline,
                        color: kBrand,
                        size: 20,
                        semanticLabel: 'Info Icon',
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
                                .t('points.cost'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: kBrand,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Color(0xFFFBBF24),
                                size: 16,
                                semanticLabel: 'star Icon',
                              ),
                              const SizedBox(width: 4),
                              Text(
                                ref
                                    .read(languageProvider.notifier)
                                    .t('points.hundred'),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: ThinkGreenScreenColors.primaryText(
                                    context,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildSubmitButton(isArabic),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtherServiceField(bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: kBrand.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.edit_note,
                color: kBrand,
                size: 18,
                semanticLabel: 'edit Icon',
              ),
            ),
            const SizedBox(width: 8),
            Text(
              ref.read(languageProvider.notifier).t('points.otherService'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: ThinkGreenScreenColors.primaryText(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _otherServiceController,
          maxLines: 3,
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          decoration: InputDecoration(
            hintText: _t('points.otherServiceHint'),
            hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF9CA3AF)),
            filled: true,
            fillColor: ThinkGreenScreenColors.inputSurface(context),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: ThinkGreenScreenColors.border(context),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: ThinkGreenScreenColors.border(context),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kBrand, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            contentPadding: const EdgeInsets.all(14),
          ),
          validator: (value) {
            if (_selectedRedeemTypeId == 4) {
              if (value == null || value.trim().isEmpty) {
                return _t('points.specifyType');
              }
              if (value.trim().length < 5) {
                return _t('points.specifyMin');
              }
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildSubmitButton(bool isArabic) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitRedeemRequest,
        style: ElevatedButton.styleFrom(
          backgroundColor: kBrand,
          disabledBackgroundColor: kBrand.withValues(alpha: 0.5),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: _isSubmitting
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Colors.white,
                    size: 20,
                    semanticLabel: 'check_circle Icon',
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('points.confirmRedeem'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
