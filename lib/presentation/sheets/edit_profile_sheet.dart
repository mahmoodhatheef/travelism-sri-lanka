import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/start_locations.dart';
import '../../core/constants/travel_options.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../providers/profile_provider.dart';
import '../widgets/app_text_field.dart';
import '../widgets/dialogs.dart';
import '../widgets/primary_button.dart';
import 'app_sheet.dart';

/// UPDATE profile (bottom sheet): name, home city and travel style.
/// Home city and travel style are the planner's default choices.
Future<void> showEditProfileSheet(BuildContext context) {
  return showFormSheet<void>(
    context,
    title: 'Edit profile',
    child: const _EditProfileForm(),
  );
}

class _EditProfileForm extends StatefulWidget {
  const _EditProfileForm();

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late String _homeCity;
  late String _travelStyle;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileProvider>().profile;
    _name = TextEditingController(text: profile?.displayName ?? '');
    _homeCity = profile?.homeCity ?? StartLocations.all.first.name;
    _travelStyle = profile?.travelStyle ?? TravelStyles.balanced;
    if (!StartLocations.all.any((l) => l.name == _homeCity)) {
      _homeCity = StartLocations.all.first.name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<ProfileProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await provider.save(
      displayName: _name.text,
      homeCity: _homeCity,
      travelStyle: _travelStyle,
    );
    if (ok) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Profile saved')));
    } else if (mounted) {
      showMessage(context, provider.errorMessage ?? 'Could not save profile.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<ProfileProvider>().isSaving;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            label: 'Full name',
            icon: Icons.person_outline,
            validator: Validators.name,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _homeCity,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Home city (planner start)',
              prefixIcon: Icon(Icons.home_outlined),
            ),
            items: [
              for (final location in StartLocations.all)
                DropdownMenuItem(
                  value: location.name,
                  child: Text(location.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _homeCity = value);
            },
          ),
          const SizedBox(height: 14),
          const Text('Preferred travel style',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final style in TravelStyles.all)
                ChoiceChip(
                  label: Text(TravelStyles.label(style)),
                  selected: _travelStyle == style,
                  onSelected: (_) => setState(() => _travelStyle = style),
                ),
            ],
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Save profile',
            icon: Icons.save_outlined,
            isLoading: isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
