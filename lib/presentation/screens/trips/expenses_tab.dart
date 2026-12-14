import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/travel_options.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense.dart';
import '../../../data/models/trip.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/trip_provider.dart';
import '../../sheets/expense_form_sheet.dart';
import '../../widgets/budget_summary_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/state_views.dart';

/// My Trips -> "Expenses" tab: TRIP BUDGET & EXPENSE TRACKER.
///
/// Pick a trip, then see total spent, remaining budget, planned vs actual
/// per category, and the expense list. Add/edit happen in a bottom sheet;
/// delete asks for confirmation.
class ExpensesTab extends StatelessWidget {
  const ExpensesTab({super.key});

  Future<void> _delete(BuildContext context, Expense expense) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete expense?',
      message: '"${expense.description}" (${Formatters.lkr(expense.amount)}) '
          'will be removed.',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await context.read<ExpenseProvider>().delete(expense);
      if (context.mounted) showMessage(context, 'Expense deleted');
    } on AppException catch (e) {
      if (context.mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<TripProvider>().trips;
    final navigation = context.watch<NavigationProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();

    if (trips.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No trips to track',
        message: 'Save a trip from the Smart Trip Planner, then record your '
            'spending here.',
        actionLabel: 'Plan a trip',
        onAction: () => navigation.goTo(NavigationProvider.plan),
      );
    }

    // The chosen trip, or the first trip if none is chosen yet.
    final Trip trip = trips.firstWhere(
      (t) => t.id == navigation.expenseTripId,
      orElse: () => trips.first,
    );
    final summary = expenseProvider.summaryFor(trip);
    final expenses = summary.expenses;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-expense',
        onPressed: () => showExpenseFormSheet(context, tripId: trip.id),
        backgroundColor: AppColors.charcoal,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          DropdownButtonFormField<String>(
            key: ValueKey(trip.id),
            initialValue: trip.id,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Trip',
              prefixIcon: Icon(Icons.luggage_outlined),
            ),
            items: [
              for (final t in trips)
                DropdownMenuItem(
                  value: t.id,
                  child: Text(t.title, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: navigation.setExpenseTrip,
          ),
          const SizedBox(height: 14),
          if (expenseProvider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(expenseProvider.errorMessage!,
                  style: const TextStyle(color: AppColors.error)),
            ),
          BudgetSummaryCard(
            title: 'Trip budget',
            budget: trip.budget,
            used: summary.totalSpent,
            usedLabel: 'Total spent',
            ringCaption: 'spent',
          ),
          if (summary.isOverBudget) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: AppColors.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'You have spent ${Formatters.lkr(-summary.remaining)} '
                      'more than your budget.',
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          _PlannedVsActual(summary: summary),
          const SizedBox(height: 20),
          Text(
            'Expenses (${expenses.length})',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          if (expenses.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 40, color: AppColors.olive),
                  SizedBox(height: 8),
                  Text('No expenses yet',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    'Tap "Add expense" to record what you spend.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          for (final expense in expenses)
            _ExpenseTile(
              expense: expense,
              onEdit: () => showExpenseFormSheet(context,
                  tripId: trip.id, expense: expense),
              onDelete: () => _delete(context, expense),
            ),
        ],
      ),
    );
  }
}

/// Planned (estimate) vs actual spending for each category.
class _PlannedVsActual extends StatelessWidget {
  const _PlannedVsActual({required this.summary});

  final ExpenseSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Planned vs actual',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text(
            'Planned amounts come from the trip estimate.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 10),
          for (final category in ExpenseCategories.all)
            _CategoryRow(
              category: category,
              planned: summary.plannedFor(category),
              actual: summary.spentFor(category),
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.planned,
    required this.actual,
  });

  final String category;
  final double planned;
  final double actual;

  @override
  Widget build(BuildContext context) {
    final ratio = planned <= 0 ? (actual > 0 ? 1.0 : 0.0) : actual / planned;
    final over = actual > planned && planned > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Icon(ExpenseCategories.icon(category),
                  size: 18, color: AppColors.olive),
              const SizedBox(width: 10),
              Expanded(child: Text(ExpenseCategories.label(category))),
              Text(
                '${Formatters.lkr(actual)} / ${Formatters.lkr(planned)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: over ? AppColors.error : AppColors.charcoal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio.clamp(0, 1).toDouble(),
              minHeight: 5,
              backgroundColor: AppColors.sageLight,
              color: over ? AppColors.error : AppColors.olive,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({
    required this.expense,
    required this.onEdit,
    required this.onDelete,
  });

  final Expense expense;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onEdit,
        leading: CircleAvatar(
          backgroundColor: AppColors.sageLight,
          child: Icon(ExpenseCategories.icon(expense.category),
              color: AppColors.charcoal, size: 20),
        ),
        title: Text(expense.description,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${ExpenseCategories.label(expense.category)} · '
          '${Dates.display(expense.date)}'
          '${expense.isPendingSync ? ' · waiting to sync' : ''}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(Formatters.lkr(expense.amount),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            IconButton(
              tooltip: 'Delete expense',
              icon:
                  const Icon(Icons.delete_outline, color: AppColors.textMuted),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
