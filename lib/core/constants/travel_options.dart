import 'package:flutter/material.dart';

/// Shared option lists used by the planner, trips and expenses.
/// The string keys are what we store in SQLite and Firestore.

class TravelStyles {
  TravelStyles._();

  static const String budget = 'budget';
  static const String balanced = 'balanced';
  static const String comfort = 'comfort';

  static const List<String> all = [budget, balanced, comfort];

  static String label(String key) => switch (key) {
        budget => 'Budget',
        balanced => 'Balanced',
        comfort => 'Comfort',
        _ => key,
      };

  /// Which destination cost tier a travel style uses for food/activities.
  static String costTier(String key) => switch (key) {
        budget => 'budget',
        comfort => 'luxury',
        _ => 'mid',
      };
}

class AccommodationTypes {
  AccommodationTypes._();

  static const List<String> all = ['budget', 'mid', 'luxury'];

  static String label(String key) => switch (key) {
        'budget' => 'Guesthouse',
        'mid' => 'Mid-range hotel',
        'luxury' => 'Luxury hotel',
        _ => key,
      };
}

class TransportModes {
  TransportModes._();

  static const String publicTransport = 'public';
  static const String taxi = 'taxi';
  static const String privateCar = 'private_car';

  static const List<String> all = [publicTransport, taxi, privateCar];

  static String label(String key) => switch (key) {
        publicTransport => 'Bus & train',
        taxi => 'Taxi / tuk-tuk',
        privateCar => 'Car with driver',
        _ => key,
      };

  static IconData icon(String key) => switch (key) {
        publicTransport => Icons.directions_bus_outlined,
        taxi => Icons.local_taxi_outlined,
        _ => Icons.directions_car_outlined,
      };
}

class TripStatuses {
  TripStatuses._();

  static const String planned = 'planned';
  static const String ongoing = 'ongoing';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';

  static const List<String> all = [planned, ongoing, completed, cancelled];

  static String label(String key) => switch (key) {
        planned => 'Planned',
        ongoing => 'Ongoing',
        completed => 'Completed',
        cancelled => 'Cancelled',
        _ => key,
      };

  static IconData icon(String key) => switch (key) {
        planned => Icons.event_note_outlined,
        ongoing => Icons.flight_takeoff,
        completed => Icons.check_circle_outline,
        _ => Icons.cancel_outlined,
      };
}

/// Expense categories. The same keys are used for the planner's
/// estimated breakdown, so planned and actual costs can be compared.
class ExpenseCategories {
  ExpenseCategories._();

  static const String transport = 'transport';
  static const String accommodation = 'accommodation';
  static const String food = 'food';
  static const String activities = 'activities';
  static const String other = 'other';

  static const List<String> all = [
    transport,
    accommodation,
    food,
    activities,
    other,
  ];

  static String label(String key) => switch (key) {
        transport => 'Transport',
        accommodation => 'Accommodation',
        food => 'Food',
        activities => 'Activities & entry',
        other => 'Other',
        _ => key,
      };

  static IconData icon(String key) => switch (key) {
        transport => Icons.directions_bus_outlined,
        accommodation => Icons.hotel_outlined,
        food => Icons.restaurant_outlined,
        activities => Icons.local_activity_outlined,
        _ => Icons.receipt_long_outlined,
      };
}
