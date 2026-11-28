import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pallijob/screens/student/interview_practice_data.dart';
import 'package:pallijob/screens/student/korean_pronunciation_service.dart';
import 'package:pallijob/theme/ocean_blue.dart';

class StudentInterviewPrepScreen extends StatelessWidget {
  const StudentInterviewPrepScreen({
    super.key,
    this.questions = interviewQuestions,
    this.pronunciationService,
  });

  final List<InterviewQuestion> questions;
  final KoreanPronunciationService? pronunciationService;

  @override
  Widget build(BuildContext context) {
    return _PracticePage(
      children: [
        Text(
          'Choose a job category',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Practice with sample questions. Use your own details and choose answers that match your experience.',
          style: TextStyle(color: OceanBlue.muted),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final width = constraints.maxWidth;
            final tileWidth = width >= 300 * scale ? (width - 12) / 2 : width;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final category in InterviewCategory.values)
                  SizedBox(
                    width: tileWidth,
                    child: _CategoryTile(
                      category: category,
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => _InterviewPracticeScreen(
                            category: category,
                            pronunciationService: pronunciationService,
                            questions: questions
                                .where((item) => item.category == category)
                                .toList(growable: false),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final InterviewCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (category) {
      InterviewCategory.general => Icons.record_voice_over_outlined,
      InterviewCategory.dishwashing => Icons.water_drop_outlined,
      InterviewCategory.convenience => Icons.storefront_outlined,
      InterviewCategory.kitchen => Icons.soup_kitchen_outlined,
      InterviewCategory.cafe => Icons.local_cafe_outlined,
      InterviewCategory.server => Icons.restaurant_outlined,
      InterviewCategory.retail => Icons.shopping_basket_outlined,
      InterviewCategory.warehouse => Icons.inventory_2_outlined,
      InterviewCategory.cleaning => Icons.cleaning_services_outlined,
      InterviewCategory.bakery => Icons.bakery_dining_outlined,
    };
    return Card(
      margin: EdgeInsets.zero,
      color: OceanBlue.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: OceanBlue.cardShape,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: OceanBlue.selection,
                  borderRadius: OceanBlue.controlRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(icon, color: OceanBlue.primary, size: 20),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                category.english,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: OceanBlue.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Semantics(
                localeForSubtree: const Locale('ko'),
                child: Text(
                  category.korean,
                  style: const TextStyle(color: OceanBlue.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InterviewPracticeScreen extends StatefulWidget {
  const _InterviewPracticeScreen({
    required this.category,
    required this.questions,
    required this.pronunciationService,
  });

  final InterviewCategory category;
  final List<InterviewQuestion> questions;
  final KoreanPronunciationService? pronunciationService;

  @override
  State<_InterviewPracticeScreen> createState() =>
      _InterviewPracticeScreenState();
}

enum _AudioClip { question, answer, alternative }

class _InterviewPracticeScreenState extends State<_InterviewPracticeScreen> {
  final _scrollController = ScrollController();
  int _index = 0;
  bool _answerVisible = false;
  KoreanPronunciationService? _speech;
  _AudioClip? _activeClip;
  String? _audioError;
  int _audioRequest = 0;
  bool _leaving = false;

  Future<void> _toggleAudio(_AudioClip clip, String koreanText) async {
    if (_activeClip == clip) {
      setState(_clearAudio);
      return;
    }

    final request = ++_audioRequest;
    setState(() {
      _activeClip = clip;
      _audioError = null;
    });
    final speech = _speech ??=
        widget.pronunciationService ?? DeviceKoreanPronunciationService.shared;
    String? error;
    try {
      await speech.play(koreanText);
    } on KoreanVoiceUnavailable {
      error = 'Korean audio is unavailable. Install a Korean text-to-speech voice in your device settings and try again.';
    } catch (_) {
      error = 'Could not play Korean audio. Please try again.';
    }
    if (!mounted || request != _audioRequest) return;
    setState(() {
      _activeClip = null;
      _audioError = error;
    });
  }

  void _clearAudio({bool forceStop = false}) {
    final shouldStop = _activeClip != null || (forceStop && _speech != null);
    final request = ++_audioRequest;
    _activeClip = null;
    _audioError = null;
    if (shouldStop) unawaited(_stopAudio(request));
  }

  Future<void> _stopAudio(int request) async {
    try {
      await _speech?.stop();
    } catch (_) {
      if (!mounted || _leaving || request != _audioRequest) return;
      setState(
        () => _audioError = 'Could not stop Korean audio. Please try again.',
      );
    }
  }

  void _toggleAnswer() {
    setState(() {
      if (_answerVisible && _activeClip != _AudioClip.question) _clearAudio();
      _answerVisible = !_answerVisible;
    });
  }

  Widget _audioControl(_AudioClip clip, String koreanText) {
    final label = switch (clip) {
      _AudioClip.question => 'Listen to Question',
      _AudioClip.answer => 'Listen to Answer',
      _AudioClip.alternative => 'Listen to Alternative Answer',
    };
    if (koreanText.contains('[') || koreanText.contains(']')) {
      return const Text(
        'Audio is unavailable for answers with placeholders.',
        style: TextStyle(color: OceanBlue.muted),
      );
    }
    final active = _activeClip == clip;
    return OutlinedButton.icon(
      onPressed: () => _toggleAudio(clip, koreanText),
      style: OutlinedButton.styleFrom(
        foregroundColor: OceanBlue.navy,
        backgroundColor: active ? OceanBlue.selection : OceanBlue.surface,
        side: BorderSide(color: active ? OceanBlue.primary : OceanBlue.border),
        minimumSize: const Size(0, 48),
        shape: const RoundedRectangleBorder(
          borderRadius: OceanBlue.controlRadius,
        ),
      ),
      icon: Icon(active ? Icons.stop_rounded : Icons.volume_up_outlined),
      label: Text(active ? 'Stop Audio' : label),
    );
  }

  void _leavePractice() {
    if (_leaving) return;
    _leaving = true;
    _clearAudio(forceStop: true);
  }

  @override
  void dispose() {
    _leavePractice();
    _scrollController.dispose();
    super.dispose();
  }

  void _goToQuestion(int index) {
    setState(() {
      _clearAudio();
      _index = index;
      _answerVisible = false;
    });
    _scrollController.jumpTo(0);
  }

  bool _hasContentError(List<InterviewQuestion> questions) {
    final ids = <String>{};
    return questions.any((question) {
      final alternative = question.alternative;
      return !ids.add(question.id) ||
          [
            question.id,
            question.korean,
            question.english,
            question.answerKorean,
            question.answerEnglish,
            if (alternative != null) ...[
              alternative.korean,
              alternative.english,
            ],
          ].any((value) => value.trim().isEmpty);
    });
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.questions;
    if (questions.isEmpty || _hasContentError(questions)) {
      return _PracticePage(
        children: [
          Text(
            widget.category.english,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            questions.isEmpty
                ? 'No practice questions are available for this category.'
                : 'This category’s practice questions could not be opened.',
          ),
        ],
      );
    }

    final question = questions[_index];
    final progress = 'Question ${_index + 1} of ${questions.length}';
    final alternative = question.alternative;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _leavePractice();
      },
      child: _PracticePage(
        controller: _scrollController,
        children: [
          Text(
            widget.category.english,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w700),
          ),
          Semantics(
            localeForSubtree: const Locale('ko'),
            child: Text(
              widget.category.korean,
              style: const TextStyle(color: OceanBlue.muted),
            ),
          ),
          if (widget.category == InterviewCategory.convenience) ...[
            const SizedBox(height: 8),
            const Text(
              'General convenience store practice for roles such as GS25 and CU.',
              style: TextStyle(color: OceanBlue.muted),
            ),
          ],
          const SizedBox(height: 14),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: OceanBlue.surface,
              borderRadius: OceanBlue.controlRadius,
              border: Border.fromBorderSide(
                BorderSide(color: OceanBlue.border),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      progress,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: OceanBlue.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: (_index + 1) / questions.length,
                      color: OceanBlue.primary,
                      backgroundColor: OceanBlue.selection,
                      minHeight: 7,
                      borderRadius: OceanBlue.controlRadius,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _PracticeTextCard(
            label: 'Interview question',
            korean: question.korean,
            english: question.english,
            color: OceanBlue.surface,
            audioControl: _audioControl(_AudioClip.question, question.korean),
          ),
          const SizedBox(height: 12),
          if (_audioError case final error?) ...[
            Semantics(liveRegion: true, child: Text(error)),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed: _toggleAnswer,
            style: FilledButton.styleFrom(
              backgroundColor: _answerVisible
                  ? OceanBlue.selection
                  : OceanBlue.primary,
              foregroundColor: _answerVisible
                  ? OceanBlue.navy
                  : OceanBlue.surface,
              minimumSize: const Size(0, 48),
              shape: const RoundedRectangleBorder(
                borderRadius: OceanBlue.controlRadius,
              ),
            ),
            icon: Icon(
              _answerVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            label: Text(_answerVisible ? 'Hide Answer' : 'Show Answer'),
          ),
          if (_answerVisible) ...[
            const SizedBox(height: 12),
            _PracticeTextCard(
              label: 'Sample answer',
              korean: question.answerKorean,
              english: question.answerEnglish,
              color: OceanBlue.selection,
              audioControl: _audioControl(
                _AudioClip.answer,
                question.answerKorean,
              ),
            ),
            if (alternative != null) ...[
              const SizedBox(height: 10),
              _PracticeTextCard(
                label: 'If you have experience',
                korean: alternative.korean,
                english: alternative.english,
                color: OceanBlue.selection,
                audioControl: _audioControl(
                  _AudioClip.alternative,
                  alternative.korean,
                ),
              ),
            ],
          ],
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton(
                onPressed: _index > 0 ? () => _goToQuestion(_index - 1) : null,
                child: const Text('Previous'),
              ),
              OutlinedButton(
                onPressed: _index + 1 < questions.length
                    ? () => _goToQuestion(_index + 1)
                    : null,
                child: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PracticeTextCard extends StatelessWidget {
  const _PracticeTextCard({
    required this.label,
    required this.korean,
    required this.english,
    required this.color,
    required this.audioControl,
  });

  final String label;
  final String korean;
  final String english;
  final Color color;
  final Widget audioControl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: OceanBlue.cardRadius,
        border: Border.all(color: OceanBlue.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: OceanBlue.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              localeForSubtree: const Locale('ko'),
              child: Text(
                korean,
                locale: const Locale('ko'),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: OceanBlue.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              english,
              style: const TextStyle(color: OceanBlue.muted, height: 1.4),
            ),
            const SizedBox(height: 8),
            audioControl,
          ],
        ),
      ),
    );
  }
}

class _PracticePage extends StatelessWidget {
  const _PracticePage({required this.children, this.controller});
  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            'Interview Prep',
            style: TextStyle(fontWeight: FontWeight.w800),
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
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
