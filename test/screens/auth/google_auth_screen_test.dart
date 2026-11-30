import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/auth/auth_screen.dart';
import 'package:pallijob/screens/auth/google_auth_service.dart';

void main() {
  testWidgets('a stalled profile save times out and preserves the name', (
    tester,
  ) async {
    final pending = Completer<void>();
    final service = FakeGoogleAuthService(
      identity: const GoogleAuthIdentity(uid: 'new', displayName: 'New User'),
      saveCompleter: pending,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          role: 'Student',
          googleAuth: service,
          currentUserUid: () => 'new',
          currentUserEmail: () => 'new@example.test',
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-role-Student')));
    await tester.pumpAndSettle();
    final save = find.text('Save profile');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.tap(save);
    await tester.pump();
    expect(service.createdProfiles, hasLength(1));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 16));
    await tester.pump();
    expect(find.textContaining('Check your connection'), findsOneWidget);
    expect(find.text('New User'), findsOneWidget);
    expect(save, findsOneWidget);
  });

  testWidgets('a wrapped Web transaction error allows retry', (tester) async {
    final service = FakeGoogleAuthService(
      identity: const GoogleAuthIdentity(uid: 'new', displayName: 'New User'),
      failFirstSave: true,
    );
    final completed = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          role: 'Student',
          googleAuth: service,
          currentUserUid: () => 'new',
          currentUserEmail: () => 'new@example.test',
          isAuthenticatedUid: (uid) => uid == 'new',
          onCompleteProfile: (_, role, _) => completed.add(role),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-role-Student')));
    await tester.pumpAndSettle();
    final save = find.text('Save profile');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Could not save your profile'), findsOneWidget);
    expect(find.text('New User'), findsOneWidget);
    expect(completed, isEmpty);

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(service.createdProfiles, hasLength(1));
    expect(completed, ['student']);
  });

  testWidgets('Google first-user onboarding requires an explicit role', (
    tester,
  ) async {
    final service = FakeGoogleAuthService(
      identity: const GoogleAuthIdentity(
        uid: 'google-new-student',
        email: 'student@example.test',
        displayName: 'Kim Student',
      ),
    );
    final authenticated = <(String, String)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          role: 'Student',
          startWithLogin: true,
          googleAuth: service,
          currentUserUid: () => service.identity!.uid,
          currentUserEmail: () => service.identity!.email,
          isAuthenticatedUid: (uid) => uid == service.identity?.uid,
          onAuthenticated: (uid, role) => authenticated.add((uid, role)),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pumpAndSettle();

    expect(service.profileReads, 1);
    expect(find.text('Choose your account type'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-role-Student')), findsOneWidget);
    expect(find.text('Kim Student'), findsNothing);
    expect(find.text('Full name'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('profile-role-Student')));
    await tester.pumpAndSettle();
    expect(find.text('Kim Student'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      'Kim Student',
    );
    expect(find.text('Business name'), findsNothing);

    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(service.createdProfiles, hasLength(1));
    expect(service.createdProfiles.single.role, 'student');
    expect(service.createdProfiles.single.uid, 'google-new-student');
    expect(service.createdProfiles.single.email, 'student@example.test');
    expect(authenticated, [('google-new-student', 'student')]);
  });

  testWidgets('Google employer onboarding collects business details', (
    tester,
  ) async {
    final service = FakeGoogleAuthService(
      identity: const GoogleAuthIdentity(
        uid: 'google-new-employer',
        email: 'employer@example.test',
        displayName: 'Lee Employer',
      ),
    );
    final authenticated = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          role: 'Employer',
          googleAuth: service,
          currentUserUid: () => service.identity!.uid,
          currentUserEmail: () => service.identity!.email,
          isAuthenticatedUid: (uid) => uid == service.identity?.uid,
          onAuthenticated: (_, role) => authenticated.add(role),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-role-Employer')));
    await tester.pumpAndSettle();
    expect(find.text('Lee Employer'), findsOneWidget);
    expect(find.text('회사명'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Palli Cafe');
    await tester.ensureVisible(find.text('프로필 저장'));
    await tester.tap(find.text('프로필 저장'));
    await tester.pumpAndSettle();

    expect(service.createdProfiles.single.role, 'employer');
    expect(service.createdProfiles.single.businessName, 'Palli Cafe');
    expect(authenticated, ['employer']);
  });

  for (final role in ['student', 'employer']) {
    testWidgets('Google login preserves the existing $role role', (
      tester,
    ) async {
      final service = FakeGoogleAuthService(
        identity: const GoogleAuthIdentity(
          uid: 'existing-google-user',
          email: 'existing@example.test',
        ),
        profile: GoogleLinkedProfile(
          role: role,
          fullName: 'Existing User',
          businessName: 'Existing Business',
        ),
      );
      final authenticated = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(
            role: role == 'student' ? 'Employer' : 'Student',
            startWithLogin: true,
            googleAuth: service,
            isAuthenticatedUid: (uid) => uid == service.identity?.uid,
            onAuthenticated: (_, savedRole) => authenticated.add(savedRole),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('continue-with-google')));
      await tester.pumpAndSettle();

      expect(authenticated, [role]);
      expect(service.createdProfiles, isEmpty);
    });
  }

  testWidgets('Google legacy employer only enters the missing business name', (
    tester,
  ) async {
    final service = FakeGoogleAuthService(
      identity: const GoogleAuthIdentity(
        uid: 'legacy',
        displayName: 'Google User',
      ),
      profile: const GoogleLinkedProfile(
        role: 'employer',
        fullName: 'Saved User',
      ),
    );
    final completed = <(String, String)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          role: 'Student',
          startWithLogin: true,
          googleAuth: service,
          currentUserUid: () => 'legacy',
          currentUserEmail: () => 'legacy@example.test',
          isAuthenticatedUid: (uid) => uid == 'legacy',
          onCompleteProfile: (uid, role, _) => completed.add((uid, role)),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-role-Student')), findsNothing);
    expect(find.byType(TextFormField), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Palli Cafe');
    await tester.ensureVisible(find.text('프로필 저장'));
    await tester.tap(find.text('프로필 저장'));
    await tester.pumpAndSettle();
    expect(service.createdProfiles.single.businessName, 'Palli Cafe');
    expect(completed, [('legacy', 'employer')]);
  });

  testWidgets('Google picker cancellation returns to the auth form quietly', (
    tester,
  ) async {
    final service = FakeGoogleAuthService(cancel: true);
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(role: 'Student', googleAuth: service),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pumpAndSettle();
    expect(find.text('Create your student account'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(service.profileReads, 0);
  });

  testWidgets('Google authentication errors show safe collision guidance', (
    tester,
  ) async {
    final service = FakeGoogleAuthService(
      failure: FirebaseAuthException(
        code: 'account-exists-with-different-credential',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(role: 'Student', googleAuth: service),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sign in with that method'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Google button disables duplicate authentication requests', (
    tester,
  ) async {
    final pending = Completer<GoogleAuthIdentity?>();
    final service = FakeGoogleAuthService(signInCompleter: pending);
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(role: 'Student', googleAuth: service),
      ),
    );
    final button = find.byKey(const ValueKey('continue-with-google'));
    await tester.tap(button);
    await tester.pump();
    expect(service.signInCalls, 1);
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(service.signInCalls, 1);
  });
}

class FakeGoogleAuthService implements GoogleAuthService {
  FakeGoogleAuthService({
    this.identity,
    this.profile,
    this.cancel = false,
    this.failure,
    this.signInCompleter,
    this.saveCompleter,
    this.failFirstSave = false,
  });

  final GoogleAuthIdentity? identity;
  final GoogleLinkedProfile? profile;
  final bool cancel;
  final FirebaseAuthException? failure;
  final Completer<GoogleAuthIdentity?>? signInCompleter;
  final Completer<void>? saveCompleter;
  final bool failFirstSave;
  int _saveAttempts = 0;
  final createdProfiles = <CreatedGoogleProfile>[];
  int signInCalls = 0;
  int profileReads = 0;

  @override
  Future<GoogleAuthIdentity?> signIn() {
    signInCalls++;
    if (failure != null) return Future.error(failure!);
    if (signInCompleter != null) return signInCompleter!.future;
    return Future.value(cancel ? null : identity);
  }

  @override
  Future<GoogleLinkedProfile?> loadProfile(String uid) async {
    profileReads++;
    return profile;
  }

  @override
  Future<void> createProfile({
    required String uid,
    required String role,
    required String fullName,
    required String? email,
    required String? businessName,
  }) async {
    if (_saveAttempts++ == 0 && failFirstSave) {
      throw StateError('Web transaction failed');
    }
    createdProfiles.add(
      CreatedGoogleProfile(
        uid: uid,
        role: role,
        fullName: fullName,
        email: email,
        businessName: businessName,
      ),
    );
    await saveCompleter?.future;
  }

  @override
  Future<String> completeExistingProfile({
    required String uid,
    required String role,
    required String fullName,
    required String? businessName,
  }) async {
    createdProfiles.add(
      CreatedGoogleProfile(
        uid: uid,
        role: role,
        fullName: fullName,
        email: null,
        businessName: businessName,
      ),
    );
    return profile?.fullName ?? fullName;
  }

  @override
  Future<bool> linkCurrentUser({required String password}) async => true;

  @override
  bool isLinked(User user) => false;
}

class CreatedGoogleProfile {
  const CreatedGoogleProfile({
    required this.uid,
    required this.role,
    required this.fullName,
    required this.email,
    required this.businessName,
  });

  final String uid;
  final String role;
  final String fullName;
  final String? email;
  final String? businessName;
}
