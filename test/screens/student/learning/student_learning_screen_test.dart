import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/screens/student/learning/learning_article.dart';
import 'package:pallijob/screens/student/learning/learning_articles.dart';
import 'package:pallijob/screens/student/learning/student_learning_screen.dart';

void main() {
  test('the offline library has twenty complete and distinct articles', () {
    expect(learningArticles, hasLength(20));
    expect(
      learningArticles.map((article) => article.id).toSet(),
      hasLength(20),
    );
    expect(LearningCategory.values, hasLength(5));
    for (final category in LearningCategory.values) {
      expect(
        learningArticles.where((article) => article.category == category),
        hasLength(4),
      );
    }
    for (final article in learningArticles) {
      expect(article.id, matches(RegExp(r'^[a-z]+(?:-[a-z]+)*$')));
      expect(article.title.trim(), isNotEmpty, reason: article.id);
      expect(article.summary.trim(), isNotEmpty, reason: article.id);
      expect(article.readingMinutes, greaterThan(0));
      expect(article.sections, isNotEmpty);
      expect(article.takeaways.length, inInclusiveRange(3, 5));
      expect(article.takeaways.every((tip) => tip.trim().isNotEmpty), isTrue);
      var words = 0;
      for (final section in article.sections) {
        expect(section.title.trim(), isNotEmpty);
        expect(section.paragraphs, isNotEmpty);
        for (final paragraph in section.paragraphs) {
          expect(paragraph.trim(), isNotEmpty);
          words += paragraph.trim().split(RegExp(r'\s+')).length;
        }
      }
      expect(words, inInclusiveRange(250, 400), reason: article.id);
      expect(article.phrases, isNotEmpty);
      for (final phrase in article.phrases) {
        expect(phrase.korean, matches(RegExp(r'[가-힣]')));
        expect(phrase.english, matches(RegExp(r'[a-zA-Z]')));
      }
      if (article.category == LearningCategory.rights) {
        expect(article.lastReviewed, isNotEmpty);
        expect(article.sources, isNotEmpty);
      }
      for (final source in article.sources) {
        expect(source.title.trim(), isNotEmpty);
        final uri = Uri.parse(source.url);
        expect(uri.scheme, 'https');
        expect(
          uri.host,
          anyOf(
            'www.law.go.kr',
            'www.moel.go.kr',
            'global.seoul.go.kr',
            'www.studyinkorea.go.kr',
            'www.hikorea.go.kr',
          ),
        );
      }
    }
  });

  testWidgets(
    'filters each category, opens a reader, and restores its filter',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: StudentLearningScreen()));
      expect(find.text('20 articles'), findsOneWidget);
      final filters = find.byKey(const ValueKey('learning-category-filters'));

      for (final category in LearningCategory.values) {
        final chip = find.descendant(
          of: filters,
          matching: find.widgetWithText(ChoiceChip, category.label),
        );
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
        await tester.pumpAndSettle();

        expect(find.text('4 articles'), findsOneWidget);
        expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
        final article = learningArticles.firstWhere(
          (article) => article.category == category,
        );
        expect(find.text(article.readingTime), findsWidgets);
        await tester.tap(find.text(article.title));
        await tester.pumpAndSettle();
        expect(find.text('Read article'), findsOneWidget);
        expect(find.text(article.title), findsOneWidget);
        expect(find.text(category.label), findsOneWidget);
        expect(find.text(article.readingTime), findsOneWidget);
        expect(find.text(article.sections.first.title), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
      }
    },
  );

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets(
      'library and reader fit at ${size.width}×${size.height} with 2× text',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          MaterialApp(
            theme: OceanBlue.lightTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const StudentLearningScreen(),
          ),
        );

        final filters = find.byKey(const ValueKey('learning-category-filters'));
        final libraryScroll = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          filters,
          100,
          scrollable: libraryScroll,
        );
        await tester.pumpAndSettle();
        final filter = find.widgetWithText(
          ChoiceChip,
          LearningCategory.rights.label,
        );
        await tester.ensureVisible(filter);
        await tester.pumpAndSettle();
        await tester.tap(filter);
        await tester.pumpAndSettle();

        final article = learningArticles.firstWhere(
          (article) => article.category == LearningCategory.rights,
        );
        final title = find.text(article.title);
        await tester.scrollUntilVisible(title, 100, scrollable: libraryScroll);
        await tester.pumpAndSettle();
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(find.text('Read article'), findsOneWidget);
        final reviewed = find.text('Last reviewed ${article.lastReviewed}');
        await tester.scrollUntilVisible(reviewed, 100);
        await tester.pumpAndSettle();
        expect(reviewed.hitTestable(), findsOneWidget);

        final phrase = article.phrases.reduce(
          (longest, next) =>
              next.korean.length > longest.korean.length ? next : longest,
        );
        final korean = find.text(phrase.korean);
        await tester.scrollUntilVisible(korean, 240, maxScrolls: 160);
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(korean).maxLines, isNull);
        expect(tester.widget<Text>(korean).locale, const Locale('ko'));
        final translation = find.text(phrase.english);
        await tester.scrollUntilVisible(translation, 240, maxScrolls: 160);
        await tester.pumpAndSettle();
        expect(translation.hitTestable(), findsOneWidget);
        final source = find.text(article.sources.last.title);
        await tester.scrollUntilVisible(source, 240, maxScrolls: 80);
        await tester.pumpAndSettle();
        expect(source.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(StudentLearningScreen), findsOneWidget);
      },
    );
  }
}
