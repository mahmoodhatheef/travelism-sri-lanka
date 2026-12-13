import 'package:flutter/foundation.dart';

import '../data/models/trip.dart';

/// Navigation state for the FIVE main screens and their internal tabs.
///
/// Travelism has only five main screens (Home, Explore, Plan, My Trips,
/// Profile). Secondary features live in tabs and bottom sheets inside them,
/// so this provider also remembers which internal tab is open and carries
/// small "requests" between screens, e.g. "open the planner for Ella" or
/// "show the expenses of this trip".
class NavigationProvider extends ChangeNotifier {
  // ---- Bottom navigation (main screens) ----
  static const int home = 0;
  static const int explore = 1;
  static const int plan = 2;
  static const int trips = 3;
  static const int profile = 4;

  // ---- Explore tabs ----
  static const int exploreDestinations = 0;
  static const int exploreHiddenGems = 1;
  static const int exploreRainyDay = 2;

  // ---- My Trips tabs ----
  static const int myTripsList = 0;
  static const int myTripsExpenses = 1;

  // ---- Profile tabs ----
  static const int profileAccount = 0;
  static const int profileFavourites = 1;
  static const int profileCulture = 2;
  static const int profileOffline = 3;

  int _index = home;

  // Main screens visited before the current one (most recent last).
  // Used by the Android back button to return to the previous screen.
  final List<int> _history = [];

  int _exploreTab = exploreDestinations;
  int _myTripsTab = myTripsList;
  int _profileTab = profileAccount;
  String? _rainyDestinationId;
  String? _expenseTripId;

  // One-time request for the planner (consumed by the Plan screen).
  String? _plannerDestinationId;
  Trip? _plannerTrip;

  int get index => _index;
  int get exploreTab => _exploreTab;
  int get myTripsTab => _myTripsTab;
  int get profileTab => _profileTab;
  String? get rainyDestinationId => _rainyDestinationId;
  String? get expenseTripId => _expenseTripId;
  bool get hasPlannerRequest =>
      _plannerDestinationId != null || _plannerTrip != null;

  /// True when the back button should close the app (we are on Home).
  bool get isOnHome => _index == home;

  void goTo(int index) {
    if (index == _index) return;
    _moveTo(index);
    notifyListeners();
  }

  /// Every main-screen change goes through here so the history stays
  /// correct. (It does not call notifyListeners; the caller does.)
  void _moveTo(int index) {
    if (index == _index) return;
    if (index == home) {
      // Home is the starting screen, so nothing is kept "behind" it.
      _history.clear();
    } else {
      // Remember where we came from. If the new screen was visited
      // before, move it to the top instead of keeping a duplicate.
      _history.remove(index);
      _history.add(_index);
    }
    _index = index;
  }

  /// Android back button: returns to the previous main screen (or Home).
  /// Returns false when already on Home, meaning the app may close.
  bool goBack() {
    if (_index == home) return false;
    _index = _history.isNotEmpty ? _history.removeLast() : home;
    if (_index == home) _history.clear();
    notifyListeners();
    return true;
  }

  /// Back to Home with default tabs (used after logout).
  void reset() {
    _history.clear();
    _index = home;
    _exploreTab = exploreDestinations;
    _myTripsTab = myTripsList;
    _profileTab = profileAccount;
    _expenseTripId = null;
    _rainyDestinationId = null;
    _plannerDestinationId = null;
    _plannerTrip = null;
    notifyListeners();
  }

  void openExplore({int tab = exploreDestinations}) {
    _exploreTab = tab;
    _moveTo(explore);
    notifyListeners();
  }

  /// Opens Explore -> Rainy Day tab for a destination.
  void openRainyDay(String? destinationId) {
    _rainyDestinationId = destinationId;
    openExplore(tab: exploreRainyDay);
  }

  void openProfile({int tab = profileAccount}) {
    _profileTab = tab;
    _moveTo(profile);
    notifyListeners();
  }

  /// Opens My Trips -> Expenses for one trip.
  void openExpenses(String tripId) {
    _expenseTripId = tripId;
    _myTripsTab = myTripsExpenses;
    _moveTo(trips);
    notifyListeners();
  }

  /// Opens the Plan screen, either for a destination ("Plan a trip here")
  /// or to re-plan an existing trip.
  void openPlanner({String? destinationId, Trip? trip}) {
    _plannerDestinationId = destinationId;
    _plannerTrip = trip;
    _moveTo(plan);
    notifyListeners();
  }

  /// Called by the Plan screen: returns the waiting request and clears it.
  (String?, Trip?) takePlannerRequest() {
    final request = (_plannerDestinationId, _plannerTrip);
    _plannerDestinationId = null;
    _plannerTrip = null;
    return request;
  }

  // ---- setters used when the user taps a tab or picks from a dropdown ----

  void setExploreTab(int tab) {
    if (tab == _exploreTab) return;
    _exploreTab = tab;
    notifyListeners();
  }

  void setMyTripsTab(int tab) {
    if (tab == _myTripsTab) return;
    _myTripsTab = tab;
    notifyListeners();
  }

  void setProfileTab(int tab) {
    if (tab == _profileTab) return;
    _profileTab = tab;
    notifyListeners();
  }

  void setRainyDestination(String? id) {
    if (id == _rainyDestinationId) return;
    _rainyDestinationId = id;
    notifyListeners();
  }

  void setExpenseTrip(String? id) {
    if (id == _expenseTripId) return;
    _expenseTripId = id;
    notifyListeners();
  }
}
