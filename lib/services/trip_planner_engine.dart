import 'dart:math' as math;

import '../core/constants/start_locations.dart';
import '../core/constants/travel_options.dart';
import '../core/utils/formatters.dart';
import '../core/utils/geo.dart';
import '../data/models/cost_breakdown.dart';
import '../data/models/destination.dart';
import '../data/models/trip.dart';
import '../data/models/trip_plan.dart';

/// SMART BUDGET-BASED TRIP PLANNER (core unique feature).
///
/// All calculations run on the phone with Travelism's curated cost data
/// (assets/data/destinations.json). No live prices and no AI are used:
/// every number comes from the clear rules below, so the results can be
/// explained and tested.
///
/// Rules (LKR, approximate 2026 planning figures):
/// - Road distance = straight-line distance x [roadFactor].
/// - Travel to/from the destination (return trip):
///     bus & train      -> [publicPerKmPerPerson] per km per traveller
///     taxi / tuk-tuk   -> [taxiPerKmPerVehicle] per km per vehicle
///     car with driver  -> [privateCarPerKmPerVehicle] per km per vehicle
///                         + [driverAllowancePerDay] per vehicle per day
///   (one vehicle seats [seatsPerVehicle] travellers)
/// - Local transport, food and activities use the destination's daily
///   cost tiers (budget / mid / luxury).
/// - Accommodation = nightly rate x travellers x nights (days - 1).
/// - "Other" = [contingencyRate] of everything else (tips, water, SIM...).
class TripPlannerEngine {
  const TripPlannerEngine();

  static const double roadFactor = 1.35;
  static const double publicPerKmPerPerson = 5;
  static const double taxiPerKmPerVehicle = 110;
  static const double privateCarPerKmPerVehicle = 130;
  static const double driverAllowancePerDay = 3000;
  static const double privateCarLocalKmPerDay = 30;
  static const int seatsPerVehicle = 4;
  static const double contingencyRate = 0.10;

  /// Average road speeds used for travel-time estimates (km/h).
  static const double publicSpeedKmh = 30;
  static const double roadSpeedKmh = 40;

  /// One-way road distance in km between a start city and a destination.
  double roadDistanceKm(StartLocation start, Destination destination) {
    return Geo.straightLineKm(
          start.latitude,
          start.longitude,
          destination.latitude,
          destination.longitude,
        ) *
        roadFactor;
  }

  /// Calculates the cost breakdown for [input] at [destination].
  CostBreakdown estimate(
    PlannerInput input,
    Destination destination,
    StartLocation start,
  ) {
    final days = input.days;
    final people = input.travellers;
    final nights = math.max(days - 1, 0);
    final vehicles = (people / seatsPerVehicle).ceil();
    final km = roadDistanceKm(start, destination);

    // 1. Transport: return journey + daily local transport.
    double transport;
    switch (input.transportMode) {
      case TransportModes.taxi:
        transport = 2 * km * taxiPerKmPerVehicle * vehicles +
            destination.costFor('mid').transport * people * days;
      case TransportModes.privateCar:
        transport = 2 * km * privateCarPerKmPerVehicle * vehicles +
            privateCarLocalKmPerDay *
                privateCarPerKmPerVehicle *
                vehicles *
                days +
            driverAllowancePerDay * vehicles * days;
      default:
        transport = 2 * km * publicPerKmPerPerson * people +
            destination.costFor('budget').transport * people * days;
    }

    // 2. Accommodation: chosen hotel level, per traveller per night.
    final accommodation = destination.costFor(input.accommodation).stay *
        people *
        nights.toDouble();

    // 3 & 4. Food and activities follow the travel style.
    final styleTier = TravelStyles.costTier(input.travelStyle);
    final food = destination.costFor(styleTier).food * people * days.toDouble();
    final activities =
        destination.costFor(styleTier).activities * people * days.toDouble();

    // 5. Other / contingency.
    final subtotal = transport + accommodation + food + activities;
    final other = subtotal * contingencyRate;

    return CostBreakdown(
      transport: _round(transport),
      accommodation: _round(accommodation),
      food: _round(food),
      activities: _round(activities),
      other: _round(other),
    );
  }

  /// Builds the full plan (costs + itinerary + suggestions if over budget).
  TripPlan plan({
    required PlannerInput input,
    required Destination destination,
    required List<Destination> allDestinations,
  }) {
    final start = StartLocations.byName(input.startLocation);
    final km = roadDistanceKm(start, destination);
    final hours = km /
        (input.transportMode == TransportModes.publicTransport
            ? publicSpeedKmh
            : roadSpeedKmh);

    final plan = TripPlan(
      input: input,
      destinationName: destination.name,
      distanceKm: km,
      travelHours: hours,
      breakdown: estimate(input, destination, start),
      itinerary: buildItinerary(input, destination, start, km, hours),
    );

    if (plan.status != BudgetStatus.over) {
      return plan.copyWithIdeas(
        otherIdeas: otherIdeasFor(input, destination, allDestinations, start),
      );
    }
    return plan.copyWithIdeas(
      suggestions: suggestionsFor(plan, destination, allDestinations, start),
    );
  }

  /// Destination recommendations: up to 3 OTHER places that fit the same
  /// budget with the same choices (cheapest first).
  List<PlanSuggestion> otherIdeasFor(
    PlannerInput input,
    Destination destination,
    List<Destination> allDestinations,
    StartLocation start,
  ) {
    final ideas = <PlanSuggestion>[];
    for (final other in allDestinations) {
      if (other.id == destination.id) continue;
      final candidate = input.copyWith(destinationId: other.id);
      final total = estimate(candidate, other, start).total;
      if (total <= input.budget) {
        ideas.add(PlanSuggestion(
          type: SuggestionType.cheaperDestination,
          title: other.name,
          message: '${other.isHiddenGem ? 'Hidden gem · ' : ''}'
              '${other.district} District · about ${Formatters.lkr(total)}',
          input: candidate,
          estimatedTotal: total,
        ));
      }
    }
    ideas.sort((a, b) => a.estimatedTotal.compareTo(b.estimatedTotal));
    return ideas.take(3).toList();
  }

  /// Ideas to get an over-budget plan back within budget.
  List<PlanSuggestion> suggestionsFor(
    TripPlan plan,
    Destination destination,
    List<Destination> allDestinations,
    StartLocation start,
  ) {
    final input = plan.input;
    final suggestions = <PlanSuggestion>[];
    final cheapest = input.copyWith(
      accommodation: 'budget',
      travelStyle: TravelStyles.budget,
      transportMode: TransportModes.publicTransport,
    );
    final cheapestTotal = estimate(cheapest, destination, start).total;

    // A. Same trip with budget options.
    if (!cheapest.sameCostSettings(input) && cheapestTotal < plan.total) {
      suggestions.add(PlanSuggestion(
        type: SuggestionType.cheaperOptions,
        title: 'Switch to budget options',
        message: 'Guesthouse, budget meals and bus/train: about '
            '${Formatters.lkr(cheapestTotal)} '
            '(saves ${Formatters.lkr(plan.total - cheapestTotal)}).',
        input: cheapest,
        estimatedTotal: cheapestTotal,
      ));
    }

    // B. Fewer days with budget options.
    for (var days = input.days - 1; days >= 1; days--) {
      final shorter = cheapest.copyWith(
        endDate: input.startDate.add(Duration(days: days - 1)),
      );
      final total = estimate(shorter, destination, start).total;
      if (total <= input.budget) {
        suggestions.add(PlanSuggestion(
          type: SuggestionType.shorterTrip,
          title: 'Shorten the trip to $days ${days == 1 ? 'day' : 'days'}',
          message: 'With budget options this costs about '
              '${Formatters.lkr(total)}, within your budget.',
          input: shorter,
          estimatedTotal: total,
        ));
        break;
      }
    }

    // C. Other destinations that fit the budget for the same dates.
    final alternatives = <PlanSuggestion>[];
    for (final other in allDestinations) {
      if (other.id == destination.id) continue;
      final candidate = cheapest.copyWith(destinationId: other.id);
      final total = estimate(candidate, other, start).total;
      if (total <= input.budget) {
        alternatives.add(PlanSuggestion(
          type: SuggestionType.cheaperDestination,
          title: 'Try ${other.name} instead',
          message: '${other.district} District: about '
              '${Formatters.lkr(total)} for ${input.days} '
              '${input.days == 1 ? 'day' : 'days'} with budget options.',
          input: candidate,
          estimatedTotal: total,
        ));
      }
    }
    alternatives.sort((a, b) => a.estimatedTotal.compareTo(b.estimatedTotal));
    suggestions.addAll(alternatives.take(3));

    // D. Nothing fits: say how much budget is needed.
    final anyFits = suggestions.any((s) => s.estimatedTotal <= input.budget);
    if (!anyFits) {
      final needed = (cheapestTotal / 1000).ceil() * 1000.0;
      suggestions.add(PlanSuggestion(
        type: SuggestionType.raiseBudget,
        title: 'Increase the budget',
        message: 'The lowest estimate for this trip is about '
            '${Formatters.lkr(cheapestTotal)}. A budget of '
            '${Formatters.lkr(needed)} would cover it.',
        input: cheapest.copyWith(budget: needed),
        estimatedTotal: cheapestTotal,
      ));
    }
    return suggestions;
  }

  /// Creates a simple day-by-day plan from the destination's curated data:
  /// travel day, sightseeing days (main sight + nearby attractions + tips +
  /// rainy-day backup) and a return day.
  List<ItineraryDay> buildItinerary(
    PlannerInput input,
    Destination destination,
    StartLocation start,
    double km,
    double hours,
  ) {
    final days = input.days;
    final journey = 'about ${km.round()} km, around '
        '${_hoursText(hours)} by '
        '${TransportModes.label(input.transportMode).toLowerCase()}';
    final sights = <String>[
      '${destination.name} highlights',
      ...destination.nearby,
    ];
    var sightIndex = 0;
    String nextSight() => sights[sightIndex++ % sights.length];

    DateTime dateOf(int dayNumber) =>
        input.startDate.add(Duration(days: dayNumber - 1));

    if (days == 1) {
      return [
        ItineraryDay(
          day: 1,
          date: dateOf(1),
          title: 'Day trip to ${destination.name}',
          activities: [
            'Leave ${start.name} early ($journey)',
            'Visit ${nextSight()}',
            if (destination.nearby.isNotEmpty) 'Short stop at ${nextSight()}',
            'Return to ${start.name} in the evening',
          ],
        ),
      ];
    }

    final itinerary = <ItineraryDay>[
      ItineraryDay(
        day: 1,
        date: dateOf(1),
        title: 'Travel to ${destination.name}',
        activities: [
          'Travel from ${start.name} ($journey)',
          'Check in to your ${AccommodationTypes.label(input.accommodation).toLowerCase()} and rest',
          days == 2
              ? 'Afternoon: visit ${nextSight()}'
              : 'Evening: relaxed walk around ${destination.name}',
          if (input.expectRain)
            'Weather: rain expected - pack a rain jacket; indoor options '
                'are planned for every day',
        ],
      ),
    ];

    final rainy = destination.rainyDayAlternatives
        .where((option) => option.type != 'tip' && option.type != 'outdoor')
        .toList();

    for (var day = 2; day < days; day++) {
      final sight = nextSight();
      final List<String> activities;
      if (input.expectRain && rainy.isNotEmpty) {
        // Weather-aware: indoor activity first, outdoor sight if it clears.
        final indoor = rainy[(day - 2) % rainy.length];
        activities = [
          'Morning (indoor): ${indoor.title}',
          'Afternoon: visit $sight if the rain stops',
        ];
      } else {
        activities = [
          'Morning: visit $sight',
          'Afternoon: ${nextSight()}',
        ];
      }
      if (destination.tips.isNotEmpty) {
        activities.add(
          'Tip: ${destination.tips[(day - 2) % destination.tips.length]}',
        );
      }
      if (!input.expectRain && destination.rainyDayAlternatives.isNotEmpty) {
        final backup = destination.rainyDayAlternatives[
            (day - 2) % destination.rainyDayAlternatives.length];
        activities.add('If it rains: ${backup.title}');
      }
      itinerary.add(ItineraryDay(
        day: day,
        date: dateOf(day),
        title: day == 2 ? 'Explore ${destination.name}' : 'Visit $sight',
        activities: activities,
      ));
    }

    itinerary.add(ItineraryDay(
      day: days,
      date: dateOf(days),
      title: 'Return to ${start.name}',
      activities: [
        days == 2
            ? 'Morning: ${nextSight()}'
            : 'Morning: souvenir shopping and a final look around',
        'Travel back to ${start.name} (around ${_hoursText(hours)})',
      ],
    ));
    return itinerary;
  }

  static double _round(double value) => value.roundToDouble();

  static String _hoursText(double hours) {
    if (hours < 1) return '${(hours * 60).round()} min';
    final rounded = (hours * 2).round() / 2; // nearest half hour
    final text = rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
    return '$text h';
  }
}
