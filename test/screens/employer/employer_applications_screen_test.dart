import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/screens/chat/application_chat_screen.dart';
import 'package:pallijob/screens/employer/employer_applications_screen.dart';
import 'package:pallijob/screens/employer/employer_dashboard_screen.dart';
import 'package:pallijob/screens/employer/employer_messages_screen.dart';

import '../../support/fake_application_chat_service.dart';

final employerApplication = EmployerApplication(
  id: 'job-1_student-1',
  jobId: 'job-1',
  jobTitle: 'Cafe Assistant',
  applicantId: 'student-1',
  status: 'pending',
  dateApplied: DateTime(2026, 11, 1),
  jobUnavailable: false,
);

void main() {
  testWidgets('shows loading state while applications are loading', (
    tester,
  ) async {
    final pending = Completer<List<EmployerApplication>>();
    await tester.pumpWidget(
      MaterialApp(
        home: EmployerApplicationsScreen(
          applicationsService: _FakeEmployerApplicationsService(pending.future),
        ),
      ),
    );

    expect(find.text('지원서를 불러오는 중'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows an empty state when no applications exist', (
    tester,
  ) async {
    await _pumpApplications(tester, const []);

    expect(find.text('아직 지원서가 없습니다'), findsOneWidget);
  });

  testWidgets(
    'shows job title, anonymous applicant fallback, status, and date',
    (tester) async {
      await _pumpApplications(tester, [employerApplication]);

      expect(find.text('Cafe Assistant'), findsOneWidget);
      expect(find.text('지원자 이름'), findsOneWidget);
      expect(find.text('지원자 ID'), findsNothing);
      expect(find.text('지원자 이름 정보 없음'), findsOneWidget);
      expect(find.text('student-1'), findsNothing);
      expect(find.text('검토 중'), findsOneWidget);
      expect(find.textContaining('2026년 11월 1일'), findsOneWidget);
      expect(find.text('Chat'), findsNothing);
      expect(find.text('이력서 보기'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('accept-application-job-1_student-1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('"Cafe Assistant" 지원을 수락하시겠습니까?'), findsOneWidget);
      expect(find.textContaining('student-1'), findsNothing);
    },
  );

  for (final (size, replaced) in [
    (const Size(390, 844), false),
    (const Size(320, 568), true),
  ]) {
    testWidgets('historical CV fits ${size.width}×${size.height} at 2× text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const originalText = 'Cafe assistant\nHandled  customer orders.';
      final application = _fromDocuments(
        snapshot: {
          'schemaVersion': 1,
          'summary': originalText,
          'education': 'University',
          if (replaced) 'experience': 'Weekend cafe shifts',
          if (replaced) 'skillsAndLanguages': 'English and 한국어',
        },
        applicantName: replaced ? '김민지' : null,
        jobData: replaced
            ? {
                'title': 'Replacement job',
                'createdAt': Timestamp(200, 0),
                'employerId': 'employer-1',
              }
            : null,
      );
      await _pumpApplications(tester, [
        application,
      ], textScaler: const TextScaler.linear(2));

      expect(find.text('더 이상 이용할 수 없는 공고'), findsOneWidget);
      expect(find.text('검토 중'), findsOneWidget);
      expect(find.text('수락'), findsNothing);
      expect(find.text('거절'), findsNothing);
      expect(find.text('채팅'), findsNothing);
      final viewer = find.text('이력서 보기');
      await tester.ensureVisible(viewer);
      await tester.pumpAndSettle();
      await tester.tap(viewer);
      await tester.pumpAndSettle();

      final title = find.text('지원 시 제출한 이력서');
      expect(title, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
        isFalse,
      );
      expect(find.text(replaced ? '김민지' : '지원자 이름 정보 없음'), findsOneWidget);
      expect(find.textContaining('student-1'), findsNothing);
      expect(find.textContaining('employer-1'), findsNothing);
      expect(find.text('자기소개'), findsOneWidget);
      expect(find.text('학력'), findsOneWidget);
      expect(find.text(originalText), findsOneWidget);
      expect(find.text('경력 및 활동'), replaced ? findsOneWidget : findsNothing);
      expect(find.text('기술 및 언어'), replaced ? findsOneWidget : findsNothing);
      if (replaced) {
        await tester.ensureVisible(find.text('English and 한국어'));
        await tester.pumpAndSettle();
        expect(find.text('English and 한국어').hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'invalid, unsupported, and unverified snapshots have no CV action',
    (tester) async {
      await _pumpApplications(tester, [
        _fromDocuments(snapshot: {'schemaVersion': 2, 'summary': 'Future'}),
        _fromDocuments(snapshot: {'schemaVersion': 1, 'summary': 42}),
        _fromDocuments(
          snapshot: {'schemaVersion': 1, 'summary': 'Private'},
          verifiedEmployerId: 'employer-2',
        ),
      ]);

      expect(find.text('검토 중'), findsWidgets);
      expect(find.text('이력서 보기'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows the applicant name on the card and in confirmation', (
    tester,
  ) async {
    const application = EmployerApplication(
      id: 'job-1_student-1',
      jobId: 'job-1',
      jobTitle: 'Cafe Assistant',
      applicantId: 'student-1',
      applicantName: '김민지',
      status: 'pending',
      dateApplied: null,
      jobUnavailable: false,
    );
    await _pumpApplications(tester, [application]);

    expect(find.text('지원자 이름'), findsOneWidget);
    expect(find.text('김민지'), findsOneWidget);
    expect(find.text('지원자 ID'), findsNothing);
    expect(find.text('student-1'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('accept-application-job-1_student-1')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('김민지님'), findsOneWidget);
  });

  testWidgets('shows an authorized Chat entry and opens its application chat', (
    tester,
  ) async {
    final application = _fromDocuments(
      snapshot: {'schemaVersion': 1, 'summary': 'Cafe experience'},
      jobData: {
        'title': 'Cafe Assistant',
        'createdAt': Timestamp(100, 0),
        'employerId': 'employer-1',
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EmployerApplicationsScreen(
          applicationsService: _FakeEmployerApplicationsService(
            Future.value([application]),
          ),
          chatService: FakeApplicationChatService(
            conversation: Future.value(
              const ChatConversation(
                applicationId: 'job-1_student-1',
                jobTitle: 'Cafe Assistant',
                studentId: 'student-1',
                employerId: 'employer-1',
                currentUserId: 'employer-1',
                currentRole: ChatParticipantRole.employer,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('이력서 보기'), findsOneWidget);
    expect(find.text('수락'), findsOneWidget);
    expect(find.text('거절'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('chat-application-job-1_student-1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('메시지가 없습니다'), findsOneWidget);
    expect(find.text('메시지를 입력하세요'), findsOneWidget);
  });

  testWidgets('accepts a pending application after confirmation', (
    tester,
  ) async {
    final service = _FakeEmployerApplicationsService(
      Future.value([employerApplication]),
      onLoad: (call) => Future.value([
        call == 1 ? employerApplication : _withStatus('accepted'),
      ]),
    );
    await _pumpService(tester, service);

    await tester.tap(
      find.byKey(const ValueKey('accept-application-job-1_student-1')),
    );
    await tester.pumpAndSettle();
    expect(find.text('수락 지원서'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('confirm-decision-job-1_student-1')),
    );
    await tester.pumpAndSettle();

    expect(service.decisions, [
      ('job-1_student-1', EmployerApplicationDecision.accepted),
    ]);
    expect(find.text('수락'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('accept-application-job-1_student-1')),
      findsNothing,
    );
    expect(find.text('거절'), findsNothing);
  });

  testWidgets('rejects a pending application after confirmation', (
    tester,
  ) async {
    final service = _FakeEmployerApplicationsService(
      Future.value([employerApplication]),
      onLoad: (call) => Future.value([
        call == 1 ? employerApplication : _withStatus('rejected'),
      ]),
    );
    await _pumpService(tester, service);

    await tester.tap(
      find.byKey(const ValueKey('reject-application-job-1_student-1')),
    );
    await tester.pumpAndSettle();
    expect(find.text('거절 지원서'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('confirm-decision-job-1_student-1')),
    );
    await tester.pumpAndSettle();

    expect(service.decisions, [
      ('job-1_student-1', EmployerApplicationDecision.rejected),
    ]);
    expect(find.text('거절'), findsOneWidget);
    expect(find.text('수락'), findsNothing);
  });

  for (final (size, decision) in [
    (const Size(390, 844), EmployerApplicationDecision.accepted),
    (const Size(320, 568), EmployerApplicationDecision.rejected),
  ]) {
    testWidgets(
      'long Korean application and decision dialog fit at ${size.width} with 2x text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        const application = EmployerApplication(
          id: 'long-application',
          jobId: 'long-job',
          jobTitle: '서울 주말 고객 응대와 매장 운영을 함께할 아르바이트 모집',
          applicantId: 'private-student-id',
          applicantName: '김민지',
          status: 'pending',
          dateApplied: null,
          jobUnavailable: false,
        );
        final service = _FakeEmployerApplicationsService(
          Future.value([application]),
          onLoad: (call) => Future.value([if (call == 1) application]),
        );
        await _pumpService(
          tester,
          service,
          textScaler: const TextScaler.linear(2),
        );
        final accepting = decision == EmployerApplicationDecision.accepted;
        final action = find.byKey(
          ValueKey(
            '${accepting ? 'accept' : 'reject'}-application-${application.id}',
          ),
        );
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        expect(action.hitTestable(), findsOneWidget);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(find.text(accepting ? '수락 지원서' : '거절 지원서'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('김민지'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('private-student-id'), findsNothing);
        final confirm = find.byKey(
          const ValueKey('confirm-decision-long-application'),
        );
        expect(confirm.hitTestable(), findsOneWidget);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(service.decisions, [(application.id, decision)]);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('cancelling confirmation makes no decision', (tester) async {
    final service = _FakeEmployerApplicationsService(
      Future.value([employerApplication]),
    );
    await _pumpService(tester, service);

    await tester.tap(
      find.byKey(const ValueKey('reject-application-job-1_student-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('cancel-decision-job-1_student-1')),
    );
    await tester.pumpAndSettle();

    expect(service.decisions, isEmpty);
    expect(find.text('검토 중'), findsOneWidget);
  });

  testWidgets('offers decisions only for pending applications', (tester) async {
    const acceptedApplication = EmployerApplication(
      id: 'job-accepted_student-1',
      jobId: 'job-accepted',
      jobTitle: 'Accepted job',
      applicantId: 'student-1',
      status: 'accepted',
      dateApplied: null,
      jobUnavailable: false,
    );
    const rejectedApplication = EmployerApplication(
      id: 'job-rejected_student-1',
      jobId: 'job-rejected',
      jobTitle: 'Rejected job',
      applicantId: 'student-1',
      status: 'rejected',
      dateApplied: null,
      jobUnavailable: false,
    );
    await _pumpApplications(tester, [acceptedApplication, rejectedApplication]);

    expect(find.text('수락'), findsOneWidget);
    expect(find.text('거절'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('shows loading feedback and prevents duplicate decisions', (
    tester,
  ) async {
    final saving = Completer<void>();
    final service = _FakeEmployerApplicationsService(
      Future.value([employerApplication]),
      onUpdate: (_, _) => saving.future,
    );
    await _pumpService(tester, service);

    await tester.tap(
      find.byKey(const ValueKey('accept-application-job-1_student-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('confirm-decision-job-1_student-1')),
    );
    await tester.pump();

    expect(find.text('처리 중…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(service.decisions, hasLength(1));
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('accept-application-job-1_student-1')),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.byKey(const ValueKey('reject-application-job-1_student-1')),
          )
          .onPressed,
      isNull,
    );

    saving.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('explains permission-denied decision errors', (tester) async {
    final service = _FakeEmployerApplicationsService(
      Future.value([employerApplication]),
      onUpdate: (_, _) async {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
        );
      },
    );
    await _pumpService(tester, service);

    await _chooseAndConfirm(tester, 'accept');

    expect(find.textContaining('처리 권한이 없습니다'), findsOneWidget);
  });

  testWidgets('reports other decision errors', (tester) async {
    final service = _FakeEmployerApplicationsService(
      Future.value([employerApplication]),
      onUpdate: (_, _) async => throw StateError('write failed'),
    );
    await _pumpService(tester, service);

    await _chooseAndConfirm(tester, 'reject');

    expect(find.textContaining('지원서를 처리하지 못했습니다'), findsOneWidget);
  });

  testWidgets('shows a missing-job notice without hiding application history', (
    tester,
  ) async {
    const application = EmployerApplication(
      id: 'job-1_student-1',
      jobId: 'job-1',
      jobTitle: '더 이상 이용할 수 없는 공고',
      applicantId: 'student-1',
      status: 'pending',
      dateApplied: null,
      jobUnavailable: true,
    );
    await _pumpApplications(tester, const [application]);

    expect(find.text('더 이상 이용할 수 없는 공고'), findsOneWidget);
    expect(find.text('이 채용 공고는 더 이상 이용할 수 없습니다.'), findsOneWidget);
    expect(find.text('지원자 이름 정보 없음'), findsOneWidget);
    expect(find.text('student-1'), findsNothing);
    expect(find.text('검토 중'), findsOneWidget);
    expect(find.text('날짜 정보 없음'), findsOneWidget);
  });

  testWidgets('shows permission-denied guidance and retry', (tester) async {
    final denied = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
    final service = _FakeEmployerApplicationsService(
      Future.value(const <EmployerApplication>[]),
      onLoad: (call) => call == 1
          ? Future<List<EmployerApplication>>.delayed(
              Duration.zero,
              () => throw denied,
            )
          : Future.value(const <EmployerApplication>[]),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EmployerApplicationsScreen(applicationsService: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('지원서를 불러오지 못했습니다'), findsOneWidget);
    expect(find.textContaining('지원서를 확인할 권한'), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('아직 지원서가 없습니다'), findsOneWidget);
    expect(service.loadCalls, 2);
  });

  testWidgets('shows a signed-out state', (tester) async {
    await _pumpError(
      tester,
      const EmployerApplicationsException('지원서를 확인하려면 고용주 계정으로 로그인해 주세요.'),
    );

    expect(find.text('지원서를 확인하려면 고용주 계정으로 로그인해 주세요.'), findsOneWidget);
  });

  testWidgets('restricts the screen to stored employer roles', (tester) async {
    await _pumpError(
      tester,
      const EmployerApplicationsException('고용주 계정만 접수된 지원서를 확인할 수 있습니다.'),
    );

    expect(find.text('고용주 계정만 접수된 지원서를 확인할 수 있습니다.'), findsOneWidget);
  });

  testWidgets('dashboard Messages card opens the chat inbox', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final pending = Completer<List<EmployerApplication>>();
    await tester.pumpWidget(
      MaterialApp(
        home: EmployerDashboardScreen(
          applicationsService: _FakeEmployerApplicationsService(pending.future),
        ),
      ),
    );

    final messages = find.text('메시지').hitTestable();
    expect(messages, findsWidgets);
    await tester.tap(messages.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel('대화 목록을 불러오는 중'), findsOneWidget);

    pending.complete([employerApplication]);
    await tester.pumpAndSettle();
    expect(find.text('아직 이용할 수 있는 대화가 없습니다.'), findsOneWidget);
  });

  testWidgets(
    'populated inbox opens the selected chat and preserves its history',
    (tester) async {
      final applications = [
        for (final (id, title, name) in [
          ('1', 'Cafe Assistant', 'Minji'),
          ('2', 'Library Assistant', 'Jisoo'),
        ])
          EmployerApplication(
            id: 'job-${id}_student-$id',
            jobId: 'job-$id',
            jobTitle: title,
            applicantId: 'student-$id',
            applicantName: name,
            status: 'pending',
            dateApplied: null,
            jobUnavailable: false,
            canChat: true,
          ),
      ];
      final chat = _InboxChatService({
        for (final application in applications)
          application.id: ChatConversation(
            applicationId: application.id,
            jobTitle: application.jobTitle,
            studentId: application.applicantId,
            employerId: 'employer-1',
            currentUserId: 'employer-1',
            currentRole: ChatParticipantRole.employer,
          ),
      });
      await tester.pumpWidget(
        MaterialApp(
          home: EmployerMessagesScreen(
            applicationsService: _FakeEmployerApplicationsService(
              Future.value([
                ...applications,
                const EmployerApplication(
                  id: 'job-deleted_student-3',
                  jobId: 'job-deleted',
                  jobTitle: 'Deleted job',
                  applicantId: 'student-3',
                  applicantName: 'Hidden applicant',
                  status: 'pending',
                  dateApplied: null,
                  jobUnavailable: true,
                ),
              ]),
            ),
            chatService: chat,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsNWidgets(2));
      expect(find.text('Hidden applicant'), findsNothing);
      expect(find.text('Deleted job'), findsNothing);
      await tester.tap(find.text('Jisoo'));
      await tester.pumpAndSettle();
      final selected = tester.widget<ApplicationChatScreen>(
        find.byType(ApplicationChatScreen),
      );
      expect(selected.applicationId, applications.last.id);
      expect(selected.uiRole, ChatParticipantRole.employer);
      expect(chat.loaded, [applications.last.id]);

      await tester.enterText(
        find.byType(TextField),
        'Can you start on Monday?',
      );
      await tester.tap(find.byTooltip('메시지 보내기'));
      await tester.pumpAndSettle();
      expect(chat.sent, [(applications.last.id, 'Can you start on Monday?')]);

      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Minji'));
      await tester.pumpAndSettle();
      expect(find.text('Can you start on Monday?'), findsNothing);
      expect(chat.loaded.last, applications.first.id);

      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jisoo'));
      await tester.pumpAndSettle();
      expect(find.text('Can you start on Monday?'), findsOneWidget);
      expect(chat.loaded, [
        applications.last.id,
        applications.first.id,
        applications.last.id,
      ]);
    },
  );

  testWidgets('dashboard View Applications card opens the screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EmployerDashboardScreen(
          applicationsService: _FakeEmployerApplicationsService(
            Future.value(const <EmployerApplication>[]),
          ),
        ),
      ),
    );

    await tester.tap(find.text('지원서 확인'));
    await tester.pumpAndSettle();

    expect(find.text('아직 지원서가 없습니다'), findsOneWidget);
  });
}

EmployerApplication _fromDocuments({
  required Object? snapshot,
  String? applicantName,
  String verifiedEmployerId = 'employer-1',
  Map<String, dynamic>? jobData,
}) => FirestoreEmployerApplicationsService.applicationFromDocuments(
  id: employerApplication.id,
  data: {
    'jobId': employerApplication.jobId,
    'studentId': employerApplication.applicantId,
    'employerId': 'employer-1',
    'verifiedEmployerId': verifiedEmployerId,
    'jobCreatedAt': Timestamp(100, 0),
    'status': 'pending',
    'applicantName': applicantName,
    'cvSnapshot': snapshot,
  },
  jobData: jobData,
  employerId: 'employer-1',
);

Future<void> _pumpApplications(
  WidgetTester tester,
  List<EmployerApplication> applications, {
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  await _pumpService(
    tester,
    _FakeEmployerApplicationsService(Future.value(applications)),
    textScaler: textScaler,
  );
}

Future<void> _pumpService(
  WidgetTester tester,
  _FakeEmployerApplicationsService service, {
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: OceanBlue.lightTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: EmployerApplicationsScreen(applicationsService: service),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _chooseAndConfirm(WidgetTester tester, String decision) async {
  await tester.tap(
    find.byKey(ValueKey('$decision-application-job-1_student-1')),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(const ValueKey('confirm-decision-job-1_student-1')),
  );
  await tester.pumpAndSettle();
}

EmployerApplication _withStatus(String status) => EmployerApplication(
  id: employerApplication.id,
  jobId: employerApplication.jobId,
  jobTitle: employerApplication.jobTitle,
  applicantId: employerApplication.applicantId,
  status: status,
  dateApplied: employerApplication.dateApplied,
  jobUnavailable: employerApplication.jobUnavailable,
);

Future<void> _pumpError(WidgetTester tester, Object error) async {
  final result = Completer<List<EmployerApplication>>();
  await tester.pumpWidget(
    MaterialApp(
      home: EmployerApplicationsScreen(
        applicationsService: _FakeEmployerApplicationsService(result.future),
      ),
    ),
  );
  await tester.pump();
  result.completeError(error);
  await tester.pumpAndSettle();
}

class _FakeEmployerApplicationsService implements EmployerApplicationsService {
  _FakeEmployerApplicationsService(this.result, {this.onLoad, this.onUpdate});

  final Future<List<EmployerApplication>> result;
  final Future<List<EmployerApplication>> Function(int call)? onLoad;
  final Future<void> Function(
    String applicationId,
    EmployerApplicationDecision decision,
  )?
  onUpdate;
  final List<(String, EmployerApplicationDecision)> decisions = [];
  int loadCalls = 0;

  @override
  Future<List<EmployerApplication>> loadApplications() {
    loadCalls++;
    return onLoad?.call(loadCalls) ?? result;
  }

  @override
  Future<void> updateStatus(
    String applicationId,
    EmployerApplicationDecision decision,
  ) async {
    decisions.add((applicationId, decision));
    await onUpdate?.call(applicationId, decision);
  }
}

class _InboxChatService implements ApplicationChatService {
  _InboxChatService(this.conversations);

  final Map<String, ChatConversation> conversations;
  final Map<String, List<ChatMessage>> history = {};
  final List<String> loaded = [];
  final List<(String, String)> sent = [];

  @override
  Future<ChatConversation> loadConversation(String applicationId) async {
    loaded.add(applicationId);
    return conversations[applicationId]!;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String applicationId) =>
      Stream.value(List.of(history[applicationId] ?? const []));

  @override
  Future<void> sendMessage(String applicationId, String content) async {
    final conversation = conversations[applicationId]!;
    sent.add((applicationId, content));
    (history[applicationId] ??= []).add(
      ChatMessage(
        id: 'message-${sent.length}',
        senderId: conversation.employerId,
        receiverId: conversation.studentId,
        content: content,
        timestamp: DateTime(2026, 11, 28),
      ),
    );
  }
}
