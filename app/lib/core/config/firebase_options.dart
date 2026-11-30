import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase app registered for icesi.edu.co.dreamjob in the dreamjob-ebe1e
/// project. These values identify the app; they are not secrets.
const FirebaseOptions androidFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyCu0wMv-BN8a9HJVo6MV-SJCfYAML8EAAs',
  appId: '1:11690782621:android:d18376a651f37c3fe4c974',
  messagingSenderId: '11690782621',
  projectId: 'dreamjob-ebe1e',
  storageBucket: 'dreamjob-ebe1e.firebasestorage.app',
);

/// Push notifications only run on Android. Elsewhere, or if Firebase fails to
/// start, the app keeps the in-app notifications through Supabase Realtime.
Future<void> initFirebase() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await Firebase.initializeApp(options: androidFirebaseOptions);
  } catch (error) {
    debugPrint('Firebase could not start: $error');
  }
}
