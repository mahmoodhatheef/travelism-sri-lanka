import '../../core/utils/dates.dart';
import 'cost_breakdown.dart';
import 'trip.dart';

/// Everything the user chooses on the Smart Trip Planner form.
class PlannerInput {
  const PlannerInput({
    required this.startLocation,
    required this.destinationId,
    required this.startDate,
    required this.endDate,
    required this.travellers,
    required this.budget,
    required this.travelStyle,
    required this.accommodation,
    required this.transportMode,
    this.expectRain = false,
  });

  final String startLocation;
  final String destinationId;
  final DateTime startDate;
  final DateTime endDate;
  final int travellers;
  final double budget;
  final String travelStyle;
  final String accommodation;
  final String transportMode;

  /// "Weather-aware" option: the user expects rain (e.g. monsoon season),
  /// so the itinerary puts indoor / rainy-day activities first.
  final bool expectRain;

  int get days => Dates.daysBetween(startDate, endDate) + 1;

  PlannerInput copyWith({
    String? startLocation,
    String? destinationId,
    DateTime? startDate,
    DateTime? endDate,
    int? travellers,
    double? budget,
    String? travelStyle,
    String? accommodation,
    String? transportMode,
    bool? expectRain,
  }) {
    return PlannerInput(
      startLocation: startLocation ?? this.startLocation,
      destinationId: destinationId ?? this.destinationId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      travellers: travellers ?? this.travellers,
      budget: budget ?? this.budget,
      travelStyle: travelStyle ?? this.travelStyle,
      accommodation: accommodation ?? this.accommodation,
      transportMode: transportMode ?? this.transportMode,
      expectRain: expectRain ?? this.expectRain,
    );
  }

  /// Builds planner input from a saved trip (used for "Re-plan").
  factory PlannerInput.fromTrip(Trip trip) => PlannerInput(
        startLocation: trip.startLocation,
        destinationId: trip.destinationId,
        startDate: trip.startDate,
        endDate: trip.endDate,
        travellers: trip.travellers,
        budget: trip.budget,
        travelStyle: trip.travelStyle,
        accommodation: trip.accommodation,
        transportMode: trip.transportMode,
        expectRain: trip.expectRain,
      );

  /// True when cost-related choices are identical (dates, people, options).
  bool sameCostSettings(PlannerInput other) =>
      startLocation == other.startLocation &&
      destinationId == other.destinationId &&
      days == other.days &&
      travellers == other.travellers &&
      travelStyle == other.travelStyle &&
      accommodation == other.accommodation &&
      transportMode == other.transportMode;
}

enum BudgetStatus {
  /// Estimate is at least 10% below the budget.
  comfortable,

  /// Estimate fits, but with less than 10% left over.
  tight,

  /// Estimate is higher than the budget.
  over,
}

enum SuggestionType {
  cheaperOptions,
  shorterTrip,
  cheaperDestination,
  raiseBudget
}

/// A way to bring an over-budget plan back within budget.
/// [input] is the changed planner input; tapping "Apply" uses it.
class PlanSuggestion {
  const PlanSuggestion({
    required this.type,
    required this.title,
    required this.message,
    required this.input,
    required this.estimatedTotal,
  });

  final SuggestionType type;
  final String title;
  final String message;
  final PlannerInput input;
  final double estimatedTotal;
}

/// The result of the Smart Trip Planner.
class TripPlan {
  const TripPlan({
    required this.input,
    required this.destinationName,
    required this.distanceKm,
    required this.travelHours,
    required this.breakdown,
    required this.itinerary,
    this.suggestions = const [],
    this.otherIdeas = const [],
  });

  final PlannerInput input;
  final String destinationName;

  /// Estimated one-way road distance and travel time.
  final double distanceKm;
  final double travelHours;

  final CostBreakdown breakdown;
  final List<ItineraryDay> itinerary;
  final List<PlanSuggestion> suggestions;

  /// When the plan fits the budget: other destinations that would also
  /// fit (destination recommendations).
  final List<PlanSuggestion> otherIdeas;

  double get total => breakdown.total;
  double get remaining => input.budget - total;
  double get perPerson => total / input.travellers;
  double get perDay => total / input.days;

  BudgetStatus get status {
    if (remaining < 0) return BudgetStatus.over;
    if (remaining < input.budget * 0.10) return BudgetStatus.tight;
    return BudgetStatus.comfortable;
  }

  TripPlan copyWithIdeas({
    List<PlanSuggestion>? suggestions,
    List<PlanSuggestion>? otherIdeas,
  }) =>
      TripPlan(
        input: input,
        destinationName: destinationName,
        distanceKm: distanceKm,
        travelHours: travelHours,
        breakdown: breakdown,
        itinerary: itinerary,
        suggestions: suggestions ?? this.suggestions,
        otherIdeas: otherIdeas ?? this.otherIdeas,
      );
}
