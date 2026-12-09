import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/theme.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../cubit/profile_cubit.dart';
import 'account_edit_dialog.dart';
import 'account_help_sheet.dart';
import 'account_instructions_sheet.dart';
import 'subscription_wizard/address_step.dart' show chooseDeliveryLocation;
import 'complaint_sheet.dart';
import 'entrance.dart';
import 'plans_page.dart';
import 'profile_stats.dart';

/// Account tab: who you are, plans and deliveries, support, your numbers and sign out.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: titleBar('Account'),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          final cubit = context.read<ProfileCubit>();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              enter(0, _details(context, cubit, state)),
              const SizedBox(height: 14),
              enter(1, _plansCard(context, cubit, state)),
              const SizedBox(height: 14),
              enter(2, _supportCard(context, cubit, state)),
              const SizedBox(height: 14),
              enter(3, ProfileStats(state: state)),
              const SizedBox(height: 14),
              enter(
                4,
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: OutlinedButton.icon(
                      onPressed: () => context.read<AuthBloc>().add(LogoutPressed()),
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(child: _VersionPill()),
            ],
          );
        },
      ),
    );
  }

  /// Navy avatar with the first letter, name, phone and an Edit button.
  Widget _details(BuildContext context, ProfileCubit cubit, ProfileState state) {
    final p = state.profile;
    final initial = p.name.trim().isEmpty ? '?' : p.name.trim().substring(0, 1).toUpperCase();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.navy, AppColors.navyDeep], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: Text(initial, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  Text('+91 ${p.phone}', style: const TextStyle(fontSize: 16, color: AppColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => showEditDetails(context, cubit, p),
              style: OutlinedButton.styleFrom(minimumSize: const Size(72, 48), padding: const EdgeInsets.symmetric(horizontal: 18)),
              child: const Text('Edit'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _plansCard(BuildContext context, ProfileCubit cubit, ProfileState state) {
    final p = state.profile;
    return SectionCard(
      title: 'Plans and deliveries',
      child: TileGroup(
        children: [
          NavTile(icon: Icons.repeat, title: 'My plans', subtitle: 'Edit, pause or cancel', onTap: () => PlansPage.open(context)),
          NavTile(
            icon: Icons.location_on_outlined,
            title: 'Delivery address',
            subtitle: p.address.isEmpty
                ? 'Choose your location on the map'
                : (p.hasLocation ? p.address : '${p.address}\nTap to pin it on the map'),
            onTap: () => chooseDeliveryLocation(context),
          ),
          NavTile(icon: Icons.inventory_2_outlined, title: 'Bottle returns', trailingText: '${p.bottlesDue} due'),
          NavTile(
            icon: Icons.local_shipping_outlined,
            title: 'Delivery preferences',
            subtitle: 'Instructions for your rider',
            onTap: () => showInstructionsSheet(context, cubit),
          ),
        ],
      ),
    );
  }

  Widget _supportCard(BuildContext context, ProfileCubit cubit, ProfileState state) {
    final open = state.complaints.where((c) => !c.resolved).length;
    return SectionCard(
      title: 'Support',
      child: TileGroup(
        children: [
          NavTile(
            icon: Icons.report_problem_outlined,
            title: 'Raise a complaint',
            subtitle: 'Spoilt, leaked or missed delivery',
            onTap: () => showComplaintSheet(context, cubit),
          ),
          NavTile(
            icon: Icons.headset_mic_outlined,
            title: 'Help requests',
            trailingText: open > 0 ? '$open open' : null,
            onTap: () => showHelpRequests(context, cubit),
          ),
        ],
      ),
    );
  }
}

/// Small rounded pill with the app name and version.
class _VersionPill extends StatelessWidget {
  const _VersionPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
      child: const Text('Worli Dairy 1.0.0', style: TextStyle(fontSize: 15, color: AppColors.muted)),
    );
  }
}
