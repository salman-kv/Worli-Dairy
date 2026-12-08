import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/profile.dart';
import '../../repositories/catalog_repository.dart';
import '../../repositories/rider_repository.dart';
import '../../repositories/route_repository.dart';
import 'cubit/rider_cubit.dart';
import 'view/route_screen.dart';

/// Entry point of the rider role: creates the controller and shows the route.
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
      child: RouteScreen(profile: profile),
    );
  }
}
