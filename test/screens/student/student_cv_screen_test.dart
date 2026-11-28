import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/screens/student/cv/student_cv.dart';
import 'package:pallijob/screens/student/cv/student_cv_screen.dart';
import 'package:pallijob/screens/student/cv/student_cv_service.dart';

void main() {
  testWidgets('loads, previews edits, saves and deletes a private CV', (
    tester,
  ) async {
    final service = _MemoryCvService()
      ..cv = StudentCv({StudentCvSection.summary: 'Cafe experience'});
    await _openEditor(tester, service);

    final summary = find.byKey(const ValueKey('cv-summary'));
    expect(find.text('Cafe experience'), findsOneWidget);
    expect(find.text('Your CV is private'), findsOneWidget);
    await tester.enterText(summary, '  Updated experience  ');
    await _tap(tester, 'Preview');
    expect(find.text('CV Preview'), findsOneWidget);
    expect(find.text('Updated experience'), findsOneWidget);
    expect(find.text('Education'), findsNothing);
    expect(service.cv?.toMap()['summary'], 'Cafe experience');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await _tap(tester, 'Save CV');
    expect(service.cv?.toMap(), {
      'schemaVersion': 1,
      'summary': 'Updated experience',
    });
    expect(find.text('CV saved.'), findsOneWidget);

    await _tap(tester, 'Delete CV');
    await _tap(tester, 'Cancel');
    expect(service.cv, isNotNull);
    await _tap(tester, 'Delete CV');
    await _tap(tester, 'Delete');
    expect(service.cv, isNull);
    expect(find.text('CV deleted.'), findsOneWidget);
    expect(find.text('Updated experience'), findsNothing);
    expect(find.text('Delete CV'), findsNothing);
  });

  testWidgets('validates content on a small screen at 2x text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final service = _MemoryCvService();
    await _openEditor(tester, service, textScaler: TextScaler.linear(2));

    expect(find.textContaining('No saved CV yet'), findsOneWidget);
    await _tap(tester, 'Save CV');
    expect(find.text('Enter content in at least one section.'), findsOneWidget);

    final summary = find.byKey(const ValueKey('cv-summary'));
    await tester.ensureVisible(summary);
    await tester.enterText(summary, '한' * 601);
    tester.view.viewInsets = const FakeViewPadding(bottom: 230);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(
      find.text('About Me must be 600 characters or fewer.'),
      findsOneWidget,
    );
    expect(find.text('601/600'), findsOneWidget);
    await _tap(tester, 'Save CV');
    expect(service.cv, isNull);
    await tester.ensureVisible(summary);
    await tester.enterText(summary, '한' * 600);
    await _tap(tester, 'Save CV');
    expect(service.cv?.toMap()['summary'], '한' * 600);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows loading and allows retry after a failed read', (
    tester,
  ) async {
    final pending = Completer<StudentCv?>();
    final service = _MemoryCvService()..onLoad = () => pending.future;
    await tester.pumpWidget(
      MaterialApp(home: StudentCvScreen(service: service)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.completeError(StateError('Unavailable'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load your CV'), findsOneWidget);
    expect(find.text('Save CV'), findsNothing);
    service.onLoad = null;
    await _tap(tester, 'Retry');
    expect(find.text('Save CV'), findsOneWidget);
  });
}

Future<void> _openEditor(
  WidgetTester tester,
  StudentCvService service, {
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: OceanBlue.lightTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: StudentCvScreen(service: service),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

class _MemoryCvService implements StudentCvService {
  StudentCv? cv;
  Future<StudentCv?> Function()? onLoad;

  @override
  Future<StudentCv?> load() async => onLoad == null ? cv : onLoad!();

  @override
  Future<void> save(StudentCv cv) async => this.cv = cv;

  @override
  Future<void> delete() async => cv = null;
}
