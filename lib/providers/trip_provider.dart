import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/travel_options.dart';
import '../core/errors/app_exception.dart';
import '../core/utils/dates.dart';
import '../data/models/trip.dart';
import '../data/models/trip_plan.dart';
import '../data/repositories/trip_repository.dart';
import 'sync_provider.dart';

/// State for "My Trips": list, create, update, delete, change status.
///
/// Reads always come from SQLite, so trips are visible offline.
/// Every change is saved locally first, then SyncProvider uploads it.
class TripProvider extends ChangeNotifier {
  TripProvider(this._repository, this._sync) {
    _sync.addListener(_onSyncChanged);
  }

  final TripRepository _repository;
  final SyncProvider _sync;
  final Uuid _uuid = const Uuid();

  String? _userId;
  List<Trip> _trips = const [];
  bool _isLoading = false;
  String? _errorMessage;
  int _seenRevision = 0;

  List<Trip> get trips => _trips;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Trip? byId(String id) {
    for (final trip in _trips) {
      if (trip.id == id) return trip;
    }
    return null;
  }

  List<Trip> byStatus(String? status) => status == null
      ? _trips
      : _trips.where((trip) => trip.status == status).toList();

  /// The next trip that has not finished yet (shown on Home).
  Trip? get upcomingTrip {
    final today = Dates.today();
    final candidates = _trips
        .where((trip) =>
            trip.status != TripStatuses.cancelled &&
            trip.status != TripStatuses.completed &&
            !trip.endDate.isBefore(today))
        .toList()
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    return candidates.isEmpty ? null : candidates.first;
  }

  /// Called by ChangeNotifierProxyProvider when the signed-in user changes.
  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _trips = const [];
    scheduleMicrotask(load);
  }

  Future<void> load() async {
    final userId = _userId;
    if (userId == null) {
      notifyListeners();
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _trips = await _repository.getTrips(userId);
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// CREATE: saves a generated plan as a new trip. Returns the new trip.
  Future<Trip> createFromPlan(TripPlan plan, {required String title}) async {
    final userId = _requireUser();
    final now = DateTime.now().millisecondsSinceEpoch;
    final input = plan.input;
    final trip = Trip(
      id: _uuid.v4(),
      userId: userId,
      title: title.trim(),
      startLocation: input.startLocation,
      destinationId: input.destinationId,
      startDate: input.startDate,
      endDate: input.endDate,
      travellers: input.travellers,
      budget: input.budget,
      travelStyle: input.travelStyle,
      accommodation: input.accommodation,
      transportMode: input.transportMode,
      status: TripStatuses.planned,
      notes: '',
      estimate: plan.breakdown,
      itinerary: plan.itinerary,
      expectRain: input.expectRain,
      createdAt: now,
      updatedAt: now,
    );
    await _repository.save(trip, isNew: true);
    await _afterChange();
    return trip;
  }

  /// UPDATE: replaces an existing trip's plan after "Re-plan".
  Future<Trip> updateFromPlan(Trip existing, TripPlan plan, {String? title}) {
    final input = plan.input;
    return update(existing.copyWith(
      title: title,
      startLocation: input.startLocation,
      destinationId: input.destinationId,
      startDate: input.startDate,
      endDate: input.endDate,
      travellers: input.travellers,
      budget: input.budget,
      travelStyle: input.travelStyle,
      accommodation: input.accommodation,
      transportMode: input.transportMode,
      estimate: plan.breakdown,
      itinerary: plan.itinerary,
      expectRain: input.expectRain,
    ));
  }

  /// UPDATE: saves edited trip details.
  Future<Trip> update(Trip trip) async {
    final updated = trip.copyWith(
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      syncStatus: SyncStatus.pending,
    );
    await _repository.save(updated, isNew: false);
    await _afterChange();
    return updated;
  }

  Future<Trip> updateStatus(Trip trip, String status) =>
      update(trip.copyWith(status: status));

  /// DELETE: removes the trip and all its expenses.
  Future<void> delete(Trip trip) async {
    await _repository.delete(_requireUser(), trip.id);
    await _afterChange();
  }

  Future<void> _afterChange() async {
    await load();
    unawaited(_sync.onLocalChange());
  }

  String _requireUser() {
    final userId = _userId;
    if (userId == null) {
      throw const AppException('Please sign in again.');
    }
    return userId;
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
