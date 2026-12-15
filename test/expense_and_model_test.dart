import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/core/constants/travel_options.dart';
import 'package:travelmate/data/models/cost_breakdown.dart';
import 'package:travelmate/data/models/expense.dart';
import 'package:travelmate/data/models/trip.dart';
import 'package:travelmate/data/models/user_profile.dart';

import 'test_helpers.dart';

Expense expense(String id, String category, double amount) => Expense(
      id: id,
      userId: 'user-1',
      tripId: 'trip-1',
      category: category,
      amount: amount,
      description: 'Test $id',
      date: DateTime(2026, 12, 21),
      createdAt: 1,
      updatedAt: 1,
    );

void main() {
  group('ExpenseSummary', () {
    test('adds up spending and remaining budget', () {
      final summary =
          ExpenseSummary(trip: sampleTrip(budget: 50000), expenses: [
        expense('a', ExpenseCategories.food, 2500),
        expense('b', ExpenseCategories.transport, 1500.50),
        expense('c', ExpenseCategories.food, 1000),
      ]);
      expect(summary.totalSpent, closeTo(5000.50, 0.001));
      expect(summary.remaining, closeTo(44999.50, 0.001));
      expect(summary.isOverBudget, isFalse);
      expect(summary.spentFor(ExpenseCategories.food), 3500);
    });

    test('detects overspending', () {
      final summary = ExpenseSummary(trip: sampleTrip(budget: 1000), expenses: [
        expense('a', ExpenseCategories.accommodation, 1200),
      ]);
      expect(summary.isOverBudget, isTrue);
      expect(summary.budgetUsedRatio, closeTo(1.2, 0.001));
    });

    test('planned amounts come from the trip estimate', () {
      final summary = ExpenseSummary(trip: sampleTrip(), expenses: const []);
      expect(summary.plannedFor(ExpenseCategories.accommodation), 30000);
      expect(summary.totalSpent, 0);
    });
  });

  group('model JSON round trips (SQLite / Firestore format)', () {
    test('Trip keeps every field', () {
      final trip = sampleTrip();
      final copy = Trip.fromJson(trip.toJson());
      expect(copy.id, trip.id);
      expect(copy.title, trip.title);
      expect(copy.startDate, trip.startDate);
      expect(copy.endDate, trip.endDate);
      expect(copy.days, 3);
      expect(copy.budget, trip.budget);
      expect(copy.estimate.total, trip.estimate.total);
      expect(copy.itinerary.single.title, 'Travel to Ella');
      expect(copy.updatedAt, 2000);
    });

    test('Trip.copyWith changes only the given fields', () {
      final trip = sampleTrip();
      final edited =
          trip.copyWith(title: 'New name', status: TripStatuses.ongoing);
      expect(edited.title, 'New name');
      expect(edited.status, TripStatuses.ongoing);
      expect(edited.id, trip.id);
      expect(edited.budget, trip.budget);
    });

    test('Expense keeps every field', () {
      final original = expense('x', ExpenseCategories.activities, 3200.75);
      final copy = Expense.fromJson(original.toJson());
      expect(copy.amount, 3200.75);
      expect(copy.category, ExpenseCategories.activities);
      expect(copy.date, DateTime(2026, 12, 21));
      expect(copy.tripId, 'trip-1');
    });

    test('UserProfile defaults are old so a server copy wins', () {
      final profile = UserProfile.initial(
          userId: 'u', displayName: 'Kamal', email: 'a@example.com');
      expect(profile.updatedAt, 1);
      final copy = UserProfile.fromJson(profile.toJson());
      expect(copy.homeCity, 'Colombo');
      expect(copy.displayName, 'Kamal');
    });

    test('CostBreakdown reads missing values as zero', () {
      final breakdown = CostBreakdown.fromJson({'food': 1200});
      expect(breakdown.food, 1200);
      expect(breakdown.total, 1200);
      expect(CostBreakdown.fromJson(null).total, 0);
    });
  });
}
