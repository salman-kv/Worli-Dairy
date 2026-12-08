import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/profile.dart';
import '../auth/bloc/auth_bloc.dart';

/// Placeholder: replaced by the real admin panel.
class AdminShell extends StatelessWidget {
  final Profile profile;
  const AdminShell({super.key, required this.profile});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Admin: ${profile.name}'), actions: [
          IconButton(onPressed: () => context.read<AuthBloc>().add(LogoutPressed()), icon: const Icon(Icons.logout)),
        ]),
        body: const Center(child: Text('Admin panel coming up')),
      );
}
