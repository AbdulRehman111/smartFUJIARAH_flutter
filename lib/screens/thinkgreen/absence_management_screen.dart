import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/sound_helper.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class AbsenceManagementScreen extends ConsumerStatefulWidget {
  final int remainingDays;
  final double remainingHours;
  final int consumedDays;
  final double consumedHours;
  final VoidCallback? onBack;
  final String financeNo;

  const AbsenceManagementScreen({
    super.key,
    required this.remainingDays,
    required this.remainingHours,
    required this.consumedDays,
    required this.consumedHours,
    this.onBack,
    required this.financeNo,
  });

  @override
  ConsumerState<AbsenceManagementScreen> createState() =>
      _AbsenceManagementScreenState();
}

class _AbsenceManagementScreenState
    extends ConsumerState<AbsenceManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  DateTime? _startDate;
  DateTime? _endDate;
  File? _attachment;
  bool _isSubmitting = false;
  List<dynamic> _leaveTypes = [];
  bool _isLoadingLeaveTypes = true;
  int? _selectedLeaveTypeId;
  String? _uploadedFilePath;
  bool _isLoadingUser = true;
  User? user;

  bool get _isAr => ref.read(languageProvider).isRTL;

  @override
  void initState() {
    super.initState();
    _loadLeaveTypes();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    try {
      final u = await UserPreferences.getUser();
      if (!mounted) return;
      setState(() {
        user = u;
        _isLoadingUser = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoadingUser = false);
    }
  }

  Future<void> _loadLeaveTypes() async {
    final t = ref.read(languageProvider.notifier);
    try {
      final response = await Apis.getLeaveTypes();
      if (response != null && response['IsSucsess'] == true) {
        final list = response['TypeList'] as List<dynamic>;
        setState(() {
          _leaveTypes = list;
          _isLoadingLeaveTypes = false;
          if (_leaveTypes.isNotEmpty) {
            _selectedLeaveTypeId = _leaveTypes.first['ID'];
          }
        });
      } else {
        setState(() => _isLoadingLeaveTypes = false);
        _showSnack(t.t('absence.loadTypesFailed'), isError: true);
      }
    } catch (e) {
      setState(() => _isLoadingLeaveTypes = false);
      _showSnack(t.t('absence.loadTypesFailed'), isError: true);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final t = ref.read(languageProvider.notifier);
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        final file = File(image.path);
        setState(() => _attachment = file);

        final uploadedPath = await Apis.uploadLeaveImage(file);
        if (uploadedPath != null) {
          setState(() => _uploadedFilePath = uploadedPath);
        } else {
          _showSnack(t.t('absence.uploadFailed'), isError: true);
        }
      }
    } catch (e) {
      _showSnack(t.t('absence.pickImageFailed'), isError: true);
    }
  }

  void _removeAttachment() {
    setState(() {
      _attachment = null;
      _uploadedFilePath = null;
    });
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(primary: kGradMiddle),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  int _calculateNoOfDays(DateTime start, DateTime end) {
    return end.difference(start).inDays + 1;
  }

  Future<void> _submitLeaveRequest() async {
    final t = ref.read(languageProvider.notifier);

    if (!_formKey.currentState!.validate()) return;

    if (_selectedLeaveTypeId == null) {
      _showSnack(t.t('absence.selectLeaveType'), isError: true);
      return;
    }
    if (_startDate == null) {
      _showSnack(t.t('absence.selectStartDate'), isError: true);
      return;
    }
    if (_endDate == null) {
      _showSnack(t.t('absence.selectEndDate'), isError: true);
      return;
    }
    if (_endDate!.isBefore(_startDate!)) {
      _showSnack(t.t('absence.endBeforeStart'), isError: true);
      return;
    }
    if (_attachment == null) {
      _showSnack(t.t('absence.attachRequired'), isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final String deviceID = await getAppDeviceId();

      final result = await Apis.submitLeaveRequest(
        leaveType: _selectedLeaveTypeId!,
        startDate: _startDate!,
        endDate: _endDate!,
        custIDCRM: user!.id,
        filepath: _uploadedFilePath!,
        custTypeCRM: user!.customerType,
        customerMobile: user!.mobile,
        deviceId: deviceID,
        customerName: user!.fullNameEn,
        noOfDays: _calculateNoOfDays(_startDate!, _endDate!).toString(),
        userId: widget.financeNo,
      );

      final isSuccess = result?['IsSucsess'] ?? false;
      final leaveId = result?['Result'];
      final errorMessage = result?['ErrorMessage'];

      if (isSuccess) {
        await SoundHelper.playSuccess();
        _showSuccessSheet(t, leaveId);
      } else {
        _showSnack(errorMessage ?? t.t('absence.submitFailed'), isError: true);
      }
    } catch (e) {
      _showSnack(t.t('absence.submitError'), isError: true);
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  void _showSuccessSheet(LanguageNotifier t, dynamic refNo) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 28),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.green.withValues(alpha: isDark ? .15 : .08),
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 40,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                t.t('absence.successTitle'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${t.t('absence.leaveId')}: $refNo',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: kGradMiddle,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.t('absence.successMessage'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx, rootNavigator: true).pop();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    t.t('absence.ok'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(languageProvider.notifier);

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('absence.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('absence.category'),
              icon: Icons.event_available_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack: widget.onBack ?? () => Navigator.pop(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                child: Column(
                  children: [
                    _buildBalanceCard(t, scheme, isDark),
                    const SizedBox(height: 16),
                    _buildFormCard(t, scheme, isDark),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── BALANCE CARD ─────────────────────────────────────────
  Widget _buildBalanceCard(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final remainDays = widget.remainingDays;
    final remainHours = widget.remainingHours;
    final consumedDays = widget.consumedDays;
    final consumedHours = widget.consumedHours;

    final totalRemainingHours = (remainDays * 9) + remainHours;
    final totalConsumedHours = (consumedDays * 9) + consumedHours;
    final totalHours = totalRemainingHours + totalConsumedHours;
    final remainPct = totalHours > 0 ? totalRemainingHours / totalHours : 0.5;
    final consumePct = totalHours > 0 ? totalConsumedHours / totalHours : 0.5;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: kGradMiddle.withValues(alpha: .3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .05),
              ),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .03),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kGold.withValues(alpha: .4)),
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: kGold,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.t('absence.leaveBalance'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: kGold.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t.t('absence.rewardLeave'),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: kGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Balance tiles
                Row(
                  children: [
                    Expanded(
                      child: _buildBalanceTile(
                        label: t.t('absence.remaining'),
                        days: remainDays,
                        hours: remainHours,
                        color: const Color(0xFF10B981),
                        icon: Icons.schedule_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildBalanceTile(
                        label: t.t('absence.consumed'),
                        days: consumedDays,
                        hours: consumedHours,
                        color: const Color(0xFFF59E0B),
                        icon: Icons.event_busy_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Progress bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${(remainPct * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: .9),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          '${(consumePct * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: .9),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF59E0B),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (remainPct * 100).toInt().clamp(1, 99),
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFF10B981), Color(0xFF059669)],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: (consumePct * 100).toInt().clamp(1, 99),
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Stats row
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildStatItem(
                          Icons.access_time_rounded,
                          '${totalRemainingHours.toStringAsFixed(1)}h',
                          t.t('absence.left'),
                          const Color(0xFF10B981),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: Colors.white.withValues(alpha: .15),
                      ),
                      Expanded(
                        child: _buildStatItem(
                          Icons.timer_off_rounded,
                          '${totalConsumedHours.toStringAsFixed(1)}h',
                          t.t('absence.used'),
                          const Color(0xFFF59E0B),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: Colors.white.withValues(alpha: .15),
                      ),
                      Expanded(
                        child: _buildStatItem(
                          Icons.pie_chart_rounded,
                          '${totalHours.toStringAsFixed(0)}h',
                          t.t('absence.total'),
                          kGold,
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
    );
  }

  Widget _buildBalanceTile({
    required String label,
    required int days,
    required double hours,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .35), width: 1.5),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: .7),
            ),
          ),
          const SizedBox(height: 6),
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
              children: [
                TextSpan(text: '$days'),
                TextSpan(
                  text: ref
                      .read(languageProvider.notifier)
                      .t('absence.dayAbbrev'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          if (hours > 0) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${hours.toStringAsFixed(1)}${ref.read(languageProvider.notifier).t('absence.hourAbbrev')}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: .6),
          ),
        ),
      ],
    );
  }

  // ─── FORM CARD ────────────────────────────────────────────
  Widget _buildFormCard(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        children: [
          // Form header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [kGradStart, kGradMiddle, kGradEnd],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.edit_calendar_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.t('absence.requestDetails'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.t('absence.newRequest'),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: .55),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Form body
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLeaveTypeSection(t, scheme, isDark),
                  const SizedBox(height: 20),
                  _buildDateSection(t, scheme, isDark),
                  const SizedBox(height: 20),
                  _buildAttachmentSection(t, scheme, isDark),
                  const SizedBox(height: 24),
                  _buildSubmitButton(t, scheme, isDark),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── LEAVE TYPE ───────────────────────────────────────────
  Widget _buildLeaveTypeSection(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    if (_isLoadingLeaveTypes) {
      return Center(
        child: CircularProgressIndicator(color: kGradMiddle, strokeWidth: 2),
      );
    }

    if (_leaveTypes.isEmpty) {
      return Text(
        t.t('absence.noLeaveTypes'),
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          Icons.category_rounded,
          t.t('absence.leaveType'),
          scheme,
          isDark,
        ),
        const SizedBox(height: 12),
        ..._leaveTypes.map((type) {
          final int id = type['ID'];
          final String title = _isAr
              ? (type['NameAr'] ?? '')
              : (type['NameEn'] ?? '');
          final isSelected = _selectedLeaveTypeId == id;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedLeaveTypeId = id),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? kGradMiddle.withValues(alpha: isDark ? .12 : .06)
                      : scheme.surfaceContainerHighest.withValues(
                          alpha: isDark ? .2 : .3,
                        ),
                  border: Border.all(
                    color: isSelected
                        ? kGradMiddle.withValues(alpha: .4)
                        : scheme.outlineVariant.withValues(
                            alpha: isDark ? .15 : .3,
                          ),
                    width: isSelected ? 1.5 : 1,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? const LinearGradient(
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              )
                            : null,
                        color: isSelected
                            ? null
                            : kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.event_available_rounded,
                        color: isSelected ? Colors.white : kGradMiddle,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? kGradMiddle : scheme.onSurface,
                        ),
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_circle_rounded,
                        color: kGradMiddle,
                        size: 20,
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // ─── DATE SECTION ─────────────────────────────────────────
  Widget _buildDateSection(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          Icons.date_range_rounded,
          t.t('absence.leaveDates'),
          scheme,
          isDark,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDateField(
                label: t.t('absence.startDate'),
                date: _startDate,
                onTap: () => _selectDate(context, true),
                icon: Icons.calendar_today_rounded,
                scheme: scheme,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDateField(
                label: t.t('absence.endDate'),
                date: _endDate,
                onTap: () => _selectDate(context, false),
                icon: Icons.event_rounded,
                scheme: scheme,
                isDark: isDark,
              ),
            ),
          ],
        ),
        if (_startDate != null &&
            _endDate != null &&
            !_endDate!.isBefore(_startDate!))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: isDark ? .08 : .04),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kGradMiddle.withValues(alpha: .15)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.timelapse_rounded,
                    size: 14,
                    color: kGradMiddle,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_calculateNoOfDays(_startDate!, _endDate!)} ${t.t('absence.days')}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kGradMiddle,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
    required IconData icon,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    final hasDate = date != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHighest.withValues(alpha: .3)
              : scheme.surfaceContainerHighest.withValues(alpha: .3),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasDate
                ? kGradMiddle.withValues(alpha: .4)
                : scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
            width: hasDate ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: hasDate ? kGradMiddle : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: kGradMiddle),
                ),
                const SizedBox(width: 8),
                Text(
                  hasDate ? '${date.day}/${date.month}/${date.year}' : 'Select',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: hasDate
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant.withValues(alpha: .5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── ATTACHMENT ───────────────────────────────────────────
  Widget _buildAttachmentSection(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          Icons.attach_file_rounded,
          t.t('absence.attachment'),
          scheme,
          isDark,
        ),
        const SizedBox(height: 12),
        if (_attachment == null) ...[
          Row(
            children: [
              Expanded(
                child: _buildAttachButton(
                  icon: Icons.photo_library_rounded,
                  label: t.t('absence.gallery'),
                  color: const Color(0xFF3B82F6),
                  onTap: () => _pickImage(ImageSource.gallery),
                  scheme: scheme,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildAttachButton(
                  icon: Icons.camera_alt_rounded,
                  label: t.t('absence.camera'),
                  color: const Color(0xFF10B981),
                  onTap: () => _pickImage(ImageSource.camera),
                  scheme: scheme,
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ] else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHighest.withValues(alpha: .3)
                  : scheme.surfaceContainerHighest.withValues(alpha: .3),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kGradMiddle.withValues(alpha: .2)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    _attachment!,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.t('absence.oneAttachment'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _attachment!.path.split('/').last,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _removeAttachment,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red.shade400,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAttachButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? .1 : .06),
          border: Border.all(color: color.withValues(alpha: .25)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SUBMIT ───────────────────────────────────────────────
  Widget _buildSubmitButton(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isSubmitting ? null : _submitLeaveRequest,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              gradient: _isSubmitting
                  ? null
                  : const LinearGradient(
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
              color: _isSubmitting
                  ? scheme.onSurfaceVariant.withValues(alpha: .15)
                  : null,
              borderRadius: BorderRadius.circular(14),
              boxShadow: _isSubmitting
                  ? null
                  : [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _isSubmitting
                  ? [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        t.t('absence.submitting'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ]
                  : [
                      const Icon(
                        Icons.send_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.t('absence.submitRequest'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── HELPERS ──────────────────────────────────────────────
  Widget _sectionLabel(
    IconData icon,
    String label,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: kGradMiddle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
  }
}
