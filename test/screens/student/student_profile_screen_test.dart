import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/student/student_dashboard_screen.dart';
import 'package:pallijob/screens/student/student_profile_screen.dart';

const studentProfile = StudentProfile(
  fullName: 'Alex Student',
  email: 'alex@example.com',
  visaStatus: 'D-2',
  languages: ['English', 'Korean'],
);

void main() {
  testWidgets('reports the new name only after profile save succeeds', (
    tester,
  ) async {
    final pending = Completer<void>();
    final service = _FakeStudentProfileService(
      Future.value(studentProfile),
      onSave: () => pending.future,
    );
    final names = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: StudentProfileScreen(
          profileService: service,
          onNameSaved: names.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final nameField = find.byKey(const ValueKey('student-full-name'));
    await tester.ensureVisible(nameField);
    await tester.enterText(nameField, 'Updated Person');
    final save = find.byKey(const ValueKey('save-student-profile'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump();
    expect(service.savedFullName, 'Updated Person');
    expect(names, isEmpty);
    pending.complete();
    await tester.pumpAndSettle();
    expect(names, ['Updated Person']);
  });

  testWidgets('shows loading state while the profile is loading', (
    tester,
  ) async {
    final pending = Completer<StudentProfile>();
    await tester.pumpWidget(
      MaterialApp(
        home: StudentProfileScreen(
          profileService: _FakeStudentProfileService(pending.future),
        ),
      ),
    );

    expect(find.text('Loading profile'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('loads existing details and shows role as read-only', (
    tester,
  ) async {
    await _pumpProfile(
      tester,
      _FakeStudentProfileService(Future.value(studentProfile)),
    );

    expect(find.text('Alex Student'), findsNWidgets(2));
    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(find.text('Student Account'), findsOneWidget);
    expect(find.text('Account Information'), findsOneWidget);
    expect(find.text('Personal Details'), findsOneWidget);
    expect(find.text('alex@example.com'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.byKey(const ValueKey('student-visa-status')), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('student-visa-status')),
          )
          .controller!
          .text,
      'D-2',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('student-languages')),
          )
          .controller!
          .text,
      'English, Korean',
    );
    expect(find.text('Role'), findsNothing);
  });

  testWidgets('requires visa status and at least one language', (tester) async {
    final service = _FakeStudentProfileService(Future.value(studentProfile));
    await _pumpProfile(tester, service);

    await tester.enterText(
      find.byKey(const ValueKey('student-visa-status')),
      '  ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('student-languages')),
      ' , ',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-student-profile')),
    );
    await tester.tap(find.byKey(const ValueKey('save-student-profile')));
    await tester.pumpAndSettle();

    expect(find.text('Visa status is required.'), findsOneWidget);
    expect(
      find.text('Enter a language for each comma-separated value.'),
      findsOneWidget,
    );
    expect(service.saveCalls, 0);
  });

  testWidgets('saves trimmed editable fields only and confirms success', (
    tester,
  ) async {
    final service = _FakeStudentProfileService(Future.value(studentProfile));
    await _pumpProfile(tester, service);

    await tester.enterText(
      find.byKey(const ValueKey('student-visa-status')),
      '  D-2 student  ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('student-languages')),
      ' English , Korean ',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-student-profile')),
    );
    await tester.tap(find.byKey(const ValueKey('save-student-profile')));
    await tester.pumpAndSettle();

    expect(service.savedVisaStatus, 'D-2 student');
    expect(service.savedLanguages, ['English', 'Korean']);
    expect(service.saveCalls, 1);
    expect(find.text('Profile updated successfully.'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
  });

  testWidgets(
    'keeps account metadata read-only and leaves an unchanged name out of updates',
    (tester) async {
      final service = _FakeStudentProfileService(Future.value(studentProfile));
      await _pumpProfile(tester, service);
      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Account Type'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsNWidgets(2));
      expect(find.text('Student'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(3));

      await tester.ensureVisible(
        find.byKey(const ValueKey('save-student-profile')),
      );
      await tester.tap(find.byKey(const ValueKey('save-student-profile')));
      await tester.pumpAndSettle();
      expect(service.updatedFieldNames, {'visaStatus', 'languages'});
      expect(service.savedFullName, isNull);
    },
  );

  testWidgets('shows a clear access error for a non-student role', (
    tester,
  ) async {
    final load = Completer<StudentProfile>();
    await tester.pumpWidget(
      MaterialApp(
        home: StudentProfileScreen(
          profileService: _FakeStudentProfileService(load.future),
        ),
      ),
    );
    load.completeError(
      const StudentProfileException(
        'Only student accounts can view this profile.',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load profile'), findsOneWidget);
    expect(
      find.text('Only student accounts can view this profile.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('disables repeat saves and shows permission errors', (
    tester,
  ) async {
    final pendingSave = Completer<void>();
    final service = _FakeStudentProfileService(
      Future.value(studentProfile),
      onSave: () => pendingSave.future,
    );
    await _pumpProfile(tester, service);

    await tester.ensureVisible(
      find.byKey(const ValueKey('save-student-profile')),
    );
    final save = find.byKey(const ValueKey('save-student-profile'));
    await tester.tap(save);
    await tester.pump();

    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widgetList<TextFormField>(find.byType(TextFormField)),
      everyElement(
        isA<TextFormField>().having((field) => field.enabled, 'enabled', false),
      ),
    );
    await tester.tap(save);
    expect(service.saveCalls, 1);
    expect(find.text('Profile updated successfully.'), findsNothing);

    pendingSave.completeError(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    expect(find.text('Profile updated successfully.'), findsNothing);

    expect(
      find.text(
        'Firestore denied this update. Check that the rules allow student profile fields.',
      ),
      findsOneWidget,
    );
  });

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'profile fits at ${size.width} × ${size.height} with ${scale}x text',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final service = _FakeStudentProfileService(
            Future.value(studentProfile),
          );
          await _pumpProfile(
            tester,
            service,
            textScaler: TextScaler.linear(scale),
          );
          expect(find.text('Student Account').hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);

          final languages = find.byKey(const ValueKey('student-languages'));
          final save = find.byKey(const ValueKey('save-student-profile'));
          await tester.ensureVisible(languages);
          await tester.enterText(languages, 'English,');
          await tester.ensureVisible(save);
          await tester.tap(save);
          await tester.pumpAndSettle();

          final error = find.text(
            'Enter a language for each comma-separated value.',
          );
          await tester.ensureVisible(error);
          expect(error.hitTestable(), findsOneWidget);
          expect(service.saveCalls, 0);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('My CV opens from Profile and back restores Profile', (
    tester,
  ) async {
    await _pumpProfile(
      tester,
      _FakeStudentProfileService(Future.value(studentProfile)),
    );
    final myCv = find.text('My CV');
    await tester.ensureVisible(myCv);
    await tester.tap(myCv);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'My CV'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'My Profile'), findsOneWidget);
  });

  testWidgets('profile back returns to the dashboard and Search Jobs opens', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: StudentDashboardScreen()));

    await tester.tap(find.byTooltip('My Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load profile'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(StudentProfileScreen), findsNothing);
    await tester.tap(find.text('Search Jobs'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Search Jobs'), findsOneWidget);
  });
}

Future<void> _pumpProfile(
  WidgetTester tester,
  StudentProfileService service, {
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: StudentProfileScreen(profileService: service),
    ),
  );
  await tester.pumpAndSettle();
}

class _FakeStudentProfileService implements StudentProfileService {
  _FakeStudentProfileService(this.loadResult, {this.onSave});

  final Future<StudentProfile> loadResult;
  final Future<void> Function()? onSave;
  int saveCalls = 0;
  String? savedFullName;
  String? savedVisaStatus;
  List<String>? savedLanguages;

  Set<String> get updatedFieldNames => {'visaStatus', 'languages'};

  @override
  Future<StudentProfile> loadProfile() => loadResult;

  @override
  Future<void> saveProfile({
    String? fullName,
    required String visaStatus,
    required List<String> languages,
  }) async {
    saveCalls++;
    savedFullName = fullName;
    savedVisaStatus = visaStatus;
    savedLanguages = languages;
    await onSave?.call();
  }
}
