import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../models/profile.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../cubit/rider_cubit.dart';
import '../cubit/rider_state.dart';
import 'rider_style.dart';
import 'route_view.dart';

/// The rider's one screen: top bar with name, date and logout, plus the route.
/// Also tells the cubit when the app comes back to the front (heartbeat, clock).
class RouteScreen extends StatefulWidget {
  final Profile profile;
  const RouteScreen({super.key, required this.profile});

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> with WidgetsBindingObserver {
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

  Future<void> _confirmLogout() async {
    final auth = context.read<AuthBloc>();
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Anything saved offline stays on this phone and syncs later.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Log out')),
        ],
      ),
    );
    if (sure == true) auth.add(LogoutPressed());
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RiderCubit, RiderState>(
      listenWhen: (a, b) => a.messageSeq != b.messageSeq,
      listener: (context, state) {
        if (state.message == null) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.message!, style: RiderText.body), duration: const Duration(seconds: 5)));
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 72,
          titleSpacing: 12,
          title: Row(children: [
            const LogoPlate(),
            const SizedBox(width: 12),
            Expanded(
              child: BlocBuilder<RiderCubit, RiderState>(
                buildWhen: (a, b) => a.day != b.day,
                builder: (context, state) => Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.profile.name, style: RiderText.title.copyWith(fontSize: 20), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(prettyDay(state.day), style: RiderText.tiny.copyWith(color: RiderColors.calm), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ),
          ]),
          actions: [
            // Performance chip lives in the top row so it costs no extra height.
            BlocBuilder<RiderCubit, RiderState>(
              buildWhen: (a, b) => a.finishedBeforeLockout != b.finishedBeforeLockout || a.finishedAt != b.finishedAt,
              builder: (context, state) => state.finishedBeforeLockout
                  ? Tooltip(
                      message: 'Route finished before lockout',
                      child: Pill(
                        icon: Icons.emoji_events,
                        text: prettyTime(state.finishedAt!).split(', ').last,
                        color: RiderColors.done,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            IconButton(
              onPressed: _confirmLogout,
              tooltip: 'Log out',
              iconSize: 28,
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: const RouteView(),
      ),
    );
  }
}
