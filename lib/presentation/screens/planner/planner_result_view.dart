import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/travel_options.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/cost_breakdown.dart';
import '../../../data/models/trip_plan.dart';
import '../../widgets/budget_summary_card.dart';
import '../../widgets/itinerary_list.dart';

/// Shows a generated plan: budget status, suggestions when over budget,
/// cost summary, category breakdown and the day-by-day itinerary.
class PlannerResultView extends StatelessWidget {
  const PlannerResultView({
    super.key,
    required this.plan,
    required this.isSaving,
    required this.isEditing,
    required this.onApplySuggestion,
    required this.onEditInputs,
    required this.onSave,
    this.weatherNote,
  });

  final TripPlan plan;
  final bool isSaving;
  final bool isEditing;
  final ValueChanged<PlanSuggestion> onApplySuggestion;
  final VoidCallback onEditInputs;
  final VoidCallback onSave;

  /// Best time to visit the destination (shown in the weather tip).
  final String? weatherNote;

  @override
  Widget build(BuildContext context) {
    final input = plan.input;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Your plan for ${plan.destinationName}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        _StatusBanner(plan: plan),
        if (plan.suggestions.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'Ways to fit your budget',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          for (final suggestion in plan.suggestions)
            _SuggestionCard(
              suggestion: suggestion,
              onApply: () => onApplySuggestion(suggestion),
            ),
        ],
        if (plan.otherIdeas.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'Other places within your budget',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          for (final idea in plan.otherIdeas)
            _SuggestionCard(
              suggestion: idea,
              onApply: () => onApplySuggestion(idea),
            ),
        ],
        const SizedBox(height: 14),
        _WeatherCard(plan: plan, bestTime: weatherNote),
        const SizedBox(height: 14),
        BudgetSummaryCard(
          title: 'Estimated cost',
          budget: input.budget,
          used: plan.total,
          usedLabel: 'Estimated total',
          ringCaption: 'of budget',
          extraRows: [
            ('Per person', Formatters.lkr(plan.perPerson)),
            ('Per day (all travellers)', Formatters.lkr(plan.perDay)),
            (
              'Distance one way',
              '~${plan.distanceKm.round()} km by ${TransportModes.label(input.transportMode).toLowerCase()}',
            ),
          ],
        ),
        const SizedBox(height: 14),
        CostBreakdownCard(breakdown: plan.breakdown),
        const SizedBox(height: 18),
        const Text(
          'Day-by-day itinerary',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        ItineraryList(days: plan.itinerary),
        const SizedBox(height: 10),
        const Text(
          '${AppConstants.costDisclaimer} The plan is calculated on your '
          'phone from Travelism\'s curated guide; it does not use live '
          'prices or AI.',
          style:
              TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isSaving ? null : onEditInputs,
                icon: const Icon(Icons.tune),
                label: const Text('Edit inputs'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isSaving ? null : onSave,
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.white),
                      )
                    : const Icon(Icons.bookmark_add_outlined),
                label: Text(isEditing ? 'Update trip' : 'Save trip'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.plan});

  final TripPlan plan;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String title, String text) =
        switch (plan.status) {
      BudgetStatus.comfortable => (
          Icons.check_circle_outline,
          AppColors.sage,
          'Within budget',
          'About ${Formatters.lkr(plan.remaining)} left for extras.',
        ),
      BudgetStatus.tight => (
          Icons.info_outline,
          AppColors.sageLight,
          'Tight but possible',
          'Only ${Formatters.lkr(plan.remaining)} left. Keep some money '
              'aside for surprises.',
        ),
      BudgetStatus.over => (
          Icons.warning_amber_rounded,
          AppColors.error.withValues(alpha: 0.12),
          'Over budget',
          'This plan is about ${Formatters.lkr(-plan.remaining)} more than '
              'your budget. Try one of the suggestions below.',
        ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              color: plan.status == BudgetStatus.over
                  ? AppColors.error
                  : AppColors.charcoal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Weather-aware tip: best season for the destination and whether the
/// itinerary was built with indoor (rain) activities first.
class _WeatherCard extends StatelessWidget {
  const _WeatherCard({required this.plan, required this.bestTime});

  final TripPlan plan;
  final String? bestTime;

  @override
  Widget build(BuildContext context) {
    final expectRain = plan.input.expectRain;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            expectRain ? Icons.umbrella_outlined : Icons.wb_sunny_outlined,
            color: AppColors.olive,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Weather-aware tips',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                if (bestTime != null && bestTime!.isNotEmpty)
                  Text('Best time to visit: $bestTime',
                      style: const TextStyle(fontSize: 13, height: 1.4)),
                Text(
                  expectRain
                      ? 'Rain plan: indoor activities come first each day.'
                      : 'Each sightseeing day includes a rainy-day backup.',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.suggestion, required this.onApply});

  final PlanSuggestion suggestion;
  final VoidCallback onApply;

  IconData get _icon => switch (suggestion.type) {
        SuggestionType.cheaperOptions => Icons.savings_outlined,
        SuggestionType.shorterTrip => Icons.event_busy_outlined,
        SuggestionType.cheaperDestination => Icons.alt_route,
        SuggestionType.raiseBudget => Icons.trending_up,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(_icon, color: AppColors.olive),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(suggestion.title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(suggestion.message,
                    style: const TextStyle(fontSize: 12, height: 1.4)),
              ],
            ),
          ),
          TextButton(onPressed: onApply, child: const Text('Apply')),
        ],
      ),
    );
  }
}

/// Estimated cost per category with a proportion bar.
class CostBreakdownCard extends StatelessWidget {
  const CostBreakdownCard(
      {super.key, required this.breakdown, this.title = 'Budget breakdown'});

  final CostBreakdown breakdown;
  final String title;

  @override
  Widget build(BuildContext context) {
    final total = breakdown.total;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          for (final category in ExpenseCategories.all)
            Padding(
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
                        Formatters.lkr(breakdown.forCategory(category)),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: total <= 0
                          ? 0
                          : breakdown.forCategory(category) / total,
                      minHeight: 5,
                      backgroundColor: AppColors.sageLight,
                      color: AppColors.olive,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text('Estimated total',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              Text(Formatters.lkr(total),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
        ],
      ),
    );
  }
}
