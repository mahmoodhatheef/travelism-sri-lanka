import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/travel_options.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../data/models/trip.dart';
import '../../providers/trip_provider.dart';
import '../widgets/app_text_field.dart';
import '../widgets/dialogs.dart';
import '../widgets/primary_button.dart';
import 'app_sheet.dart';

/// UPDATE form for a trip (bottom sheet): name, budget, travellers,
/// status and notes. Destination and dates change with "Re-plan".
Future<void> showTripEditSheet(BuildContext context, Trip trip) {
  return showFormSheet<void>(
    context,
    title: 'Edit trip',
    child: _TripEditForm(trip: trip),
  );
}

class _TripEditForm extends StatefulWidget {
  const _TripEditForm({required this.trip});

  final Trip trip;

  @override
  State<_TripEditForm> createState() => _TripEditFormState();
}

class _TripEditFormState extends State<_TripEditForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title =
      TextEditingController(text: widget.trip.title);
  late final TextEditingController _budget =
      TextEditingController(text: widget.trip.budget.toStringAsFixed(0));
  late final TextEditingController _travellers =
      TextEditingController(text: '${widget.trip.travellers}');
  late final TextEditingController _notes =
      TextEditingController(text: widget.trip.notes);
  late String _status = widget.trip.status;
  bool _isSaving = false;

  @override
  void dispose() {
    _title.dispose();
    _budget.dispose();
    _travellers.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final trips = context.read<TripProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await trips.update(widget.trip.copyWith(
        title: _title.text.trim(),
        budget: Validators.parseAmount(_budget.text),
        travellers: int.parse(_travellers.text.trim()),
        status: _status,
        notes: _notes.text.trim(),
      ));
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Trip updated')));
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _title,
            label: 'Trip name',
            icon: Icons.title,
            textInputAction: TextInputAction.next,
            validator: (value) => Validators.requiredText(value,
                fieldName: 'a trip name', min: 3, max: 60),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _budget,
            label: 'Total budget (LKR)',
            icon: Icons.account_balance_wallet_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            validator: (value) => Validators.amount(value,
                fieldName: 'a budget', min: 1000, max: 10000000),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _travellers,
            label: 'Number of travellers',
            icon: Icons.group_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            validator: (value) =>
                Validators.wholeNumber(value, min: 1, max: 20),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: const InputDecoration(
              labelText: 'Status',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            items: [
              for (final status in TripStatuses.all)
                DropdownMenuItem(
                  value: status,
                  child: Text(TripStatuses.label(status)),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _status = value);
            },
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _notes,
            label: 'Notes (optional)',
            icon: Icons.notes_outlined,
            maxLines: 3,
            validator: (value) => Validators.optionalText(value, max: 300),
          ),
          const SizedBox(height: 8),
          const Text(
            'To change the destination, dates or cost estimate, use "Re-plan".',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Save changes',
            icon: Icons.save_outlined,
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
