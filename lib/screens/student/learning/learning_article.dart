enum LearningCategory {
  manners('Korean Manners & Etiquette'),
  culture('Korean Workplace Culture'),
  essentials('Part-Time Job Essentials'),
  phrases('Useful Korean at Work'),
  rights('Worker Rights & Safety');

  const LearningCategory(this.label);

  final String label;
}

class LearningArticle {
  const LearningArticle({
    required this.id,
    required this.category,
    required this.title,
    required this.summary,
    required this.readingMinutes,
    required this.sections,
    required this.takeaways,
    required this.phrases,
    this.sources = const [],
    this.lastReviewed,
  });

  final String id;
  final LearningCategory category;
  final String title;
  final String summary;
  final int readingMinutes;
  final List<LearningSection> sections;
  final List<String> takeaways;
  final List<LearningPhrase> phrases;
  final List<LearningSource> sources;
  final String? lastReviewed;

  String get readingTime => '$readingMinutes min read';
}

class LearningSection {
  const LearningSection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

class LearningPhrase {
  const LearningPhrase(this.korean, this.english);

  final String korean;
  final String english;
}

class LearningSource {
  const LearningSource(this.title, this.url);

  final String title;
  final String url;
}
