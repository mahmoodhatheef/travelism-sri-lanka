import 'package:flutter/foundation.dart';

import '../core/constants/travel_options.dart';
import '../core/errors/app_exception.dart';
import '../core/utils/dates.dart';
import '../data/models/destination.dart';
import '../data/models/trip.dart';
import '../data/models/trip_plan.dart';
import '../services/trip_planner_engine.dart';
import 'trip_provider.dart';

/// State of ONE Smart Trip Planner screen.
///
/// It is created by the planner screen itself (not globally), so the Plan
/// tab and a "Re-plan trip" page each have their own independent form.
/// The calculations live in [TripPlannerEngine]; this class only holds the
/// user's choices and the latest result.
class PlannerProvider extends ChangeNotifier {
  PlannerProvider({
    required List<Destination> destinations,
    String homeCity = 'Colombo',
    String travelStyle = TravelStyles.balanced,
    String? initialDestinationId,
    Trip? editingTrip,
    TripPlannerEngine engine = const TripPlannerEngine(),
  })  : _destinations = destinations,
        _engine = engine,
        _homeCity = homeCity,
        _travelStyle = travelStyle {
    if (editingTrip != null) {
      _editingTrip = editingTrip;
      _input = PlannerInput.fromTrip(editingTrip);
    } else {
      _input = _freshInput(initialDestinationId);
    }
  }

  final List<Destination> _destinations;
  final TripPlannerEngine _engine;
  String _homeCity;
  String _travelStyle;

  /// Applies new profile defaults (home city, travel style). They are used
  /// for every new plan, and also replace the current choices when the form
  /// is fresh (not re-planning a trip and no plan generated yet).
  void updateDefaults({required String homeCity, required String travelStyle}) {
    if (homeCity == _homeCity && travelStyle == _travelStyle) return;
    _homeCity = homeCity;
    _travelStyle = travelStyle;
    if (_editingTrip != null || _plan != null) return;
    _input = _input.copyWith(
      startLocation: homeCity,
      travelStyle: travelStyle,
      accommodation: TravelStyles.costTier(travelStyle),
    );
    notifyListeners();
  }

  /// Set when re-planning an existing trip; saving then UPDATES that trip.
  Trip? _editingTrip;
  Trip? get editingTrip => _editingTrip;

  PlannerInput _freshInput(String? destinationId) {
    final start = Dates.today().add(const Duration(days: 7));
    return PlannerInput(
      startLocation: _homeCity,
      destinationId: destinationId ??
          (_destinations.isEmpty ? '' : _destinations.first.id),
      startDate: start,
      endDate: start.add(const Duration(days: 2)),
      travellers: 2,
      budget: 0, // the user must type a budget
      travelStyle: _travelStyle,
      accommodation: TravelStyles.costTier(_travelStyle),
      transportMode: TransportModes.publicTransport,
    );
  }

  /// Loads a saved trip into the form ("Re-plan" from My Trips).
  void loadTrip(Trip trip) {
    _editingTrip = trip;
    _input = PlannerInput.fromTrip(trip);
    _plan = null;
    notifyListeners();
  }

  /// Starts a new plan, keeping the current budget if no destination given.
  void startNew({String? destinationId}) {
    final keepBudget = _editingTrip == null ? _input.budget : 0.0;
    _editingTrip = null;
    _input = _freshInput(destinationId ?? _input.destinationId)
        .copyWith(budget: keepBudget);
    _plan = null;
    notifyListeners();
  }

  late PlannerInput _input;
  TripPlan? _plan;
  bool _isSaving = false;

  /// Maximum trip length the planner accepts.
  static const int maxDays = 21;

  PlannerInput get input => _input;
  TripPlan? get plan => _plan;
  bool get isSaving => _isSaving;
  bool get isEditing => _editingTrip != null;

  Destination? get destination {
    for (final d in _destinations) {
      if (d.id == _input.destinationId) return d;
    }
    return null;
  }

  // ---- form setters: any change clears the old result so the user never
  // sees a plan that no longer matches the form.

  void setStartLocation(String value) =>
      _change(_input.copyWith(startLocation: value));
  void setDestination(String id) => _change(_input.copyWith(destinationId: id));
  void setTravellers(int value) => _change(_input.copyWith(travellers: value));
  void setBudget(double value) => _change(_input.copyWith(budget: value));
  void setTravelStyle(String value) =>
      _change(_input.copyWith(travelStyle: value));
  void setAccommodation(String value) =>
      _change(_input.copyWith(accommodation: value));
  void setExpectRain(bool value) => _change(_input.copyWith(expectRain: value));
  void setTransportMode(String value) =>
      _change(_input.copyWith(transportMode: value));

  void setDates(DateTime start, DateTime end) => _change(_input.copyWith(
      startDate: Dates.dateOnly(start), endDate: Dates.dateOnly(end)));

  void _change(PlannerInput value) {
    _input = value;
    _plan = null;
    notifyListeners();
  }

  /// Checks the form. Returns an error message, or null when valid.
  String? validate() {
    if (destination == null) return 'Please choose a destination.';
    if (_input.endDate.isBefore(_input.startDate)) {
      return 'The end date must be on or after the start date.';
    }
    if (_input.days > maxDays) {
      return 'Trips can be at most $maxDays days long.';
    }
    if (_input.travellers < 1 || _input.travellers > 20) {
      return 'Travellers must be between 1 and 20.';
    }
    if (_input.budget <= 0) return 'Please enter your total budget.';
    return null;
  }

  /// GENERATE (or REGENERATE) the plan.
  void generate() {
    final error = validate();
    if (error != null) throw AppException(error);
    _plan = _engine.plan(
      input: _input,
      destination: destination!,
      allDestinations: _destinations,
    );
    notifyListeners();
  }

  /// Applies an over-budget suggestion and regenerates immediately.
  void applySuggestion(PlanSuggestion suggestion) {
    _input = suggestion.input;
    generate();
  }

  /// SAVE: creates a new trip, or updates the trip being re-planned.
  Future<Trip> save(TripProvider trips, {required String title}) async {
    final plan = _plan;
    if (plan == null) {
      throw const AppException('Generate a plan before saving.');
    }
    _isSaving = true;
    notifyListeners();
    try {
      final existing = _editingTrip;
      return existing == null
          ? await trips.createFromPlan(plan, title: title)
          : await trips.updateFromPlan(existing, plan, title: title);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  String defaultTitle() =>
      _editingTrip?.title ?? 'Trip to ${destination?.name ?? 'Sri Lanka'}';
}
