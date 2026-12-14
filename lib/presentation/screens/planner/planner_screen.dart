import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/start_locations.dart';
import '../../../core/constants/travel_options.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/trip_plan.dart';
import '../../../providers/destination_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/planner_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../../providers/trip_provider.dart';
import '../../sheets/trip_sheet.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/state_views.dart';
import 'planner_result_view.dart';

/// MAIN SCREEN 3 - PLAN: SMART BUDGET-BASED & WEATHER-AWARE TRIP PLANNER
/// (the main unique feature).
///
/// The form, the calculated plan and the "Save trip" button are all on this
/// one screen. Other screens send requests through NavigationProvider:
///   - "Plan a trip here" on a destination -> preselects that destination
///   - "Re-plan" on a saved trip             -> loads the trip for editing
class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final destinations = context.watch<DestinationProvider>();

    if (destinations.all.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Smart Trip Planner')),
        body: destinations.errorMessage != null
            ? ErrorState(
                message: destinations.errorMessage!,
                onRetry: destinations.load,
              )
            : const LoadingView(message: 'Loading destinations...'),
      );
    }

    final profile = context.watch<ProfileProvider>().profile;
    final homeCity = profile?.homeCity ?? 'Colombo';
    final travelStyle = profile?.travelStyle ?? TravelStyles.balanced;
    return ChangeNotifierProvider(
      create: (_) => PlannerProvider(
        destinations: destinations.all,
        homeCity: homeCity,
        travelStyle: travelStyle,
      ),
      child: _PlannerView(homeCity: homeCity, travelStyle: travelStyle),
    );
  }
}

class _PlannerView extends StatefulWidget {
  const _PlannerView({required this.homeCity, required this.travelStyle});

  /// Profile defaults (they can change after the planner was created, e.g.
  /// when the profile finishes loading or is edited).
  final String homeCity;
  final String travelStyle;

  @override
  State<_PlannerView> createState() => _PlannerViewState();
}

class _PlannerViewState extends State<_PlannerView> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _resultKey = GlobalKey();
  late final TextEditingController _budgetController;
  late final NavigationProvider _navigation;

  @override
  void initState() {
    super.initState();
    final budget = context.read<PlannerProvider>().input.budget;
    _budgetController = TextEditingController(
      text: budget > 0 ? budget.toStringAsFixed(0) : '',
    );
    _navigation = context.read<NavigationProvider>();
    _navigation.addListener(_handleRequest);
    // A request may already be waiting (e.g. first visit to this tab).
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleRequest());
  }

  @override
  void didUpdateWidget(covariant _PlannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.homeCity != widget.homeCity ||
        oldWidget.travelStyle != widget.travelStyle) {
      // After the frame, so the provider never notifies during build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<PlannerProvider>().updateDefaults(
              homeCity: widget.homeCity,
              travelStyle: widget.travelStyle,
            );
      });
    }
  }

  @override
  void dispose() {
    _navigation.removeListener(_handleRequest);
    _scrollController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  /// Applies "Plan a trip here" / "Re-plan" requests from other screens.
  void _handleRequest() {
    if (!mounted || !_navigation.hasPlannerRequest) return;
    final (destinationId, trip) = _navigation.takePlannerRequest();
    final planner = context.read<PlannerProvider>();
    if (trip != null) {
      planner.loadTrip(trip);
    } else {
      planner.startNew(destinationId: destinationId);
    }
    _syncBudgetField();
    if (_scrollController.hasClients) _scrollToTop();
  }

  void _syncBudgetField() {
    final budget = context.read<PlannerProvider>().input.budget;
    _budgetController.text = budget > 0 ? budget.toStringAsFixed(0) : '';
  }

  void _cancelEditing() {
    context.read<PlannerProvider>().startNew();
    _syncBudgetField();
    showMessage(context, 'Re-planning cancelled');
  }

  void _generate() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      // The invalid field may be scrolled out of view, so say so here too.
      showMessage(context, 'Please fix the highlighted fields above.');
      return;
    }
    final planner = context.read<PlannerProvider>();
    planner.setBudget(Validators.parseAmount(_budgetController.text));
    try {
      planner.generate();
      _scrollToResult();
    } on AppException catch (e) {
      showMessage(context, e.message);
    }
  }

  void _applySuggestion(PlanSuggestion suggestion) {
    final planner = context.read<PlannerProvider>();
    planner.applySuggestion(suggestion);
    _budgetController.text = planner.input.budget.toStringAsFixed(0);
    showMessage(context, 'Applied: ${suggestion.title}');
  }

  void _scrollToResult() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final resultContext = _resultKey.currentContext;
      if (resultContext != null) {
        Scrollable.ensureVisible(
          resultContext,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
    );
  }

  Future<void> _pickDates() async {
    final planner = context.read<PlannerProvider>();
    final input = planner.input;
    final today = Dates.today();
    final first = input.startDate.isBefore(today) ? input.startDate : today;
    final range = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: today.add(const Duration(days: 730)),
      initialDateRange:
          DateTimeRange(start: input.startDate, end: input.endDate),
      helpText: 'Select travel dates',
    );
    if (range == null) return;
    if (Dates.daysBetween(range.start, range.end) + 1 >
        PlannerProvider.maxDays) {
      if (mounted) {
        showMessage(
            context, 'Please choose at most ${PlannerProvider.maxDays} days.');
      }
      return;
    }
    planner.setDates(range.start, range.end);
  }

  Future<void> _save() async {
    final planner = context.read<PlannerProvider>();
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _TripTitleDialog(initialTitle: planner.defaultTitle()),
    );
    if (title == null || !mounted) return;

    final trips = context.read<TripProvider>();
    final wasEditing = planner.isEditing;
    try {
      final trip = await planner.save(trips, title: title);
      if (!mounted) return;
      showMessage(
          context, wasEditing ? 'Trip updated' : 'Trip saved to My Trips');
      // Clear the form for the next plan, then show the saved trip.
      planner.startNew();
      _syncBudgetField();
      _navigation.goTo(NavigationProvider.trips);
      _navigation.setMyTripsTab(NavigationProvider.myTripsList);
      showTripSheet(context, trip.id);
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<PlannerProvider>();
    final destinations = context.watch<DestinationProvider>().all;
    final input = planner.input;
    final plan = planner.plan;

    return Scaffold(
      appBar: AppBar(
        title: Text(planner.isEditing ? 'Re-plan trip' : 'Smart Trip Planner'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            const Text(
              'Tell us your budget and preferences. Travelism estimates the '
              'costs from its curated guide and builds a day-by-day plan '
              'with rainy-day options.',
              style: TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 14),
            if (planner.isEditing)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                decoration: BoxDecoration(
                  color: AppColors.sage,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.edit_note, color: AppColors.charcoal),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Re-planning "${planner.editingTrip!.title}". Saving '
                        'updates this trip.',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    TextButton(
                      onPressed: _cancelEditing,
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            _FormCard(
              title: 'Where',
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey('start-${input.startLocation}'),
                  initialValue: input.startLocation,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Starting from',
                    prefixIcon: Icon(Icons.trip_origin),
                  ),
                  items: [
                    for (final location in StartLocations.all)
                      DropdownMenuItem(
                        value: location.name,
                        child: Text(location.name,
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) planner.setStartLocation(value);
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: ValueKey('dest-${input.destinationId}'),
                  initialValue: input.destinationId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Destination',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Please choose a destination'
                      : null,
                  items: [
                    for (final d in destinations)
                      DropdownMenuItem(
                        value: d.id,
                        child: Text(
                          d.isHiddenGem ? '${d.name}  (hidden gem)' : d.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) planner.setDestination(value);
                  },
                ),
              ],
            ),
            _FormCard(
              title: 'When & who',
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDates,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    '${Dates.range(input.startDate, input.endDate)}  ·  '
                    '${input.days} ${input.days == 1 ? 'day' : 'days'}',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(Icons.group_outlined, color: AppColors.olive),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('Travellers')),
                    IconButton.outlined(
                      tooltip: 'Fewer travellers',
                      onPressed: input.travellers > 1
                          ? () => planner.setTravellers(input.travellers - 1)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${input.travellers}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: 'More travellers',
                      onPressed: input.travellers < 20
                          ? () => planner.setTravellers(input.travellers + 1)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ],
            ),
            _FormCard(
              title: 'Budget',
              children: [
                TextFormField(
                  controller: _budgetController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: const InputDecoration(
                    labelText: 'Total budget for everyone',
                    hintText: 'e.g. 150000',
                    prefixText: 'LKR ',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  validator: (value) => Validators.amount(
                    value,
                    fieldName: 'your total budget',
                    min: 1000,
                    max: 10000000,
                  ),
                  onChanged: (value) {
                    if (Validators.amount(value, min: 1000, max: 10000000) ==
                        null) {
                      planner.setBudget(Validators.parseAmount(value));
                    }
                  },
                ),
              ],
            ),
            _FormCard(
              title: 'Preferences',
              children: [
                _ChoiceGroup(
                  label: 'Travel style',
                  options: TravelStyles.all,
                  selected: input.travelStyle,
                  labelOf: TravelStyles.label,
                  onSelected: planner.setTravelStyle,
                ),
                _ChoiceGroup(
                  label: 'Accommodation',
                  options: AccommodationTypes.all,
                  selected: input.accommodation,
                  labelOf: AccommodationTypes.label,
                  onSelected: planner.setAccommodation,
                ),
                _ChoiceGroup(
                  label: 'Transport',
                  options: TransportModes.all,
                  selected: input.transportMode,
                  labelOf: TransportModes.label,
                  iconOf: TransportModes.icon,
                  onSelected: planner.setTransportMode,
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SwitchListTile(
                    value: input.expectRain,
                    onChanged: planner.setExpectRain,
                    activeTrackColor: AppColors.sage,
                    secondary: const Icon(Icons.umbrella_outlined,
                        color: AppColors.olive),
                    title: const Text('Expect rain (weather-aware plan)'),
                    subtitle: const Text(
                      'Puts indoor activities first. You choose this; no live '
                      'weather data is used.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: plan == null ? 'Generate plan' : 'Regenerate plan',
              icon: Icons.auto_graph,
              onPressed: _generate,
            ),
            if (plan == null) ...[
              const SizedBox(height: 10),
              Text(
                input.budget > 0
                    ? 'Budget: ${Formatters.lkr(input.budget)} for ${input.travellers} '
                        '${input.travellers == 1 ? 'traveller' : 'travellers'}'
                    : 'Enter a budget to generate your plan.',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
            if (plan != null) ...[
              const SizedBox(height: 24),
              PlannerResultView(
                key: _resultKey,
                plan: plan,
                isSaving: planner.isSaving,
                isEditing: planner.isEditing,
                onApplySuggestion: _applySuggestion,
                weatherNote: planner.destination?.bestTimeToVisit,
                onEditInputs: _scrollToTop,
                onSave: _save,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// White rounded section of the planner form.
class _FormCard extends StatelessWidget {
  const _FormCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// A labelled row of choice chips (single selection).
class _ChoiceGroup extends StatelessWidget {
  const _ChoiceGroup({
    required this.label,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.iconOf,
  });

  final String label;
  final List<String> options;
  final String selected;
  final String Function(String) labelOf;
  final IconData Function(String)? iconOf;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                ChoiceChip(
                  selected: option == selected,
                  onSelected: (_) => onSelected(option),
                  avatar: iconOf == null
                      ? null
                      : Icon(iconOf!(option),
                          size: 16, color: AppColors.charcoal),
                  label: Text(labelOf(option)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks for the trip title before saving.
class _TripTitleDialog extends StatefulWidget {
  const _TripTitleDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_TripTitleDialog> createState() => _TripTitleDialogState();
}

class _TripTitleDialogState extends State<_TripTitleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialTitle);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Save trip'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Trip name'),
          validator: (value) => Validators.requiredText(
            value,
            fieldName: 'a trip name',
            min: 3,
            max: 60,
          ),
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
