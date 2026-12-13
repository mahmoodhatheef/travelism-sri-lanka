import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../data/remote/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Holds the sign-in state for the whole app (Provider state management).
///
/// Screens call methods like [signIn]; this class calls [AuthService],
/// updates its fields and calls notifyListeners() so every widget that
/// "watches" it rebuilds automatically.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _subscription = _service.userChanges().listen(_onUserChanged);
  }

  final AuthService _service;
  StreamSubscription<User?>? _subscription;

  AuthStatus _status = AuthStatus.unknown;
  User? _user;
  bool _isBusy = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  String? get uid => _user?.uid;
  String get email => _user?.email ?? '';

  String get displayName {
    final name = _user?.displayName?.trim() ?? '';
    return name.isEmpty ? 'Traveller' : name;
  }

  String get firstName => displayName.split(' ').first;

  void _onUserChanged(User? user) {
    _user = user;
    _status =
        user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) =>
      _run(() => _service.signIn(email: email, password: password));

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) =>
      _run(() =>
          _service.register(name: name, email: email, password: password));

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _service.sendPasswordReset(email));

  Future<void> signOut() => _service.signOut();

  /// Shared wrapper: shows a loading state, stores any error message,
  /// and returns true when the action succeeded.
  Future<bool> _run(Future<void> Function() action) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
