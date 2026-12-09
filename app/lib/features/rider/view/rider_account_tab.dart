import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../consumer/view/entrance.dart';
import '../../../core/theme.dart';
import '../../../models/profile.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../cubit/rider_cubit.dart';
import '../cubit/rider_state.dart';
import 'rider_style.dart';

/// The Account tab: who is signed in, the dairy's two clock times, today's
/// numbers and Sign out (with a confirmation, because offline work is kept).
class RiderAccountTab extends StatelessWidget {
  final Profile profile;
  const RiderAccountTab({super.key, required this.profile});

  Future<void> _confirmLogout(BuildContext context) async {
    final auth = context.read<AuthBloc>();
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Anything saved offline stays on this phone and syncs later.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (sure == true) auth.add(LogoutPressed());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: titleBar('Account'),
      body: BlocBuilder<RiderCubit, RiderState>(
        builder: (context, state) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            enter(0, _details()),
            const SizedBox(height: 14),
            enter(1, _today(state)),
            const SizedBox(height: 14),
            enter(2, _clocks(state)),
            const SizedBox(height: 14),
            enter(
              3,
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: OutlinedButton.icon(
                    onPressed: () => _confirmLogout(context),
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Navy-tint avatar, name, phone and a "Rider" pill.
  Widget _details() => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [AppColors.navy, AppColors.navyDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              child: Text(
                profile.name.trim().isEmpty ? '?' : profile.name.trim()[0].toUpperCase(),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(profile.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.ink)),
                const SizedBox(height: 2),
                Text(profile.phone, style: RiderText.small.copyWith(color: AppColors.muted)),
                const SizedBox(height: 8),
                const Pill(icon: Icons.two_wheeler, text: 'Delivery rider', color: AppColors.navy, background: AppColors.navyLight),
              ]),
            ),
          ]),
        ),
      );

  Widget _today(RiderState state) => SectionCard(
        title: 'Today',
        child: TileGroup(children: [
          NavTile(icon: Icons.route_outlined, title: 'Stops on your route', trailingText: '${state.stops.length}'),
          NavTile(icon: Icons.check_circle_outline, title: 'Delivered', trailingText: '${state.deliveredCount}'),
          NavTile(icon: Icons.block, title: 'Not delivered', trailingText: '${state.notDeliveredCount}'),
          NavTile(icon: Icons.schedule, title: 'Still to do', trailingText: '${state.pendingCount}'),
        ]),
      );

  Widget _clocks(RiderState state) => SectionCard(
        title: 'Dairy times (IST)',
        child: TileGroup(children: [
          NavTile(icon: Icons.lock_clock, title: 'Delivery lockout', trailingText: state.lockoutClock),
          NavTile(icon: Icons.event_busy_outlined, title: 'Orders close', trailingText: state.cutoffClock),
          NavTile(icon: Icons.today_outlined, title: 'Today', trailingText: prettyDay(state.day)),
        ]),
      );
}
