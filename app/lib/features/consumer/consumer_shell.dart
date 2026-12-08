import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/profile.dart';
import '../auth/bloc/auth_bloc.dart';

/// Placeholder: replaced by the real consumer app.
class ConsumerShell extends StatelessWidget {
  final Profile profile;
  const ConsumerShell({super.key, required this.profile});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Consumer: ${profile.name}'), actions: [
          IconButton(onPressed: () => context.read<AuthBloc>().add(LogoutPressed()), icon: const Icon(Icons.logout)),
        ]),
        body: const Center(child: Text('Consumer app coming up')),
      );
}
