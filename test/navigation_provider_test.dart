import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/providers/navigation_provider.dart';

import 'test_helpers.dart';

void main() {
  test('starts on Home with default tabs', () {
    final nav = NavigationProvider();
    expect(nav.index, NavigationProvider.home);
    expect(nav.exploreTab, NavigationProvider.exploreDestinations);
    expect(nav.hasPlannerRequest, isFalse);
  });

  test('"Plan a trip here" opens Plan with a one-time destination request', () {
    final nav = NavigationProvider();
    nav.openPlanner(destinationId: 'ella');
    expect(nav.index, NavigationProvider.plan);
    expect(nav.hasPlannerRequest, isTrue);

    final (destinationId, trip) = nav.takePlannerRequest();
    expect(destinationId, 'ella');
    expect(trip, isNull);
    expect(nav.hasPlannerRequest, isFalse); // consumed only once
  });

  test('"Re-plan" carries the trip to the planner', () {
    final nav = NavigationProvider();
    final trip = sampleTrip();
    nav.openPlanner(trip: trip);
    final (_, requestedTrip) = nav.takePlannerRequest();
    expect(requestedTrip?.id, trip.id);
  });

  test('"Manage expenses" opens My Trips -> Expenses for that trip', () {
    final nav = NavigationProvider();
    nav.openExpenses('trip-1');
    expect(nav.index, NavigationProvider.trips);
    expect(nav.myTripsTab, NavigationProvider.myTripsExpenses);
    expect(nav.expenseTripId, 'trip-1');
  });

  test('"Rainy day" opens Explore -> Rainy Day for a destination', () {
    final nav = NavigationProvider();
    nav.openRainyDay('kandy');
    expect(nav.index, NavigationProvider.explore);
    expect(nav.exploreTab, NavigationProvider.exploreRainyDay);
    expect(nav.rainyDestinationId, 'kandy');
  });

  group('Android back button (goBack)', () {
    test('on Home it returns false so the app may close', () {
      final nav = NavigationProvider();
      expect(nav.isOnHome, isTrue);
      expect(nav.goBack(), isFalse);
      expect(nav.index, NavigationProvider.home);
    });

    test('returns through previously visited screens, then Home', () {
      final nav = NavigationProvider()
        ..goTo(NavigationProvider.explore)
        ..goTo(NavigationProvider.plan)
        ..goTo(NavigationProvider.trips);
      expect(nav.goBack(), isTrue);
      expect(nav.index, NavigationProvider.plan);
      nav.goBack();
      expect(nav.index, NavigationProvider.explore);
      nav.goBack();
      expect(nav.index, NavigationProvider.home);
      expect(nav.goBack(), isFalse); // now the app may close
    });

    test('revisiting a screen does not create duplicates', () {
      final nav = NavigationProvider()
        ..goTo(NavigationProvider.explore)
        ..goTo(NavigationProvider.plan)
        ..goTo(NavigationProvider.explore);
      nav.goBack();
      expect(nav.index, NavigationProvider.plan);
      nav.goBack();
      expect(nav.index, NavigationProvider.home);
    });

    test('going to Home clears the history', () {
      final nav = NavigationProvider()
        ..goTo(NavigationProvider.explore)
        ..goTo(NavigationProvider.home)
        ..goTo(NavigationProvider.profile);
      nav.goBack();
      expect(nav.index, NavigationProvider.home);
    });

    test('shortcuts (open...) are remembered too, inner tabs are kept', () {
      final nav = NavigationProvider()
        ..openProfile(tab: NavigationProvider.profileOffline)
        ..openExpenses('trip-1');
      nav.goBack();
      expect(nav.index, NavigationProvider.profile);
      expect(nav.profileTab, NavigationProvider.profileOffline);
      expect(nav.expenseTripId, 'trip-1'); // not wiped like reset()
    });
  });

  test('reset returns to Home and clears requests', () {
    final nav = NavigationProvider()
      ..openProfile(tab: NavigationProvider.profileCulture)
      ..openPlanner(destinationId: 'ella');
    nav.reset();
    expect(nav.index, NavigationProvider.home);
    expect(nav.profileTab, NavigationProvider.profileAccount);
    expect(nav.hasPlannerRequest, isFalse);
  });
}
