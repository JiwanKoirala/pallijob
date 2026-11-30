import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/auth/auth_screen.dart';
import 'package:pallijob/screens/auth/email_verification_screen.dart';
import 'package:pallijob/screens/auth/session_startup_screen.dart';
import 'package:pallijob/screens/auth/welcome_screen.dart';
import 'package:pallijob/screens/employer/employer_dashboard_screen.dart';
import 'package:pallijob/screens/student/student_dashboard_screen.dart';

void main() {
  testWidgets('a token event received during a claim check is applied', (
    tester,
  ) async {
    final auth = StreamController<String?>();
    addTearDown(auth.close);
    final firstClaim = Completer<VerificationClaim>();
    var reads = 0;
    await tester.pumpWidget(
      _session(
        authChanges: () async => auth.stream,
        loadRole: (_) async => SessionDestination.employer,
        emailClaim: (_, _) async =>
            ++reads == 1 ? firstClaim.future : (verified: false, email: null),
      ),
    );
    auth.add('same-account');
    await tester.pump();
    auth.add('same-account');
    await tester.pump();
    firstClaim.complete((verified: true, email: null));
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(find.byType(EmailVerificationScreen), findsOneWidget);
    expect(find.byType(EmployerDashboardScreen), findsNothing);
  });

  testWidgets(
    'same-account token events close and reopen protected navigation',
    (tester) async {
      final auth = StreamController<String?>();
      addTearDown(auth.close);
      var verified = true;
      final synchronized = <(String, String)>[];
      var email = 'original@example.test';
      await tester.pumpWidget(
        _session(
          authChanges: () async => auth.stream,
          loadRole: (_) async => SessionDestination.employer,
          emailClaim: (_, refresh) async {
            expect(refresh, isFalse);
            return (verified: verified, email: email);
          },
          syncProfileEmail: (uid, value) async =>
              synchronized.add((uid, value)),
        ),
      );
      auth.add('same-account');
      await tester.pumpAndSettle();
      expect(find.byType(EmployerDashboardScreen), findsOneWidget);
      verified = false;
      auth.add('same-account');
      await tester.pumpAndSettle();
      expect(find.byType(EmployerDashboardScreen), findsNothing);
      expect(find.byType(EmailVerificationScreen), findsOneWidget);
      verified = true;
      email = 'corrected@example.test';
      auth.add('same-account');
      await tester.pumpAndSettle();
      expect(find.byType(EmployerDashboardScreen), findsOneWidget);
      expect(synchronized, [
        ('same-account', 'original@example.test'),
        ('same-account', 'corrected@example.test'),
      ]);
    },
  );

  testWidgets(
    'resume refresh failure closes protected routes until retry succeeds',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      var fail = true;
      var forcedChecks = 0;
      await tester.pumpWidget(
        _session(
          authChanges: () async => Stream.value('existing-employer'),
          loadRole: (_) async => SessionDestination.employer,
          emailClaim: (_, refresh) async {
            if (refresh) {
              forcedChecks++;
              if (fail) throw TimeoutException('Synthetic refresh failure');
            }
            return (verified: true, email: null);
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmployerDashboardScreen), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byType(EmployerDashboardScreen), findsNothing);
      expect(find.text('Retry verification / 다시 시도'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Retry verification / 다시 시도'));
      await tester.pumpAndSettle();
      expect(find.byType(EmployerDashboardScreen), findsOneWidget);
      expect(forcedChecks, 2);
    },
  );

  testWidgets(
    'an unverified restored account stays off the dashboard and can sign out',
    (tester) async {
      final auth = StreamController<String?>();
      addTearDown(auth.close);
      String? signedOutUid;
      await tester.pumpWidget(
        _session(
          authChanges: () async => auth.stream,
          loadRole: (_) async => SessionDestination.employer,
          emailClaim: (_, _) async => (verified: false, email: null),
          signOut: (uid) async {
            signedOutUid = uid;
            auth.add(null);
          },
        ),
      );
      auth.add('unverified-test');
      await tester.pumpAndSettle();
      expect(find.byType(EmailVerificationScreen), findsOneWidget);
      expect(find.byType(EmployerDashboardScreen), findsNothing);
      await tester.tap(find.text('Sign out / 로그아웃'));
      await tester.pumpAndSettle();
      expect(signedOutUid, 'unverified-test');
      expect(find.byType(EmailVerificationScreen), findsNothing);
      expect(find.byType(WelcomeScreen), findsOneWidget);
    },
  );

  testWidgets('verification screen checks status and rate limits resend', (
    tester,
  ) async {
    var resendCount = 0;
    var checkCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: EmailVerificationScreen(
          resend: () async {
            resendCount++;
          },
          check: () async => ++checkCount > 1,
          signOut: () async {},
        ),
      ),
    );
    final resend = find.text('Resend email / 이메일 다시 보내기');
    await tester.tap(resend);
    await tester.pumpAndSettle();
    expect(resendCount, 1);
    expect(resend, findsNothing);
    final check = find.text('Check verification / 인증 확인');
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(find.textContaining('still pending'), findsOneWidget);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(find.textContaining('still pending'), findsNothing);
    await tester.pump(const Duration(seconds: 60));
    expect(resend, findsOneWidget);
    await tester.tap(resend);
    await tester.pumpAndSettle();
    expect(resendCount, 2);
  });

  testWidgets(
    'waits for session and role before showing the employer dashboard',
    (tester) async {
      final auth = StreamController<String?>();
      addTearDown(auth.close);
      final destination = Completer<SessionDestination?>();
      await tester.pumpWidget(
        _session(
          authChanges: () async => auth.stream,
          loadRole: (uid) {
            expect(uid, 'employer-1');
            return destination.future;
          },
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
      auth.add('employer-1');
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);

      destination.complete(SessionDestination.employer);
      await tester.pumpAndSettle();
      expect(find.byType(EmployerDashboardScreen), findsOneWidget);
    },
  );

  testWidgets('restores a student and closes the dashboard on invalidation', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      _session(
        authChanges: () async => Stream.value('student-1'),
        loadRole: (_) async => SessionDestination.student,
        validateSession: (uid) async {
          expect(uid, 'student-1');
          return false;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StudentDashboardScreen), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(StudentDashboardScreen), findsNothing);
  });

  for (final entry in [
    ({'role': 'student', 'fullName': '\u0085\u3000'}, 'Student'),
    (
      {'role': 'employer', 'fullName': 'Employer', 'businessName': 42},
      'Employer',
    ),
  ]) {
    testWidgets(
      'legacy ${entry.$2} cannot skip repair by restarting or opening a URL',
      (tester) async {
        const uid = 'legacy-user';
        final profile = Map<String, Object>.of(entry.$1);
        Widget app() => _session(
          authChanges: () async => Stream.value(uid),
          loadRole: (loadedUid) async {
            expect(loadedUid, uid);
            return sessionDestinationForProfile(profile);
          },
        );

        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        expect(find.byType(AuthScreen), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());

        final dispatcher = tester.binding.platformDispatcher;
        dispatcher.defaultRouteNameTestValue = '/dashboard';
        addTearDown(dispatcher.clearDefaultRouteNameTestValue);
        await tester.pumpWidget(app());
        expect(
          tester.takeException(),
          contains('Could not navigate to initial route'),
        );
        dispatcher.clearDefaultRouteNameTestValue();
        await tester.pumpAndSettle();

        final form = tester.widget<AuthScreen>(find.byType(AuthScreen));
        expect(form.role, entry.$2);
        expect(form.profileSetupUid, uid);
        expect(form.profileRoleLocked, isTrue);
        expect(
          find.byKey(const ValueKey('profile-role-student')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('profile-role-employer')),
          findsNothing,
        );
        expect(find.byType(StudentDashboardScreen), findsNothing);
        expect(find.byType(EmployerDashboardScreen), findsNothing);

        // Model the server profile after a successful repair write.
        profile['fullName'] = 'Legacy User';
        if (entry.$2 == 'Employer') profile['businessName'] = 'Legacy Business';
        form.onAuthenticated!(uid, profile['role']! as String);
        await tester.pumpAndSettle();
        expect(find.byType(AuthScreen), findsNothing);
        expect(
          find.byType(
            entry.$2 == 'Student'
                ? StudentDashboardScreen
                : EmployerDashboardScreen,
          ),
          findsOneWidget,
        );
      },
    );
  }

  test('classifies missing, complete, and unsupported profiles', () {
    expect(
      sessionDestinationForProfile(null),
      SessionDestination.completeProfile,
    );
    expect(
      sessionDestinationForProfile({'role': 'student'}),
      SessionDestination.completeStudentProfile,
    );
    expect(
      sessionDestinationForProfile({
        'role': 'employer',
        'fullName': 'Employer',
      }),
      SessionDestination.completeEmployerProfile,
    );
    expect(
      sessionDestinationForProfile({'role': 'student', 'fullName': '학생'}),
      SessionDestination.student,
    );
    expect(
      sessionDestinationForProfile({
        'role': 'employer',
        'fullName': 'Employer',
        'businessName': '회사',
      }),
      SessionDestination.employer,
    );
    expect(
      sessionDestinationForProfile({'role': 'admin', 'fullName': 'Admin'}),
      isNull,
    );
  });

  testWidgets('a direct URL while signed out falls back to the login entry', (
    tester,
  ) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/protected';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    await tester.pumpWidget(
      _session(authChanges: () async => Stream.value(null)),
    );
    await tester.pumpAndSettle();

    // Flutter reports unsupported initial URLs in debug builds before
    // falling back to the root session gate.
    expect(
      tester.takeException(),
      contains('Could not navigate to initial route'),
    );
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(EmployerDashboardScreen), findsNothing);
    expect(find.byType(StudentDashboardScreen), findsNothing);
  });

  testWidgets('temporary startup failure can be retried', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      _session(
        authChanges: () async {
          if (attempts++ == 0) throw TimeoutException('Network unavailable');
          return Stream.value(null);
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry / 다시 시도'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets(
    'sign-out drops protected history and a second account can open',
    (tester) async {
      final auth = StreamController<String?>();
      addTearDown(auth.close);
      final loadedUsers = <String>[];
      await tester.pumpWidget(
        _session(
          authChanges: () async => auth.stream,
          loadRole: (uid) async {
            loadedUsers.add(uid);
            return SessionDestination.employer;
          },
        ),
      );
      auth.add('employer-1');
      await tester.pumpAndSettle();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push<void>(
          MaterialPageRoute(
            settings: const RouteSettings(name: '/protected'),
            builder: (_) => const Scaffold(body: Text('Protected page')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Protected page'), findsOneWidget);

      auth.add(null);
      await tester.pumpAndSettle();
      final login = tester.widget<AuthScreen>(find.byType(AuthScreen));
      expect(login.role, 'Employer');
      expect(login.startWithLogin, isTrue);
      expect(find.text('Protected page', skipOffstage: false), findsNothing);
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );

      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);

      auth.add('employer-2');
      await tester.pumpAndSettle();
      expect(loadedUsers, ['employer-1', 'employer-2']);
      expect(find.byType(EmployerDashboardScreen), findsOneWidget);
      expect(find.text('Protected page', skipOffstage: false), findsNothing);
    },
  );

  testWidgets('account changes discard a pending role lookup', (tester) async {
    final auth = StreamController<String?>();
    addTearDown(auth.close);
    final oldRole = Completer<SessionDestination?>();
    await tester.pumpWidget(
      _session(
        authChanges: () async => auth.stream,
        loadRole: (uid) async => uid == 'old' ? oldRole.future : null,
      ),
    );
    auth.add('old');
    await tester.pump();
    auth.add('invalid-session');
    await tester.pumpAndSettle();
    oldRole.complete(SessionDestination.employer);
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(EmployerDashboardScreen), findsNothing);
  });

  for (final role in ['student', 'employer']) {
    testWidgets(
      'acknowledged $role profile closes onboarding and checks verification',
      (tester) async {
        final auth = StreamController<String?>();
        addTearDown(auth.close);
        final claim = Completer<VerificationClaim>();
        var profileReads = 0;
        await tester.pumpWidget(
          _session(
            authChanges: () async => auth.stream,
            loadRole: (_) async {
              profileReads++;
              return SessionDestination.completeProfile;
            },
            emailClaim: (_, _) => claim.future,
          ),
        );
        auth.add(null);
        await tester.pumpAndSettle();
        final entry = find.text('Continue as Student');
        await tester.ensureVisible(entry);
        await tester.tap(entry);
        await tester.pumpAndSettle();
        auth.add('new-user');
        await tester.pump();
        final form = tester.widget<AuthScreen>(find.byType(AuthScreen));
        form.onCompleteProfile!('new-user', role, 'Test User');
        await tester.pump();
        expect(find.byType(AuthScreen), findsNothing);
        expect(find.byType(StudentDashboardScreen), findsNothing);
        expect(find.byType(EmployerDashboardScreen), findsNothing);
        expect(profileReads, 0);
        claim.complete((verified: true, email: null));
        await tester.pumpAndSettle();
        expect(
          find.byType(
            role == 'student'
                ? StudentDashboardScreen
                : EmployerDashboardScreen,
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            role == 'student' ? 'Welcome, Test User!' : '안녕하세요, Test User님!',
          ),
          findsOneWidget,
        );
        final saveName = role == 'student'
            ? tester
                  .widget<StudentDashboardScreen>(
                    find.byType(StudentDashboardScreen),
                  )
                  .onNameSaved
            : tester
                  .widget<EmployerDashboardScreen>(
                    find.byType(EmployerDashboardScreen),
                  )
                  .onNameSaved;
        saveName!('Updated User');
        await tester.pumpAndSettle();
        expect(
          find.text(
            role == 'student'
                ? 'Welcome, Updated User!'
                : '안녕하세요, Updated User님!',
          ),
          findsOneWidget,
        );
        expect(
          tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
          isFalse,
        );
        expect(profileReads, 0);
      },
    );
  }

  testWidgets('a restored account can finish its profile without credentials', (
    tester,
  ) async {
    await tester.pumpWidget(
      _session(
        authChanges: () async => Stream.value('incomplete'),
        loadRole: (_) async => SessionDestination.completeProfile,
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.text('Continue as Student');
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();

    expect(find.text('Complete your profile'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Password'), findsNothing);
  });

  for (final role in [null, 'Student', 'Employer']) {
    testWidgets(
      'incomplete profile can sign out from ${role ?? 'role picker'}',
      (tester) async {
        final auth = StreamController<String?>();
        addTearDown(auth.close);
        final signOut = Completer<void>();
        var calls = 0;
        await tester.pumpWidget(
          _session(
            authChanges: () async => auth.stream,
            loadRole: (uid) async => uid == 'incomplete'
                ? SessionDestination.completeProfile
                : SessionDestination.employer,
            signOut: (uid) async {
              expect(uid, 'incomplete');
              calls++;
              await signOut.future;
              if (role == null) auth.add(null);
            },
          ),
        );
        auth.add('incomplete');
        await tester.pumpAndSettle();
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));

        if (role != null) {
          final entry = find.text(
            role == 'Student' ? 'Continue as Student' : '고용주로 계속하기',
          );
          await tester.ensureVisible(entry);
          await tester.tap(entry);
          await tester.pumpAndSettle();
          expect(navigator.canPop(), isTrue);
          expect(
            tester.widget<AuthScreen>(find.byType(AuthScreen)).profileSetupUid,
            'incomplete',
          );
        }
        final action = find.text(switch (role) {
          'Student' => 'Sign out',
          'Employer' => '로그아웃',
          _ => 'Sign out / 로그아웃',
        });
        await tester.ensureVisible(action);
        expect(action.hitTestable(), findsOneWidget);
        await tester.tap(action);
        await tester.pump();
        expect(calls, 1);
        expect(
          tester
              .widget<TextButton>(
                find.ancestor(
                  of: action,
                  matching: find.byWidgetPredicate(
                    (widget) => widget is TextButton,
                  ),
                ),
              )
              .onPressed,
          isNull,
        );

        signOut.complete();
        await tester.pumpAndSettle();
        expect(navigator.mounted, isFalse);
        expect(find.byType(AuthScreen), findsNothing);
        expect(find.text('Sign out / 로그아웃'), findsNothing);
        expect(
          tester
              .widget<WelcomeScreen>(find.byType(WelcomeScreen))
              .profileSetupUid,
          isNull,
        );

        final employer = find.text('고용주로 계속하기');
        await tester.ensureVisible(employer);
        await tester.tap(employer);
        await tester.pumpAndSettle();
        final login = tester.widget<AuthScreen>(find.byType(AuthScreen));
        expect(login.startWithLogin, isTrue);
        expect(login.profileSetupUid, isNull);
      },
    );
  }

  testWidgets('failed sign-out keeps profile setup and allows retry', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _session(
        authChanges: () async => Stream.value('incomplete'),
        loadRole: (_) async => SessionDestination.completeProfile,
        signOut: (_) async {
          if (++calls == 1) throw TimeoutException('Sign-out unavailable');
        },
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.text('Continue as Student');
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    final name = find.widgetWithText(TextFormField, 'Full name');
    await tester.enterText(name, 'Test Student');
    final action = find.text('Sign out');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Could not sign out. Please try again.'), findsOneWidget);
    expect(find.text('Test Student'), findsOneWidget);
    expect(find.text('Save profile'), findsOneWidget);

    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(AuthScreen), findsNothing);
  });

  testWidgets('login-first auth still offers registration', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AuthScreen(role: 'Employer', startWithLogin: true),
      ),
    );

    expect(find.text('다시 오신 것을 환영합니다'), findsOneWidget);
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();
    expect(find.text('고용주 계정 만들기'), findsOneWidget);
  });
}

SessionStartupScreen _session({
  required Future<Stream<String?>> Function() authChanges,
  Future<SessionDestination?> Function(String)? loadRole,
  Future<bool> Function(String)? validateSession,
  Future<void> Function(String)? signOut,
  Future<VerificationClaim> Function(String, bool)? emailClaim,
  Future<void> Function(String, String)? syncProfileEmail,
}) => SessionStartupScreen(
  authChanges: authChanges,
  loadRole: loadRole ?? (_) async => null,
  validateSession: validateSession ?? (_) async => true,
  signOut: signOut ?? (_) async {},
  emailClaim: emailClaim ?? (_, _) async => (verified: true, email: null),
  syncProfileEmail: syncProfileEmail ?? (_, _) async {},
);
