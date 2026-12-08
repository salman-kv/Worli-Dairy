import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/profile.dart';
import '../../../repositories/auth_repository.dart';

// ---- events: things the user does ----
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AppStarted extends AuthEvent {}

class LoginSubmitted extends AuthEvent {
  final String phone;
  final String otp;
  const LoginSubmitted(this.phone, this.otp);
  @override
  List<Object?> get props => [phone, otp];
}

class LogoutPressed extends AuthEvent {}

// ---- states: what the screen shows ----
abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthChecking extends AuthState {}

class LoggedOut extends AuthState {
  final String? error;
  const LoggedOut([this.error]);
  @override
  List<Object?> get props => [error];
}

class LoggingIn extends AuthState {}

class LoggedIn extends AuthState {
  final Profile profile;
  const LoggedIn(this.profile);
  @override
  List<Object?> get props => [profile.phone, profile.role];
}

/// Controller for sign in. Decides which role's screens to show.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository repo;

  AuthBloc(this.repo) : super(AuthChecking()) {
    on<AppStarted>((event, emit) async {
      try {
        final profile = await repo.restore();
        emit(profile == null ? const LoggedOut() : LoggedIn(profile));
      } catch (_) {
        emit(const LoggedOut());
      }
    });

    on<LoginSubmitted>((event, emit) async {
      emit(LoggingIn());
      try {
        emit(LoggedIn(await repo.signIn(event.phone, event.otp)));
      } on LoginException catch (e) {
        emit(LoggedOut(e.message));
      } catch (e) {
        emit(LoggedOut('Could not sign in. Check your connection and try again.'));
      }
    });

    on<LogoutPressed>((event, emit) async {
      await repo.signOut();
      emit(const LoggedOut());
    });
  }
}
