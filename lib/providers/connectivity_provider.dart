import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/connectivity_service.dart';

/// Exposes the current online/offline status to the UI.
/// The offline sync milestone will also listen to this to start syncing.
class ConnectivityProvider extends ChangeNotifier {
  ConnectivityProvider(this._service) {
    _init();
  }

  final ConnectivityService _service;
  StreamSubscription<bool>? _subscription;
  bool _isOnline = true;

  bool get isOnline => _isOnline;

  Future<void> _init() async {
    try {
      _update(await _service.checkOnline());
    } catch (_) {
      // If the check itself fails we keep the default and rely on the stream.
    }
    _subscription = _service.onStatusChange.listen(_update);
  }

  void _update(bool online) {
    if (online == _isOnline) return;
    _isOnline = online;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
