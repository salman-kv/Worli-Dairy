import 'package:firebase_auth/firebase_auth.dart';

import '../core/ist_time.dart';
import '../models/profile.dart';
import 'db.dart';

class LoginException implements Exception {
  final String message;
  LoginException(this.message);
  @override
  String toString() => message;
}

/// Phone + OTP sign in. The OTP is a fixed mock (see README).
///
/// Behind the scenes the phone number becomes a Firebase email/password
/// account ("9000000001@worli.app"), so every person gets a stable user id
/// and Firestore rules can look up their role from the phone number.
class AuthRepository {
  static const mockOtp = '123456';
  static const _password = 'worli-mock-otp';

  final FirebaseAuth auth;
  final Db db;
  AuthRepository(this.auth, this.db);

  static String _email(String phone) => '$phone@worli.app';

  /// Phone of whoever is signed in, or null.
  String? get currentPhone => auth.currentUser?.email?.split('@').first;

  Future<Profile> signIn(String phone, String otp) async {
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      throw LoginException('Enter a valid 10 digit mobile number');
    }
    if (otp != mockOtp) throw LoginException('Wrong OTP');

    try {
      await auth.signInWithEmailAndPassword(email: _email(phone), password: _password);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'invalid-login-credentials') {
        await auth.createUserWithEmailAndPassword(email: _email(phone), password: _password);
      } else {
        throw LoginException(e.message ?? 'Could not sign in');
      }
    }

    final ref = db.users.doc(phone);
    var snap = await ref.get();
    if (!snap.exists) {
      // First time: a brand new customer with no subscription.
      final profile = Profile(
        phone: phone,
        name: 'New customer',
        role: Role.consumer,
        joinedOn: IstTime.todayId(DateTime.now()),
      );
      await ref.set(profile.toMap());
      snap = await ref.get();
    }
    return Profile.fromMap(phone, snap.data()!);
  }

  /// Restores the session on app start.
  Future<Profile?> restore() async {
    final phone = currentPhone;
    if (phone == null) return null;
    final snap = await db.users.doc(phone).get();
    return snap.exists ? Profile.fromMap(phone, snap.data()!) : null;
  }

  Stream<Profile> watchProfile(String phone) =>
      db.users.doc(phone).snapshots().where((s) => s.exists).map((s) => Profile.fromMap(phone, s.data()!));

  Future<void> signOut() => auth.signOut();

  Future<void> updateDetails(String phone, {String? name, String? address, double? lat, double? lng, String? instructions}) {
    return db.users.doc(phone).update({
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (instructions != null) 'instructions': instructions,
    });
  }
}
