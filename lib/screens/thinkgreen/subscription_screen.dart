import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/subscribed_campaign.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  final List<dynamic>? subscriptionList;
  final String financialNo;

  const SubscriptionScreen({
    super.key,
    this.onBack,
    this.subscriptionList,
    required this.financialNo,
  });

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen>
    with TickerProviderStateMixin {
  final TextEditingController _campaignCodeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  User? user;
  bool _isSubscribing = false;
  List<SubscribedCampaign> _subscribedCampaigns = [];

  late AnimationController _slideController;
  late AnimationController _fadeController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadSubscriptionList();
  }

  void _initAnimations() {
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );

    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));

    _slideController.forward();
    _fadeController.forward();
  }

  void _loadSubscriptionList() {
    if (widget.subscriptionList?.isNotEmpty == true) {
      setState(() {
        _subscribedCampaigns = widget.subscriptionList!
            .whereType<Map<String, dynamic>>()
            .map(SubscribedCampaign.fromJson)
            .toList();
      });
    }
  }

  Future<void> _handleSubscribePress() async {
    final languageNotifier = ref.read(languageProvider.notifier);
    final t = languageNotifier.t;

    if (!_formKey.currentState!.validate()) return;
    final code = _campaignCodeController.text.trim().toLowerCase();

    final alreadySubscribed =
        widget.subscriptionList?.any(
          (item) => item['CapaignName']?.toString().toLowerCase() == code,
        ) ??
        false;

    if (alreadySubscribed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t('subscription.errorAlreadySubscribed')),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    final confirmed = await DialogUtils.showCustomConfirmDialog(
      message: t('subscription.confirmMessage'),
      context: context,
      ref: ref,
    );
    if (confirmed == true) await _subscribeToCampaign(code);
  }

  Future<void> _subscribeToCampaign(String code) async {
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final t = languageNotifier.t;
    final isRTL = languageState.isRTL;

    setState(() => _isSubscribing = true);
    try {
      final res = await Apis.addSubscribeCampaign(
        customerid: widget.financialNo,
        campaignCode: code,
        customertype: user!.customerType,
        customerName: user!.fullNameEn,
      );

      if (!mounted) return;

      if (res?['IsSucsess'] == true) {
        setState(() => _isSubscribing = false);
        Navigator.pop(context);
        _showResultDialog(
          success: true,
          message: t('subscription.successMessage'),
        );
      } else {
        setState(() => _isSubscribing = false);
        _showResultDialog(
          success: false,
          message: isRTL
              ? (res?['ErrorMessageAr'] ?? t('subscription.errorGeneric'))
              : (res?['ErrorMessage'] ?? t('subscription.errorGeneric')),
        );
      }
    } catch (e) {
      setState(() => _isSubscribing = false);
      final isNetwork =
          e.toString().contains('timeout') ||
          e.toString().contains('SocketException');
      _showResultDialog(
        success: false,
        message: t(
          isNetwork ? 'subscription.errorNetwork' : 'subscription.errorGeneric',
        ),
      );
    }
  }

  void _showResultDialog({required bool success, required String message}) {
    final t = ref.read(languageProvider.notifier).t;
    final isDark = ThinkGreenScreenColors.isDark(context);
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: ThinkGreenScreenColors.cardSurface(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: success
                      ? (isDark
                            ? const Color(0xFF17382D)
                            : Colors.green.shade50)
                      : (isDark ? const Color(0xFF40252A) : Colors.red.shade50),
                ),
                child: Icon(
                  success
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  color: success
                      ? (isDark ? Colors.green.shade300 : Colors.green.shade600)
                      : (isDark ? Colors.red.shade300 : Colors.red.shade600),
                  size: 42,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                t(
                  success
                      ? 'subscription.successTitle'
                      : 'subscription.errorTitle',
                ),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: success
                      ? (isDark ? Colors.green.shade300 : Colors.green.shade700)
                      : (isDark ? Colors.red.shade300 : Colors.red.shade700),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: TextStyle(
                  fontSize: 14,
                  color: ThinkGreenScreenColors.secondaryText(context),
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: success
                        ? Colors.green.shade600
                        : Colors.red.shade600,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    t('subscription.ok'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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

  String? _validateCode(String? v) {
    final t = ref.read(languageProvider.notifier).t;
    if (v == null || v.trim().isEmpty) {
      return t('subscription.validationRequired');
    }
    if (v.trim().length < 3) return t('subscription.validationMinLength');
    if (v.trim().length > 20) return t('subscription.validationMaxLength');
    return null;
  }

  @override
  void dispose() {
    _campaignCodeController.dispose();
    _slideController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final t = languageNotifier.t;
    final isRTL = languageState.isRTL;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // ── Fix status bar ── light icons on dark header
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light, // Android
        statusBarBrightness: Brightness.dark, // iOS
      ),
      child: Directionality(
        textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: ThinkGreenScreenColors.pageSurface(context),
          body: Column(
            children: [
              // ── Fixed header ──────────────────────────────────────
              _buildHeader(isRTL, t),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    _statChip(
                      Icons.bookmark_rounded,
                      '${_subscribedCampaigns.length}',
                      t('subscription.title'),
                    ),
                    const SizedBox(width: 10),
                    _statChip(
                      Icons.verified_rounded,
                      '✓',
                      t('wallet.active'),
                    ),
                  ],
                ),
              ),

              // ── Scrollable body ───────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSubscribedSection(isRTL, t),
                      const SizedBox(height: 28),
                      _buildSubscribeForm(isRTL, t),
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

  // ── Header ──────────────────────────────────────────────────────────────
  Widget _buildHeader(bool isRTL, String Function(String) t) {
    return ExecutiveHeader(
      title: t('subscription.title'),
      subtitle: t('subscription.subscribeToCampaign'),
      category: t('thinkgreen.title'),
      icon: Icons.bookmark_rounded,
      isArabic: isRTL,
      bottomWaveColor: Theme.of(context).colorScheme.surface,
      onBack: widget.onBack ?? () => Navigator.pop(context),
    );
  }

  Widget _statChip(IconData icon, String value, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: ThinkGreenScreenColors.cardSurface(context),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: ThinkGreenScreenColors.border(context)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: ThinkGreenScreenColors.primaryText(context),
          size: 14,
        ),
        const SizedBox(width: 6),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: '$value  ',
                style: TextStyle(
                  color: ThinkGreenScreenColors.primaryText(context),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextSpan(
                text: label,
                style: TextStyle(
                  color: ThinkGreenScreenColors.secondaryText(context),
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ── Subscribed campaigns section ─────────────────────────────────────────
  Widget _buildSubscribedSection(bool isRTL, String Function(String) t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          Icons.bookmark_rounded,
          t('subscription.subscribedCampaigns'),
        ),
        const SizedBox(height: 14),

        if (_subscribedCampaigns.isEmpty)
          FadeTransition(
            opacity: _fadeAnimation,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              decoration: BoxDecoration(
                color: ThinkGreenScreenColors.cardSurface(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ThinkGreenScreenColors.border(context),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ThinkGreenScreenColors.inputSurface(context),
                    ),
                    child: Icon(
                      Icons.campaign_outlined,
                      size: 36,
                      color: ThinkGreenScreenColors.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    t('subscription.noCampaigns'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ThinkGreenScreenColors.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t('subscription.startSubscribing'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: ThinkGreenScreenColors.secondaryText(context),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          SlideTransition(
            position: _slideAnimation,
            child: Column(
              children: _subscribedCampaigns
                  .asMap()
                  .entries
                  .map(
                    (e) => FadeInRight(
                      delay: Duration(milliseconds: e.key * 80),
                      duration: const Duration(milliseconds: 400),
                      child: _buildCampaignCard(e.value, isRTL),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildCampaignCard(SubscribedCampaign campaign, bool isRTL) {
    final name = isRTL ? campaign.campaignNameAr : campaign.campaignName;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: ThinkGreenScreenColors.cardSurface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ThinkGreenScreenColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            // Left accent bar
            Positioned(
              left: isRTL ? null : 0,
              right: isRTL ? 0 : null,
              top: 0,
              bottom: 0,
              child: Container(width: 3, color: kBrand.withValues(alpha: 0.50)),
            ),

            Padding(
              padding: EdgeInsets.only(
                left: isRTL ? 16 : 20,
                right: isRTL ? 20 : 16,
                top: 14,
                bottom: 14,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [kGradMiddle, kGradStart],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: ThinkGreenScreenColors.inputSurface(context),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'ID: ${campaign.id}',
                            style: TextStyle(
                              color: ThinkGreenScreenColors.primaryText(
                                context,
                              ),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: ThinkGreenScreenColors.primaryText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ThinkGreenScreenColors.isDark(context)
                          ? const Color(0xFF17382D)
                          : Colors.green.shade50,
                    ),
                    child: Icon(
                      Icons.verified_rounded,
                      color: ThinkGreenScreenColors.isDark(context)
                          ? Colors.green.shade300
                          : Colors.green.shade600,
                      size: 20,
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

  // ── Subscribe form section ────────────────────────────────────────────────
  Widget _buildSubscribeForm(bool isRTL, String Function(String) t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          Icons.add_circle_rounded,
          t('subscription.subscribeToCampaign'),
        ),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ThinkGreenScreenColors.cardSurface(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ThinkGreenScreenColors.border(context)),
            boxShadow: [
              BoxShadow(
                color: kGradStart.withValues(alpha: 0.08),
                blurRadius: 16,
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
                  t('subscription.enterCampaignCode'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ThinkGreenScreenColors.primaryText(context),
                  ),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _campaignCodeController,
                  validator: _validateCode,
                  textCapitalization: TextCapitalization.characters,
                  style: TextStyle(
                    fontSize: 14,
                    color: ThinkGreenScreenColors.primaryText(context),
                    fontWeight: FontWeight.w600,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                    LengthLimitingTextInputFormatter(20),
                  ],
                  decoration: InputDecoration(
                    hintText: t('subscription.campaignCodeHint'),
                    hintStyle: TextStyle(
                      color: ThinkGreenScreenColors.secondaryText(context),
                      fontSize: 13,
                    ),
                    prefixIcon: Icon(
                      Icons.qr_code_rounded,
                      color: ThinkGreenScreenColors.secondaryText(context),
                      size: 20,
                    ),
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
                      borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.red.shade400,
                        width: 1,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isSubscribing ? null : _handleSubscribePress,
                    style: FilledButton.styleFrom(
                      backgroundColor: headerPrimary,
                      disabledBackgroundColor: headerPrimary.withValues(
                        alpha: 0.40,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubscribing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            t('subscription.subscribeButton'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(IconData icon, String title) => Row(
    children: [
      Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: ThinkGreenScreenColors.inputSurface(context),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: ThinkGreenScreenColors.primaryText(context),
          size: 18,
        ),
      ),
      const SizedBox(width: 10),
      Text(
        title,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: ThinkGreenScreenColors.primaryText(context),
          letterSpacing: -0.2,
        ),
      ),
    ],
  );
}
