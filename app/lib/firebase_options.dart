import 'package:firebase_core/firebase_core.dart';

/// Firebase settings.
///
/// Right now these are placeholder values for the local Firebase emulator
/// (project id "demo-worli"), which needs no account. To use a real project,
/// run `flutterfire configure`, which replaces this file, and start the app
/// with --dart-define=USE_EMULATOR=false.
class DefaultFirebaseOptions {
  static const FirebaseOptions currentPlatform = FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'demo-worli',
    authDomain: 'demo-worli.firebaseapp.com',
    storageBucket: 'demo-worli.appspot.com',
  );
}
