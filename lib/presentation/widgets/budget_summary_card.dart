import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import 'budget_ring.dart';

/// CUSTOM COMPONENT: budget overview with the [BudgetRing] and key figures.
/// Used by the planner result (estimate vs budget) and the expense tracker
/// (spent vs budget).
class BudgetSummaryCard extends StatelessWidget {
  const BudgetSummaryCard({
    super.key,
    required this.title,
    required this.budget,
    required this.used,
    required this.usedLabel,
    this.ringCaption = 'used',
    this.extraRows = const [],
  });

  final String title;
  final double budget;
  final double used;
  final String usedLabel;
  final String ringCaption;

  /// Additional label/value pairs, e.g. ('Per person', 'LKR 12,000').
  final List<(String, String)> extraRows;

  @override
  Widget build(BuildContext context) {
    final remaining = budget - used;
    final isOver = remaining < 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              BudgetRing(used: used, budget: budget, caption: ringCaption),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Figure(label: 'Budget', value: Formatters.lkr(budget)),
                    _Figure(label: usedLabel, value: Formatters.lkr(used)),
                    _Figure(
                      label: isOver ? 'Over budget by' : 'Remaining',
                      value: Formatters.lkr(remaining.abs()),
                      valueColor: isOver ? AppColors.error : AppColors.success,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (extraRows.isNotEmpty) ...[
            const Divider(height: 24),
            for (final (label, value) in extraRows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                    Text(value,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: valueColor ?? AppColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}
