import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/core/constants/start_locations.dart';
import 'package:travelmate/core/constants/travel_options.dart';
import 'package:travelmate/core/errors/app_exception.dart';
import 'package:travelmate/data/models/trip_plan.dart';
import 'package:travelmate/providers/planner_provider.dart';
import 'package:travelmate/services/trip_planner_engine.dart';

import 'test_helpers.dart';

void main() {
  const engine = TripPlannerEngine();
  final destinations = loadTestDestinations();
  final ella = destinationById('ella');

  PlannerInput input({
    int days = 3,
    int travellers = 2,
    double budget = 200000,
    String style = TravelStyles.balanced,
    String accommodation = 'mid',
    String transport = TransportModes.publicTransport,
    String destinationId = 'ella',
  }) {
    final start = DateTime(2026, 12, 20);
    return PlannerInput(
      startLocation: 'Colombo',
      destinationId: destinationId,
      startDate: start,
      endDate: start.add(Duration(days: days - 1)),
      travellers: travellers,
      budget: budget,
      travelStyle: style,
      accommodation: accommodation,
      transportMode: transport,
    );
  }

  group('cost estimate', () {
    test('total equals the sum of all five categories', () {
      final plan = engine.plan(
          input: input(), destination: ella, allDestinations: destinations);
      final b = plan.breakdown;
      expect(plan.total,
          b.transport + b.accommodation + b.food + b.activities + b.other);
    });

    test('accommodation = nightly rate x travellers x nights', () {
      final plan = engine.plan(
          input: input(days: 3, travellers: 2),
          destination: ella,
          allDestinations: destinations);
      expect(plan.breakdown.accommodation, ella.costFor('mid').stay * 2 * 2);
    });

    test('food and activities follow the travel style tier', () {
      final plan = engine.plan(
          input: input(style: TravelStyles.budget),
          destination: ella,
          allDestinations: destinations);
      expect(plan.breakdown.food, ella.costFor('budget').food * 2 * 3);
      expect(
          plan.breakdown.activities, ella.costFor('budget').activities * 2 * 3);
    });

    test('"other" is about 10% of the rest', () {
      final b = engine
          .plan(
              input: input(), destination: ella, allDestinations: destinations)
          .breakdown;
      final rest = b.transport + b.accommodation + b.food + b.activities;
      expect(b.other, closeTo(rest * 0.10, 3));
    });

    test('a day trip has no accommodation cost', () {
      final plan = engine.plan(
          input: input(days: 1),
          destination: ella,
          allDestinations: destinations);
      expect(plan.breakdown.accommodation, 0);
      expect(plan.itinerary, hasLength(1));
    });

    test('luxury choices cost more than budget choices', () {
      final cheap = engine.plan(
          input: input(style: TravelStyles.budget, accommodation: 'budget'),
          destination: ella,
          allDestinations: destinations);
      final luxury = engine.plan(
          input: input(
              style: TravelStyles.comfort,
              accommodation: 'luxury',
              transport: TransportModes.privateCar),
          destination: ella,
          allDestinations: destinations);
      expect(luxury.total, greaterThan(cheap.total));
    });

    test('per-person and per-day values are derived from the total', () {
      final plan = engine.plan(
          input: input(days: 4, travellers: 3),
          destination: ella,
          allDestinations: destinations);
      expect(plan.perPerson, closeTo(plan.total / 3, 0.001));
      expect(plan.perDay, closeTo(plan.total / 4, 0.001));
      expect(plan.remaining, closeTo(200000 - plan.total, 0.001));
    });

    test('road distance Colombo to Kandy is realistic', () {
      final km = engine.roadDistanceKm(
          StartLocations.byName('Colombo'), destinationById('kandy'));
      expect(km, inInclusiveRange(90, 200));
    });
  });

  group('itinerary', () {
    test('has one entry per day with travel and return days', () {
      final plan = engine.plan(
          input: input(days: 4),
          destination: ella,
          allDestinations: destinations);
      expect(plan.itinerary, hasLength(4));
      expect(plan.itinerary.first.title, contains('Travel to Ella'));
      expect(plan.itinerary.last.title, contains('Return to Colombo'));
      expect(plan.itinerary.map((d) => d.day), [1, 2, 3, 4]);
    });

    test('day dates follow the start date', () {
      final plan = engine.plan(
          input: input(days: 3),
          destination: ella,
          allDestinations: destinations);
      expect(plan.itinerary[2].date, DateTime(2026, 12, 22));
    });
  });

  group('budget status and suggestions', () {
    test('a generous budget is comfortable with no suggestions', () {
      final plan = engine.plan(
          input: input(budget: 2000000),
          destination: ella,
          allDestinations: destinations);
      expect(plan.status, BudgetStatus.comfortable);
      expect(plan.suggestions, isEmpty);
    });

    test('an over-budget plan gets helpful suggestions', () {
      final plan = engine.plan(
          input: input(
              budget: 60000,
              style: TravelStyles.comfort,
              accommodation: 'luxury',
              transport: TransportModes.privateCar),
          destination: ella,
          allDestinations: destinations);
      expect(plan.status, BudgetStatus.over);
      expect(plan.suggestions, isNotEmpty);
      expect(plan.suggestions.first.type, SuggestionType.cheaperOptions);
      expect(plan.suggestions.first.estimatedTotal, lessThan(plan.total));
    });

    test('a tiny budget suggests raising the budget', () {
      final plan = engine.plan(
          input: input(budget: 1000),
          destination: ella,
          allDestinations: destinations);
      expect(plan.status, BudgetStatus.over);
      expect(
        plan.suggestions.map((s) => s.type),
        contains(SuggestionType.raiseBudget),
      );
    });

    test('shorter-trip suggestions really fit the budget', () {
      final plan = engine.plan(
          input: input(days: 7, budget: 60000),
          destination: ella,
          allDestinations: destinations);
      for (final s in plan.suggestions
          .where((s) => s.type == SuggestionType.shorterTrip)) {
        expect(s.estimatedTotal, lessThanOrEqualTo(60000));
        expect(s.input.days, lessThan(7));
      }
    });
  });

  group('PlannerProvider', () {
    test('rejects generating without a budget', () {
      final planner = PlannerProvider(destinations: destinations);
      expect(planner.validate(), isNotNull);
      expect(planner.generate, throwsA(isA<AppException>()));
    });

    test('generates a plan and clears it when an input changes', () {
      final planner = PlannerProvider(
          destinations: destinations, initialDestinationId: 'ella');
      planner.setBudget(150000);
      planner.generate();
      expect(planner.plan, isNotNull);
      planner.setTravellers(3);
      expect(planner.plan, isNull);
    });

    test('applying a suggestion regenerates with the new input', () {
      final planner = PlannerProvider(
          destinations: destinations, initialDestinationId: 'ella');
      planner.setBudget(1000);
      planner.generate();
      final suggestion = planner.plan!.suggestions.first;
      planner.applySuggestion(suggestion);
      expect(planner.plan, isNotNull);
      expect(planner.input.travelStyle, suggestion.input.travelStyle);
    });
  });

  group('weather-aware planning', () {
    test('"expect rain" puts indoor activities first on sightseeing days', () {
      final plan = engine.plan(
          input: input(days: 4).copyWith(expectRain: true),
          destination: ella,
          allDestinations: destinations);
      final middleDay = plan.itinerary[1];
      expect(middleDay.activities.first, startsWith('Morning (indoor):'));
      expect(plan.itinerary.first.activities.join(' '), contains('rain'));
    });

    test('normal plans keep a rainy-day backup on sightseeing days', () {
      final plan = engine.plan(
          input: input(days: 4),
          destination: ella,
          allDestinations: destinations);
      expect(plan.itinerary[1].activities.join(' '), contains('If it rains:'));
    });

    test('expect-rain does not change the cost estimate', () {
      final normal = engine.plan(
          input: input(), destination: ella, allDestinations: destinations);
      final rainy = engine.plan(
          input: input().copyWith(expectRain: true),
          destination: ella,
          allDestinations: destinations);
      expect(rainy.total, normal.total);
    });
  });

  group('destination recommendations', () {
    test('a plan within budget lists other places that also fit', () {
      final plan = engine.plan(
          input: input(budget: 300000),
          destination: ella,
          allDestinations: destinations);
      expect(plan.status, isNot(BudgetStatus.over));
      expect(plan.otherIdeas, isNotEmpty);
      expect(plan.otherIdeas.length, lessThanOrEqualTo(3));
      for (final idea in plan.otherIdeas) {
        expect(idea.estimatedTotal, lessThanOrEqualTo(300000));
        expect(idea.input.destinationId, isNot('ella'));
      }
    });

    test('an over-budget plan shows suggestions instead of ideas', () {
      final plan = engine.plan(
          input: input(budget: 1000),
          destination: ella,
          allDestinations: destinations);
      expect(plan.otherIdeas, isEmpty);
      expect(plan.suggestions, isNotEmpty);
    });
  });

  group('PlannerProvider re-plan flow', () {
    test('loadTrip switches to editing mode, startNew leaves it', () {
      final planner = PlannerProvider(destinations: destinations);
      final trip = sampleTrip();
      planner.loadTrip(trip);
      expect(planner.isEditing, isTrue);
      expect(planner.input.destinationId, 'ella');
      expect(planner.input.budget, trip.budget);
      planner.startNew(destinationId: 'kandy');
      expect(planner.isEditing, isFalse);
      expect(planner.input.destinationId, 'kandy');
    });

    test('profile defaults apply to a fresh form and to new plans', () {
      final planner = PlannerProvider(destinations: destinations);
      expect(planner.input.startLocation, 'Colombo');
      planner.updateDefaults(
          homeCity: 'Kandy', travelStyle: TravelStyles.comfort);
      expect(planner.input.startLocation, 'Kandy');
      expect(planner.input.travelStyle, TravelStyles.comfort);
      expect(planner.input.accommodation,
          TravelStyles.costTier(TravelStyles.comfort));
      planner.startNew();
      expect(planner.input.startLocation, 'Kandy');
    });

    test('profile defaults do not overwrite a trip being re-planned', () {
      final planner = PlannerProvider(destinations: destinations);
      final trip = sampleTrip();
      planner.loadTrip(trip);
      planner.updateDefaults(
          homeCity: 'Kandy', travelStyle: TravelStyles.comfort);
      expect(planner.input.startLocation, trip.startLocation);
      expect(planner.input.travelStyle, trip.travelStyle);
    });
  });
}
