import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/job_posting_terms.dart';
import 'package:pallijob/screens/student/cv/student_cv.dart';
import 'package:pallijob/screens/student/job_application_service.dart';
import 'package:pallijob/screens/student/student_job_matching.dart';
import 'package:pallijob/screens/student/student_job_listings_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

const job = StudentJobListing(
  id: 'job-1',
  title: 'Cafe Assistant',
  description: 'Help prepare drinks and serve customers.',
  location: 'Seoul',
  requirements: 'Friendly and reliable.',
  employerId: 'employer-1',
  createdAt: null,
  workType: 'Part-time',
  schedule: 'Weekdays',
);
const secondJob = StudentJobListing(
  id: 'job-2',
  title: 'Shop Assistant',
  description: 'Help customers find products.',
  location: 'Busan',
  requirements: 'Helpful and organized.',
  employerId: 'employer-2',
  createdAt: null,
  workType: 'Full-time',
  schedule: 'Weekends',
);
const thirdJob = StudentJobListing(
  id: 'job-3',
  title: 'Delivery Driver',
  description: 'Deliver local orders.',
  location: 'Busan',
  requirements: 'Valid driver license.',
  employerId: 'employer-3',
  createdAt: null,
);
const fourthJob = StudentJobListing(
  id: 'job-4',
  title: 'Temporary Cleaner',
  description: 'Help clean a local office.',
  location: 'Busan',
  requirements: 'Reliable and punctual.',
  employerId: 'employer-4',
  createdAt: null,
  workType: 'Temporary/Contract',
  schedule: 'Flexible',
);

const testJobs = [job, secondJob, thirdJob, fourthJob];

void main() {
  test('posting terms decode safely from Firestore values', () {
    for (final value in [null, 12000.5, '12000', -1, 1000001]) {
      expect(readJobHourlyWage(value), isNull);
    }
    expect(readJobHourlyWage(12000), 12000);
    expect(readJobVisaRequirements(null), isEmpty);
    expect(readJobVisaRequirements('D-2'), isEmpty);
    expect(readJobVisaRequirements(['D-4', 'D-2', 'D-2', 4, 'unknown']), [
      'D-2',
      'D-4',
    ]);
  });

  testWidgets(
    'active referrals show contact details and closed jobs are hidden',
    (tester) async {
      const referral = StudentJobListing(
        id: 'referral',
        title: 'Campus Cafe',
        description: 'Serve customers.',
        location: 'Seoul',
        requirements: 'Weekend availability.',
        employerId: '',
        createdAt: null,
        isReferral: true,
        workplaceName: 'Campus Cafe West',
        workingHours: '10:00–14:00',
        vacancies: 2,
        employerContact: 'work@example.test',
      );
      const filled = StudentJobListing(
        id: 'filled',
        title: 'Closed listing',
        description: '',
        location: 'Seoul',
        requirements: '',
        employerId: 'employer',
        createdAt: null,
        jobStatus: 'filled',
      );
      const deleted = StudentJobListing(
        id: 'deleted',
        title: 'Deleted listing',
        description: '',
        location: 'Seoul',
        requirements: '',
        employerId: 'employer',
        createdAt: null,
        jobStatus: 'deleted',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: StudentJobListingsScreen(
            jobsStream: Stream.value(const [referral, job, filled, deleted]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 jobs found'), findsOneWidget);
      expect(find.text('Student Referral'), findsOneWidget);
      expect(find.text('Closed listing'), findsNothing);
      expect(find.text('Deleted listing'), findsNothing);

      await tester.tap(find.text('Campus Cafe'));
      await tester.pumpAndSettle();
      final contact = find.text('work@example.test');
      await tester.ensureVisible(contact);
      expect(contact.hitTestable(), findsOneWidget);
      expect(
        find.text('Contact the employer directly to apply.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('apply-for-job')), findsNothing);
    },
  );

  testWidgets('filters and matching preferences collapse independently', (
    tester,
  ) async {
    await _pumpListings(tester);
    final location = find.byKey(const ValueKey('job-location-filter'));
    final preferredLocation = find.byKey(
      const ValueKey('preferred-job-location'),
    );

    expect(location, findsNothing);
    expect(preferredLocation, findsNothing);
    expect(find.text('4 jobs found').hitTestable(), findsOneWidget);
    expect(find.text('Cafe Assistant').hitTestable(), findsOneWidget);

    await _toggleFilters(tester);
    expect(location, findsOneWidget);
    expect(preferredLocation, findsNothing);
    await _toggleFilters(tester);
    expect(location, findsNothing);

    await tester.tap(find.text('Matching preferences'));
    await tester.pumpAndSettle();
    expect(preferredLocation, findsOneWidget);
    expect(location, findsNothing);
    await tester.tap(find.text('Matching preferences'));
    await tester.pumpAndSettle();

    expect(preferredLocation, findsNothing);
    expect(find.text('Cafe Assistant').hitTestable(), findsOneWidget);
  });

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets('listings fit at ${size.width} pixels with 2x text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await _pumpListings(tester, textScaler: const TextScaler.linear(2));

      final firstTitle = find.text('Cafe Assistant');
      expect(firstTitle, findsOneWidget);
      expect(tester.getTopLeft(firstTitle).dy, lessThan(size.height));
      expect(tester.getTopLeft(firstTitle).dy, greaterThan(56));
      expect(tester.takeException(), isNull);
      await _toggleFilters(tester);
      final schedule = find.byKey(const ValueKey('job-schedule-filter'));
      await tester.ensureVisible(schedule);
      await tester.pumpAndSettle();
      await tester.tap(schedule);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekdays').last);
      await tester.pumpAndSettle();
      await _toggleFilters(tester);
      expect(schedule, findsNothing);
      expect(find.widgetWithText(Chip, 'Weekdays'), findsOneWidget);
      expect(find.text('1 job found'), findsOneWidget);

      final matching = find.text('Matching preferences');
      await tester.ensureVisible(matching);
      await tester.pumpAndSettle();
      await tester.tap(matching);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('preferred-job-schedule')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final (size, title) in [
    (
      const Size(390, 844),
      'Bilingual weekend customer service and event support assistant',
    ),
    (const Size(320, 568), '서울 주말 고객 응대 및 행사 운영을 지원하는 아르바이트 모집'),
  ]) {
    testWidgets(
      'search keyboard, long titles and Apply fit at ${size.width} with 2x text',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewInsets);
        final listing = StudentJobListing(
          id: 'long-title',
          title: title,
          description: 'Support a busy local team.',
          location: 'Seoul',
          requirements: 'Weekend availability.',
          employerId: 'private-uid',
          employerDisplayName: size.width == 390 ? 'PalliJob Cafe' : null,
          createdAt: null,
          hourlyWage: size.width == 390 ? 12000 : null,
        );
        final service = _FakeJobApplicationService(
          savedCv: (
            studentId: 'student-1',
            cv: StudentCv({StudentCvSection.summary: 'Cafe experience'}),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: OceanBlue.lightTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: StudentJobListingsScreen(
              jobsStream: Stream.value([listing, secondJob]),
              preferencesService: _FakeStudentJobPreferencesService(),
              applicationService: service,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final search = find.byKey(const ValueKey('job-search-field'));
        await tester.tap(search);
        tester.view.viewInsets = const FakeViewPadding(bottom: 250);
        await tester.enterText(search, 'Seoul');
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        expect(search.hitTestable(), findsOneWidget);
        expect(find.text('1 job found'), findsOneWidget);
        expect(find.text('Shop Assistant'), findsNothing);
        expect(tester.takeException(), isNull);

        FocusManager.instance.primaryFocus?.unfocus();
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        final titleFinder = find.text(title);
        await tester.scrollUntilVisible(
          titleFinder,
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(titleFinder).maxLines, 3);
        expect(
          find.text('PalliJob Cafe'),
          size.width == 390 ? findsOneWidget : findsNothing,
        );
        expect(find.textContaining('private-uid'), findsNothing);
        await tester.tap(titleFinder);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<StudentJobDetailsScreen>(
                find.byType(StudentJobDetailsScreen),
              )
              .job,
          same(listing),
        );
        expect(tester.widget<Text>(titleFinder).maxLines, isNull);
        expect(
          find.text('Employer name unavailable'),
          size.width == 320 ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('₩12,000/hr'),
          size.width == 390 ? findsOneWidget : findsNothing,
        );
        expect(find.byType(NavigationBar), findsNothing);

        final apply = find.byKey(const ValueKey('apply-for-job'));
        expect(apply.hitTestable(), findsOneWidget);
        final position = tester.getRect(apply);
        expect(position.bottom, lessThanOrEqualTo(size.height - 20));
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(apply), position);
        expect(apply.hitTestable(), findsOneWidget);

        await _openApplicationDialog(tester);
        final consent = find.byType(CheckboxListTile);
        expect(tester.widget<CheckboxListTile>(consent).value, isFalse);
        await tester.ensureVisible(consent);
        await tester.pumpAndSettle();
        await tester.tap(consent);
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(consent).value, isTrue);
        await tester.tap(find.byKey(const ValueKey('cancel-job-application')));
        await tester.pumpAndSettle();
        expect(service.applyCalls, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('shows loading state while jobs are loading', (tester) async {
    final controller = StreamController<List<StudentJobListing>>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: controller.stream,
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading jobs'), findsOneWidget);
  });

  testWidgets('shows an empty state when no jobs exist', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(const <StudentJobListing>[]),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No jobs available yet'), findsOneWidget);
  });

  testWidgets('lists jobs and opens their complete details', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(const [job]),
          applicationService: _FakeJobApplicationService(),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cafe Assistant'), findsOneWidget);
    expect(find.text('Seoul'), findsOneWidget);
    expect(find.text('Part-time'), findsOneWidget);
    expect(find.text('Weekdays'), findsOneWidget);
    expect(
      find.text('Help prepare drinks and serve customers.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Help prepare drinks and serve customers.'));
    await tester.pumpAndSettle();

    expect(find.text('Job Details'), findsOneWidget);
    expect(find.text('Friendly and reliable.'), findsOneWidget);
    expect(find.text('Employer'), findsOneWidget);
    expect(find.text('Employer name unavailable'), findsOneWidget);
    expect(find.text('Employer ID'), findsNothing);
    expect(find.text('employer-1'), findsNothing);
    expect(find.text('Work type'), findsOneWidget);
    expect(find.text('Schedule'), findsOneWidget);
    expect(find.text('Weekdays'), findsOneWidget);
    expect(find.text('Not available'), findsOneWidget);
  });

  testWidgets('job details show the saved employer name instead of a UID', (
    tester,
  ) async {
    const namedJob = StudentJobListing(
      id: 'named-job',
      title: 'Cafe Assistant',
      description: 'Help customers.',
      location: 'Seoul',
      requirements: 'Experience preferred.',
      employerId: 'private-employer-id',
      employerDisplayName: 'PalliJob Cafe',
      createdAt: null,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobDetailsScreen(
          job: namedJob,
          applicationService: _FakeJobApplicationService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Employer'), findsOneWidget);
    expect(find.text('PalliJob Cafe'), findsOneWidget);
    expect(find.text('Employer name unavailable'), findsNothing);
    expect(find.text('private-employer-id'), findsNothing);
  });

  testWidgets(
    'shows declared terms without filtering or blocking applications',
    (tester) async {
      const declared = StudentJobListing(
        id: 'declared',
        title: 'Declared job',
        description: 'Help customers.',
        location: 'Seoul',
        requirements: 'Experience preferred.',
        employerId: 'employer',
        createdAt: null,
        hourlyWage: 12000,
        visaRequirements: ['D-2', 'D-4'],
      );
      final applicationService = _FakeJobApplicationService();
      await tester.pumpWidget(
        MaterialApp(
          home: StudentJobListingsScreen(
            jobsStream: Stream.value(const [declared, job]),
            applicationService: applicationService,
            preferencesService: _FakeStudentJobPreferencesService(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 jobs found'), findsOneWidget);
      expect(find.text('Cafe Assistant'), findsOneWidget);
      expect(find.text('₩12,000/hr'), findsOneWidget);
      expect(find.text('D-2'), findsOneWidget);
      expect(find.text('D-4'), findsOneWidget);

      final title = find.text('Declared job');
      await tester.ensureVisible(title);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.text('Employer-declared visa requirements'), findsOneWidget);
      expect(find.text('D-2, D-4'), findsOneWidget);
      expect(
        find.text('Verify your work authorization separately.'),
        findsOneWidget,
      );
      final apply = find.text('Apply for Job');
      await tester.ensureVisible(apply);
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(
        find.text('Submit an application for "Declared job"?'),
        findsOneWidget,
      );
    },
  );

  testWidgets('explains permission denied errors', (tester) async {
    final permissionError = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.error(permissionError),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load jobs'), findsOneWidget);
    expect(find.textContaining('do not have permission'), findsOneWidget);
  });

  testWidgets(
    'searches titles case-insensitively and trims surrounding spaces',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: StudentJobListingsScreen(
            jobsStream: Stream.value(testJobs),
            preferencesService: _FakeStudentJobPreferencesService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('job-search-field')),
        '  cAfE  ',
      );
      await tester.pumpAndSettle();

      expect(find.text('Cafe Assistant'), findsOneWidget);
      expect(find.text('Shop Assistant'), findsNothing);
      expect(find.text('Delivery Driver'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('job-search-field')),
        '  sEoUl  ',
      );
      await tester.pumpAndSettle();

      expect(find.text('Cafe Assistant'), findsOneWidget);
      expect(find.text('Shop Assistant'), findsNothing);
      expect(find.text('Delivery Driver'), findsNothing);
    },
  );

  testWidgets('filters jobs by selected location', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _toggleFilters(tester);

    await tester.tap(find.byKey(const ValueKey('job-location-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Busan').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();

    expect(find.text('Shop Assistant'), findsOneWidget);
    expect(find.text('Delivery Driver'), findsOneWidget);
    expect(find.text('Cafe Assistant'), findsNothing);
  });

  testWidgets('filters jobs by selected work type', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _toggleFilters(tester);

    await tester.tap(find.byKey(const ValueKey('job-work-type-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Full-time').last);
    await tester.pumpAndSettle();

    expect(find.text('Shop Assistant'), findsOneWidget);
    expect(find.text('Cafe Assistant'), findsNothing);
    expect(find.text('Delivery Driver'), findsNothing);
  });

  testWidgets('legacy jobs remain visible under All Types', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value([thirdJob]),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Delivery Driver'));

    expect(find.text('Delivery Driver'), findsOneWidget);
    expect(find.text('Work type not specified'), findsOneWidget);
  });

  testWidgets('filters jobs by all advertised schedule values', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _toggleFilters(tester);

    final scheduleFilter = find.byKey(const ValueKey('job-schedule-filter'));
    for (final (schedule, expectedTitle) in [
      ('Weekdays', 'Cafe Assistant'),
      ('Weekends', 'Shop Assistant'),
      ('Flexible', 'Temporary Cleaner'),
    ]) {
      await tester.tap(scheduleFilter);
      await tester.pumpAndSettle();
      await tester.tap(find.text(schedule).last);
      await tester.pumpAndSettle();

      expect(find.text(expectedTitle), findsOneWidget);
      for (final otherTitle in [
        'Cafe Assistant',
        'Shop Assistant',
        'Delivery Driver',
        'Temporary Cleaner',
      ]) {
        if (otherTitle != expectedTitle) {
          expect(find.text(otherTitle), findsNothing);
        }
      }
    }
  });

  testWidgets('combines work type with search and location filters', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _toggleFilters(tester);

    await tester.enterText(
      find.byKey(const ValueKey('job-search-field')),
      'assistant',
    );
    await tester.tap(find.byKey(const ValueKey('job-location-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Busan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('job-work-type-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Full-time').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('job-schedule-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekends').last);
    await tester.pumpAndSettle();

    expect(find.text('Shop Assistant'), findsOneWidget);
    expect(find.text('Cafe Assistant'), findsNothing);
    expect(find.text('Delivery Driver'), findsNothing);
    expect(find.text('Temporary Cleaner'), findsNothing);
  });

  testWidgets('combines search and location filters', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _toggleFilters(tester);

    await tester.enterText(
      find.byKey(const ValueKey('job-search-field')),
      'assistant',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('job-location-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Busan').last);
    await tester.pumpAndSettle();

    expect(find.text('Shop Assistant'), findsOneWidget);
    expect(find.text('Cafe Assistant'), findsNothing);
    expect(find.text('Delivery Driver'), findsNothing);
  });

  testWidgets('clears search and location filters', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: _FakeStudentJobPreferencesService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _toggleFilters(tester);
    await tester.tap(find.byKey(const ValueKey('job-location-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seoul').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('job-work-type-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Part-time').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('job-schedule-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flexible').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('job-search-field')),
      'no match',
    );
    await tester.pumpAndSettle();
    expect(find.text('No matching jobs'), findsOneWidget);
    expect(find.text('0 jobs found'), findsOneWidget);
    await _toggleFilters(tester);
    expect(find.widgetWithText(Chip, 'Seoul'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Part-time'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Flexible'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('clear-job-filters')));
    await tester.pumpAndSettle();

    expect(find.text('No matching jobs'), findsNothing);
    expect(find.text('4 jobs found'), findsOneWidget);
    expect(find.byType(Chip), findsNothing);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('job-search-field')))
          .controller!
          .text,
      isEmpty,
    );
    await _toggleFilters(tester);
    expect(find.text('All Locations'), findsOneWidget);
    expect(find.text('All Types'), findsOneWidget);
    expect(find.text('All Schedules'), findsOneWidget);
    expect(find.byKey(const ValueKey('clear-job-filters')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('job-search-field')),
      'delivery',
    );
    await tester.pumpAndSettle();
    expect(find.text('Delivery Driver'), findsOneWidget);
  });

  testWidgets('saves and edits optional job matching preferences', (
    tester,
  ) async {
    final service = _FakeStudentJobPreferencesService();
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('job-matching-preferences')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('preferred-job-location')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Busan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('preferred-job-work-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Full-time').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('preferred-job-schedule')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekends').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-job-preferences')),
    );
    await tester.tap(find.byKey(const ValueKey('save-job-preferences')));
    await tester.pumpAndSettle();

    expect(service.savedPreferences?.preferredLocation, 'Busan');
    expect(service.savedPreferences?.preferredWorkType, 'Full-time');
    expect(service.savedPreferences?.preferredSchedule, 'Weekends');
    expect(find.text('Matching preferences saved.'), findsOneWidget);
    expect(find.text('Matches 3 of 3 preferences'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, 160));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('preferred-job-work-type')),
    );
    await tester.tap(find.byKey(const ValueKey('preferred-job-work-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Part-time').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-job-preferences')),
    );
    await tester.tap(find.byKey(const ValueKey('save-job-preferences')));
    await tester.pumpAndSettle();

    expect(service.savedPreferences?.preferredWorkType, 'Part-time');
    expect(service.saveCalls, 2);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('job-matching-preferences')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byKey(const ValueKey('preferred-job-location')),
          )
          .initialValue,
      'Busan',
    );
    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byKey(const ValueKey('preferred-job-work-type')),
          )
          .initialValue,
      'Part-time',
    );
    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byKey(const ValueKey('preferred-job-schedule')),
          )
          .initialValue,
      'Weekends',
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('preferred-job-location')),
    );
    await tester.tap(find.byKey(const ValueKey('preferred-job-location')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No preference').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-job-preferences')),
    );
    await tester.tap(find.byKey(const ValueKey('save-job-preferences')));
    await tester.pumpAndSettle();

    expect(service.savedPreferences?.preferredLocation, isNull);
    expect(service.savedPreferences?.preferredWorkType, 'Part-time');
    expect(service.savedPreferences?.preferredSchedule, 'Weekends');
  });

  testWidgets(
    'no saved preferences preserve listing order and omit indicators',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: StudentJobListingsScreen(
            jobsStream: Stream.value(testJobs),
            preferencesService: _FakeStudentJobPreferencesService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Matching preferences'), findsOneWidget);
      expect(find.textContaining('Matches '), findsNothing);
      expect(find.text('Cafe Assistant'), findsOneWidget);
    },
  );

  testWidgets('manual filters are preserved and matches sort visible jobs', (
    tester,
  ) async {
    final service = _FakeStudentJobPreferencesService(
      initialPreferences: const StudentJobPreferences(
        preferredLocation: 'Busan',
        preferredWorkType: 'Full-time',
        preferredSchedule: 'Weekends',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StudentJobListingsScreen(
          jobsStream: Stream.value(testJobs),
          preferencesService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _toggleFilters(tester);

    await tester.tap(find.byKey(const ValueKey('job-location-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Busan').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
    await tester.pumpAndSettle();

    expect(find.text('Cafe Assistant'), findsNothing);
    expect(find.text('Shop Assistant'), findsOneWidget);
    expect(find.text('Delivery Driver'), findsOneWidget);
    expect(find.text('Temporary Cleaner'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Shop Assistant')).dy,
      lessThan(tester.getTopLeft(find.text('Delivery Driver')).dy),
    );
    expect(find.text('Matches 3 of 3 preferences'), findsOneWidget);
    expect(find.text('Matches 1 of 3 preferences'), findsWidgets);
  });

  testWidgets('student can cancel application confirmation', (tester) async {
    final service = _FakeJobApplicationService();
    await _pumpJobDetails(tester, service);

    await tester.ensureVisible(find.byKey(const ValueKey('apply-for-job')));
    await tester.tap(find.byKey(const ValueKey('apply-for-job')));
    await tester.pumpAndSettle();

    expect(find.text('Apply for this job?'), findsOneWidget);
    expect(
      find.text('Submit an application for "Cafe Assistant"?'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('cancel-job-application')));
    await tester.pumpAndSettle();

    expect(service.applyCalls, 0);
    expect(find.byKey(const ValueKey('apply-for-job')), findsOneWidget);
  });

  testWidgets('successful application changes the button to Applied', (
    tester,
  ) async {
    final service = _FakeJobApplicationService();
    await _pumpJobDetails(tester, service);

    await tester.ensureVisible(find.byKey(const ValueKey('apply-for-job')));
    await tester.tap(find.byKey(const ValueKey('apply-for-job')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-job-application')));
    await tester.pumpAndSettle();

    expect(service.applyCalls, 1);
    expect(find.text('Applied'), findsOneWidget);
    expect(find.text('Application submitted successfully.'), findsOneWidget);
  });

  testWidgets('saved CV defaults off and is omitted unless selected', (
    tester,
  ) async {
    final service = _FakeJobApplicationService(
      savedCv: (
        studentId: 'student-1',
        cv: StudentCv({StudentCvSection.summary: 'Cafe experience'}),
      ),
    );
    await _pumpJobDetails(tester, service);
    await _openApplicationDialog(tester);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );
    await tester.tap(find.byKey(const ValueKey('confirm-job-application')));
    await tester.pumpAndSettle();
    expect(service.applyCalls, 1);
    expect(service.approvedCv, isNull);
  });

  testWidgets(
    'student previews the exact saved CV and explicitly attaches it',
    (tester) async {
      final savedCv = (
        studentId: 'student-1',
        cv: StudentCv({
          StudentCvSection.summary: 'Customer service',
          StudentCvSection.education: 'University',
          StudentCvSection.experience: 'Cafe assistant',
          StudentCvSection.skillsAndLanguages: 'English and Korean',
        }),
      );
      final service = _FakeJobApplicationService(savedCv: savedCv);
      final rawTimestamp = Timestamp(123, 456789123);
      final timestampedJob = StudentJobListing(
        id: job.id,
        title: job.title,
        description: job.description,
        location: job.location,
        requirements: job.requirements,
        employerId: job.employerId,
        createdAt: rawTimestamp.toDate(),
        createdAtTimestamp: rawTimestamp,
      );
      await _pumpJobDetails(tester, service, listing: timestampedJob);
      await _openApplicationDialog(tester);
      expect(
        find.textContaining('submitted copy in application history'),
        findsOneWidget,
      );
      await tester.tap(find.text('Preview saved CV'));
      await tester.pumpAndSettle();
      expect(find.text('CV Preview'), findsOneWidget);
      for (final section in savedCv.cv.sections.entries) {
        expect(find.text(section.key.label), findsOneWidget);
        expect(find.text(section.value), findsOneWidget);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );
      await tester.tap(find.text('Share my CV with this employer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-job-application')));
      await tester.pumpAndSettle();
      expect(service.approvedCv, savedCv);
      expect(service.expectedEmployerId, job.employerId);
      expect(service.expectedJobCreatedAt, rawTimestamp);
    },
  );

  testWidgets('a failed CV read still permits applying without a CV', (
    tester,
  ) async {
    final service = _FakeJobApplicationService(
      cvLoadError: StateError('offline'),
    );
    await _pumpJobDetails(tester, service);
    await _openApplicationDialog(tester);
    expect(
      find.textContaining('You can still apply without it'),
      findsOneWidget,
    );
    expect(find.byType(CheckboxListTile), findsNothing);
    await tester.tap(find.byKey(const ValueKey('confirm-job-application')));
    await tester.pumpAndSettle();
    expect(service.applyCalls, 1);
    expect(service.approvedCv, isNull);
  });

  testWidgets('a stale CV requires a fresh unchecked confirmation', (
    tester,
  ) async {
    final service = _FakeJobApplicationService(
      savedCv: (
        studentId: 'student-1',
        cv: StudentCv({StudentCvSection.summary: 'Old draft'}),
      ),
      onApply: (_) async => throw const JobApplicationException(
        'Your saved CV changed or was deleted. Open Apply again to confirm.',
      ),
    );
    await _pumpJobDetails(tester, service);
    await _openApplicationDialog(tester);
    await tester.tap(find.text('Share my CV with this employer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-job-application')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Your saved CV changed'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(StudentJobDetailsScreen)))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    service.savedCv = (
      studentId: 'student-1',
      cv: StudentCv({StudentCvSection.summary: 'New draft'}),
    );
    await _openApplicationDialog(tester);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );
    await tester.tap(find.text('Preview saved CV'));
    await tester.pumpAndSettle();
    expect(find.text('New draft'), findsOneWidget);
    expect(find.text('Old draft'), findsNothing);
  });

  testWidgets('recognizes an existing application on revisit', (tester) async {
    final service = _FakeJobApplicationService(
      status: JobApplicationStatus.alreadyApplied,
    );
    await _pumpJobDetails(tester, service);

    expect(find.text('Applied'), findsOneWidget);
    expect(find.byKey(const ValueKey('apply-for-job')), findsNothing);
    expect(service.applyCalls, 0);
  });

  testWidgets('duplicate application race reports already applied', (
    tester,
  ) async {
    final service = _FakeJobApplicationService(
      onApply: (_) async => throw const JobAlreadyAppliedException(),
    );
    await _pumpJobDetails(tester, service);

    await tester.ensureVisible(find.byKey(const ValueKey('apply-for-job')));
    await tester.tap(find.byKey(const ValueKey('apply-for-job')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-job-application')));
    await tester.pumpAndSettle();

    expect(find.text('You have already applied for this job.'), findsOneWidget);
    expect(find.text('Applied'), findsOneWidget);
  });

  testWidgets('unauthenticated and non-student accounts cannot apply', (
    tester,
  ) async {
    for (final status in [
      JobApplicationStatus.unauthenticated,
      JobApplicationStatus.studentRoleRequired,
    ]) {
      final service = _FakeJobApplicationService(status: status);
      await _pumpJobDetails(tester, service);

      expect(find.byKey(const ValueKey('apply-for-job')), findsNothing);
      expect(find.text('Apply for Job'), findsOneWidget);
      expect(service.applyCalls, 0);

      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('permission-denied application errors are explained', (
    tester,
  ) async {
    final service = _FakeJobApplicationService(
      onApply: (_) async {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
        );
      },
    );
    await _pumpJobDetails(tester, service);

    await tester.ensureVisible(find.byKey(const ValueKey('apply-for-job')));
    await tester.tap(find.byKey(const ValueKey('apply-for-job')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-job-application')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Your application was denied'), findsOneWidget);
    expect(find.byKey(const ValueKey('apply-for-job')), findsOneWidget);
  });
}

Future<void> _pumpListings(
  WidgetTester tester, {
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: OceanBlue.lightTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: StudentJobListingsScreen(
        jobsStream: Stream.value(testJobs),
        preferencesService: _FakeStudentJobPreferencesService(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _toggleFilters(WidgetTester tester) async {
  final filters = find.text('Filters');
  await tester.ensureVisible(filters);
  await tester.pumpAndSettle();
  await tester.tap(filters);
  await tester.pumpAndSettle();
}

Future<void> _pumpJobDetails(
  WidgetTester tester,
  JobApplicationService service, {
  StudentJobListing listing = job,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: OceanBlue.lightTheme(),
      home: StudentJobDetailsScreen(job: listing, applicationService: service),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openApplicationDialog(WidgetTester tester) async {
  final apply = find.byKey(const ValueKey('apply-for-job'));
  await tester.ensureVisible(apply);
  await tester.pumpAndSettle();
  expect(apply.hitTestable(), findsOneWidget);
  await tester.tap(apply);
  await tester.pumpAndSettle();
  expect(find.text('Apply for this job?'), findsOneWidget);
}

class _FakeJobApplicationService implements JobApplicationService {
  _FakeJobApplicationService({
    this.status = JobApplicationStatus.canApply,
    this.onApply,
    this.savedCv,
    this.cvLoadError,
  });

  final JobApplicationStatus status;
  final Future<void> Function(String jobId)? onApply;
  int applyCalls = 0;
  SavedApplicationCv? savedCv;
  SavedApplicationCv? approvedCv;
  final Object? cvLoadError;
  String? expectedEmployerId;
  Timestamp? expectedJobCreatedAt;

  @override
  Future<JobApplicationStatus> getStatus(String jobId) async => status;

  @override
  Future<SavedApplicationCv?> loadSavedCv() async {
    if (cvLoadError case final error?) throw error;
    return savedCv;
  }

  @override
  Future<void> apply(
    String jobId, {
    required String expectedEmployerId,
    required Timestamp? expectedJobCreatedAt,
    SavedApplicationCv? approvedCv,
  }) async {
    applyCalls++;
    this.approvedCv = approvedCv;
    this.expectedEmployerId = expectedEmployerId;
    this.expectedJobCreatedAt = expectedJobCreatedAt;
    await onApply?.call(jobId);
  }
}

class _FakeStudentJobPreferencesService
    implements StudentJobPreferencesService {
  _FakeStudentJobPreferencesService({
    this.initialPreferences = const StudentJobPreferences(),
  });

  final StudentJobPreferences initialPreferences;
  StudentJobPreferences? savedPreferences;
  int saveCalls = 0;

  @override
  Future<StudentJobPreferences> loadPreferences() async =>
      savedPreferences ?? initialPreferences;

  @override
  Future<void> savePreferences(StudentJobPreferences preferences) async {
    saveCalls++;
    savedPreferences = preferences;
  }
}
