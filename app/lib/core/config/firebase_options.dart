import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase app registered for icesi.edu.co.dreamjob in the dreamjob-ebe1e
/// project. These values identify the app; they are not secrets.
const FirebaseOptions? androidFirebaseOptions = null;

/// Push notifications only run on Android. Elsewhere, or if Firebase fails to
/// start, the app keeps the in-app notifications through Supabase Realtime.
Future<void> initFirebase() async {
  final options = androidFirebaseOptions;
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  if (options == null) return;
  try {
    await Firebase.initializeApp(options: options);
  } catch (error) {
    debugPrint('Firebase could not start: $error');
  }
}
