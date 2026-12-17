import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/wallet/wallet_landing_screen_widgets.dart';

const _cPurple = Color(0xFF7C3AED);
const _cGreen = Color(0xFF16A34A);
const _cNavy = Color(0xFF1E40AF);
const _cViolet = Color(0xFF6D28D9);

class WalletScreen extends ConsumerStatefulWidget {
  final User? user;

  const WalletScreen({super.key, required this.user});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen>
    with SingleTickerProviderStateMixin {
  User? _user;
  bool _loading = true;

  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
      lowerBound: 0.95,
      upperBound: 1.05,
    )..repeat(reverse: true);

    _user = widget.user;
    _loading = widget.user == null;

    if (widget.user == null) {
      _loadUser();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    try {
      final user = await UserPreferences.getUser();

      if (!mounted) return;

      setState(() {
        _user = user;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    }
  }

  Future<bool> _ensureUser() async {
    if (_loading) {
      await _loadUser();
    }

    if (!mounted) return false;

    if (_user == null) {
      RouteTracker.currentScreenName = 'LoginScreen';
      context.push('/login');
      return false;
    }

    return true;
  }

  Future<void> _handleTap(String key) async {
    final hasUser = await _ensureUser();

    if (!hasUser || !mounted) return;

    final user = _user!;
    final languageState = ref.read(languageProvider);

    switch (key) {
      case 'my_request':
        context.push(
          '/wallet/my-requests',
          extra: {'userId': user.id, 'customerType': user.customerTypeInt},
        );
        break;

      case 'land_ownership':
        context.push(
          '/wallet/land-Ownership',
          extra: {'userId': user.id, 'customerType': user.customerTypeInt},
        );
        break;

      case 'payments':
        context.push(
          '/wallet/payments',
          extra: {'userId': user.id, 'customerType': user.customerType},
        );
        break;

      case 'notifications':
        context.push('/wallet/Notifications');
        break;

      case 'licensing':
        context.push(
          '/wallet/licensing',
          extra: {
            'userId': user.encryptedUserID,
            'customerType': user.customerType,
          },
        );
        break;

      case 'rental_ownership':
        context.push(
          '/wallet/rental-ownership',
          extra: {
            'userId': user.encryptedUserID,
            'customerType': user.customerType,
          },
        );
        break;

      case 'rental_tenancy':
        context.push(
          '/wallet/rental-tenancy',
          extra: {
            'userId': user.encryptedUserID,
            'customerType': user.customerType,
          },
        );
        break;

      case 'building_permits':
        context.push(
          '/wallet/building-permits',
          extra: {
            'userId': user.encryptedUserID,
            'customerType': user.customerType,
            'lang': languageState.languageCode,
          },
        );
        break;

      case 'building_projects':
        context.push(
          '/wallet/building-projects',
          extra: {'userId': user.id, 'customerType': user.customerType},
        );
        break;

      case 'profile_info':
        context.push(
          '/wallet/profile-details',
          extra: {'userId': user.id, 'customerType': user.customerType},
        );
        break;

      case 'change_password':
        context.push('/wallet/change-password');
        break;

      case 'add_files':
        context.push(
          '/wallet/add_files',
          extra: {'userId': user.id, 'customerType': user.customerType},
        );
        break;
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();

      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          RouteTracker.updateAfterPop(context);
        }
      });
    } else {
      context.go('/');
      RouteTracker.updateAfterPop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Watch state so the screen rebuilds when language changes.
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);

    final isAr = languageState.isRTL;
    final t = languageNotifier.t;

    final name = _user == null
        ? ''
        : isAr
        ? _user!.fullNameAr
        : _user!.fullNameEn;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF0F172A)
              : const Color(0xFFF0F3F9),
          body: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Header(
                  isAr: isAr,
                  name: name,
                  loading: _loading,
                  hasUser: _user != null,
                  pulse: _pulse,
                  langN: languageNotifier,
                  onBack: _handleBack,
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Profile services
                    SectionLabel(
                      t('wallet.profileServices'),
                      Icons.manage_accounts_rounded,
                    ),
                    const SizedBox(height: 14),

                    FadeInUp(
                      duration: const Duration(milliseconds: 300),
                      child: Row(
                        children: [
                          Expanded(
                            child: CircleIconCard(
                              icon: Icons.account_circle_rounded,
                              titleEn: t('wallet.accountInfo'),
                              titleAr: t('wallet.accountInfo'),
                              accent: _cNavy,
                              isAr: isAr,
                              onTap: () => _handleTap('profile_info'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CircleIconCard(
                              icon: Icons.lock_rounded,
                              titleEn: t('wallet.changePassword'),
                              titleAr: t('wallet.changePassword'),
                              accent: headerPrimary,
                              isAr: isAr,
                              onTap: () => _handleTap('change_password'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CircleIconCard(
                              icon: Icons.upload_file_rounded,
                              titleEn: t('wallet.addFiles'),
                              titleAr: t('wallet.addFiles'),
                              accent: _cViolet,
                              isAr: isAr,
                              onTap: () => _handleTap('add_files'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Wallet services
                    SectionLabel(
                      t('wallet.walletServices'),
                      Icons.account_balance_wallet_rounded,
                    ),
                    const SizedBox(height: 12),

                    FadeInUp(
                      delay: const Duration(milliseconds: 40),
                      duration: const Duration(milliseconds: 300),
                      child: HeroServiceCard(
                        icon: Icons.description_rounded,
                        titleEn: t('wallet.myRequests'),
                        titleAr: t('wallet.myRequests'),
                        subtitleEn: t('wallet.myRequestsDescription'),
                        subtitleAr: t('wallet.myRequestsDescription'),
                        tag: t('wallet.governmentService'),
                        gradientStart: headerPrimary,
                        gradientEnd: headerSecondary,
                        isAr: isAr,
                        onTap: () => _handleTap('my_request'),
                      ),
                    ),

                    const SizedBox(height: 10),

                    FadeInUp(
                      delay: const Duration(milliseconds: 80),
                      duration: const Duration(milliseconds: 300),
                      child: Row(
                        children: [
                          Expanded(
                            child: GovServiceTile(
                              icon: Icons.landscape_rounded,
                              titleEn: t('wallet.landOwnership'),
                              titleAr: t('wallet.landOwnership'),
                              subtitleEn: t('wallet.landOwnershipDescription'),
                              subtitleAr: t('wallet.landOwnershipDescription'),
                              accent: headerPrimary,
                              isAr: isAr,
                              onTap: () => _handleTap('land_ownership'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GovServiceTile(
                              icon: Icons.receipt_long_rounded,
                              titleEn: t('wallet.licensing'),
                              titleAr: t('wallet.licensing'),
                              subtitleEn: t('wallet.licensingDescription'),
                              subtitleAr: t('wallet.licensingDescription'),
                              accent: headerPrimary,
                              isAr: isAr,
                              onTap: () => _handleTap('licensing'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    FadeInUp(
                      delay: const Duration(milliseconds: 120),
                      duration: const Duration(milliseconds: 300),
                      child: Row(
                        children: [
                          Expanded(
                            child: GovServiceTile(
                              icon: Icons.notifications_rounded,
                              titleEn: t('wallet.notifications'),
                              titleAr: t('wallet.notifications'),
                              subtitleEn: t('wallet.notificationsDescription'),
                              subtitleAr: t('wallet.notificationsDescription'),
                              accent: headerPrimary,
                              isAr: isAr,
                              onTap: () => _handleTap('notifications'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GovServiceTile(
                              icon: Icons.payment_rounded,
                              titleEn: t('wallet.payments'),
                              titleAr: t('wallet.payments'),
                              subtitleEn: t('wallet.paymentsDescription'),
                              subtitleAr: t('wallet.paymentsDescription'),
                              accent: headerPrimary,
                              isAr: isAr,
                              onTap: () => _handleTap('payments'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Building transactions
                    SectionLabel(
                      t('wallet.buildingTransactions'),
                      Icons.domain_rounded,
                    ),
                    const SizedBox(height: 14),

                    FadeInUp(
                      delay: const Duration(milliseconds: 170),
                      duration: const Duration(milliseconds: 300),
                      child: GradientHeroCard(
                        icon: Icons.business_rounded,
                        titleEn: t('wallet.buildingPermits'),
                        titleAr: t('wallet.buildingPermits'),
                        subtitleEn: t('wallet.buildingPermitsDescription'),
                        subtitleAr: t('wallet.buildingPermitsDescription'),
                        gradientStart: headerPrimary,
                        gradientEnd: headerSecondary,
                        isAr: isAr,
                        onTap: () => _handleTap('building_permits'),
                      ),
                    ),

                    const SizedBox(height: 12),

                    FadeInUp(
                      delay: const Duration(milliseconds: 210),
                      duration: const Duration(milliseconds: 300),
                      child: ModernRowCard(
                        icon: Icons.construction_rounded,
                        titleEn: t('wallet.buildingProjects'),
                        titleAr: t('wallet.buildingProjects'),
                        descEn: t('wallet.buildingProjectsDescription'),
                        descAr: t('wallet.buildingProjectsDescription'),
                        accent: _cPurple,
                        isAr: isAr,
                        onTap: () => _handleTap('building_projects'),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Rental contracts
                    SectionLabel(
                      t('wallet.rentalContracts'),
                      Icons.assignment_rounded,
                    ),
                    const SizedBox(height: 14),

                    FadeInUp(
                      delay: const Duration(milliseconds: 250),
                      duration: const Duration(milliseconds: 300),
                      child: GradientHeroCard(
                        icon: Icons.assignment_rounded,
                        titleEn: t('wallet.propertyManagement'),
                        titleAr: t('wallet.propertyManagement'),
                        subtitleEn: t('wallet.propertyManagementDescription'),
                        subtitleAr: t('wallet.propertyManagementDescription'),
                        gradientStart: headerPrimary,
                        gradientEnd: headerSecondary,
                        isAr: isAr,
                        onTap: () => _handleTap('rental_ownership'),
                      ),
                    ),

                    const SizedBox(height: 12),

                    FadeInUp(
                      delay: const Duration(milliseconds: 290),
                      duration: const Duration(milliseconds: 300),
                      child: ModernRowCard(
                        icon: Icons.real_estate_agent_rounded,
                        titleEn: t('wallet.tenancy'),
                        titleAr: t('wallet.tenancy'),
                        descEn: t('wallet.tenancyDescription'),
                        descAr: t('wallet.tenancyDescription'),
                        accent: _cGreen,
                        isAr: isAr,
                        onTap: () => _handleTap('rental_tenancy'),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
