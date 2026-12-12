import '../../core/constants/travel_options.dart';
import '../../core/utils/dates.dart';
import 'trip.dart';

/// A real expense recorded during a trip.
///
/// Stored in SQLite (table `expenses`) and in Firestore at
/// `users/{userId}/expenses/{id}` with a `tripId` field linking it to a trip.
class Expense {
  const Expense({
    required this.id,
    required this.userId,
    required this.tripId,
    required this.category,
    required this.amount,
    required this.description,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String userId;
  final String tripId;
  final String category;
  final double amount;
  final String description;
  final DateTime date;
  final int createdAt;
  final int updatedAt;
  final String syncStatus;

  bool get isPendingSync => syncStatus == SyncStatus.pending;

  Expense copyWith({
    String? category,
    double? amount,
    String? description,
    DateTime? date,
    int? updatedAt,
    String? syncStatus,
  }) {
    return Expense(
      id: id,
      userId: userId,
      tripId: tripId,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      date: date ?? this.date,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'tripId': tripId,
        'category': category,
        'amount': amount,
        'description': description,
        'date': Dates.toIso(date),
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Expense.fromJson(
    Map<String, dynamic> json, {
    String syncStatus = SyncStatus.synced,
  }) {
    return Expense(
      id: json['id'] as String,
      userId: json['userId'] as String? ?? '',
      tripId: json['tripId'] as String? ?? '',
      category: json['category'] as String? ?? ExpenseCategories.other,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      description: json['description'] as String? ?? '',
      date: Dates.parseIso(json['date'] as String?),
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
      syncStatus: syncStatus,
    );
  }
}

/// Calculated totals for one trip: what was spent vs. the budget and plan.
/// Pure Dart (no Flutter), so it is easy to unit-test.
class ExpenseSummary {
  ExpenseSummary({required this.trip, required List<Expense> expenses})
      : expenses = List.unmodifiable(expenses);

  final Trip trip;
  final List<Expense> expenses;

  double get totalSpent =>
      expenses.fold<double>(0, (sum, expense) => sum + expense.amount);

  double get remaining => trip.budget - totalSpent;

  bool get isOverBudget => remaining < 0;

  /// 0.0 - 1.0+ share of the budget already used.
  double get budgetUsedRatio => trip.budget <= 0 ? 0 : totalSpent / trip.budget;

  double spentFor(String category) => expenses
      .where((expense) => expense.category == category)
      .fold<double>(0, (sum, expense) => sum + expense.amount);

  double plannedFor(String category) => trip.estimate.forCategory(category);
}
