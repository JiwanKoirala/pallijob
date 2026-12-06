import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/employer/edit_job_screen.dart';
import 'package:pallijob/screens/employer/employer_dashboard_screen.dart';
import 'package:pallijob/screens/employer/post_job_screen.dart';
import 'package:pallijob/screens/job_posting_terms.dart';
import 'package:pallijob/screens/student/student_job_listings_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

void main() {
  test('selects and trims a bounded employer name from the profile', () {
    expect(
      employerDisplayNameFromProfile({
        'companyName': '\u3000PalliJob Cafe\u00a0',
        'businessName': 'Legacy Cafe',
      }),
      'PalliJob Cafe',
    );
    expect(
      employerDisplayNameFromProfile({
        'companyName': '  ',
        'businessName': '\t부산 카페\n',
      }),
      '부산 카페',
    );
    expect(
      employerDisplayNameFromProfile({
        'companyName': '가' * 101,
        'businessName': 42,
        'email': 'private@example.test',
        'uid': 'private-id',
      }),
      isNull,
    );
    expect(readEmployerDisplayName('가' * 100), '가' * 100);
  });

  testWidgets(
    'student referral requires consent and submits shared job fields',
    (tester) async {
      Map<String, dynamic>? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: PostJobScreen(
            isReferral: true,
            isEmployer: false,
            createJob: (fields) async => saved = fields,
          ),
        ),
      );
      Future<void> enter(String label, String value) async {
        final field = find.widgetWithText(TextFormField, label);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }

      await enter('Job title', 'Cafe assistant');
      await enter('Description', 'Serve drinks');
      await enter('Location', 'Seoul');
      await enter('Requirements', 'Weekend availability');
      final workType = find.byKey(const ValueKey('post-job-work-type'));
      await tester.ensureVisible(workType);
      await tester.tap(workType);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Part-time').last);
      await tester.pumpAndSettle();
      await enter('Hourly pay (KRW)', '12000');
      await enter('Workplace', 'Campus Cafe');
      await enter('Working hours', '10:00–14:00');
      await enter('Vacancies', '2');
      await enter('Employer contact', 'work@example.test');

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Post referral');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(saved, isNull);
      expect(find.text('Confirm permission to continue.'), findsOneWidget);

      final consent = find.byType(CheckboxListTile);
      await tester.ensureVisible(consent);
      await tester.pumpAndSettle();
      await tester.tap(consent);
      await tester.pumpAndSettle();
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(saved, containsPair('employerContact', 'work@example.test'));
      expect(saved, containsPair('workplaceName', 'Campus Cafe'));
      expect(saved, containsPair('hourlyWage', 12000));
      expect(saved, containsPair('vacancies', 2));
      expect(saved, isNot(contains('employerId')));
    },
  );

  testWidgets('posting dashboard card opens the Korean posting form', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: EmployerDashboardScreen()));

    await tester.tap(find.text('채용 공고 등록'));
    await tester.pumpAndSettle();

    expect(find.text('채용 공고 작성'), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(EmployerDashboardScreen), findsOneWidget);
  });

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets(
      'employer dashboard routes and labels fit at ${size.width} with 2x text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(_oceanApp(const EmployerDashboardScreen()));

        final post = find.text('채용 공고 등록');
        await tester.ensureVisible(post);
        await tester.pumpAndSettle();
        await tester.tap(post);
        await tester.pumpAndSettle();
        expect(find.byType(PostJobScreen), findsOneWidget);
        await tester.tap(find.byTooltip('뒤로'));
        await tester.pumpAndSettle();
        expect(find.byType(EmployerDashboardScreen), findsOneWidget);

        for (final title in ['채용 공고 관리', '지원서 확인', '알림', '메시지', '내 프로필']) {
          final action = find.text(title);
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget);
        }
        expect(
          tester.widget<InkWell>(find.widgetWithText(InkWell, '메시지')).onTap,
          isNotNull,
        );
        expect(tester.takeException(), isNull);
      },
    );

    for (final editing in [false, true]) {
      testWidgets(
        '${editing ? 'edit' : 'posting'} form handles the keyboard and Korean validation at ${size.width} with 2x text',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          addTearDown(tester.view.resetViewInsets);
          var writes = 0;
          const listing = StudentJobListing(
            id: 'korean-job',
            title: '서울 주말 고객 응대와 매장 운영을 함께할 아르바이트 모집',
            description: '방문 고객에게 주문 방법을 안내하고 매장을 정리합니다.',
            location: '서울',
            requirements: '주말 근무 가능',
            employerId: 'employer-1',
            createdAt: null,
            hourlyWage: 12000,
            visaRequirements: ['D-2'],
          );
          await tester.pumpWidget(
            _oceanApp(
              editing
                  ? EditJobScreen(
                      job: listing,
                      updateJob: (_, _) async => writes++,
                    )
                  : PostJobScreen(createJob: (_) async => writes++),
            ),
          );
          await tester.pumpAndSettle();
          final wage = find.byKey(const ValueKey('job-hourly-wage'));
          await tester.ensureVisible(wage);
          await tester.pumpAndSettle();
          await tester.enterText(wage, '0');
          tester.view.viewInsets = const FakeViewPadding(bottom: 230);
          await tester.pumpAndSettle();
          expect(tester.testTextInput.isVisible, isTrue);
          expect(tester.takeException(), isNull);

          final submit = find.text(editing ? '변경 사항 저장' : '공고 등록');
          await tester.ensureVisible(submit);
          await tester.pumpAndSettle();
          expect(submit.hitTestable(), findsOneWidget);
          await tester.tap(submit);
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          final error = find.text('시급은 1원부터 1,000,000원까지 정수로 입력해 주세요.');
          await tester.ensureVisible(error);
          await tester.pumpAndSettle();
          expect(error.hitTestable(), findsOneWidget);
          expect(writes, 0);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('shows required-field validation without submitting', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PostJobScreen()));

    expect(find.text('공고 제목'), findsOneWidget);
    expect(find.text('상세 설명'), findsOneWidget);
    expect(find.text('근무 지역'), findsOneWidget);
    expect(find.text('지원 요건'), findsOneWidget);
    expect(find.text('근무 형태'), findsOneWidget);

    await tester.ensureVisible(find.text('공고 등록'));
    await tester.tap(find.text('공고 등록'));
    await tester.pumpAndSettle();

    expect(find.text('공고 제목은 필수 입력 항목입니다.'), findsOneWidget);
    expect(find.text('상세 설명은 필수 입력 항목입니다.'), findsOneWidget);
    expect(find.text('근무 지역은 필수 입력 항목입니다.'), findsOneWidget);
    expect(find.text('지원 요건은 필수 입력 항목입니다.'), findsOneWidget);
    expect(find.text('근무 형태를 선택해 주세요.'), findsOneWidget);
    expect(find.text('근무 일정은 필수 입력 항목입니다.'), findsNothing);
  });

  testWidgets('employer can select a work type when creating a job', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PostJobScreen()));

    await tester.ensureVisible(
      find.byKey(const ValueKey('post-job-work-type')),
    );
    await tester.tap(find.byKey(const ValueKey('post-job-work-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('임시/계약직').last);
    await tester.pumpAndSettle();

    expect(find.text('임시/계약직'), findsOneWidget);
    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byKey(const ValueKey('post-job-work-type')),
          )
          .initialValue,
      'Temporary/Contract',
    );
  });

  testWidgets('validates optional Korean terms and writes typed values', (
    tester,
  ) async {
    final writes = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: PostJobScreen(
          createJob: (fields) async {
            writes.add(fields);
          },
        ),
      ),
    );

    for (final label in ['공고 제목', '상세 설명', '근무 지역', '지원 요건']) {
      await tester.enterText(find.widgetWithText(TextFormField, label), '입력');
    }
    final workType = find.byKey(const ValueKey('post-job-work-type'));
    await tester.ensureVisible(workType);
    await tester.tap(workType);
    await tester.pumpAndSettle();
    await tester.tap(find.text('시간제').last);
    await tester.pumpAndSettle();

    final wage = find.byKey(const ValueKey('job-hourly-wage'));
    final submit = find.text('공고 등록');
    expect(find.text('시급 (원)'), findsOneWidget);
    expect(find.text('지원 가능 비자 유형'), findsOneWidget);
    for (final value in ['abc', '0', '-1', '12000.5', '1000001']) {
      await tester.enterText(wage, value);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('시급은 1원부터 1,000,000원까지 정수로 입력해 주세요.'), findsOneWidget);
    }
    expect(writes, isEmpty);

    await tester.enterText(wage, '12000');
    for (final code in ['D-2', 'D-4']) {
      final chip = find.widgetWithText(FilterChip, code);
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(chip).selected, isTrue);
    }
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(writes.single['hourlyWage'], 12000);
    expect(writes.single['visaRequirements'], ['D-2', 'D-4']);
    expect(writes.single['workType'], 'Part-time');
    expect(tester.widget<TextFormField>(wage).controller!.text, isEmpty);
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'D-2'))
          .selected,
      isFalse,
    );
    expect(find.text('채용 공고가 등록되었습니다.'), findsOneWidget);
  });

  testWidgets('schedule is optional and offers the approved choices', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PostJobScreen()));

    final scheduleField = find.byKey(const ValueKey('post-job-schedule'));
    await tester.ensureVisible(scheduleField);
    await tester.tap(scheduleField);
    await tester.pumpAndSettle();

    expect(find.text('선택 안 함'), findsNWidgets(2));
    expect(find.text('평일'), findsOneWidget);
    expect(find.text('주말'), findsOneWidget);
    expect(find.text('유연 근무'), findsOneWidget);

    await tester.tap(find.text('유연 근무').last);
    await tester.pumpAndSettle();
    expect(find.text('유연 근무'), findsOneWidget);
    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byKey(const ValueKey('post-job-schedule')),
          )
          .initialValue,
      'Flexible',
    );
  });
}

MaterialApp _oceanApp(Widget home) => MaterialApp(
  theme: OceanBlue.lightTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: const TextScaler.linear(2)),
    child: child!,
  ),
  home: home,
);
