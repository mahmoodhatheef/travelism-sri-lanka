import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/errors/app_exception.dart';
import '../data/models/expense.dart';
import '../data/models/trip.dart';
import '../data/repositories/expense_repository.dart';
import 'sync_provider.dart';

/// State for the Trip Budget & Expense Tracker (CRUD + calculations).
class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider(this._repository, this._sync) {
    _sync.addListener(_onSyncChanged);
  }

  final ExpenseRepository _repository;
  final SyncProvider _sync;
  final Uuid _uuid = const Uuid();

  String? _userId;
  List<Expense> _expenses = const [];
  bool _isLoading = false;
  String? _errorMessage;
  int _seenRevision = 0;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Expenses of one trip, newest first.
  List<Expense> expensesFor(String tripId) =>
      _expenses.where((expense) => expense.tripId == tripId).toList();

  ExpenseSummary summaryFor(Trip trip) =>
      ExpenseSummary(trip: trip, expenses: expensesFor(trip.id));

  double totalSpentFor(String tripId) => expensesFor(tripId)
      .fold<double>(0, (sum, expense) => sum + expense.amount);

  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _expenses = const [];
    scheduleMicrotask(load);
  }

  Future<void> load() async {
    final userId = _userId;
    if (userId == null) {
      notifyListeners();
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _expenses = await _repository.getExpenses(userId);
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// CREATE
  Future<void> add({
    required String tripId,
    required String category,
    required double amount,
    required String description,
    required DateTime date,
  }) async {
    final userId = _requireUser();
    final now = DateTime.now().millisecondsSinceEpoch;
    final expense = Expense(
      id: _uuid.v4(),
      userId: userId,
      tripId: tripId,
      category: category,
      amount: amount,
      description: description.trim(),
      date: date,
      createdAt: now,
      updatedAt: now,
    );
    await _repository.save(expense, isNew: true);
    await _afterChange();
  }

  /// UPDATE
  Future<void> update(Expense expense) async {
    await _repository.save(
      expense.copyWith(
        updatedAt: DateTime.now().millisecondsSinceEpoch,
        syncStatus: SyncStatus.pending,
      ),
      isNew: false,
    );
    await _afterChange();
  }

  /// DELETE
  Future<void> delete(Expense expense) async {
    await _repository.delete(_requireUser(), expense.id);
    await _afterChange();
  }

  Future<void> _afterChange() async {
    await load();
    unawaited(_sync.onLocalChange());
  }

  String _requireUser() {
    final userId = _userId;
    if (userId == null) {
      throw const AppException('Please sign in again.');
    }
    return userId;
  }

  void _onSyncChanged() {
    if (_sync.revision != _seenRevision) {
      _seenRevision = _sync.revision;
      load();
    }
  }

  @override
  void dispose() {
    _sync.removeListener(_onSyncChanged);
    super.dispose();
  }
}
