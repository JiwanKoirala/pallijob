import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_environment.dart';
import 'firebase_options.dart';
import 'firebase_web_options.dart';
import 'screens/auth/session_startup_screen.dart';
import 'web_startup.dart';

const _selectedEnvironment = String.fromEnvironment('PALLIJOB_ENV');

class _ReleaseEnvironment {
  const _ReleaseEnvironment()
    : assert(
        !kReleaseMode ||
            _selectedEnvironment == 'staging' ||
            _selectedEnvironment == 'production',
        'Release builds require PALLIJOB_ENV=staging or production.',
      );
}

Future<void> main() async {
  markWebStartup('dart-start');
  const _ReleaseEnvironment();
  WidgetsFlutterBinding.ensureInitialized();

  if (const bool.fromEnvironment('PALLIJOB_USE_EMULATORS')) {
    if (!kIsWeb ||
        !kDebugMode ||
        !const {'localhost', '127.0.0.1', '::1'}.contains(Uri.base.host) ||
        _selectedEnvironment.isNotEmpty) {
      throw UnsupportedError(
        'Emulator mode is supported in debug web builds only.',
      );
    }
    await Firebase.initializeApp(
      name: '[DEFAULT]',
      // The Auth Emulator popup still requires an authDomain in the options.
      options: const FirebaseOptions(
        apiKey: 'ADemoProjectApiKey000000000000000000000',
        appId: '1:1:web:1',
        messagingSenderId: '1',
        projectId: 'demo-pallijob-dev',
        authDomain: 'demo-pallijob-dev.firebaseapp.com',
      ),
    );
    await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  } else {
    final environment = FirebaseEnvironment.parse(_selectedEnvironment);
    if (kIsWeb) {
      const options = _selectedEnvironment == 'staging'
          ? stagingWebOptions
          : productionWebOptions;
      environment.validateWeb(
        options,
        Uri.base,
        localDebug: kDebugMode && environment == FirebaseEnvironment.staging,
      );
      final app = await Firebase.initializeApp(options: options);
      environment.validateWeb(
        app.options,
        Uri.base,
        localDebug: kDebugMode && environment == FirebaseEnvironment.staging,
      );
    } else if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      environment.validateNativeFlavor(appFlavor);
      final app = await Firebase.initializeApp();
      environment.validateOptions(
        app.options,
        const String.fromEnvironment('PALLIJOB_FIREBASE_APP_ID'),
      );
    } else {
      if (environment != FirebaseEnvironment.production) {
        throw UnsupportedError('Staging is supported on Web, Android and iOS.');
      }
      final options = DefaultFirebaseOptions.currentPlatform;
      environment.validateOptions(options, options.appId);
      final app = await Firebase.initializeApp(options: options);
      environment.validateOptions(app.options, options.appId);
    }
  }

  markWebStartup('firebase-ready');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const SessionStartupScreen();
  }
}
