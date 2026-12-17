import 'package:flutter/material.dart';

enum LoginMethod { uaePass, customer, biometric, company }

enum ForgotStep {
  enterUsername,
  showMobile,
  enterOtp,
  verifyOtp,
  updatePassword,
}

enum ForgotUsernameStep { enterMobile, enterOtp, showUsernames }

class MethodData {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final LoginMethod method;
  const MethodData(
    this.icon,
    this.title,
    this.subtitle,
    this.color,
    this.method,
  );
}
