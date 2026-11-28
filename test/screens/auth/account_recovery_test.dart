import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/screens/auth/account_recovery.dart';

Future<void> _open(
  WidgetTester tester, {
  Future<void> Function(String)? reset,
  Future<void> Function(String, String)? correct,
}) => tester.pumpWidget(
  MaterialApp(
    home: AccountRecoveryDialog(
      strings: const RoleAwareStrings(isEmployer: false),
      correctEmail: correct != null,
      initialEmail: '',
      reset: reset ?? (_) async {},
      correct: correct ?? (_, _) async {},
    ),
  ),
);

void main() {
  final send = find.text('Send link');

  testWidgets('validates reset addresses and prevents concurrent submissions', (
    tester,
  ) async {
    final pending = Completer<void>();
    final requests = <String>[];
    await _open(
      tester,
      reset: (email) {
        requests.add(email);
        return pending.future;
      },
    );
    final email = find.byType(TextFormField);
    await tester.enterText(email, 'invalid');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.enterText(email, ' synthetic@example.test ');
    await tester.tap(send);
    await tester.pump();
    final sending = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(sending.onPressed, isNull);
    expect(requests, ['synthetic@example.test']);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('If the account is eligible'), findsOneWidget);
    expect(send, findsNothing);
  });

  for (final (code, message) in [
    ('user-not-found', 'If the account is eligible'),
    ('user-disabled', 'If the account is eligible'),
    ('network-request-failed', 'Check your connection'),
    ('too-many-requests', 'Too many requests'),
    ('operation-not-allowed', 'Could not send the request'),
  ]) {
    testWidgets('reset responds safely to $code', (tester) async {
      await _open(
        tester,
        reset: (_) async {
          throw FirebaseAuthException(code: code);
        },
      );
      await tester.enterText(
        find.byType(TextFormField),
        'synthetic@example.test',
      );
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.textContaining(message), findsOneWidget);
    });
  }

  testWidgets(
    'email correction requires the current password and waits for the new address link',
    (tester) async {
      final calls = <String>[];
      await _open(
        tester,
        correct: (email, password) async {
          expect(password, isNotEmpty);
          calls.add(email);
        },
      );
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'corrected@example.test');
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(find.text('Enter your current password.'), findsOneWidget);
      // A dynamically generated value exercises the local form only.
      await tester.enterText(fields.last, Object().hashCode.toString());
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(calls, ['corrected@example.test']);
      expect(
        find.textContaining('Open the link sent to your new email'),
        findsOneWidget,
      );
    },
  );
}
