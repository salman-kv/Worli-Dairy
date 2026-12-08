import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/brand.dart';
import 'core/theme.dart';
import 'features/admin/admin_shell.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/view/login_page.dart';
import 'features/consumer/consumer_shell.dart';
import 'features/rider/rider_shell.dart';
import 'firebase_options.dart';
import 'models/profile.dart';
import 'repositories/admin_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/customer_repository.dart';
import 'repositories/rider_repository.dart';
import 'repositories/route_repository.dart';
import 'services.dart';

/// The app uses the real Firebase project. Run with --dart-define=USE_EMULATOR=true
/// to use a local Firebase emulator instead (needs Java 21 to run the emulator).
const useEmulator = bool.fromEnvironment('USE_EMULATOR', defaultValue: false);
const emulatorHost = String.fromEnvironment('EMULATOR_HOST', defaultValue: 'localhost');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (useEmulator) {
    FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
  }
  // Keep a local copy so the rider app works offline. (On Android and iOS this
  // is already on; the web needs it switched on.)
  FirebaseFirestore.instance.settings = Settings(
    persistenceEnabled: !(kIsWeb && useEmulator), // the emulator and web cache clash during development
  );

  runApp(WorliDairyApp(services: AppServices.create()));
}

class WorliDairyApp extends StatelessWidget {
  final AppServices services;
  const WorliDairyApp({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: services.auth),
        RepositoryProvider<CatalogRepository>.value(value: services.catalog),
        RepositoryProvider<CustomerRepository>.value(value: services.customer),
        RepositoryProvider<RouteRepository>.value(value: services.routes),
        RepositoryProvider<RiderRepository>.value(value: services.rider),
        RepositoryProvider<AdminRepository>.value(value: services.admin),
      ],
      child: BlocProvider(
        create: (_) => AuthBloc(services.auth)..add(AppStarted()),
        child: BlocBuilder<AuthBloc, AuthState>(
          // Riders get a dark theme; everyone else gets the light one.
          buildWhen: (a, b) => a.runtimeType != b.runtimeType || (b is LoggedIn && a is LoggedIn && a.profile.role != b.profile.role),
          builder: (context, state) {
            final isRider = state is LoggedIn && state.profile.role == Role.rider;
            final isAdmin = state is LoggedIn && state.profile.role == Role.admin;
            return MaterialApp(
              title: 'Worli Dairy',
              debugShowCheckedModeBanner: false,
              theme: isRider ? AppTheme.riderDark() : AppTheme.light(),
              // Consumers and the admin panel sit on the watercolour farm picture
              // (washed out for the admin tables); riders get plain dark navy.
              builder: (context, child) => isRider ? child! : AppBackground(scrim: isAdmin ? 0.62 : 0, child: child!),
              home: _home(state),
            );
          },
        ),
      ),
    );
  }

  Widget _home(AuthState state) {
    if (state is LoggedIn) {
      switch (state.profile.role) {
        case Role.consumer:
          return ConsumerShell(profile: state.profile);
        case Role.rider:
          return RiderShell(profile: state.profile);
        case Role.admin:
          return AdminShell(profile: state.profile);
      }
    }
    if (state is AuthChecking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const LoginPage();
  }
}
