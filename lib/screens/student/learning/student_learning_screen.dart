import 'package:flutter/material.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:url_launcher/url_launcher.dart';

import 'learning_article.dart';
import 'learning_articles.dart';

class StudentLearningScreen extends StatefulWidget {
  const StudentLearningScreen({super.key});

  @override
  State<StudentLearningScreen> createState() => _StudentLearningScreenState();
}

class _StudentLearningScreenState extends State<StudentLearningScreen> {
  LearningCategory? _category;

  @override
  Widget build(BuildContext context) {
    final articles = learningArticles
        .where((article) => _category == null || article.category == _category)
        .toList(growable: false);
    return _LearningPage(
      title: 'Learn',
      children: [
        Text(
          'Korean Work Culture',
          style: _heading(Theme.of(context).textTheme.headlineSmall),
        ),
        const SizedBox(height: 6),
        const Text(
          'Read about everyday workplace situations, useful Korean, and where to get help.',
          style: TextStyle(color: OceanBlue.muted),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            key: const ValueKey('learning-category-filters'),
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final category in <LearningCategory?>[
                  null,
                  ...LearningCategory.values,
                ])
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                    child: ChoiceChip(
                      label: Text(category?.label ?? 'All topics'),
                      selected: _category == category,
                      selectedColor: OceanBlue.selection,
                      backgroundColor: OceanBlue.surface,
                      side: const BorderSide(color: OceanBlue.border),
                      shape: const RoundedRectangleBorder(
                        borderRadius: OceanBlue.controlRadius,
                      ),
                      labelStyle: const TextStyle(color: OceanBlue.navy),
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            '${articles.length} articles',
            style: const TextStyle(color: OceanBlue.muted),
          ),
        ),
        const SizedBox(height: 10),
        for (final article in articles) ...[
          _ArticleCard(
            article: article,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => _ArticleReader(article: article),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ArticleCard extends StatelessWidget {
  const _ArticleCard({required this.article, required this.onTap});

  final LearningArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      color: OceanBlue.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: OceanBlue.cardShape,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CategoryLabel(category: article.category),
                    const SizedBox(height: 8),
                    Text(article.title, style: _heading(theme.titleMedium)),
                    const SizedBox(height: 8),
                    Text(
                      article.summary,
                      style: const TextStyle(color: OceanBlue.muted),
                    ),
                    const SizedBox(height: 8),
                    _ReadingTime(article: article),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: OceanBlue.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArticleReader extends StatelessWidget {
  const _ArticleReader({required this.article});

  final LearningArticle article;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final paragraphStyle = theme.bodyLarge?.copyWith(
      height: 1.6,
      color: OceanBlue.ink,
    );
    return _LearningPage(
      title: 'Read article',
      children: [
        _CategoryLabel(category: article.category),
        const SizedBox(height: 8),
        Text(article.title, style: _heading(theme.headlineMedium)),
        const SizedBox(height: 8),
        _ReadingTime(article: article),
        if (article.lastReviewed case final reviewed?) ...[
          const SizedBox(height: 4),
          Text(
            'Last reviewed $reviewed',
            style: const TextStyle(color: OceanBlue.muted),
          ),
        ],
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: OceanBlue.surface,
            borderRadius: OceanBlue.cardRadius,
            border: Border.fromBorderSide(BorderSide(color: OceanBlue.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(article.summary, style: paragraphStyle),
          ),
        ),
        for (final section in article.sections) ...[
          const SizedBox(height: 24),
          _SectionTitle(section.title),
          for (final paragraph in section.paragraphs) ...[
            const SizedBox(height: 10),
            Text(paragraph, style: paragraphStyle),
          ],
        ],
        const SizedBox(height: 20),
        const _SectionTitle('Korean phrases'),
        const SizedBox(height: 8),
        for (final phrase in article.phrases) ...[
          _PhraseCard(phrase: phrase),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 12),
        const _SectionTitle('Key takeaways'),
        for (final takeaway in article.takeaways) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: OceanBlue.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(takeaway, style: paragraphStyle)),
            ],
          ),
        ],
        if (article.sources.isNotEmpty) ...[
          const SizedBox(height: 20),
          const _SectionTitle('Official sources'),
          for (final source in article.sources)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _openSource(context, source),
                style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  foregroundColor: OceanBlue.primary,
                  minimumSize: const Size(0, 48),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(source.title),
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _openSource(BuildContext context, LearningSource source) async {
    try {
      if (await launchUrl(
        Uri.parse(source.url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // The reader remains available when the device cannot open an external link.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the source link.')),
    );
  }
}

class _PhraseCard extends StatelessWidget {
  const _PhraseCard({required this.phrase});

  final LearningPhrase phrase;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: OceanBlue.surface,
        borderRadius: OceanBlue.controlRadius,
        border: Border.all(color: OceanBlue.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              localeForSubtree: const Locale('ko'),
              child: Text(
                phrase.korean,
                locale: const Locale('ko'),
                style: _heading(Theme.of(context).textTheme.titleMedium)
                    ?.copyWith(height: 1.4),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              phrase.english,
              style: const TextStyle(color: OceanBlue.muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _LearningPage extends StatelessWidget {
  const _LearningPage({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        foregroundColor: OceanBlue.navy,
        backgroundColor: OceanBlue.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: _heading(Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

class _CategoryLabel extends StatelessWidget {
  const _CategoryLabel({required this.category});

  final LearningCategory category;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: OceanBlue.selection,
        borderRadius: OceanBlue.controlRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          category.label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _ReadingTime extends StatelessWidget {
  const _ReadingTime({required this.article});

  final LearningArticle article;

  @override
  Widget build(BuildContext context) {
    return Text(
      article.readingTime,
      style: const TextStyle(color: OceanBlue.muted),
    );
  }
}

TextStyle? _heading(TextStyle? style) =>
    style?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w700);
