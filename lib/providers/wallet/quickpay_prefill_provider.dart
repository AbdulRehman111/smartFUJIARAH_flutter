import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds a reference number to pre-fill in QuickPayScreen.
/// Set before navigating, read & cleared on QuickPayScreen init.
final quickPayPrefillProvider = StateProvider<String?>((ref) => null);
