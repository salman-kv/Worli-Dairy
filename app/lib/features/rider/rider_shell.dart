import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/motion.dart';
import '../../models/profile.dart';
import '../../repositories/catalog_repository.dart';
import '../../repositories/rider_repository.dart';
import '../../repositories/route_repository.dart';
import 'cubit/rider_cubit.dart';
import 'cubit/rider_state.dart';
import 'view/rider_account_tab.dart';
import 'view/rider_style.dart';
import 'view/route_map_tab.dart';
import 'view/route_tab.dart';
import 'view/tomorrow_tab.dart';

/// The rider app: four tabs (Route, Map, Tomorrow, Account) sharing one Cubit
/// that watches today's and tomorrow's stops. Built like the consumer shell.
class RiderShell extends StatelessWidget {
  final Profile profile;
  const RiderShell({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RiderCubit(
        routes: context.read<RouteRepository>(),
        catalog: context.read<CatalogRepository>(),
        rider: context.read<RiderRepository>(),
        profile: profile,
      ),
      child: _RiderTabs(profile: profile),
    );
  }
}

class _RiderTabs extends StatefulWidget {
  final Profile profile;
  const _RiderTabs({required this.profile});

  @override
  State<_RiderTabs> createState() => _RiderTabsState();
}

/// Also tells the cubit when the app comes back to the front (heartbeat, clock).
class _RiderTabsState extends State<_RiderTabs> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) context.read<RiderCubit>().onResume();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RiderCubit, RiderState>(
      listenWhen: (a, b) => a.messageSeq != b.messageSeq,
      listener: (context, state) {
        if (state.message == null) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.message!, style: RiderText.body.copyWith(color: Colors.white)), duration: const Duration(seconds: 5)));
      },
      child: Scaffold(
        body: FadeIndexedStack(
          index: _tab,
          children: [
            RouteTab(name: widget.profile.name, onOpenAccount: () => setState(() => _tab = 3)),
            const RouteMapTab(),
            const TomorrowTab(),
            RiderAccountTab(profile: widget.profile),
          ],
        ),
        bottomNavigationBar: BlocBuilder<RiderCubit, RiderState>(
          buildWhen: (a, b) => a.pendingCount != b.pendingCount || a.windowOpen != b.windowOpen,
          builder: (context, state) => NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                icon: Badge(isLabelVisible: state.pendingCount > 0 && state.windowOpen, label: Text('${state.pendingCount}'), child: const Icon(Icons.route_outlined)),
                selectedIcon: Badge(isLabelVisible: state.pendingCount > 0 && state.windowOpen, label: Text('${state.pendingCount}'), child: const Icon(Icons.route)),
                label: 'Route',
              ),
              const NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Map'),
              const NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event), label: 'Tomorrow'),
              const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
            ],
          ),
        ),
      ),
    );
  }
}
