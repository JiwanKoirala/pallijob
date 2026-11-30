import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/main.dart';
import 'package:pallijob/screens/auth/welcome_screen.dart';
import 'package:pallijob/screens/student/student_dashboard_screen.dart';
import 'package:pallijob/screens/dashboard/desktop_dashboard_frame.dart';
import 'package:pallijob/screens/employer/employer_dashboard_screen.dart';
import 'package:pallijob/screens/student/student_applications_screen.dart';
import 'package:pallijob/screens/student/learning/student_learning_screen.dart';
import 'package:pallijob/screens/student/student_interview_prep_screen.dart';
import 'package:pallijob/screens/student/student_job_listings_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

StudentJobListing _job(int number, {bool legacy = false, String? title}) {
  return StudentJobListing(
    id: 'job-$number',
    title: title ?? 'Job $number',
    description: 'Help customers in the shop.',
    location: 'Seoul',
    requirements: 'Work weekends.',
    employerId: 'employer',
    createdAt: DateTime(2026, 11, 20 - number),
    workType: legacy ? null : 'Part-time',
    schedule: legacy ? null : 'Weekends',
    hourlyWage: number == 1 ? 12000 : null,
    visaRequirements: number == 1 ? const ['D-2', 'D-4'] : const [],
  );
}

void main() {
  testWidgets('the app publishes the Ocean Blue color scheme', (tester) async {
    await tester.pumpWidget(const MyApp());

    final scheme = tester
        .widget<MaterialApp>(find.byType(MaterialApp))
        .theme!
        .colorScheme;
    expect(scheme.primary, const Color(0xFF2563EB));
    expect(scheme.onPrimaryContainer, const Color(0xFF1E3A8A));
    expect(scheme.tertiary, const Color(0xFFF59E0B));
    expect(scheme.surface, const Color(0xFFFFFFFF));
    final primaryContrast =
        (scheme.onPrimary.computeLuminance() + 0.05) /
        (scheme.primary.computeLuminance() + 0.05);
    expect(primaryContrast, greaterThanOrEqualTo(4.5));
  });

  testWidgets('live preview loads jobs and displays up to four in order', (
    tester,
  ) async {
    final jobs = StreamController<List<StudentJobListing>>();
    addTearDown(jobs.close);
    await _pumpDashboard(tester, jobs: jobs.stream);

    expect(find.bySemanticsLabel('Loading jobs'), findsOneWidget);
    jobs.add([_job(1), _job(2, legacy: true), _job(3), _job(4), _job(5)]);
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Loading jobs'), findsNothing);
    final scrollable = find.byType(Scrollable);
    final position = tester.state<ScrollableState>(scrollable).position;
    final firstJob = find.text('Job 1');
    await tester.scrollUntilVisible(firstJob, 100);
    await tester.pumpAndSettle();
    final firstJobOffset = tester.getTopLeft(firstJob).dy + position.pixels;
    final firstCard = find.widgetWithText(Card, 'Job 1');
    expect(find.text('₩12,000/hr'), findsOneWidget);
    expect(find.text('D-2'), findsOneWidget);
    expect(find.text('D-4'), findsOneWidget);
    expect(
      find.descendant(of: firstCard, matching: find.text('Seoul')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: firstCard, matching: find.text('Part-time')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: firstCard, matching: find.text('Weekends')),
      findsOneWidget,
    );
    final secondJob = find.text('Job 2');
    await tester.scrollUntilVisible(secondJob, 100);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(secondJob).dy + position.pixels,
      greaterThan(firstJobOffset),
    );
    expect(
      find.descendant(
        of: find.widgetWithText(Card, 'Job 2'),
        matching: find.text('Weekends'),
      ),
      findsNothing,
    );

    await tester.scrollUntilVisible(
      find.text('Job 4'),
      100,
      scrollable: scrollable,
    );
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('Job 4').hitTestable(), findsOneWidget);
    expect(find.text('Job 5'), findsNothing);
    position.jumpTo(0);

    jobs.add([_job(0), _job(1)]);
    await tester.pumpAndSettle();
    final newestJob = find.text('Job 0');
    await tester.scrollUntilVisible(newestJob, 100);
    await tester.pumpAndSettle();
    expect(newestJob.hitTestable(), findsOneWidget);
    expect(find.text('Job 4'), findsNothing);
  });

  testWidgets('tapping the job metadata opens its existing details route', (
    tester,
  ) async {
    final job = _job(1);
    await _pumpDashboard(tester, jobs: Stream.value([job]));
    await tester.pumpAndSettle();

    final location = find.text('Seoul');
    await tester.scrollUntilVisible(location, 100);
    await tester.pumpAndSettle();
    await tester.tap(location);
    await tester.pumpAndSettle();

    final details = tester.widget<StudentJobDetailsScreen>(
      find.byType(StudentJobDetailsScreen),
    );
    expect(details.job, same(job));
    expect(details.isEmployerView, isFalse);
    expect(find.text('Job Details'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Job 1'), findsOneWidget);
  });

  testWidgets('Interview Prep opens from Home and back restores the job feed', (
    tester,
  ) async {
    await _pumpDashboard(tester, jobs: Stream.value([_job(1)]));
    await tester.pumpAndSettle();

    final card = find.widgetWithText(Card, 'Interview Prep');
    final search = find.widgetWithText(FilledButton, 'Search Jobs');
    final latestJobs = find.text('Latest Jobs');
    expect(
      tester.getRect(card).top,
      greaterThan(tester.getRect(search).bottom),
    );
    expect(
      tester.getRect(card).bottom,
      lessThan(tester.getRect(latestJobs).top),
    );
    expect(tester.getCenter(card).dx, tester.getCenter(search).dx);
    expect(find.text('Learn & Prepare'), findsOneWidget);
    final culture = find.widgetWithText(Card, 'Korean Work Culture');
    expect(
      tester.getRect(culture).top,
      greaterThan(tester.getRect(card).bottom),
    );
    expect(
      tester.getRect(culture).bottom,
      lessThan(tester.getRect(latestJobs).top),
    );
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(StudentInterviewPrepScreen), findsOneWidget);
    expect(find.text('Choose a job category'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Job 1'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Search Jobs').hitTestable(), findsOneWidget);

    await tester.tap(culture);
    await tester.pumpAndSettle();
    expect(find.byType(StudentLearningScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Latest Jobs').hitTestable(), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
  });

  testWidgets('shows empty and stream error states', (tester) async {
    final jobs = StreamController<List<StudentJobListing>>();
    addTearDown(jobs.close);
    await _pumpDashboard(tester, jobs: jobs.stream);

    jobs.add([]);
    await tester.pumpAndSettle();
    expect(find.text('No jobs available yet.'), findsOneWidget);

    jobs.addError(StateError('Could not connect'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load jobs.'), findsOneWidget);
    expect(find.text('No jobs available yet.'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Search Jobs'), findsOneWidget);
  });

  for (final label in ['Search Jobs', 'See all', 'Jobs']) {
    testWidgets('$label opens the existing full listings route', (
      tester,
    ) async {
      await _pumpDashboard(tester, jobs: Stream.value([]));
      await tester.pumpAndSettle();

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(find.byType(StudentJobListingsScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0,
      );
    });
  }

  testWidgets('logout signs out and removes the dashboard route', (
    tester,
  ) async {
    var signOutCalls = 0;
    await _pumpDashboard(
      tester,
      jobs: Stream.value([]),
      signOut: () async => signOutCalls++,
    );
    await tester.tap(find.byTooltip('Log out'));
    await tester.pumpAndSettle();

    expect(signOutCalls, 1);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(
      find.byType(StudentDashboardScreen, skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('logout failure keeps the student on the dashboard', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      jobs: Stream.value([]),
      signOut: () async => throw StateError('Sign out failed'),
    );
    await tester.tap(find.byTooltip('Log out'));
    await tester.pumpAndSettle();

    expect(find.text('Could not log out. Please try again.'), findsOneWidget);
    expect(find.byType(StudentDashboardScreen), findsOneWidget);
  });

  for (final size in [
    const Size(1920, 1080),
    const Size(1440, 900),
    const Size(1280, 800),
    const Size(1100, 650),
    const Size(768, 1024),
    const Size(390, 844),
  ]) {
    testWidgets('responsive dashboard at ${size.width} × ${size.height}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      const korean = '주말 한식당 홀 서비스와 고객 안내 및 매장 운영을 함께할 직원을 모집합니다';
      const english =
          'Bilingual weekend customer service and private events assistant for a busy downtown restaurant';
      await _pumpDashboard(
        tester,
        jobs: Stream.value([
          _job(1, title: korean),
          _job(2, title: english),
          _job(3),
          _job(4),
        ]),
        fullName: 'Emilia Alexandra María de los Ángeles Montgomery-Watanabe',
      );
      await tester.pumpAndSettle();

      final desktop = size.width >= 1100;
      expect(
        find.byType(DashboardBrandPanel),
        desktop ? findsOneWidget : findsNothing,
      );
      expect(
        find.byIcon(Icons.groups_rounded),
        desktop ? findsNWidgets(2) : findsOneWidget,
      );
      final search = find.widgetWithText(FilledButton, 'Search Jobs');
      if (desktop) {
        expect(tester.getSize(search).width, greaterThanOrEqualTo(524));
      }
      final list = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      );
      for (final title in [korean, english, 'Job 4']) {
        await tester.scrollUntilVisible(
          find.text(title),
          120,
          scrollable: list,
        );
        await tester.pumpAndSettle();
        expect(find.text(title).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.text(size.width >= 600 ? 'Applications' : 'Apps'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentApplicationsScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: OceanBlue.lightTheme(),
          home: const EmployerDashboardScreen(fullName: '김지민'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(DashboardBrandPanel),
        desktop ? findsOneWidget : findsNothing,
      );
      expect(find.text('안녕하세요, 김지민님!').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('resizing keeps one subscription to the live job feed', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(768, 1024);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var subscriptions = 0;
    final jobs = StreamController<List<StudentJobListing>>(
      onListen: () => subscriptions++,
    );
    addTearDown(jobs.close);

    await _pumpDashboard(
      tester,
      jobs: jobs.stream,
      fullName: 'Student Example',
    );
    jobs.add([_job(1)]);
    await tester.pumpAndSettle();

    for (final size in [
      const Size(1440, 900),
      const Size(1280, 800),
      const Size(390, 844),
      const Size(1920, 1080),
      const Size(768, 1024),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Welcome, Student Example!').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Search Jobs').hitTestable(), findsOneWidget);
      expect(find.text('Learn & Prepare'), findsOneWidget);
      expect(find.text('Latest Jobs'), findsOneWidget);
      expect(find.text('Job 1'), findsOneWidget);
      expect(subscriptions, 1);
    }

    jobs.add([_job(2)]);
    await tester.pumpAndSettle();
    expect(find.text('Job 2'), findsOneWidget);
    expect(find.text('Job 1'), findsNothing);
    expect(subscriptions, 1);
  });

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets('dashboard fits at ${size.width} logical pixels and 2x text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      const longTitle = 'Bilingual weekend customer service and event support';
      final fullName = size.width == 320
          ? 'Alexandra Maria Elizabeth Catherine Mendoza de la Cruz'
          : null;
      await _pumpDashboard(
        tester,
        jobs: Stream.value([
          _job(1, title: longTitle),
          for (var index = 2; index <= 4; index++) _job(index),
        ]),
        fullName: fullName,
        textScaler: const TextScaler.linear(2),
      );
      await tester.pumpAndSettle();

      final search = find.widgetWithText(FilledButton, 'Search Jobs');
      final bar = find.byType(NavigationBar);
      final firstJob = find.text(longTitle);
      expect(search.hitTestable(), findsOneWidget);
      expect(tester.getSize(search).height, greaterThanOrEqualTo(48));
      expect(
        find
            .text(fullName == null ? 'Welcome!' : 'Welcome, $fullName!')
            .hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Find your next opportunity in Korea.'), findsOneWidget);
      for (final label in ['Community', 'My Profile', 'Log out']) {
        final action = find.byTooltip(label);
        expect(action.hitTestable(), findsOneWidget);
        expect(tester.getSize(action).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      }
      final searchPosition = tester.getTopLeft(search);
      final searchCenterX = tester.getCenter(search).dx;
      final card = find.widgetWithText(Card, 'Interview Prep');
      await tester.scrollUntilVisible(card, 80);
      await tester.pumpAndSettle();
      expect(find.text('Interview Prep').hitTestable(), findsOneWidget);
      expect(tester.getCenter(card).dx, searchCenterX);
      final culture = find.text('Korean Work Culture');
      await tester.scrollUntilVisible(culture, 100);
      await tester.pumpAndSettle();
      expect(culture.hitTestable(), findsOneWidget);
      expect(
        tester
            .widgetList<NavigationDestination>(
              find.byType(NavigationDestination),
            )
            .map((destination) => destination.label),
        ['Jobs', 'Apps', 'Alerts', 'Work FAQ'],
      );
      for (final label in [
        'My Applications',
        'Notifications',
        'Work Information & FAQ',
      ]) {
        expect(find.byTooltip(label).hitTestable(), findsOneWidget);
      }
      expect(tester.getBottomLeft(bar).dy, size.height);
      final barPosition = tester.getTopLeft(bar);
      final scrollPosition = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;

      await tester.scrollUntilVisible(firstJob, 100);
      await tester.pumpAndSettle();
      expect(firstJob.hitTestable(), findsOneWidget);

      final lastJob = find.text('Job 4');
      await tester.scrollUntilVisible(
        lastJob,
        100,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(bar), barPosition);
      if (size.width == 390) {
        expect(tester.getTopLeft(search), searchPosition);
      }
      expect(scrollPosition.pixels, greaterThan(0));
      expect(lastJob.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _pumpDashboard(
  WidgetTester tester, {
  required Stream<List<StudentJobListing>> jobs,
  Future<void> Function()? signOut,
  TextScaler textScaler = TextScaler.noScaling,
  String? fullName,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: OceanBlue.lightTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: textScaler,
          padding: const EdgeInsets.only(top: 47, bottom: 34),
        ),
        child: child!,
      ),
      home: StudentDashboardScreen(
        latestJobsStream: jobs,
        signOut: signOut,
        fullName: fullName,
      ),
    ),
  );
}
