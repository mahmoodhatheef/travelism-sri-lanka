import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/travel_options.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/trip.dart';
import '../../providers/destination_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/trip_provider.dart';
import '../screens/planner/planner_result_view.dart';
import '../widgets/budget_summary_card.dart';
import '../widgets/destination_image.dart';
import '../widgets/dialogs.dart';
import '../widgets/itinerary_list.dart';
import '../widgets/trip_card.dart';
import 'app_sheet.dart';
import 'destination_sheet.dart';
import 'trip_edit_sheet.dart';

/// TRIP DETAILS (bottom sheet inside My Trips).
///
/// READ: trip info, budget vs spending, breakdown and itinerary.
/// UPDATE: change status, edit details, re-plan.
/// DELETE: delete the trip (with confirmation).
Future<void> showTripSheet(BuildContext context, String tripId) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext, controller) =>
        _TripSheetContent(tripId: tripId, controller: controller),
  );
}

class _TripSheetContent extends StatelessWidget {
  const _TripSheetContent({required this.tripId, required this.controller});

  final String tripId;
  final ScrollController controller;

  Future<void> _delete(BuildContext context, Trip trip) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this trip?',
      message: '"${trip.title}" and all its expenses will be deleted from '
          'this phone and from the cloud. This cannot be undone.',
    );
    if (!confirmed || !context.mounted) return;
    final trips = context.read<TripProvider>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop(); // close the sheet first
    try {
      await trips.delete(trip);
      messenger.showSnackBar(const SnackBar(content: Text('Trip deleted')));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _changeStatus(
      BuildContext context, Trip trip, String status) async {
    if (status == trip.status) return;
    try {
      await context.read<TripProvider>().updateStatus(trip, status);
      if (context.mounted) {
        showMessage(context, 'Status changed to ${TripStatuses.label(status)}');
      }
    } on AppException catch (e) {
      if (context.mounted) showMessage(context, e.message);
    }
  }

  /// Closes the sheet, then asks NavigationProvider to switch screens.
  void _closeAnd(BuildContext context, void Function(NavigationProvider) go) {
    final navigation = context.read<NavigationProvider>();
    Navigator.of(context).pop();
    go(navigation);
  }

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<TripProvider>().byId(tripId);
    if (trip == null) {
      return ListView(
        controller: controller,
        padding: const EdgeInsets.all(32),
        children: const [
          Icon(Icons.luggage_outlined, size: 40, color: AppColors.olive),
          SizedBox(height: 12),
          Text('This trip is no longer available.',
              textAlign: TextAlign.center),
        ],
      );
    }

    final destination =
        context.watch<DestinationProvider>().byId(trip.destinationId);
    final summary = context.watch<ExpenseProvider>().summaryFor(trip);

    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        SizedBox(
          height: 150,
          child: DestinationImage(
            assetPath: destination?.image ?? '',
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                trip.title,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Edit trip details',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showTripEditSheet(context, trip),
            ),
            IconButton(
              tooltip: 'Delete trip',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, trip),
            ),
          ],
        ),
        Row(
          children: [
            StatusPill(status: trip.status),
            const SizedBox(width: 8),
            if (trip.expectRain)
              const _SmallNote(
                  icon: Icons.umbrella_outlined, text: 'Rain plan'),
            if (trip.isPendingSync)
              const _SmallNote(
                  icon: Icons.cloud_upload_outlined, text: 'Waiting to sync'),
          ],
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.place_outlined,
          text: destination == null
              ? 'Destination unavailable'
              : '${destination.name}, ${destination.district}',
          onTap: destination == null
              ? null
              : () => showDestinationSheet(context, destination.id),
        ),
        _InfoRow(
          icon: Icons.calendar_month_outlined,
          text: '${Dates.range(trip.startDate, trip.endDate)} '
              '(${trip.days} ${trip.days == 1 ? 'day' : 'days'})',
        ),
        _InfoRow(
          icon: Icons.group_outlined,
          text: '${trip.travellers} '
              '${trip.travellers == 1 ? 'traveller' : 'travellers'} '
              'from ${trip.startLocation}',
        ),
        _InfoRow(
          icon: TransportModes.icon(trip.transportMode),
          text: '${TravelStyles.label(trip.travelStyle)} style · '
              '${AccommodationTypes.label(trip.accommodation)} · '
              '${TransportModes.label(trip.transportMode)}',
        ),
        if (trip.notes.isNotEmpty)
          _InfoRow(icon: Icons.notes_outlined, text: trip.notes),
        const SizedBox(height: 10),
        const Text('Trip status',
            style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final status in TripStatuses.all)
              ChoiceChip(
                avatar: Icon(TripStatuses.icon(status),
                    size: 16, color: AppColors.charcoal),
                label: Text(TripStatuses.label(status)),
                selected: trip.status == status,
                onSelected: (_) => _changeStatus(context, trip, status),
              ),
          ],
        ),
        const SizedBox(height: 16),
        BudgetSummaryCard(
          title: 'Budget vs spending',
          budget: trip.budget,
          used: summary.totalSpent,
          usedLabel: 'Spent so far',
          ringCaption: 'spent',
          extraRows: [
            ('Planned estimate', Formatters.lkr(trip.estimate.total)),
            ('Expenses recorded', '${summary.expenses.length}'),
          ],
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () =>
              _closeAnd(context, (nav) => nav.openExpenses(trip.id)),
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Manage expenses'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    _closeAnd(context, (nav) => nav.openPlanner(trip: trip)),
                icon: const Icon(Icons.route),
                label: const Text('Re-plan'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _closeAnd(
                    context, (nav) => nav.openRainyDay(trip.destinationId)),
                icon: const Icon(Icons.umbrella_outlined),
                label: const Text('Rainy day'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        CostBreakdownCard(
          breakdown: trip.estimate,
          title: 'Planned budget breakdown',
        ),
        const SizedBox(height: 18),
        const Text('Itinerary',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        ItineraryList(days: trip.itinerary),
      ],
    );
  }
}

class _SmallNote extends StatelessWidget {
  const _SmallNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.olive),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.olive),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
            if (onTap != null)
              const Icon(Icons.chevron_right, color: AppColors.navInactive),
          ],
        ),
      ),
    );
  }
}
