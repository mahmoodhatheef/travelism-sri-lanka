import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
// Generated on YOUR computer by `flutterfire configure` (README step 5).
// It contains your real Firebase project settings - never edit it by hand.
import 'firebase_options.dart';

/// App entry point. Only start-up work happens here; everything else is
/// organised in the folders under lib/.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const TravelismApp());
}
