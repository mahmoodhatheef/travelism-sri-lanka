import 'package:connectivity_plus/connectivity_plus.dart';

/// Watches whether the phone has a network connection (Wi-Fi / mobile data).
///
/// Note for the report: this detects a network CONNECTION, not guaranteed
/// internet access. Requests can still fail (e.g. Wi-Fi with no internet),
/// so every backend call also has its own error handling.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> checkOnline() async =>
      isOnline(await _connectivity.checkConnectivity());

  /// Emits true/false only when the status actually changes.
  Stream<bool> get onStatusChange =>
      _connectivity.onConnectivityChanged.map(isOnline).distinct();

  static bool isOnline(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}
