import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/profile.dart';
import '../auth/bloc/auth_bloc.dart';

/// Placeholder: replaced by the real rider app.
class RiderShell extends StatelessWidget {
  final Profile profile;
  const RiderShell({super.key, required this.profile});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Rider: ${profile.name}'), actions: [
          IconButton(onPressed: () => context.read<AuthBloc>().add(LogoutPressed()), icon: const Icon(Icons.logout)),
        ]),
        body: const Center(child: Text('Rider app coming up')),
      );
}
