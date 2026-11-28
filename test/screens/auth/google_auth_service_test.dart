import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/auth/google_auth_service.dart';

void main() {
  test('link reauthenticates and keeps the existing Firebase UID', () async {
    var uid = 'original-firebase-uid';
    final events = <String>[];

    final linked = await linkGoogleProviderToExistingUid(
      expectedUid: uid,
      currentUid: () => uid,
      reauthenticate: () async => events.add('reauthenticated'),
      link: () async {
        events.add('google-linked');
        return true;
      },
    );

    expect(linked, isTrue);
    expect(uid, 'original-firebase-uid');
    expect(events, ['reauthenticated', 'google-linked']);
  });

  test('does not link when reauthentication changes the active UID', () async {
    var uid = 'original-firebase-uid';
    var linkCalls = 0;

    await expectLater(
      linkGoogleProviderToExistingUid(
        expectedUid: uid,
        currentUid: () => uid,
        reauthenticate: () async => uid = 'different-firebase-uid',
        link: () async {
          linkCalls++;
          return true;
        },
      ),
      throwsA(isA<FormatException>()),
    );
    expect(linkCalls, 0);
  });

  test('does not accept a provider link that changes the active UID', () async {
    var uid = 'original-firebase-uid';

    await expectLater(
      linkGoogleProviderToExistingUid(
        expectedUid: uid,
        currentUid: () => uid,
        reauthenticate: () async {},
        link: () async {
          uid = 'different-firebase-uid';
          return true;
        },
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('credential collisions propagate without account merging', () async {
    final collision = FirebaseAuthException(code: 'credential-already-in-use');
    var uid = 'original-firebase-uid';

    await expectLater(
      linkGoogleProviderToExistingUid(
        expectedUid: uid,
        currentUid: () => uid,
        reauthenticate: () async {},
        link: () => Future<bool>.error(collision),
      ),
      throwsA(same(collision)),
    );
    expect(uid, 'original-firebase-uid');
  });

  test(
    'cancelled provider selection leaves the current UID linked nowhere',
    () async {
      var uid = 'original-firebase-uid';
      final linked = await linkGoogleProviderToExistingUid(
        expectedUid: uid,
        currentUid: () => uid,
        reauthenticate: () async {},
        link: () async => false,
      );

      expect(linked, isFalse);
      expect(uid, 'original-firebase-uid');
    },
  );
}
