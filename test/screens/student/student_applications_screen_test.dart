import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/screens/student/cv/student_cv.dart';
import 'package:pallijob/screens/student/cv/student_cv_screen.dart';
import 'package:pallijob/screens/student/cv/student_cv_service.dart';
import 'package:pallijob/screens/student/student_applications_screen.dart';
import 'package:pallijob/screens/student/student_dashboard_screen.dart';

import '../../support/fake_application_chat_service.dart';

final pendingApplication = StudentApplication(
  id: 'job-1_student-1',
  jobId: 'job-1',
  jobTitle: 'Cafe Assistant',
  location: 'Seoul',
  status: 'pending',
  dateApplied: DateTime(2026, 11, 1),
);

void main() {
  testWidgets(
    'a long application title and status remain readable at 320 with 2x text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const application = StudentApplication(
        id: 'long-title-application',
        jobId: 'long-job',
        jobTitle:
            'Bilingual weekend customer service and event support assistant',
        location: 'Seoul',
        status: 'pending',
        dateApplied: null,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: OceanBlue.lightTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: StudentApplicationsScreen(
            applicationsService: _FakeStudentApplicationsService(
              Future.value([application]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(application.jobTitle).hitTestable(), findsOneWidget);
      for (final label in ['Pending', 'Date unavailable']) {
        final text = find.text(label);
        await tester.scrollUntilVisible(text, 120);
        await tester.pumpAndSettle();
        expect(text.hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows loading state while applications are loading', (
    tester,
  ) async {
    final pending = Completer<List<StudentApplication>>();
    await tester.pumpWidget(
      MaterialApp(
        home: StudentApplicationsScreen(
          applicationsService: _FakeStudentApplicationsService(pending.future),
        ),
      ),
    );

    expect(find.text('Loading applications'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows an empty state when there are no applications', (
    tester,
  ) async {
    await _pumpApplications(tester, const []);

    expect(find.text('No applications yet'), findsOneWidget);
    expect(
      find.text('Applications you submit for jobs will appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('shows job details, pending status, and application date', (
    tester,
  ) async {
    await _pumpApplications(tester, [pendingApplication]);

    expect(find.text('Cafe Assistant'), findsOneWidget);
    expect(find.text('Seoul'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.textContaining('Nov'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    expect(find.text('CV shared'), findsNothing);
  });

  testWidgets(
    'submitted CV stays the same after editing and deleting the private draft',
    (tester) async {
      const original = 'Served customers.\nPrepared  drinks.';
      final application = _fromDocuments({
        'schemaVersion': 1,
        'summary': original,
      });
      final draft = _DraftCvService(application.cvSnapshot!);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          routes: {'/draft': (_) => StudentCvScreen(service: draft)},
          home: StudentApplicationsScreen(
            applicationsService: _FakeStudentApplicationsService(
              Future.value([application]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> checkSubmittedCopy() async {
        await _tapLabel(tester, 'CV shared');
        expect(find.text('Submitted CV'), findsOneWidget);
        expect(find.text('About Me'), findsOneWidget);
        expect(find.text(original), findsOneWidget);
        expect(find.text('Updated private draft'), findsNothing);
        expect(find.text('Save CV'), findsNothing);
        expect(find.textContaining('student-1'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      expect(find.text('Job no longer available'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      await checkSubmittedCopy();

      navigator.currentState!.pushNamed<void>('/draft');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('cv-summary')),
        'Updated private draft',
      );
      await _tapLabel(tester, 'Save CV');
      expect(
        draft.cv?.sections[StudentCvSection.summary],
        'Updated private draft',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await checkSubmittedCopy();

      navigator.currentState!.pushNamed<void>('/draft');
      await tester.pumpAndSettle();
      await _tapLabel(tester, 'Delete CV');
      await _tapLabel(tester, 'Delete');
      expect(draft.cv, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await checkSubmittedCopy();
    },
  );

  testWidgets(
    'malformed and unknown CV snapshots leave student history usable',
    (tester) async {
      await _pumpApplications(tester, [
        _fromDocuments({'schemaVersion': 2, 'summary': 'Unsupported'}),
        _fromDocuments({'schemaVersion': 1, 'summary': '   '}),
        _fromDocuments('Invalid'),
      ]);

      expect(find.text('Pending'), findsWidgets);
      expect(find.text('CV shared'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows an authorized Chat entry and opens its application chat', (
    tester,
  ) async {
    final application = StudentApplication(
      id: pendingApplication.id,
      jobId: pendingApplication.jobId,
      jobTitle: pendingApplication.jobTitle,
      location: pendingApplication.location,
      status: pendingApplication.status,
      dateApplied: pendingApplication.dateApplied,
      canChat: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StudentApplicationsScreen(
          applicationsService: _FakeStudentApplicationsService(
            Future.value([application]),
          ),
          chatService: FakeApplicationChatService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('chat-application-job-1_student-1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('No messages yet'), findsOneWidget);
    expect(find.text('Write a message'), findsOneWidget);
  });

  testWidgets('refreshes and displays a finalized application status', (
    tester,
  ) async {
    final acceptedApplication = StudentApplication(
      id: pendingApplication.id,
      jobId: pendingApplication.jobId,
      jobTitle: pendingApplication.jobTitle,
      location: pendingApplication.location,
      status: 'accepted',
      dateApplied: pendingApplication.dateApplied,
    );
    final service = _FakeStudentApplicationsService(
      Future.value([pendingApplication]),
      onLoad: (call) =>
          Future.value([call == 1 ? pendingApplication : acceptedApplication]),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StudentApplicationsScreen(applicationsService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pending'), findsOneWidget);
    await tester.tap(find.byTooltip('Refresh applications'));
    await tester.pumpAndSettle();

    expect(service.loadCalls, 2);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Pending'), findsNothing);
  });

  testWidgets('shows a graceful unavailable listing for a deleted job', (
    tester,
  ) async {
    const application = StudentApplication(
      id: 'deleted-job_student-1',
      jobId: 'deleted-job',
      jobTitle: 'Job no longer available',
      location: 'Listing unavailable',
      status: 'pending',
      dateApplied: null,
    );
    await _pumpApplications(tester, const [application]);

    expect(find.text('Job no longer available'), findsOneWidget);
    expect(find.text('Listing unavailable'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Date unavailable'), findsOneWidget);
  });

  testWidgets('explains permission-denied errors and can retry', (
    tester,
  ) async {
    final denied = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
    final service = _FakeStudentApplicationsService(
      Future.value(const <StudentApplication>[]),
      onLoad: (loadCall) => loadCall == 1
          ? Future<List<StudentApplication>>.delayed(
              Duration.zero,
              () => throw denied,
            )
          : Future.value(const <StudentApplication>[]),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StudentApplicationsScreen(applicationsService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load applications'), findsOneWidget);
    expect(find.textContaining('do not have permission'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No applications yet'), findsOneWidget);
    expect(service.loadCalls, 2);
  });

  testWidgets('shows an access restriction for non-student accounts', (
    tester,
  ) async {
    await _pumpApplications(
      tester,
      const [],
      error: const StudentApplicationsException(
        'Only student accounts can view applications.',
      ),
    );

    expect(
      find.text('Only student accounts can view applications.'),
      findsOneWidget,
    );
  });

  testWidgets('dashboard Applications destination opens the screen', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: StudentDashboardScreen()));

    await tester.tap(find.byTooltip('My Applications'));
    await tester.pumpAndSettle();

    expect(find.text('My Applications'), findsOneWidget);
    expect(find.text('Could not load applications'), findsOneWidget);
  });
}

StudentApplication _fromDocuments(Object? snapshot) =>
    FirestoreStudentApplicationsService.applicationFromDocuments(
      id: pendingApplication.id,
      data: {
        'jobId': pendingApplication.jobId,
        'studentId': 'student-1',
        'status': 'pending',
        'cvSnapshot': snapshot,
      },
      jobData: null,
      studentId: 'student-1',
    );

Future<void> _tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

class _DraftCvService implements StudentCvService {
  _DraftCvService(this.cv);

  StudentCv? cv;

  @override
  Future<StudentCv?> load() async => cv;

  @override
  Future<void> save(StudentCv cv) async => this.cv = cv;

  @override
  Future<void> delete() async => cv = null;
}

Future<void> _pumpApplications(
  WidgetTester tester,
  List<StudentApplication> applications, {
  Object? error,
}) async {
  final result = Completer<List<StudentApplication>>();
  await tester.pumpWidget(
    MaterialApp(
      home: StudentApplicationsScreen(
        applicationsService: _FakeStudentApplicationsService(result.future),
      ),
    ),
  );
  await tester.pump();
  if (error == null) {
    result.complete(applications);
  } else {
    result.completeError(error);
  }
  await tester.pumpAndSettle();
}

class _FakeStudentApplicationsService implements StudentApplicationsService {
  _FakeStudentApplicationsService(this.result, {this.onLoad});

  final Future<List<StudentApplication>> result;
  final Future<List<StudentApplication>> Function(int loadCall)? onLoad;
  int loadCalls = 0;

  @override
  Future<List<StudentApplication>> loadApplications() {
    loadCalls++;
    return onLoad?.call(loadCalls) ?? result;
  }
}
