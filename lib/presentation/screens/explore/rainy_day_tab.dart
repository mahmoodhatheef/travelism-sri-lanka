import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/guide_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/geo.dart';
import '../../../data/models/destination.dart';
import '../../../providers/culture_provider.dart';
import '../../../providers/destination_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../sheets/destination_sheet.dart';
import '../../widgets/destination_list_tile.dart';
import '../../widgets/state_views.dart';

/// Explore -> "Rainy Day" tab (unique feature: Rainy-Day Alternative
/// Planner).
///
/// Travelism does NOT use a live weather service. The user switches
/// "It is raining" on, and the tab suggests indoor and weather-safe options
/// for the chosen destination, nearby alternatives and practical advice.
/// The chosen destination is kept in NavigationProvider, so a trip or a
/// destination sheet can open this tab for a specific place.
class RainyDayTab extends StatefulWidget {
  const RainyDayTab({super.key});

  @override
  State<RainyDayTab> createState() => _RainyDayTabState();
}

class _RainyDayTabState extends State<RainyDayTab> {
  /// Places within this distance count as "nearby alternatives".
  static const double nearbyKm = 90;

  bool _isRaining = true;

  @override
  Widget build(BuildContext context) {
    final destinations = context.watch<DestinationProvider>().all;
    final navigation = context.watch<NavigationProvider>();
    final rainyTips =
        context.watch<CultureProvider>().guide?.rainyTips ?? const [];

    if (destinations.isEmpty) {
      return const LoadingView(message: 'Loading destinations...');
    }

    final selected = destinations.firstWhere(
      (d) => d.id == navigation.rainyDestinationId,
      orElse: () => destinations.first,
    );
    final nearby = _nearbyAlternatives(selected, destinations);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const Text(
          'Weather changes quickly in Sri Lanka. Choose where you are and '
          'tell us if it is raining. (Travelism does not use live weather '
          'data; you choose the conditions.)',
          style: TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          key: ValueKey(selected.id),
          initialValue: selected.id,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Destination',
            prefixIcon: Icon(Icons.place_outlined),
          ),
          items: [
            for (final d in destinations)
              DropdownMenuItem(value: d.id, child: Text(d.name)),
          ],
          onChanged: navigation.setRainyDestination,
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: SwitchListTile(
            value: _isRaining,
            onChanged: (value) => setState(() => _isRaining = value),
            activeTrackColor: AppColors.sage,
            secondary: Icon(
              _isRaining ? Icons.umbrella_outlined : Icons.wb_sunny_outlined,
              color: AppColors.olive,
            ),
            title: const Text('It is raining'),
            subtitle: Text(_isRaining
                ? 'Showing weather-safe ideas'
                : 'Showing backup ideas for later'),
          ),
        ),
        const SizedBox(height: 18),
        if (!_isRaining)
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'Enjoy your outdoor plans in ${selected.name}! Keep these '
              'ideas in mind in case the weather changes.',
              style: const TextStyle(height: 1.4),
            ),
          ),
        Text(
          'Weather-safe options in ${selected.name}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        if (selected.rainyDayAlternatives.isEmpty)
          const Text('No specific options listed for this place.',
              style: TextStyle(color: AppColors.textMuted)),
        for (final option in selected.rainyDayAlternatives)
          _OptionCard(option: option),
        const SizedBox(height: 18),
        const Text(
          'Nearby alternatives',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Other places within about ${nearbyKm.round()} km with indoor options.',
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        if (nearby.isEmpty)
          const Text('No other guide destinations are this close.',
              style: TextStyle(color: AppColors.textMuted)),
        for (final entry in nearby)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DestinationListTile(
              destination: entry.$1,
              subtitle: '~${entry.$2.round()} km away · '
                  '${entry.$1.rainyDayAlternatives.first.title}',
              onTap: () => showDestinationSheet(context, entry.$1.id),
            ),
          ),
        if (rainyTips.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Practical rainy-day advice',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          for (final tip in rainyTips)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 18, color: AppColors.olive),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(tip, style: const TextStyle(height: 1.4))),
                ],
              ),
            ),
        ],
      ],
    );
  }

  /// Destinations within [nearbyKm] (straight line) that have rainy-day
  /// options, closest first.
  List<(Destination, double)> _nearbyAlternatives(
    Destination selected,
    List<Destination> all,
  ) {
    final result = <(Destination, double)>[];
    for (final d in all) {
      if (d.id == selected.id || d.rainyDayAlternatives.isEmpty) continue;
      final km = Geo.straightLineKm(
          selected.latitude, selected.longitude, d.latitude, d.longitude);
      if (km <= nearbyKm) result.add((d, km));
    }
    result.sort((a, b) => a.$2.compareTo(b.$2));
    return result.take(4).toList();
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.option});

  final RainyDayOption option;

  @override
  Widget build(BuildContext context) {
    final isWarning = option.type == 'tip' || option.type == 'outdoor';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isWarning ? AppColors.card : AppColors.sageLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(GuideIcons.rainyType(option.type), color: AppColors.charcoal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(option.title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  GuideIcons.rainyTypeLabel(option.type),
                  style: const TextStyle(fontSize: 11, color: AppColors.olive),
                ),
                const SizedBox(height: 4),
                Text(option.description,
                    style: const TextStyle(fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
