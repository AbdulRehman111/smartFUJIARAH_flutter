import 'package:flutter/material.dart';

// Model for accessibility settings
class AccessibilitySettings extends ChangeNotifier {
  double _textScale = 1.0;
  bool _highContrast = false;
  bool _largeButtons = false;

  double get textScale => _textScale;
  bool get highContrast => _highContrast;
  bool get largeButtons => _largeButtons;

  void setTextScale(double scale) {
    _textScale = scale;
    notifyListeners();
  }

  void toggleHighContrast(bool value) {
    _highContrast = value;
    notifyListeners();
  }

  void toggleLargeButtons(bool value) {
    _largeButtons = value;
    notifyListeners();
  }
}
