import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/firebase_environment.dart';

void main() {
  test('build environment selection is explicit', () {
    for (final value in ['', 'dev', 'Production']) {
      expect(() => FirebaseEnvironment.parse(value), throwsStateError);
    }
    for (final environment in FirebaseEnvironment.values) {
      expect(FirebaseEnvironment.parse(environment.name), environment);
      expect(
        () => environment.validateNativeFlavor(environment.name),
        returnsNormally,
      );
      expect(() => environment.validateNativeFlavor(null), throwsStateError);
    }
  });

  for (final environment in FirebaseEnvironment.values) {
    final otherEnvironment = FirebaseEnvironment.values.singleWhere(
      (value) => value != environment,
    );

    test(
      '${environment.name} rejects cross-environment Firebase configuration',
      () {
        final options = environment.webOptions;
        final origin = Uri.parse(environment.webOrigins.first);
        final foreignOrigin = Uri.parse(otherEnvironment.webOrigins.first);
        environment.validateWeb(options, origin);
        expect(
          () => environment.validateWeb(options, foreignOrigin),
          throwsStateError,
        );
        expect(
          () => environment.validateWeb(otherEnvironment.webOptions, origin),
          throwsStateError,
        );
        expect(
          () => environment.validateNativeFlavor(otherEnvironment.name),
          throwsStateError,
        );
        expect(
          () => environment.validateOptions(options, ''),
          throwsStateError,
        );

        FirebaseOptions webOptions({String? appId, String? authDomain}) =>
            FirebaseOptions(
              apiKey: options.apiKey,
              appId: appId ?? options.appId,
              messagingSenderId: options.messagingSenderId,
              projectId: options.projectId,
              authDomain: authDomain ?? options.authDomain,
            );
        expect(
          () => environment.validateWeb(webOptions(appId: 'wrong'), origin),
          throwsStateError,
        );
        expect(
          () => environment.validateWeb(
            webOptions(authDomain: otherEnvironment.webOptions.authDomain),
            origin,
          ),
          throwsStateError,
        );
        expect(
          () => environment.validateWeb(
            options,
            Uri.parse('http://localhost:7357'),
          ),
          throwsStateError,
        );
      },
    );
  }
}
