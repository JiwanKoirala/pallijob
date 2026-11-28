import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/screens/student/interview_practice_data.dart';
import 'package:pallijob/screens/student/korean_pronunciation_service.dart';
import 'package:pallijob/screens/student/student_interview_prep_screen.dart';

void main() {
  test('all ten categories have ten unique bilingual practice questions', () {
    expect(InterviewCategory.values, hasLength(10));
    expect(interviewQuestions, hasLength(100));
    expect(
      interviewQuestions.map((question) => question.id).toSet(),
      hasLength(100),
    );

    for (final category in InterviewCategory.values) {
      final questions = interviewQuestions.where(
        (question) => question.category == category,
      );
      expect(questions, hasLength(10), reason: category.english);
      expect(questions.any((question) => question.alternative != null), isTrue);
      for (final question in questions) {
        expect(question.id, startsWith('${category.name}-'));
        expect(question.korean, matches(RegExp(r'[가-힣]')));
        expect(question.english, matches(RegExp(r'[A-Za-z]')));
        expect(question.answerKorean, matches(RegExp(r'[가-힣]')));
        expect(question.answerEnglish, matches(RegExp(r'[A-Za-z]')));
        final alternative = question.alternative;
        if (alternative != null) {
          expect(alternative.korean, matches(RegExp(r'[가-힣]')));
          expect(alternative.english, matches(RegExp(r'[A-Za-z]')));
        }
      }
    }
  });

  testWidgets('all category tiles open the correct offline questions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: StudentInterviewPrepScreen()),
    );

    for (final category in InterviewCategory.values) {
      final label = find.text(category.english);
      await _tapInList(tester, label);
      final first = interviewQuestions.firstWhere(
        (question) => question.category == category,
      );
      expect(find.text(category.korean), findsOneWidget);
      expect(find.text(first.korean), findsOneWidget);
      expect(find.text(first.english), findsOneWidget);
      expect(find.text('Question 1 of 10'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(StudentInterviewPrepScreen), findsOneWidget);
    }
  });

  testWidgets(
    'answers toggle, include alternatives, and hide on question changes',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: StudentInterviewPrepScreen()),
      );
      await _tapInList(tester, find.text('Dishwashing'));
      final questions = interviewQuestions
          .where(
            (question) => question.category == InterviewCategory.dishwashing,
          )
          .toList();
      final first = questions.first;
      final alternative = first.alternative!;

      expect(find.text(first.answerKorean), findsNothing);
      final previous = find.widgetWithText(OutlinedButton, 'Previous');
      final next = find.widgetWithText(OutlinedButton, 'Next');
      await tester.scrollUntilVisible(previous, 100);
      expect(tester.widget<OutlinedButton>(previous).onPressed, isNull);

      await _tapInList(tester, find.text('Show Answer'));
      await tester.scrollUntilVisible(find.text(first.answerEnglish), 100);
      await tester.pumpAndSettle();
      expect(find.text(first.answerKorean), findsOneWidget);
      expect(find.text(first.answerEnglish).hitTestable(), findsOneWidget);
      await tester.scrollUntilVisible(find.text(alternative.english), 100);
      await tester.pumpAndSettle();
      expect(find.text(alternative.korean), findsOneWidget);
      expect(find.text(alternative.english).hitTestable(), findsOneWidget);

      await _tapInList(tester, find.text('Hide Answer'), delta: -100);
      expect(find.text(first.answerEnglish), findsNothing);
      await _tapInList(tester, find.text('Show Answer'), delta: -100);
      await _tapInList(tester, next);
      expect(find.text('Question 2 of 10'), findsOneWidget);
      expect(find.text(questions[1].korean), findsOneWidget);
      expect(find.text(questions[1].answerEnglish), findsNothing);

      await _tapInList(tester, previous);
      expect(find.text('Question 1 of 10'), findsOneWidget);
      expect(find.text(first.answerEnglish), findsNothing);

      for (var i = 1; i < questions.length; i++) {
        await _tapInList(tester, next);
      }
      expect(find.text('Question 10 of 10'), findsOneWidget);
      await tester.scrollUntilVisible(next, 100);
      expect(tester.widget<OutlinedButton>(next).onPressed, isNull);
    },
  );

  testWidgets(
    'plays Korean prompts and revealed answers, and stops on navigation',
    (tester) async {
      final speech = _FakePronunciation();
      await tester.pumpWidget(
        MaterialApp(
          home: StudentInterviewPrepScreen(pronunciationService: speech),
        ),
      );
      await _tapInList(tester, find.text('Dishwashing'));
      final question = interviewQuestions.firstWhere(
        (question) => question.category == InterviewCategory.dishwashing,
      );

      expect(find.text('Listen to Answer'), findsNothing);
      await _tapInList(tester, find.text('Listen to Question'));
      expect(speech.spoken, [question.korean]);
      expect(find.text('Stop Audio'), findsOneWidget);

      await _tapInList(tester, find.text('Show Answer'));
      final placeholderHint = find.text(
        'Audio is unavailable for answers with placeholders.',
      );
      await tester.scrollUntilVisible(placeholderHint, 100);
      await tester.pumpAndSettle();
      expect(placeholderHint.hitTestable(), findsOneWidget);
      expect(find.text('Listen to Alternative Answer'), findsNothing);
      await _tapInList(tester, find.text('Listen to Answer'), delta: -100);
      expect(speech.spoken, [question.korean, question.answerKorean]);
      expect(speech.spoken, isNot(contains(question.english)));
      expect(speech.spoken, isNot(contains(question.answerEnglish)));

      await _tapInList(tester, find.text('Stop Audio'));
      expect(speech.stopCount, 1);
      expect(find.text('Listen to Answer'), findsOneWidget);
      await _tapInList(tester, find.text('Listen to Answer'));
      await _tapInList(tester, find.text('Next'));
      expect(speech.stopCount, 2);
      expect(find.text('Listen to Question'), findsOneWidget);
      expect(find.text('Listen to Answer'), findsNothing);

      await _tapInList(tester, find.text('Listen to Question'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(speech.stopCount, 3);
      expect(find.byType(StudentInterviewPrepScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('hides answer audio for unresolved placeholders', (tester) async {
    final speech = _FakePronunciation();
    await tester.pumpWidget(
      MaterialApp(
        home: StudentInterviewPrepScreen(pronunciationService: speech),
      ),
    );
    await _tapInList(tester, find.text('General Interview Questions'));
    await _tapInList(tester, find.text('Show Answer'));

    expect(find.text('Listen to Answer'), findsNothing);
    expect(
      find.text('Audio is unavailable for answers with placeholders.'),
      findsOneWidget,
    );
    expect(speech.spoken, isEmpty);
  });

  testWidgets('missing device voice shows friendly feedback and allows retry', (
    tester,
  ) async {
    final speech = _FakePronunciation(voiceAvailable: false);
    await tester.pumpWidget(
      MaterialApp(
        home: StudentInterviewPrepScreen(pronunciationService: speech),
      ),
    );
    await _tapInList(tester, find.text('General Interview Questions'));
    await _tapInList(tester, find.text('Listen to Question'));

    expect(
      find.textContaining('Install a Korean text-to-speech voice'),
      findsOneWidget,
    );
    expect(find.text('Listen to Question'), findsOneWidget);
    expect(find.text('Stop Audio'), findsNothing);
  });

  testWidgets('empty and invalid categories show recoverable messages', (
    tester,
  ) async {
    const invalid = InterviewQuestion(
      'invalid',
      InterviewCategory.dishwashing,
      '',
      'Question',
      '답변',
      'Answer',
    );
    await tester.pumpWidget(
      const MaterialApp(home: StudentInterviewPrepScreen(questions: [invalid])),
    );

    await _tapInList(tester, find.text('General Interview Questions'));
    expect(
      find.text('No practice questions are available for this category.'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await _tapInList(tester, find.text('Dishwashing'));
    expect(
      find.text('This category’s practice questions could not be opened.'),
      findsOneWidget,
    );
    expect(find.text('Show Answer'), findsNothing);
  });

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets(
      'category and practice layouts fit at ${size.width}×${size.height} and 2× text',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final speech = _FakePronunciation();
        await tester.pumpWidget(
          MaterialApp(
            theme: OceanBlue.lightTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: StudentInterviewPrepScreen(pronunciationService: speech),
          ),
        );

        await _tapInList(tester, find.text('Bakery'));
        await _tapInList(tester, find.text('Listen to Question'));
        expect(speech.spoken, [
          interviewQuestions
              .firstWhere((item) => item.category == InterviewCategory.bakery)
              .korean,
        ]);
        await _tapInList(tester, find.text('Stop Audio'));
        await _tapInList(tester, find.text('Show Answer'));
        await tester.scrollUntilVisible(
          find.text('If you have experience'),
          100,
        );
        await tester.pumpAndSettle();
        expect(
          find.text('If you have experience').hitTestable(),
          findsOneWidget,
        );
        await _tapInList(tester, find.text('Next'));
        expect(find.text('Question 2 of 10'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Interview Prep'), findsOneWidget);
      },
    );
  }
}

Future<void> _tapInList(
  WidgetTester tester,
  Finder finder, {
  double delta = 100,
}) async {
  await tester.scrollUntilVisible(finder, delta);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

class _FakePronunciation implements KoreanPronunciationService {
  _FakePronunciation({this.voiceAvailable = true});

  final bool voiceAvailable;
  final spoken = <String>[];
  int stopCount = 0;
  Completer<void>? _playback;

  @override
  Future<void> play(String koreanText) {
    if (!voiceAvailable) return Future.error(const KoreanVoiceUnavailable());
    _playback?.complete();
    spoken.add(koreanText);
    _playback = Completer<void>();
    return _playback!.future;
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _playback?.complete();
    _playback = null;
  }
}
