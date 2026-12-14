import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/travel_options.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/validators.dart';
import '../../data/models/expense.dart';
import '../../providers/expense_provider.dart';
import '../widgets/app_text_field.dart';
import '../widgets/dialogs.dart';
import '../widgets/primary_button.dart';
import 'app_sheet.dart';

/// CREATE / UPDATE an expense (bottom sheet with validation).
/// Passing [expense] switches the form to edit mode.
Future<void> showExpenseFormSheet(
  BuildContext context, {
  required String tripId,
  Expense? expense,
}) {
  return showFormSheet<void>(
    context,
    title: expense == null ? 'Add expense' : 'Edit expense',
    child: _ExpenseForm(tripId: tripId, expense: expense),
  );
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm({required this.tripId, this.expense});

  final String tripId;
  final Expense? expense;

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(
    text: widget.expense == null
        ? ''
        : (widget.expense!.amount == widget.expense!.amount.roundToDouble()
            ? widget.expense!.amount.toStringAsFixed(0)
            : widget.expense!.amount.toStringAsFixed(2)),
  );
  late final TextEditingController _description =
      TextEditingController(text: widget.expense?.description ?? '');
  late String _category = widget.expense?.category ?? ExpenseCategories.food;
  late DateTime _date = widget.expense?.date ?? Dates.today();
  bool _isSaving = false;

  bool get _isEditing => widget.expense != null;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: Dates.today().add(const Duration(days: 730)),
      helpText: 'Expense date',
    );
    if (picked != null) setState(() => _date = Dates.dateOnly(picked));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final provider = context.read<ExpenseProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final amount = Validators.parseAmount(_amount.text);
      final existing = widget.expense;
      if (existing == null) {
        await provider.add(
          tripId: widget.tripId,
          category: _category,
          amount: amount,
          description: _description.text,
          date: _date,
        );
      } else {
        await provider.update(existing.copyWith(
          category: _category,
          amount: amount,
          description: _description.text.trim(),
          date: _date,
        ));
      }
      navigator.pop();
      messenger.showSnackBar(SnackBar(
        content: Text(_isEditing ? 'Expense updated' : 'Expense added'),
      ));
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final existing = widget.expense;
    if (existing == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete expense?',
      message: 'This expense will be removed from the trip.',
    );
    if (!confirmed || !mounted) return;
    final provider = context.read<ExpenseProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await provider.delete(existing);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Expense deleted')));
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Category',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in ExpenseCategories.all)
                ChoiceChip(
                  avatar: Icon(ExpenseCategories.icon(category),
                      size: 16, color: AppColors.charcoal),
                  label: Text(ExpenseCategories.label(category)),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
            ],
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _amount,
            label: 'Amount (LKR)',
            icon: Icons.payments_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            validator: (value) => Validators.amount(value,
                fieldName: 'the amount', min: 1, max: 5000000),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _description,
            label: 'Description',
            hint: 'e.g. Train ticket Kandy to Ella',
            icon: Icons.edit_note_outlined,
            textInputAction: TextInputAction.done,
            validator: (value) => Validators.requiredText(value,
                fieldName: 'a description', min: 2, max: 80),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event_outlined),
            label: Text('Date: ${Dates.display(_date)}'),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: _isEditing ? 'Update expense' : 'Save expense',
            icon: Icons.check,
            isLoading: _isSaving,
            onPressed: _save,
          ),
          if (_isEditing) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _isSaving ? null : _delete,
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete expense'),
            ),
          ],
        ],
      ),
    );
  }
}
