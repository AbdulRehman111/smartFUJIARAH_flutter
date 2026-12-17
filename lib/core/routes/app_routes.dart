import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/helper/go_router_tracker.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/models/company_profile_model.dart';
import 'package:smartfujairah/models/profile_model.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/screens/webview/generic_web_view.dart';
import 'package:smartfujairah/screens/notification_screen.dart';
import 'package:smartfujairah/screens/info/about_us_screen.dart';
import 'package:smartfujairah/screens/info/contact_us_screen.dart';
import 'package:smartfujairah/screens/info/faqs_screen.dart';
import 'package:smartfujairah/screens/services/favorites_screen.dart';
import 'package:smartfujairah/screens/ideas/idea_details_screen.dart';
import 'package:smartfujairah/screens/ideas/ideas_screen.dart';
import 'package:smartfujairah/screens/myland/my_land_screen.dart';
import 'package:smartfujairah/screens/myland/land_management_screen.dart';
import 'package:smartfujairah/screens/myland/land_reservation_screen.dart';
import 'package:smartfujairah/screens/myland/land_reservation_simulator.dart';
import 'package:smartfujairah/screens/myland/plot_history_screen.dart';
import 'package:smartfujairah/screens/myland/kml_map_screen.dart';
import 'package:smartfujairah/screens/services/category_list_screen.dart';
import 'package:smartfujairah/screens/fazzah/fazzah_screen.dart';
import 'package:smartfujairah/screens/fazzah/my_incidents.dart';
import 'package:smartfujairah/screens/fazzah/my_incidents_details.dart';
import 'package:smartfujairah/screens/login/login_screen.dart';
import 'package:smartfujairah/screens/info/media_news_screen.dart';
import 'package:smartfujairah/screens/myland/my_address_screen.dart';
import 'package:smartfujairah/screens/services/rate_service_screen.dart';
import 'package:smartfujairah/screens/wallet/add_file_screen.dart';
import 'package:smartfujairah/screens/wallet/building_projects_screen.dart';
import 'package:smartfujairah/screens/wallet/edit_profile_screen.dart';
import 'package:smartfujairah/screens/wallet/payments_screen.dart';
import 'package:smartfujairah/screens/wallet/profile_screen.dart';
import 'package:smartfujairah/screens/wallet/quick_pay_screen.dart';
import 'package:smartfujairah/screens/fazzah/report_to_us_screen.dart';
import 'package:smartfujairah/screens/services/services_list_screen.dart';
import 'package:smartfujairah/screens/settings/settings_screen.dart';
import 'package:smartfujairah/screens/fazzah/suggestions_complaints_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/absence_management_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/food_safety_info_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/how_to_recycle_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/inspector/manjami_collection_detail_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/inspector/manjami_collection_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/inspector/manjami_proceed_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/inspector/update_collection_location_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/manjami_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/media_and_info_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/points_management_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/top_participants_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/authorized_person_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/donate_food_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/find_nearest_bins.dart';
import 'package:smartfujairah/screens/thinkgreen/find_nearest_refrigerator.dart';
import 'package:smartfujairah/screens/thinkgreen/inspection_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/leave_requests_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/my_history_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/report_incident.dart';
import 'package:smartfujairah/screens/thinkgreen/subscription_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/thinkgreen_home_screen.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/screens/info/tawasul_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/update_location_screen.dart';
import 'package:smartfujairah/screens/thinkgreen/used_cooking_oil_complaint_report.dart';
import 'package:smartfujairah/screens/thinkgreen/used_furniture_oil_complaint_report.dart';
import 'package:smartfujairah/screens/services/tracking_screen.dart';
import 'package:smartfujairah/screens/walk_through_screen.dart';
import 'package:smartfujairah/screens/shell_screens.dart';
import 'package:smartfujairah/screens/home_screen.dart';
import 'package:smartfujairah/screens/services/service_detail_screen.dart';
import 'package:smartfujairah/screens/webview/service_web_view_screen.dart';
// import 'package:smartfujairah/screens/webview/service_web_view_screen.dart'
//     as service_webview;
import 'package:smartfujairah/screens/wallet/change_password_screen.dart';
import 'package:smartfujairah/screens/wallet/building_permits_screen.dart';
import 'package:smartfujairah/screens/wallet/land_ownership_screen.dart';
import 'package:smartfujairah/screens/wallet/licensing_screen.dart';
import 'package:smartfujairah/screens/wallet/old_request_search_screen.dart';
import 'package:smartfujairah/screens/wallet/ownership_property_management_screen.dart';
import 'package:smartfujairah/screens/wallet/rental_tenancy_screen.dart';
import 'package:smartfujairah/screens/wallet/wallet_screen.dart';
import 'package:smartfujairah/screens/wallet/my_requests_screen.dart';
import 'package:smartfujairah/screens/wallet/request_details_screen.dart';
import 'package:smartfujairah/screens/more_screen.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/helper/tracked_route.dart';
import 'package:smartfujairah/main.dart';
import 'package:smartfujairah/screens/maps/where_am_i_map.dart';
import 'package:smartfujairah/screens/services/general_form_screen.dart';
import 'package:smartfujairah/widgets/check_login_state.dart' show logout;
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/widgets/loading_overlay.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    navigatorKey: navigatorKey,
    refreshListenable: currentUser,
    observers: [RouteTracker(), GoRouterTracker()],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              Translations.get(
                'error.pageNotFound',
                ref.read(languageProvider).languageCode,
              ),
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go('/'),
              child: Text(
                Translations.get(
                  'error.goHome',
                  ref.read(languageProvider).languageCode,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    // CHANGE 2: Add UAE Pass deep link handling at the TOP of redirect
    redirect: (context, state) {
      final currentPath = state.matchedLocation;

      // Preserve UAE PASS callback routes.
      if (currentPath.contains('uaepass-success') ||
          currentPath.contains('uaepass-failure')) {
        return null;
      }

      final isLoggedIn = currentUser.value != null;
      final isWalkthroughSeen = UserPreferences.initialWalkthroughSeen;

      // Show walkthrough first when it has not been completed.
      if (!isWalkthroughSeen) {
        return currentPath == '/walkthrough' ? null : '/walkthrough';
      }

      // Logged-in users should not remain on the login page.
      if (isLoggedIn && currentPath == '/login') {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: TrackedRoute(
              screenName: "Login",
              routePath: state.uri.path,
              child: LoginScreen(
                onLogin: (type, name) {
                  ref
                      .read(authProvider.notifier)
                      .login(
                        username: name ?? '',
                        password: '',
                        isCustomer: type == UserType.individual,
                      );
                },
                onBack: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/');
                  }
                },
              ),
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
          );
        },
      ),
      GoRoute(
        path: '/walkthrough',
        pageBuilder: (context, state) {
          final isRTL = state.extra as bool? ?? false;
          return CustomTransitionPage(
            key: state.pageKey,
            child: TrackedRoute(
              screenName: "walkthrough",
              routePath: state.uri.path,
              child: AppWalkthrough(
                isRTL: isRTL,
                onComplete: () async {
                  await UserPreferences.setWalkthroughSeen(true);
                  if (context.mounted) context.go('/');
                },
                onSkip: () async {
                  await UserPreferences.setWalkthroughSeen(true);
                  if (context.mounted) context.go('/');
                },
              ),
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
          );
        },
      ),
      GoRoute(
        path: '/tawasul',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: TrackedRoute(
              screenName: "Tawasul",
              routePath: state.uri.path,
              child: const TawasulScreen(),
            ),
            transitionDuration: const Duration(milliseconds: 300),
            transitionsBuilder: (context, animation, _, child) {
              return SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(1.0, 0.0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeInOutCubic,
                      ),
                    ),
                child: child,
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/kml-map',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return TrackedRoute(
            screenName: "KML Map",
            routePath: state.uri.path,
            child: LoadingOverlayPage(
              child: KmlMapScreen(
                kmlUrl: extra['kmlUrl'],
                reservationCode: extra['code'],
                simulator: extra['simulator'] ?? false,
              ),
            ),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ShellScreen(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                pageBuilder: (context, state) {
                  // CHANGE 3: ValueKey forces home screen rebuild when user changes
                  return NoTransitionPage(
                    key: ValueKey('home-${currentUser.value?.id ?? "guest"}'),
                    child: const HomeScreen(),
                  );
                },
                routes: [
                  GoRoute(
                    path: 'webview',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>? ?? {};
                      final String pageUrl = extra['pageUrl'] ?? '';
                      final String pageTitle = extra['pageTitle'] ?? 'WebView';
                      return TrackedRoute(
                        routePath: state.uri.path,
                        screenName: pageTitle,
                        child: LoadingOverlayPage(
                          child: GeneralWebView(url: pageUrl, title: pageTitle),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'suggestions&complaints',
                    name: 'suggestionsComplaints',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          routePath: state.uri.path,
                          screenName: "Suggestions & Complaints",
                          child: LoadingOverlayPage(
                            child: const SuggestionsComplaintsScreen(),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'Suggestions_ideas',
                        pageBuilder: (context, state) {
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              routePath: state.uri.path,
                              screenName: "Suggestions Ideas",
                              child: LoadingOverlayPage(
                                child: IdeasFeatureScreen(),
                              ),
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                      GoRoute(
                        path: 'incident-details',
                        pageBuilder: (context, state) {
                          final complaint = state.extra as dynamic;
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "Incident Details",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: ComplaintDetailsScreen(
                                  complaint: complaint,
                                ),
                              ),
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                      GoRoute(
                        path: 'report_to_us',
                        pageBuilder: (context, state) {
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "Report To Us",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: ReportToUsScreen(),
                              ),
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),

                      GoRoute(
                        path: 'idea-details/:id',
                        name: 'ideaDetails',
                        builder: (context, state) {
                          final ideaId = state.pathParameters['id']!;
                          final extra = state.extra as Map<String, dynamic>?;
                          return TrackedRoute(
                            screenName: "Idea Details",
                            routePath: state.uri.path,
                            child: LoadingOverlayPage(
                              child: IdeaDetailsScreen(
                                ideaId: ideaId,
                                basicIdea: extra?['basicIdea'],
                                likes: extra?['likes'] ?? 0,
                                dislikes: extra?['dislikes'] ?? 0,
                              ),
                            ),
                          );
                        },
                      ),

                      GoRoute(
                        path: 'complaintsfazzah',
                        pageBuilder: (context, state) {
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "Fazzah Complaints",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: FazzahLandingScreen(),
                              ),
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'myland',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "My Land",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: const MyLandScreen(),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'reservation',
                        pageBuilder: (context, state) {
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "Land Reservation",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: const LandReservationScreen(),
                              ),
                            ),
                            transitionDuration: const Duration(
                              milliseconds: 300,
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                      GoRoute(
                        path: 'management',
                        pageBuilder: (context, state) {
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "Land Management",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: const LandManagementScreen(),
                              ),
                            ),
                            transitionDuration: const Duration(
                              milliseconds: 300,
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                      GoRoute(
                        path: 'simulator',
                        pageBuilder: (context, state) {
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "Land Reservation Simulator",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: const LandReservationSimulator(),
                              ),
                            ),
                            transitionDuration: const Duration(
                              milliseconds: 300,
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                      GoRoute(
                        path: 'plot-history',
                        pageBuilder: (context, state) {
                          final extra = state.extra as Map<String, dynamic>?;
                          final plotId = extra?['plotId'] as String?;
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "Plot History",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: PlotHistoryScreen(
                                  plotId: plotId ?? '',
                                  isArabic: extra?['isArabic'],
                                ),
                              ),
                            ),
                            transitionDuration: const Duration(
                              milliseconds: 300,
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Branch 1: Service Categories
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/service-categories',
                pageBuilder: (context, state) {
                  final extra = state.extra as Map<String, dynamic>?;
                  return NoTransitionPage(
                    key: state.pageKey,
                    child: _ServiceCatalogWrapper(
                      categories: extra?['categories'],
                      isLoggedIn: extra?['isLoggedIn'] ?? false,
                    ),
                  );
                },
                routes: [
                  GoRoute(
                    path: 'service-list',
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Service List",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: ServicesListScreen(
                              packageId: extra?['packageId'] ?? 0,
                              categoryName:
                                  extra?['categoryName'] ?? 'Services',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                    routes: [
                      GoRoute(
                        name: 'service-detail',
                        path: 'detail',
                        pageBuilder: (context, state) {
                          final extra = state.extra as Map<String, dynamic>?;

                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "Service Detail",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: ServiceDetailScreen(
                                  service: extra?['service'] ?? {},
                                ),
                              ),
                            ),
                            transitionDuration: const Duration(
                              milliseconds: 300,
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1, 0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                      // GoRoute(
                      //   name: 'service-apply',
                      //   path: 'apply',
                      //   pageBuilder: (context, state) {
                      //     final extra = state.extra as Map<String, dynamic>?;
                      //     return CustomTransitionPage(
                      //       key: state.pageKey,
                      //       child: TrackedRoute(
                      //         screenName: "Service Apply",
                      //         routePath: state.uri.path,
                      //         child: LoadingOverlayPage(
                      //           child: ServiceWebViewScreen(
                      //             baseUrl: extra?['baseUrl'] ?? '',
                      //             userId: extra?['userId'] ?? '',
                      //             customerType: extra?['customerType'] ?? 'I',
                      //             userName: extra?['userName'] ?? '',
                      //             lang: extra?['lang'] ?? 'en',
                      //           ),
                      //         ),
                      //       ),
                      //       transitionDuration: const Duration(
                      //         milliseconds: 300,
                      //       ),
                      //       transitionsBuilder:
                      //           (
                      //             context,
                      //             animation,
                      //             secondaryAnimation,
                      //             child,
                      //           ) {
                      //             return SlideTransition(
                      //               position:
                      //                   Tween<Offset>(
                      //                     begin: const Offset(1.0, 0.0),
                      //                     end: Offset.zero,
                      //                   ).animate(
                      //                     CurvedAnimation(
                      //                       parent: animation,
                      //                       curve: Curves.easeInOutCubic,
                      //                     ),
                      //                   ),
                      //               child: child,
                      //             );
                      //           },
                      //     );
                      //   },
                      // ),
                      GoRoute(
                        name: 'service-apply',
                        path: 'apply',
                        pageBuilder: (context, state) {
                          final extra = state.extra is Map
                              ? Map<String, dynamic>.from(state.extra as Map)
                              : <String, dynamic>{};

                          final baseUrl =
                              extra['baseUrl']?.toString().trim() ?? '';
                          final userId =
                              extra['userId']?.toString().trim() ?? '';
                          final customerType =
                              extra['customerType']?.toString().trim() ?? 'I';
                          final userName =
                              extra['userName']?.toString().trim() ?? '';
                          final lang = extra['lang']?.toString().trim() ?? 'en';

                          final serviceName = extra['serviceName']
                              ?.toString()
                              .trim();
                          final serviceIcon = extra['serviceIcon']
                              ?.toString()
                              .trim();

                          debugPrint(
                            '========== SERVICE ROUTE ARGUMENTS ==========',
                          );
                          debugPrint('Base URL: $baseUrl');
                          debugPrint('User ID: $userId');
                          debugPrint('Customer Type: $customerType');
                          debugPrint('User Name: $userName');
                          debugPrint('Language: $lang');
                          debugPrint(
                            '=============================================',
                          );

                          return CustomTransitionPage(
                            key: state.pageKey,
                            transitionDuration: const Duration(
                              milliseconds: 300,
                            ),
                            child: TrackedRoute(
                              screenName: serviceName?.isNotEmpty == true
                                  ? serviceName!
                                  : 'Service Apply',
                              routePath: state.uri.path,
                              child: ServiceWebViewScreen(
                                baseUrl: baseUrl,
                                userId: userId,
                                customerType: customerType,
                                userName: userName,
                                lang: lang,
                                title: serviceName,
                                serviceName: serviceName,
                                serviceIcon: serviceIcon,
                              ),
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  final isArabic =
                                      Directionality.of(context) ==
                                      TextDirection.rtl;

                                  final offsetAnimation =
                                      Tween<Offset>(
                                        begin: Offset(isArabic ? -1 : 1, 0),
                                        end: Offset.zero,
                                      ).animate(
                                        CurvedAnimation(
                                          parent: animation,
                                          curve: Curves.easeInOutCubic,
                                        ),
                                      );

                                  return SlideTransition(
                                    position: offsetAnimation,
                                    child: FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    ),
                                  );
                                },
                          );
                        },
                      ),
                      GoRoute(
                        path: 'general-form',
                        builder: (context, state) {
                          final extra = state.extra as Map<String, dynamic>;
                          return GeneralFormScreen(
                            serviceId: extra['serviceId'] as String,
                            serviceName: extra['serviceName'] as String,
                            serviceIcon: extra['serviceIcon'] as String,
                            userId: extra['userId'] as String,
                            customerType: extra['customerType'] as String,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Branch 2: Requests (Tracking)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/quickpay',

                pageBuilder: (context, state) {
                  //   final user = currentUser.value;
                  return NoTransitionPage(
                    key: state.pageKey,
                    child: TrackedRoute(
                      screenName: "quickpay",
                      routePath: state.uri.path,
                      child: LoadingOverlayPage(child: QuickPayScreen()),
                    ),
                  );
                },
              ),
            ],
          ),

          // Branch 3: Wallet
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/wallet',
                redirect: (context, state) {
                  final user = currentUser.value;
                  final isLoggedIn = user != null;
                  if (!isLoggedIn) {
                    return '/login';
                  }
                  return null;
                },
                pageBuilder: (context, state) {
                  final user = currentUser.value;
                  return NoTransitionPage(
                    key: state.pageKey,
                    child: TrackedRoute(
                      screenName: "wallet_screen",
                      routePath: state.uri.path,
                      child: LoadingOverlayPage(child: _WalletScreenWrapper()),
                    ),
                  );
                },
                routes: [
                  GoRoute(
                    path: 'my-requests',
                    redirect: (context, state) {
                      final user = currentUser.value;
                      final isLoggedIn = user != null;
                      if (!isLoggedIn) {
                        return '/login';
                      }
                      return null;
                    },

                    pageBuilder: (context, state) {
                      final user = currentUser.value;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "My Requests",
                          routePath: state.uri.path,
                          child: MyRequestsScreen(
                            userId: user?.id ?? '',
                            customerType: user?.customerTypeInt ?? '0',
                            onBack: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/');
                              }
                            },
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'request-details',
                        pageBuilder: (context, state) {
                          final extra = state.extra as Map<String, dynamic>?;
                          return CustomTransitionPage(
                            key: state.pageKey,
                            child: TrackedRoute(
                              screenName: "myRequest Details",
                              routePath: state.uri.path,
                              child: LoadingOverlayPage(
                                child: RequestDetailsScreen(
                                  reqId: extra?['reqId'] ?? '',
                                ),
                              ),
                            ),
                            transitionDuration: const Duration(
                              milliseconds: 300,
                            ),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position:
                                        Tween<Offset>(
                                          begin: const Offset(1.0, 0.0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeInOutCubic,
                                          ),
                                        ),
                                    child: child,
                                  );
                                },
                          );
                        },
                      ),
                    ],
                  ),

                  GoRoute(
                    path: 'old-request-search',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Old Request Search",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: OldRequestSearchScreen(),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'land-Ownership',
                    pageBuilder: (context, state) {
                      final user = currentUser.value;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Land Ownership Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: LandOwnershipScreen(
                              userId: user?.id ?? '',
                              customerType: user?.customerTypeInt ?? '0',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'payments',
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      final user = currentUser.value;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "payments Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: PaymentsScreen(
                              userId: extra['userId'] ?? '',
                              customerType: extra['customerType'] ?? '',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'licensing',
                    pageBuilder: (context, state) {
                      final user = currentUser.value;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Licensing Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: LicensingScreen(
                              userId: user?.encryptedUserID ?? '',
                              customerType: user?.customerType ?? '',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'change-password',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "change password Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: ChangePasswordScreen(),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'add_files',
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>? ?? {};
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "CRM Files Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: CrmFilesScreen(
                              customerId: extra['userId'] ?? '',
                              customerType: extra['customerType'] ?? 'Customer',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'rental-ownership',
                    pageBuilder: (context, state) {
                      final user = currentUser.value;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Ownership_Property Management Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: Ownership_PropertyManagementScreen(
                              userId: user?.encryptedUserID ?? '',
                              customerType: user?.customerType ?? '',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'rental-tenancy',
                    pageBuilder: (context, state) {
                      final user = currentUser.value;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "rental_tenancy Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: Rental_Tenancy_Screen(
                              userId: user?.encryptedUserID ?? '',
                              customerType: user?.customerType ?? '',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'building-permits',
                    pageBuilder: (context, state) {
                      final user = currentUser.value;
                      final languageState = ref.read(languageProvider);
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "building_permits Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: BuildingPermitsScreen(
                              userId: user?.id ?? '',
                              customerType: user?.customerType ?? '',
                              lang: languageState.languageCode,
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'building-projects',
                    pageBuilder: (context, state) {
                      final user = currentUser.value;

                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "building_projects Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: BuildingProjectsScreen(
                              userId: user?.id ?? '',
                              customerType: user?.customerType ?? '',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'Notifications',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Notification Screen",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: NotificationScreen(),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'profile-details',
                    redirect: (context, state) {
                      final user = currentUser.value;
                      final isLoggedIn = user != null;
                      if (!isLoggedIn) {
                        return '/login';
                      }
                      return null;
                    },
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Profile Details",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: ProfileScreen(
                              customerId: extra?['userId'] ?? '',
                              customerType: extra?['customerType'] ?? '',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'edit-profile',
                    redirect: (context, state) {
                      final user = currentUser.value;
                      final isLoggedIn = user != null;
                      if (!isLoggedIn) {
                        return '/login';
                      }
                      return null;
                    },
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Edit Profile",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: EditProfileScreen(
                              profile: extra?['profile'] as ProfileDetails?,
                              companyProfile:
                                  extra?['companyProfile']
                                      as CompanyProfileDetails?,
                              customerId: extra?['userId'] ?? '',
                              customerType:
                                  extra?['customerType'] ?? 'Customer',
                            ),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // Branch 4: More
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                pageBuilder: (context, state) {
                  return NoTransitionPage(
                    key: state.pageKey,
                    child: TrackedRoute(
                      screenName: "more_screen",
                      routePath: state.uri.path,
                      child: LoadingOverlayPage(
                        child: const _MoreScreenWrapper(),
                      ),
                    ),
                  );
                },
                routes: [
                  GoRoute(
                    path: 'contact_us',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Contact Us",
                          routePath: state.uri.path,
                          child: ContactUsScreen(),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'media_news',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Media&News",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: const MediaNewsScreen(),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'tawasul',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Tawasul",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: const TawasulScreen(),
                          ),
                        ),
                        transitionDuration: const Duration(milliseconds: 300),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'tracking-request',
                    builder: (context, state) {
                      return TrackedRoute(
                        screenName: "Tracking Request",
                        routePath: state.uri.path,
                        child: LoadingOverlayPage(child: TrackingScreen()),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'notifications',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Notifications",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: const PlaceholderScreen(
                              title: 'Notifications',
                            ),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'rate-service',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Rate Service",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: const RateServiceScreen(),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'my-address',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "My Address",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: const MyAddressScreen(),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'where-am-i',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      return TrackedRoute(
                        screenName: "Where Am I",
                        routePath: state.uri.path,
                        child: LoadingOverlayPage(
                          child: Where_Am_I_Map(kmlUrl: extra?['kmlUrl'] ?? ''),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'user-notifications',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "User Notifications",
                          routePath: state.uri.path,

                          child: LoadingOverlayPage(
                            child: const NotificationScreen(),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'my-incidents',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "My Incidents",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(child: MyIncidentsScreen()),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'thinkgreen',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Think Green",
                          routePath: state.uri.path,
                          child: ThinkGreenScreenStyle(
                            child: LoadingOverlayPage(
                              child: const ThinkGreenScreen(),
                            ),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'manjami',
                    builder: (context, state) => TrackedRoute(
                      screenName: "Manjami",
                      routePath: state.uri.path,
                      child: ThinkGreenScreenStyle(
                        child: LoadingOverlayPage(
                          child: ManjamiScreen(onBack: () => context.pop()),
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'update-location',
                    name: 'updateLocation',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "Update Location",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: UpdateLocationScreen(
                              binTagId: extra['binTagId'],
                              binId: extra['binId'],
                              userID: extra['userID'],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'leave_Requests_Manjami',
                    name: 'leaveRequestsManjami',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      final userId = extra?['userId']?.toString();
                      return TrackedRoute(
                        screenName: "Leave Requests",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: LeaveRequestsManjami(userID: userId),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'absence-management',
                    name: 'absenceManagement',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "Absence Management",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: AbsenceManagementScreen(
                              remainingDays: extra['remainingDays'],
                              remainingHours: extra['remainingHours'],
                              consumedDays: extra['consumedDays'],
                              consumedHours: extra['consumedHours'],
                              financeNo: extra['financeNo'],
                              onBack: () {
                                context.pop();
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'foodSafetyInfo',
                    name: 'foodSafetyInfo',
                    builder: (context, state) {
                      return TrackedRoute(
                        screenName: "Food Safety Info",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: FoodSafetyInfoScreen(
                              onBack: () {
                                context.pop();
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'findNearestRefrigerator',
                    name: 'findNearestRefrigerator',
                    builder: (context, state) {
                      return TrackedRoute(
                        screenName: "Find Nearest Refrigerator",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: FindNearestRefrigeratorScreen(
                              onBack: () {
                                context.pop();
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'points-management',
                    name: 'pointsManagement',
                    builder: (context, state) {
                      final data = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "Points Management",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: PointsManagementScreen(
                              totalPoints: data['totalPoints'],
                              username: data['username'],
                              userType: data['userType'],
                              userMobile: data['userMobile'],
                              userId: data['userId'],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'donateFood',
                    name: 'donateFood',
                    builder: (context, state) {
                      final extra = state.extra;
                      if (extra is! Map<String, dynamic>) {
                        return const Scaffold(
                          body: Center(child: Text('Invalid navigation data')),
                        );
                      }
                      return TrackedRoute(
                        screenName: "Donate Food",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: DonateFoodScreen(
                              username: extra['username'] ?? '',
                              userType: extra['userType'] ?? '',
                              userMobile: extra['userMobile'] ?? '',
                              userId: extra['userId'] ?? '',
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'usedFurniture',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      return TrackedRoute(
                        screenName: "Used Furniture",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: UsedFurnitureOilComplaintReport(
                              onBack: () => context.pop(),
                              username: extra?['username'] ?? '',
                              userType: extra?['userType'] ?? '',
                              userMobile: extra?['userMobile'] ?? '',
                              userId: extra?['userId'] ?? '-1',
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'oilComplaint',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      return TrackedRoute(
                        screenName: "Oil Complaint",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: UsedCookingOilComplaintReport(
                              onBack: () => context.pop(),
                              username: extra?['username'] ?? '',
                              userType: extra?['userType'] ?? '',
                              userMobile: extra?['userMobile'] ?? '',
                              userId: extra?['userId'] ?? '-1',
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'reportIncident',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      return TrackedRoute(
                        screenName: "Report Incident",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: ReportIncident_Thinkgreen(
                              onBack: () => context.pop(),
                              username: extra?['username'] ?? 'Guest',
                              userType: extra?['userType'] ?? '0',
                              userMobile: extra?['userMobile'] ?? '',
                              userId: extra?['userId'] ?? '-1',
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'howToRecycle',
                    builder: (context, state) => TrackedRoute(
                      screenName: "How To Recycle",
                      routePath: state.uri.path,
                      child: ThinkGreenScreenStyle(
                        child: LoadingOverlayPage(
                          child: HowToRecycleScreen(
                            onBack: () => context.pop(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'infoAndMedia',
                    builder: (context, state) => TrackedRoute(
                      screenName: "Info And Media",
                      routePath: state.uri.path,
                      child: ThinkGreenScreenStyle(
                        child: LoadingOverlayPage(
                          child: MediaAndInfoScreen(
                            onBack: () => context.pop(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'myHistory',
                    builder: (context, state) => TrackedRoute(
                      screenName: "My History",
                      routePath: state.uri.path,
                      child: ThinkGreenScreenStyle(
                        child: LoadingOverlayPage(
                          child: MyHistoryScreen(onBack: () => context.pop()),
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'findNearestBins',
                    builder: (context, state) => TrackedRoute(
                      screenName: "Find Nearest Bins",
                      routePath: state.uri.path,
                      child: ThinkGreenScreenStyle(
                        child: LoadingOverlayPage(
                          child: FindNearestBinsScreen(
                            onBack: () => context.pop(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'authorizedPerson',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "Authorized Person",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: AuthorizedPersonScreen(
                              onBack: () => context.pop(),
                              userId: extra['userId'],
                              customerType: extra['customerType'],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'subscription',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>? ?? {};
                      return TrackedRoute(
                        screenName: "Subscription",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: SubscriptionScreen(
                              onBack: () => context.pop(),
                              subscriptionList: extra['subscriptionList'],
                              financialNo: extra['financialNo'],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'inspection',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "ThinkGreen Inspection landing",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: InspectionScreen(
                              onBack: () => context.pop(),
                              //  userId: extra['userId'],
                              //      customerType: extra['customerType'],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  GoRoute(
                    path: 'manjamiInspectorProceedScreen',
                    builder: (context, state) {
                      // final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "ManjamiInspectorProceedScreen",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: ManjamiInspectorProceedScreen(),
                          ),
                        ),
                      );
                    },
                  ),

                  GoRoute(
                    path: 'manjamiInspectorScreen',
                    builder: (context, state) {
                      //   final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "ManjamiInspectorScreen",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: ManjamiInspectorScreen(),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'inspectorManjamiDetailScreen',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "InspectorManjamiDetailScreen",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: InspectorManjamiDetailScreen(
                              item: extra["item"],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'inspectorManjamiUpdateLocation',
                    builder: (context, state) {
                      //  final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "InspectorManjamiUpdateLocation",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: InspectorManjamiUpdateLocation(),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'topContributor',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return TrackedRoute(
                        screenName: "Top Contributors",
                        routePath: state.uri.path,
                        child: ThinkGreenScreenStyle(
                          child: LoadingOverlayPage(
                            child: TopParticipantsScreen(
                              onBack: () => context.pop(),
                              customerRole: extra['customerRole'],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'ideas',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Ideas",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: const IdeasFeatureScreen(),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'settings',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Settings",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: Consumer(
                              builder: (context, ref, child) {
                                final languageState = ref.watch(
                                  languageProvider,
                                );
                                final languageNotifier = ref.read(
                                  languageProvider.notifier,
                                );
                                return SettingsScreen();
                              },
                            ),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'profile',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "Profile",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(
                            child: const PlaceholderScreen(title: 'Profile'),
                          ),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'about-us',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "About Us",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(child: AboutUsScreen()),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'favorites',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "My Favorites",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(child: FavoritesScreen()),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),

                  GoRoute(
                    path: 'faq',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage(
                        key: state.pageKey,
                        child: TrackedRoute(
                          screenName: "FAQ",
                          routePath: state.uri.path,
                          child: LoadingOverlayPage(child: FaqScreen()),
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class PlaceholderScreen extends StatelessWidget {
  final String title;
  final Map<String, dynamic>? extra;

  const PlaceholderScreen({super.key, required this.title, this.extra});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 16),
            if (extra != null) Text('Extra: $extra'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreScreenWrapper extends ConsumerWidget {
  const _MoreScreenWrapper();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return MoreScreenWidget(
      user: authState.user,
      onShowLogoutDialog: () {
        DialogUtils.showLogoutDialog(
          context,
          ref,
          onLogout: () async {
            await logout(context, authState.user, ref);
          },
        );
      },
      onTabChange: (index) {
        context.go('/');
      },
      onNavigate: (route) {
        context.push(route);
      },
    );
  }
}

class _WalletScreenWrapper extends ConsumerWidget {
  const _WalletScreenWrapper();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return WalletScreen(user: authState.user);
  }
}

class _ServiceCatalogWrapper extends ConsumerWidget {
  final dynamic categories;
  final bool isLoggedIn;

  const _ServiceCatalogWrapper({this.categories, this.isLoggedIn = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ServiceCatalogScreen(
      categories: categories ?? [],
      isLoggedIn: isLoggedIn,
    );
  }
}
