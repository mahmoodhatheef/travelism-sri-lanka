import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../services/sync_service.dart';

/// Exposes sync status to the UI and decides WHEN to sync:
///   - right after the user signs in (if online)
///   - when the connection comes back
///   - after every local change (if online)
///   - when the user taps "Sync now"
///
/// Data providers (trips, expenses, favourites, profile) listen to
/// [revision]: it increases after every sync, telling them to reload from
/// SQLite.
class SyncProvider extends ChangeNotifier {
  SyncProvider(this._service);

  final SyncService _service;

  String? _userId;
  bool _isOnline = true;
  bool _isSyncing = false;
  bool _syncAgain = false;
  int _pendingCount = 0;
  int _failedCount = 0;
  int _revision = 0;
  String? _lastError;
  DateTime? _lastSyncedAt;
  SyncResult? _lastResult;

  bool get isOnline => _isOnline;
  bool get isSyncing => _isSyncing;
  int get pendingCount => _pendingCount;
  int get failedCount => _failedCount;
  int get revision => _revision;
  String? get lastError => _lastError;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  SyncResult? get lastResult => _lastResult;

  /// Called by ChangeNotifierProxyProvider whenever sign-in or connectivity
  /// changes. Work is scheduled with a microtask because this runs while
  /// Flutter is building widgets.
  void updateContext({required String? userId, required bool isOnline}) {
    final userChanged = userId != _userId;
    final cameOnline = isOnline && !_isOnline;
    _userId = userId;
    _isOnline = isOnline;

    scheduleMicrotask(() async {
      if (_userId == null) {
        _pendingCount = 0;
        _failedCount = 0;
        _lastError = null;
        _lastSyncedAt = null;
        notifyListeners();
        return;
      }
      if (userChanged || cameOnline) {
        await refreshCounts();
        if (_isOnline) await syncNow();
      } else {
        notifyListeners();
      }
    });
  }

  /// Called by data providers after they save something locally.
  Future<void> onLocalChange() async {
    await refreshCounts();
    if (_isOnline) await syncNow();
  }

  Future<void> refreshCounts() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      _pendingCount = await _service.pendingCount(userId);
      _failedCount = await _service.failedCount(userId);
    } catch (_) {
      // Counting is only informational; ignore database hiccups.
    }
    notifyListeners();
  }

  Future<void> syncNow() async {
    final userId = _userId;
    if (userId == null) return;
    if (!_isOnline) {
      _lastError = 'You are offline. Changes are saved on this phone and '
          'will sync when you reconnect.';
      notifyListeners();
      return;
    }
    if (_isSyncing) {
      _syncAgain = true; // another change arrived; run once more after
      return;
    }

    _isSyncing = true;
    _lastError = null;
    notifyListeners();
    try {
      do {
        _syncAgain = false;
        _lastResult = await _service.sync(userId);
        // Stop if the user signed out / switched accounts meanwhile.
      } while (_syncAgain && _userId == userId);
      _lastSyncedAt = DateTime.now();
    } on AppException catch (e) {
      _lastError = e.message;
    } catch (_) {
      _lastError = 'Sync failed unexpectedly. Your data is safe on this '
          'phone; please try again.';
    } finally {
      _isSyncing = false;
      _revision++;
      await refreshCounts();
    }
    // Another account signed in while this sync ran: its sync request was
    // skipped above, so start it now.
    if (_userId != null && _userId != userId) {
      _lastError = null;
      _lastSyncedAt = null;
      await syncNow();
    }
  }

  Future<void> retryFailed() async {
    final userId = _userId;
    if (userId == null) return;
    await _service.retryFailed(userId);
    await refreshCounts();
    await syncNow();
  }
}
