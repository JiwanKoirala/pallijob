import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/student/job_translation_service.dart';
import 'package:pallijob/translation/browser_translator_session.dart';

void main() {
  test('checks support before requesting a model', () async {
    final service = BrowserJobTranslationService(
      isSupported: () => false,
      availability: (_, _) async => throw StateError('Unexpected browser call'),
      create: (_, _) async => throw StateError('Unexpected browser call'),
    );
    await expectLater(
      service.translate(_request('주말 근무')),
      throwsA(isA<JobTranslationUnsupportedPlatformException>()),
    );
  });

  test(
    'preserves pairs, deduplicates in flight and invalidates on edits',
    () async {
      final gate = Completer<void>();
      final calls = <(String, String, String)>[];
      final service = BrowserJobTranslationService(
        isSupported: () => true,
        availability: (_, _) async => 'available',
        create: (source, target) async => _Session((text) async {
          calls.add((source, target, text));
          await gate.future;
          return switch (text) {
            '주말 근무' => 'Weekend work',
            '평일 근무' => 'Weekday work',
            _ => '주말 근무',
          };
        }),
      );
      final original = _request('주말 근무');
      final first = service.translate(original);
      final duplicate = service.translate(original);
      gate.complete();

      expect((await first).content.values.single, 'Weekend work');
      expect((await duplicate).content.values.single, 'Weekend work');
      expect(
        (await service.translate(original)).content.values.single,
        'Weekend work',
      );
      expect(
        (await service.translate(_request('평일 근무'))).content.values.single,
        'Weekday work',
      );
      expect(
        (await service.translate(
          const JobTranslationRequest(
            originalContent: {JobInformationField.title: 'Weekend work'},
            direction: JobTranslationDirection.englishToKorean,
          ),
        )).content.values.single,
        '주말 근무',
      );
      expect(calls, [
        ('ko', 'en', '주말 근무'),
        ('ko', 'en', '평일 근무'),
        ('en', 'ko', 'Weekend work'),
      ]);
    },
  );

  test('reports setup progress and lets a failed request be retried', () async {
    var creations = 0;
    final events = <JobTranslationProgress>[];
    final service = BrowserJobTranslationService(
      isSupported: () => true,
      availability: (_, _) async => 'downloadable',
      create: (_, _) async {
        if (++creations == 1) throw StateError('Download interrupted');
        return _Session((_) async => 'Weekend work');
      },
    );
    final request = _request('주말 근무');
    await expectLater(
      service.translate(request, onProgress: events.add),
      throwsA(isA<JobTranslationModelDownloadException>()),
    );
    expect(events, [
      JobTranslationProgress.checkingModels,
      JobTranslationProgress.downloadingModels,
    ]);
    expect(
      (await service.translate(request)).content.values.single,
      'Weekend work',
    );
  });

  test(
    'private text is left out of shared cache and unchanged results fail',
    () async {
      var calls = 0;
      final service = BrowserJobTranslationService(
        isSupported: () => true,
        availability: (_, _) async => 'available',
        create: (_, _) async => _Session((text) async {
          calls++;
          return text == '번역 불가' ? text : 'Weekend work';
        }),
      );
      const privateRequest = JobTranslationRequest(
        originalContent: {JobInformationField.title: '주말 근무'},
        cacheOnWeb: false,
      );
      await service.translate(privateRequest);
      await service.translate(privateRequest);
      expect(calls, 2);
      await expectLater(
        service.translate(_request('번역 불가')),
        throwsA(isA<JobTranslationIncompleteException>()),
      );
    },
  );
}

JobTranslationRequest _request(String title) =>
    JobTranslationRequest(originalContent: {JobInformationField.title: title});

class _Session implements BrowserTranslatorSession {
  _Session(this.read);
  final Future<String> Function(String) read;

  @override
  Future<String> translate(String text) => read(text);

  @override
  void close() {}
}
