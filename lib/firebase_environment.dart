import 'package:firebase_core/firebase_core.dart';

import 'firebase_web_options.dart';

enum FirebaseEnvironment {
  staging('pallijob-staging-34849', {
    'https://pallijob-staging-34849.web.app',
    'https://pallijob-staging-34849.firebaseapp.com',
  }),
  production('pallijob-1', {
    'https://pallijob-1.web.app',
    'https://pallijob-1.firebaseapp.com',
  });

  const FirebaseEnvironment(this.projectId, this.webOrigins);

  final String projectId;
  final Set<String> webOrigins;

  static FirebaseEnvironment parse(String value) => switch (value) {
    'staging' => staging,
    'production' => production,
    _ => throw StateError('Select PALLIJOB_ENV=staging or production.'),
  };

  FirebaseOptions get webOptions => switch (this) {
    staging => stagingWebOptions,
    production => productionWebOptions,
  };

  void validateOptions(FirebaseOptions options, String expectedAppId) {
    if (options.projectId != projectId ||
        expectedAppId.isEmpty ||
        options.appId != expectedAppId) {
      throw StateError(
        'Firebase configuration does not match the selected environment.',
      );
    }
  }

  void validateWeb(
    FirebaseOptions options,
    Uri location, {
    bool localDebug = false,
  }) {
    validateOptions(options, switch (this) {
      staging => '1:695219476600:web:3342cef36ad81cabd7f58d',
      production => '1:118451575526:web:31b4f4b2fcf98fba78b927',
    });
    if (options.authDomain != '$projectId.firebaseapp.com') {
      throw StateError(
        'Firebase Auth domain does not match the selected environment.',
      );
    }
    final loopback =
        location.scheme == 'http' &&
        const {'localhost', '127.0.0.1', '::1'}.contains(location.host);
    if (!webOrigins.contains(location.origin) && !(localDebug && loopback)) {
      throw StateError(
        'This origin is not approved for the selected environment.',
      );
    }
  }

  void validateNativeFlavor(String? flavor) {
    if (flavor != name) {
      throw StateError('The native build flavor does not match PALLIJOB_ENV.');
    }
  }
}
