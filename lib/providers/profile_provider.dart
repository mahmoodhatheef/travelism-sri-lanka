import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../data/models/user_profile.dart';
import '../data/remote/auth_service.dart';
import '../data/repositories/profile_repository.dart';
import 'auth_provider.dart';
import 'sync_provider.dart';

/// State for the profile & preferences (home city, travel style).
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._repository, this._authService, this._sync) {
    _sync.addListener(_onSyncChanged);
  }

  final ProfileRepository _repository;
  final AuthService _authService;
  final SyncProvider _sync;

  String? _userId;
  String _authName = '';
  String _authEmail = '';
  UserProfile? _profile;
  bool _isSaving = false;
  String? _errorMessage;
  int _seenRevision = 0;

  UserProfile? get profile => _profile;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  /// Called by ChangeNotifierProxyProvider with the latest auth state.
  void updateAuth(AuthProvider auth) {
    final nameChanged = auth.displayName != _authName;
    _authName = auth.displayName;
    _authEmail = auth.email;
    if (auth.uid == _userId) {
      // Right after sign-up Firebase reports the user BEFORE the display
      // name is set, so the placeholder profile may hold "Traveller".
      // Reload so load() can correct it once the real name arrives.
      if (nameChanged && _userId != null) scheduleMicrotask(load);
      return;
    }
    _userId = auth.uid;
    _profile = null;
    scheduleMicrotask(load);
  }

  Future<void> load() async {
    final userId = _userId;
    if (userId == null) {
      notifyListeners();
      return;
    }
    try {
      var profile = await _repository.getProfile(userId);
      if (profile == null) {
        // First time on this phone: create a default profile. It uses a
        // very old timestamp so an existing server profile wins on sync.
        profile = UserProfile.initial(
          userId: userId,
          displayName: _authName,
          email: _authEmail,
        );
        await _repository.save(profile);
        unawaited(_sync.onLocalChange());
      } else if (profile.updatedAt == UserProfile.placeholderUpdatedAt &&
          profile.displayName != _authName) {
        // Untouched placeholder created before the sign-up name was known.
        profile = profile.copyWith(displayName: _authName);
        await _repository.save(profile);
        unawaited(_sync.onLocalChange());
      }
      _profile = profile;
      _errorMessage = null;
    } on AppException catch (e) {
      _errorMessage = e.message;
    }
    notifyListeners();
  }

  /// UPDATE: saves name and preferences.
  Future<bool> save({
    required String displayName,
    required String homeCity,
    required String travelStyle,
  }) async {
    final current = _profile;
    if (current == null) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = current.copyWith(
        displayName: displayName.trim(),
        homeCity: homeCity,
        travelStyle: travelStyle,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _repository.save(updated);
      _profile = updated;
      // Also update the name in Firebase Authentication when online.
      if (_sync.isOnline && displayName.trim() != _authName) {
        try {
          await _authService.updateDisplayName(displayName);
        } on AppException {
          // Not critical: the profile document still has the new name.
        }
      }
      unawaited(_sync.onLocalChange());
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void _onSyncChanged() {
    if (_sync.revision != _seenRevision) {
      _seenRevision = _sync.revision;
      load();
    }
  }

  @override
  void dispose() {
    _sync.removeListener(_onSyncChanged);
    super.dispose();
  }
}
