import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/auth/auth_screen.dart';
import 'package:pallijob/screens/auth/welcome_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

void main() {
  for (final (size, role) in [
    (const Size(390, 844), 'Student'),
    (const Size(320, 568), 'Employer'),
  ]) {
    testWidgets(
      '$role entry and keyboard-open validation fit at ${size.width} with 2x text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        addTearDown(tester.view.resetViewInsets);
        final employer = role == 'Employer';
        await tester.pumpWidget(
          MaterialApp(
            theme: OceanBlue.lightTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const WelcomeScreen(),
          ),
        );
        final entry = find.text(employer ? '고용주로 계속하기' : 'Continue as Student');
        await tester.ensureVisible(entry);
        await tester.pumpAndSettle();
        expect(entry.hitTestable(), findsOneWidget);
        await tester.tap(entry);
        await tester.pumpAndSettle();
        expect(tester.widget<AuthScreen>(find.byType(AuthScreen)).role, role);

        final email = find.widgetWithText(
          TextFormField,
          employer ? '이메일' : 'Email',
        );
        await tester.ensureVisible(email);
        await tester.pumpAndSettle();
        await tester.enterText(email, 'invalid-address');
        tester.view.viewInsets = const FakeViewPadding(bottom: 230);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        final submit = find.text(employer ? '계정 만들기' : 'Create account');
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        expect(submit.hitTestable(), findsOneWidget);
        await tester.tap(submit);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        final error = find.text(
          employer ? '올바른 이메일 주소를 입력해 주세요.' : 'Enter a valid email address.',
        );
        await tester.ensureVisible(error);
        await tester.pumpAndSettle();
        expect(error.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('student registration shows student-specific fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AuthScreen(role: 'Student')),
    );

    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('Business name'), findsNothing);
  });

  testWidgets('employer registration shows employer-specific fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AuthScreen(role: 'Employer')),
    );

    expect(find.text('회사명'), findsOneWidget);
    expect(find.text('담당자 성함'), findsOneWidget);
    expect(find.text('이메일'), findsOneWidget);
    expect(find.text('비밀번호'), findsOneWidget);
    expect(find.text('비밀번호 확인'), findsOneWidget);
    expect(find.text('성함'), findsNothing);
    expect(find.text('고용주 계정 만들기'), findsOneWidget);
  });

  testWidgets('login mode only asks for email and password', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AuthScreen(role: 'Student')),
    );

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Full name'), findsNothing);
    expect(find.text('Confirm password'), findsNothing);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('registration validates required fields', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AuthScreen(role: 'Employer')),
    );

    await tester.ensureVisible(find.text('계정 만들기'));
    await tester.tap(find.text('계정 만들기'));
    await tester.pumpAndSettle();

    expect(find.text('회사명은 필수 입력 항목입니다.'), findsOneWidget);
    expect(find.text('담당자 성함은 필수 입력 항목입니다.'), findsOneWidget);
    expect(find.text('이메일은 필수 입력 항목입니다.'), findsOneWidget);
    expect(find.text('비밀번호는 필수 입력 항목입니다.'), findsOneWidget);
    expect(find.text('비밀번호 확인은 필수 입력 항목입니다.'), findsOneWidget);
  });

  testWidgets(
    'employer login mode is Korean while student auth stays English',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: AuthScreen(role: 'Employer')),
      );

      await tester.tap(find.text('로그인'));
      await tester.pumpAndSettle();

      expect(find.text('다시 오신 것을 환영합니다'), findsOneWidget);
      expect(find.text('이메일'), findsOneWidget);
      expect(find.text('비밀번호'), findsOneWidget);
      expect(find.text('로그인'), findsNWidgets(2));
    },
  );
}
