import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:smartfujairah/network/urls.dart';

/// Centralized navigation routes for the app
/// All route paths are defined here to avoid typos and ensure consistency
class AppRoutes {
  AppRoutes._();

  // Shell/Main navigation
  static const home = '/home';
  static const login = '/login';
  static const walkthrough = '/walkthrough';
  static const more = '/more';
  static const tracking = '/tracking';
  static const wallet = '/wallet';

  // Features
  static const myland = '/myland';
  static const notifications = '/more/notifications';
  static const myAddress = '/more/my-address';
  static const settings = '/settings';
  static const aboutUs = '/about-us';
  static const userProfile = '/profile';
  static const ideas = '/ideas';
  static const fazzah = 'fazzah';
  static const myIncidents = '/my-incidents';
  static const thinkGreen = '/think-green';
  static const services = '/services';
  static const categories = '/service-categories';

  // MyLand sub-routes
  static const landManagement = '/myland/management';
  static const landReservation = '/myland/reservation';
  static const landReservationSimulator = '/myland/simulator';
  static const plotHistory = '/myland/plot-history';
  static const uploadFile = '/myland/upload-file';

  // Wallet sub-routes
  static const myRequests = '/wallet/my-requests';
  static const requestDetails = '/wallet/request-details';
  static const oldRequestSearch = '/wallet/old-requests';
  static const landOwnership = '/wallet/land-ownership';

  // Service routes
  static const serviceWebView = '/service-webview';
  static const serviceList = '/service-list';
  static const categoryList = '/category-list';
  static const genericWebView = '/webview';
  static const survey = '/survey';

  // Quick action routes (used in home screen)
  static const quickPay =
      '$DOMAIN_WALLET/OnlineEservices/en/eService/ServicePages/Payment/quickpay.aspx?mobile=1&lang=';
  static const ejaar = "$DOMAIN_EJAAR/ejaar/pages/LoginForm";
  static const complaints = 'complaints';
  static const rukhsati = '$DOMAIN_WALLET/OnlineEservices/rukhsati.aspx';

  static const buildingServices = 'building-services';
  static const realestateServices = 'realestate-services';
}

/// Navigation helper extension on BuildContext
/// Provides type-safe navigation methods
extension NavigationExt on BuildContext {
  /// Navigate to a route
  void navigateTo(String routeName, {Object? extra}) {
    goRouter.push(routeName, extra: extra);
  }

  /// Push a route onto the stack
  void pushTo(String routeName, {Object? extra}) {
    goRouter.push(routeName, extra: extra);
  }

  /// Replace current route
  void replaceWith(String routeName, {Object? extra}) {
    goRouter.replace(routeName, extra: extra);
  }

  /// Go back
  void goBack() {
    if (goRouter.canPop()) {
      goRouter.pop();
    }
  }

  /// Go to home screen
  void goHome() {
    goRouter.go(AppRoutes.home);
  }

  /// Go to login
  void goLogin() {
    goRouter.go(AppRoutes.login);
  }

  /// Push notification screen
  void goNotifications() {
    goRouter.push(AppRoutes.notifications);
  }

  /// Push MyLand screen
  void goMyLand() {
    goRouter.push(AppRoutes.myland);
  }

  /// Push MyAddress screen
  void goMyAddress() {
    goRouter.push(AppRoutes.myAddress);
  }

  /// Push Settings screen
  void goSettings() {
    goRouter.push(AppRoutes.settings);
  }

  /// Push Wallet screens
  void goMyRequests() {
    goRouter.push(AppRoutes.myRequests);
  }

  /// Get GoRouter instance from context
  GoRouter get goRouter => GoRouter.of(this);
}
