import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/employer/employer_dashboard_screen.dart';
import 'package:pallijob/screens/employer/post_job_screen.dart';
import 'package:pallijob/screens/job_posting_terms.dart';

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

  testWidgets('posting dashboard card opens the Korean posting form', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: EmployerDashboardScreen()));

    await tester.tap(find.text('채용 공고 등록'));
    await tester.pumpAndSettle();

    expect(find.text('채용 공고 작성'), findsOneWidget);
  });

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
