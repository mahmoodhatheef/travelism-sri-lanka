import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/destination.dart';

/// CUSTOM COMPONENT: compares Budget / Mid-range / Luxury daily costs.
///
/// The user taps a tier at the top and the breakdown below updates.
class CostEstimateTable extends StatefulWidget {
  const CostEstimateTable({super.key, required this.destination});

  final Destination destination;

  @override
  State<CostEstimateTable> createState() => _CostEstimateTableState();
}

class _CostEstimateTableState extends State<CostEstimateTable> {
  String _tier = 'budget';

  static const Map<String, String> _tierLabels = {
    'budget': 'Budget',
    'mid': 'Mid-range',
    'luxury': 'Luxury',
  };

  @override
  Widget build(BuildContext context) {
    final cost = widget.destination.costFor(_tier);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              for (final tier in Destination.tiers)
                ButtonSegment<String>(
                    value: tier, label: Text(_tierLabels[tier]!)),
            ],
            selected: {_tier},
            onSelectionChanged: (selection) =>
                setState(() => _tier = selection.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AppColors.sage,
              selectedForegroundColor: AppColors.charcoal,
              textStyle:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          _CostRow(
              icon: Icons.hotel_outlined,
              label: 'Accommodation',
              amount: cost.stay),
          _CostRow(
              icon: Icons.restaurant_outlined,
              label: 'Food',
              amount: cost.food),
          _CostRow(
            icon: Icons.directions_bus_outlined,
            label: 'Local transport',
            amount: cost.transport,
          ),
          _CostRow(
            icon: Icons.local_activity_outlined,
            label: 'Activities & entry',
            amount: cost.activities,
          ),
          const Divider(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total per day',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                Formatters.lkr(cost.total),
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CostRow extends StatelessWidget {
  const _CostRow(
      {required this.icon, required this.label, required this.amount});

  final IconData icon;
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.olive),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          Text(Formatters.lkr(amount),
              style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
