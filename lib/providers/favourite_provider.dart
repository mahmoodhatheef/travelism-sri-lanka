import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../data/repositories/favourite_repository.dart';
import 'sync_provider.dart';

/// State for favourite destinations (add / view / remove).
class FavouriteProvider extends ChangeNotifier {
  FavouriteProvider(this._repository, this._sync) {
    _sync.addListener(_onSyncChanged);
  }

  final FavouriteRepository _repository;
  final SyncProvider _sync;

  String? _userId;
  Set<String> _ids = const {};
  String? _errorMessage;
  int _seenRevision = 0;

  Set<String> get ids => _ids;
  String? get errorMessage => _errorMessage;

  bool isFavourite(String destinationId) => _ids.contains(destinationId);

  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _ids = const {};
    scheduleMicrotask(load);
  }

  Future<void> load() async {
    final userId = _userId;
    if (userId == null) {
      notifyListeners();
      return;
    }
    try {
      _ids = await _repository.getFavouriteIds(userId);
      _errorMessage = null;
    } on AppException catch (e) {
      _errorMessage = e.message;
    }
    notifyListeners();
  }

  /// Adds or removes a favourite. Returns true if it is now a favourite.
  Future<bool> toggle(String destinationId) async {
    final userId = _userId;
    if (userId == null) {
      throw const AppException('Please sign in again.');
    }
    final willBeFavourite = !isFavourite(destinationId);
    if (willBeFavourite) {
      await _repository.add(userId, destinationId);
    } else {
      await _repository.remove(userId, destinationId);
    }
    await load();
    unawaited(_sync.onLocalChange());
    return willBeFavourite;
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
