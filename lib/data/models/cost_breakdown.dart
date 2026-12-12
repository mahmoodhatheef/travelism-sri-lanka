import '../../core/constants/travel_options.dart';

/// Money split into the five expense categories (in LKR).
///
/// Used for the planner's ESTIMATED costs. The keys match
/// [ExpenseCategories], so estimates can be compared with real expenses.
class CostBreakdown {
  const CostBreakdown({
    required this.transport,
    required this.accommodation,
    required this.food,
    required this.activities,
    required this.other,
  });

  static const CostBreakdown zero = CostBreakdown(
    transport: 0,
    accommodation: 0,
    food: 0,
    activities: 0,
    other: 0,
  );

  final double transport;
  final double accommodation;
  final double food;
  final double activities;
  final double other;

  double get total => transport + accommodation + food + activities + other;

  /// Amount for one category key, e.g. `forCategory('food')`.
  double forCategory(String key) => switch (key) {
        ExpenseCategories.transport => transport,
        ExpenseCategories.accommodation => accommodation,
        ExpenseCategories.food => food,
        ExpenseCategories.activities => activities,
        _ => other,
      };

  Map<String, dynamic> toJson() => {
        'transport': transport,
        'accommodation': accommodation,
        'food': food,
        'activities': activities,
        'other': other,
      };

  factory CostBreakdown.fromJson(Map<String, dynamic>? json) {
    if (json == null) return zero;
    double read(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return CostBreakdown(
      transport: read('transport'),
      accommodation: read('accommodation'),
      food: read('food'),
      activities: read('activities'),
      other: read('other'),
    );
  }
}
