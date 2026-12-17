import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class AuthState {
  final User? user;
  final String? token; // for compatibility if you later add token-based backend
  final bool isLoading;
  final String? error;

  const AuthState({this.user, this.token, this.isLoading = false, this.error});

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    User? user,
    String? token,
    bool? isLoading,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) => AuthState(
    user: clearUser ? null : (user ?? this.user),
    token: clearUser ? null : (token ?? this.token),
    isLoading: isLoading ?? this.isLoading,
    error: clearError ? null : (error ?? this.error),
  );
}

class AuthProvider extends Notifier<AuthState> {
  bool _sessionRestored = false;
  int _authVersion = 0;
  @override
  AuthState build() {
    // Restore session immediately but don't await
    _restoreSession();
    return const AuthState(isLoading: true);
  }

  Future<void> _restoreSession() async {
    final versionAtStart = _authVersion;

    try {
      final saved = await UserPreferences.getUser();

      // Do not let an older session read overwrite a newer login/logout.
      if (versionAtStart != _authVersion) return;

      if (saved != null) {
        state = AuthState(user: saved, isLoading: false);
        _sessionRestored = true;
      } else {
        state = const AuthState(isLoading: false);
      }
    } catch (e) {
      if (versionAtStart == _authVersion) {
        state = const AuthState(isLoading: false);
      }
    }
  }

  void setUser(User user) {
    _authVersion++;
    state = AuthState(user: user, isLoading: false);
    _sessionRestored = true;
  }

  Future<void> login({
    required String username,
    required String password,
    required bool isCustomer,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final User? user = await Apis.loginUser(username, password, isCustomer);
      if (user == null) {
        state = state.copyWith(isLoading: false, error: 'Invalid credentials');
        return;
      }

      // Save minimal session data
      try {
        await UserPreferences.saveUser(user);
      } catch (_) {}

      state = AuthState(user: user, token: null, isLoading: false);
      _sessionRestored = true;

      debugPrint('✅ User logged in successfully: ${user.username}');
      unawaited(Apis.bindDeviceAfterLogin(userId: user.id));
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('userData');
      await prefs.remove('partialUser');
      await prefs.remove('userId');
      _authVersion++;
      debugPrint('🔴 User logged out');
    } catch (_) {}
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthProvider, AuthState>(
  AuthProvider.new,
);
