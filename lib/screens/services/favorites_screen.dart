import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/routes/app_routes_constants.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/encrypt_provider.dart';
import 'package:smartfujairah/providers/favorites_provider.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/service_providers.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  Future<void> _openFavorite(FavoriteService fav) async {
    final lang = ref.read(languageProvider);
    final user = ref.read(userProvider);
    final t = ref.read(languageProvider.notifier);
    final link = fav.serviceLink;

    // Use stored service data to check FixedServices
    final sData = fav.serviceData;
    final isFixed =
        sData != null &&
        (sData['FixedServices'] == true ||
            sData['FixedServices']?.toString().toLowerCase() == 'true');

    if (link.startsWith('http')) {
      if (user == null) {
        context.push('/login');
        return;
      }

      // ── Block check ──
      try {
        final licenseNo = sData?['LicenseNo']?.toString() ?? '';
        final r = await ref.read(
          checkCustomerBlockProvider(
            CheckCustomerBlockParams(
              customerId: user.encryptedUserID,
              licenseNo: licenseNo,
              customerType: user.customerType,
              msg: '',
            ),
          ).future,
        );
        if (!mounted) return;
        if (r.isBlocked) {
          DialogUtils.showSnackBar(
            context,
            r.message.isNotEmpty ? r.message : t.t('favorites.serviceBlocked'),
            isError: true,
          );
          return;
        }
      } catch (_) {
        if (!mounted) return;
        DialogUtils.showSnackBar(
          context,
          t.t('favorites.verificationFailed'),
          isError: true,
        );
        return;
      }
      if (!mounted) return;

      // ── Encrypt customer ID ──
      String encryptedId = user.encryptedUserID;
      try {
        final encrypted = await ref.read(
          encryptCustomerIdProvider(user.encryptedUserID).future,
        );
        if (encrypted!.isNotEmpty) encryptedId = encrypted;
      } catch (_) {}
      if (!mounted) return;

      // ── Route: general-form (fixed) or apply (web) ──
      if (isFixed) {
        context.push(
          '/service-categories/service-list/general-form',
          extra: {
            'serviceId': fav.id,
            'serviceName': lang.isRTL && fav.nameAr.isNotEmpty
                ? fav.nameAr
                : fav.name,
            'serviceIcon': fav.iconUrl,
            'userId': encryptedId,
            'customerType': user.customerType,
            'userName': user.username,
            'lang': lang.languageCode,
          },
        );
      } else {
        context.push(
          '/service-categories/service-list/apply',
          extra: {
            'baseUrl': link,
            'userId': encryptedId,
            'customerType': user.customerType,
            'userName': user.username,
            'lang': lang.languageCode,
            'serviceName': lang.isRTL && fav.nameAr.isNotEmpty
                ? fav.nameAr
                : fav.name,
            'serviceIcon': fav.iconUrl,
          },
        );
      }
    } else {
      _navigateRoute(link);
    }
  }

  void _navigateRoute(String route) {
    final lang = ref.read(languageProvider);
    final user = ref.read(userProvider);
    final t = ref.read(languageProvider.notifier).t;

    switch (route.toLowerCase()) {
      case 'services':
        context.go('/service-categories');
        break;
      case 'quickpay':
        context.push(
          '/webview',
          extra: {
            'pageUrl': AppRoutes.quickPay + (lang.isRTL ? 'ar' : 'en'),
            'pageTitle': t('dashboard.quickPay'),
          },
        );
        break;
      case 'myaddress':
        context.push(
          '/more/my-address',
          extra: {'isRTL': lang.isRTL, 'translate': t},
        );
        break;
      case 'myland':
        if (user != null) {
          context.push('/myland');
        } else {
          context.go('/login');
        }
        break;
      case 'thinkgreen':
        context.push('/more/thinkgreen');
        break;
      case 'suggestionsandcomplaints':
        context.push('/suggestions&complaints');
        break;
      case 'tawasul':
        context.push('/more/tawasul');
        break;
      case 'ideas':
        context.push('/more/ideas');
        break;
      case 'ejaar':
        if (user != null) {
          final uri = Uri.parse(AppRoutes.ejaar).replace(
            queryParameters: {
              'mobile': '1',
              'lang': lang.isRTL ? 'ar' : 'en',
              'CustomerID': user.encryptedUserID,
              'customerType': user.customerType,
              'UserName': user.username,
            },
          );
          context.push(
            '/webview',
            extra: {'pageUrl': uri.toString(), 'pageTitle': 'ejaar'},
          );
        } else {
          context.push('/login');
        }
        break;
      case 'rukhsati':
        if (user != null) {
          final uri = Uri.parse(AppRoutes.rukhsati).replace(
            queryParameters: {
              'mobile': '1',
              'lang': lang.isRTL ? 'ar' : 'en',
              'CustomerID': user.encryptedUserID,
              'customerType': user.customerType,
              'UserName': user.username,
            },
          );
          context.push(
            '/webview',
            extra: {'pageUrl': uri.toString(), 'pageTitle': 'rukhsati'},
          );
        } else {
          context.push('/login');
        }
        break;
      default:
        _showSnack('$route not found', isError: true);
    }
  }

  void _confirmClearAll(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        title: Text(
          t.t('favorites.clearAll'),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: scheme.onSurface,
          ),
        ),
        content: Text(
          t.t('favorites.clearConfirm'),
          style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              t.t('common.cancel'),
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              ref.read(favoritesProvider.notifier).clearAll();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                t.t('favorites.clearAllBtn'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final favorites = ref.watch(favoritesProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('favorites.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('favorites.savedServices'),
              icon: Icons.favorite_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  context.go('/');
                }
              },
            ),
            Expanded(
              child: favorites.isEmpty
                  ? _buildEmpty(t, scheme, isDark)
                  : _buildList(favorites, t, scheme, isDark),
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────
  Widget _buildEmpty(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFEF4444)
                    .withValues(alpha: isDark ? .12 : .08),
                border: Border.all(
                  color: const Color(0xFFEF4444)
                      .withValues(alpha: isDark ? .2 : .15),
                ),
              ),
              child: Icon(
                Icons.favorite_border_rounded,
                size: 44,
                color: isDark
                    ? const Color(0xFFF87171)
                    : const Color(0xFFEF4444),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('favorites.noFavorites'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.t('favorites.noFavoritesDesc'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.explore_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      t.t('favorites.browseServices'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Filled list ───────────────────────────────────────────
  Widget _buildList(
    List<FavoriteService> favorites,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final isArabic = ref.read(languageProvider).isRTL;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      child: Column(
        children: [
          // Summary strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .4 : .6,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.t('favorites.mySavedServices'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        '${favorites.length} ${t.t('favorites.services')}',
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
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
                    color: const Color(0xFFEF4444)
                        .withValues(alpha: isDark ? .15 : .10),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFEF4444).withValues(alpha: .25),
                    ),
                  ),
                  child: Text(
                    '${favorites.length}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ),
                if (favorites.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _confirmClearAll(t, scheme, isDark),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(
                          alpha: isDark ? .3 : .5,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(
                            alpha: isDark ? .15 : .2,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_sweep_rounded,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            t.t('favorites.clear'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: favorites.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final fav = favorites[i];

              return _FadeInItem(
                delay: i * 40,
                child: Consumer(
                  builder: (_, r, _) {
                    final isFav = r
                        .watch(favoritesProvider)
                        .any((f) => f.id == fav.id);

                    return GestureDetector(
                      onTap: () => _openFavorite(fav),
                      child: Container(
                        height: 64,
                        decoration: BoxDecoration(
                          color: isDark
                              ? scheme.surfaceContainerHigh
                              : scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(
                              alpha: isDark ? .4 : .6,
                            ),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Row(
                            children: [
                              // ── Left gradient strip ──
                              Container(
                                width: 56,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [kGradStart, kGradEnd],
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned(
                                      top: 0,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        height: 2,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              kGold.withValues(alpha: .5),
                                              kGold,
                                              kGold.withValues(alpha: .5),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Center(
                                      child: Icon(
                                        fav.serviceLink.startsWith('http')
                                            ? Icons.language_rounded
                                            : Icons.apps_rounded,
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 4,
                                      left: 0,
                                      right: 0,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: kGold.withValues(alpha: .2),
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                            border: Border.all(
                                              color: kGold.withValues(
                                                alpha: .4,
                                              ),
                                              width: .5,
                                            ),
                                          ),
                                          child: Text(
                                            (i + 1).toString().padLeft(2, '0'),
                                            style: const TextStyle(
                                              color: kGold,
                                              fontSize: 7,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // ── Content ──
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              isArabic && fav.nameAr.isNotEmpty
                                                  ? fav.nameAr
                                                  : fav.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: scheme.onSurface,
                                                letterSpacing: -0.2,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFEF4444)
                                                  .withValues(
                                                    alpha: isDark ? .15 : .08,
                                                  ),
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                              border: Border.all(
                                                color: const Color(0xFFEF4444)
                                                    .withValues(alpha: .3),
                                                width: .5,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.favorite_rounded,
                                                  color: Color(0xFFEF4444),
                                                  size: 7,
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  t.t('home.fav'),
                                                  style: const TextStyle(
                                                    color: Color(0xFFEF4444),
                                                    fontSize: 7,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        t.t('home.savedService'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // ── Delete + Arrow ──
                              GestureDetector(
                                onTap: () {
                                  if (!isFav) {
                                    r
                                        .read(favoritesProvider.notifier)
                                        .toggle(fav);
                                    return;
                                  }
                                  _showRemoveFavDialog(fav, r);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFFEF4444)
                                              .withValues(alpha: .1)
                                        : const Color(0xFFFFF1F2),
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(
                                      color: const Color(0xFFEF4444)
                                          .withValues(alpha: .22),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 14,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [kGradStart, kGradMiddle],
                                  ),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Icon(
                                  isArabic
                                      ? Icons.arrow_back_ios_rounded
                                      : Icons.arrow_forward_ios_rounded,
                                  size: 11,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showRemoveFavDialog(FavoriteService fav, WidgetRef r) {
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = ref.read(languageProvider).isRTL;
    final displayName = isAr && fav.nameAr.isNotEmpty ? fav.nameAr : fav.name;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444)
                    .withValues(alpha: isDark ? .15 : .08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Color(0xFFEF4444),
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                t.t('favorites.removeFavorite'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          t.t('favorites.removeConfirm').replaceAll('{name}', displayName),
          style: TextStyle(
            fontSize: 14,
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              t.t('common.cancel'),
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pop(dialogCtx);
              r.read(favoritesProvider.notifier).remove(fav.id);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withValues(alpha: .3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                t.t('favorites.remove'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});
  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0.05, 0),
        child: widget.child,
      ),
    );
  }
}
