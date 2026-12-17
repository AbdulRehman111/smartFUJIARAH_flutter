import 'package:flutter/material.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/screens/login/login_screen.dart';

import 'package:smartfujairah/core/store/shared_preferences.dart';


Future<void> navigateIfLoggedIn(
  BuildContext context,
  Widget Function() pageBuilder,
) async {
  final loggedIn = await UserPreferences.isLoggedIn();

  if (loggedIn) {
    // Navigate to the target page
    Navigator.push(context, MaterialPageRoute(builder: (_) => pageBuilder()));
  } else {
    // Navigate to login page and replace current screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          onLogin: (UserType userType, String? userName) {},
          onBack: () {},
        ),
      ),
    );
  }
}
