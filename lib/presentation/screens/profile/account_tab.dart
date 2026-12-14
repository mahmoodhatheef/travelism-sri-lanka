import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/travel_options.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../../providers/sync_provider.dart';
import '../../sheets/edit_profile_sheet.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/sync_status_card.dart';

/// Profile -> "Account" tab: user details, travel preferences (planner
/// defaults), sync status, app information and logout.
class AccountTab extends StatelessWidget {
  const AccountTab({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final pending = context.read<SyncProvider>().pendingCount;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: pending > 0
          ? 'You have $pending change(s) that have not been uploaded yet. '
              'They stay saved on this phone and will upload the next time '
              'you sign in with internet.'
          : 'You will need to sign in again to see your trips.',
      confirmLabel: 'Log out',
      isDestructive: false,
    );
    if (!confirmed || !context.mounted) return;

    context.read<NavigationProvider>().reset();
    await context.read<AuthProvider>().signOut();
    // AuthGate notices the sign-out and shows the Sign In screen.
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: '${AppConstants.appName} - ${AppConstants.country}',
      applicationVersion: '1.0.0',
      applicationLegalese: '${AppConstants.tagline}\n\n'
          'Main feature: ${AppConstants.uniqueFeature}.\n\n'
          'Individual coursework project for CI6330 Mobile Application '
          'Development. Costs are curated planning estimates, not live '
          'prices. No live weather data is used.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = context.watch<ProfileProvider>().profile;
    final name = (profile?.displayName.isNotEmpty ?? false)
        ? profile!.displayName
        : auth.displayName;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.sage,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.charcoal,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.sage,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(auth.email,
                        style: TextStyle(
                            color: AppColors.charcoal.withValues(alpha: 0.75))),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading:
                    const Icon(Icons.home_outlined, color: AppColors.olive),
                title: const Text('Home city'),
                subtitle: Text(profile?.homeCity ?? '-'),
              ),
              ListTile(
                leading: const Icon(Icons.hiking, color: AppColors.olive),
                title: const Text('Preferred travel style'),
                subtitle: Text(profile == null
                    ? '-'
                    : TravelStyles.label(profile.travelStyle)),
              ),
              const Divider(height: 1),
              ListTile(
                leading:
                    const Icon(Icons.edit_outlined, color: AppColors.olive),
                title: const Text('Edit profile & preferences',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Used as defaults in the trip planner'),
                trailing: const Icon(Icons.chevron_right),
                enabled: profile != null,
                onTap: () => showEditProfileSheet(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SyncStatusCard(),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.olive),
            title: const Text('About ${AppConstants.appName}'),
            subtitle: const Text(AppConstants.tagline),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAbout(context),
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => _confirmLogout(context),
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
        ),
      ],
    );
  }
}
