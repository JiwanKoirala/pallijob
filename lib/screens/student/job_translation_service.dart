import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../translation/browser_translator.dart';
import '../../translation/browser_translator_session.dart';

enum JobInformationField {
  title,
  description,
  requirements,
  location,
  schedule,
}

enum JobTranslationDirection {
  koreanToEnglish('ko', 'en'),
  englishToKorean('en', 'ko');

  const JobTranslationDirection(this.source, this.target);

  final String source;
  final String target;
}

bool containsKorean(String value) =>
    RegExp(r'[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7AF]').hasMatch(value);

enum JobTranslationProgress { checkingModels, downloadingModels, translating }

typedef JobTranslationProgressCallback = void Function(
  JobTranslationProgress progress,
);

class JobTranslationRequest {
  const JobTranslationRequest({
    required this.originalContent,
    this.direction = JobTranslationDirection.koreanToEnglish,
    this.cacheOnWeb = true,
  });

  final Map<JobInformationField, String> originalContent;
  final JobTranslationDirection direction;
  final bool cacheOnWeb;
}

class TranslatedJobContent {
  const TranslatedJobContent({required this.content});

  final Map<JobInformationField, String> content;
}

abstract interface class JobTranslationService {
  Future<TranslatedJobContent> translate(
    JobTranslationRequest request, {
    JobTranslationProgressCallback? onProgress,
  });
}

class PlatformJobTranslationService implements JobTranslationService {
  static const _channelName = 'pallijob/job_translation';
  const PlatformJobTranslationService({
    this.channel = const MethodChannel(_channelName),
    this.platform,
  });

  final MethodChannel channel;
  final TargetPlatform? platform;

  static final _browser = BrowserJobTranslationService();

  @override
  Future<TranslatedJobContent> translate(
    JobTranslationRequest request, {
    JobTranslationProgressCallback? onProgress,
  }) async {
    if (kIsWeb) return _browser.translate(request, onProgress: onProgress);
    final platform = this.platform ?? defaultTargetPlatform;
    if (request.direction != JobTranslationDirection.koreanToEnglish ||
        (platform != TargetPlatform.iOS &&
            platform != TargetPlatform.android)) {
      throw const JobTranslationUnsupportedPlatformException();
    }
    if (request.originalContent.isEmpty) {
      throw const JobTranslationContentMissingException();
    }

    onProgress?.call(JobTranslationProgress.checkingModels);
    try {
      final isSupported = await channel.invokeMethod<bool>('isSupported');
      if (isSupported != true) {
        throw const JobTranslationUnsupportedPlatformException();
      }

      final isModelDownloaded = await channel.invokeMethod<bool>(
        'isModelDownloaded',
      );
      if (isModelDownloaded != true) {
        onProgress?.call(JobTranslationProgress.downloadingModels);
      }

      onProgress?.call(JobTranslationProgress.translating);
      final result = await channel.invokeMapMethod<String, String>(
        'translate',
        request.originalContent.map(
          (field, text) => MapEntry(field.name, text),
        ),
      );
      if (result == null) {
        throw const JobTranslationIncompleteException();
      }
      return TranslatedJobContent(
        content: Map.unmodifiable({
          for (final entry in result.entries)
            if (JobInformationField.values.any(
              (field) => field.name == entry.key,
            ))
              JobInformationField.values.firstWhere(
                (field) => field.name == entry.key,
              ): entry.value,
        }),
      );
    } on PlatformException catch (error) {
      if (error.code == 'unsupported') {
        throw const JobTranslationUnsupportedPlatformException();
      }
      if (error.code == 'model_download_failed') {
        throw JobTranslationModelDownloadException(
          error.message ?? '',
          cause: error,
        );
      }
      throw JobTranslationPlatformException(error.message ?? error.code);
    }
  }
}

typedef _TranslationKey = ({JobTranslationDirection direction, String text});

class BrowserJobTranslationService implements JobTranslationService {
  BrowserJobTranslationService({
    bool Function()? isSupported,
    this.availability = browserTranslationAvailability,
    this.create = createBrowserTranslator,
  }) : _isSupported = isSupported ?? (() => browserTranslatorSupported);

  final bool Function() _isSupported;
  final Future<String> Function(String, String) availability;
  final Future<BrowserTranslatorSession> Function(String, String) create;
  final _cache = <_TranslationKey, String>{};
  final _pending = <_TranslationKey, Future<String>>{};
  static const _cacheLimit = 128;
  static const _setupLimit = Duration(minutes: 2);
  static const _translationLimit = Duration(seconds: 30);

  @override
  Future<TranslatedJobContent> translate(
    JobTranslationRequest request, {
    JobTranslationProgressCallback? onProgress,
  }) async {
    if (request.originalContent.isEmpty) {
      throw const JobTranslationContentMissingException();
    }

    final direction = request.direction;
    final texts = request.originalContent.values.toSet();
    final results = <String, Future<String>>{};
    final missing = <String>[];
    for (final text in texts) {
      final key = (direction: direction, text: text);
      if (direction == JobTranslationDirection.koreanToEnglish &&
          !containsKorean(text)) {
        results[text] = Future.value(text);
      } else if (request.cacheOnWeb && _cache.containsKey(key)) {
        results[text] = Future.value(_cache[key]!);
      } else if (request.cacheOnWeb && _pending.containsKey(key)) {
        results[text] = _pending[key]!;
      } else {
        missing.add(text);
      }
    }

    if (missing.isNotEmpty) {
      final batch = _translateBatch(direction, missing, onProgress);
      for (final text in missing) {
        final key = (direction: direction, text: text);
        final result = batch.then((values) {
          final translated = values[text]!;
          if (request.cacheOnWeb) {
            _cache[key] = translated;
            if (_cache.length > _cacheLimit) _cache.remove(_cache.keys.first);
          }
          return translated;
        });
        if (request.cacheOnWeb) {
          _pending[key] = result.whenComplete(() {
            _pending.remove(key);
          });
          results[text] = _pending[key]!;
        } else {
          results[text] = result;
        }
      }
    }

    return TranslatedJobContent(
      content: Map.unmodifiable(
        Map.fromEntries(
          await Future.wait(
            request.originalContent.entries.map(
              (entry) async => MapEntry(entry.key, await results[entry.value]!),
            ),
          ),
        ),
      ),
    );
  }

  Future<Map<String, String>> _translateBatch(
    JobTranslationDirection direction,
    List<String> texts,
    JobTranslationProgressCallback? onProgress,
  ) async {
    if (!_isSupported()) {
      throw const JobTranslationUnsupportedPlatformException();
    }

    onProgress?.call(JobTranslationProgress.checkingModels);
    final status = await availability(
      direction.source,
      direction.target,
    ).timeout(_translationLimit);
    if (status == 'unavailable') {
      throw const JobTranslationUnsupportedPlatformException();
    }
    final needsDownload = status == 'downloadable' || status == 'downloading';
    if (needsDownload) {
      onProgress?.call(JobTranslationProgress.downloadingModels);
    }

    final creation = create(direction.source, direction.target);
    final BrowserTranslatorSession session;
    try {
      session = await creation.timeout(
        _setupLimit,
        onTimeout: () {
          // The browser may finish a download after the application's deadline.
          creation.then<void>((session) => session.close(), onError: (_, _) {});
          throw const JobTranslationModelDownloadException('ko/en');
        },
      );
    } catch (error) {
      if (needsDownload) {
        throw JobTranslationModelDownloadException('ko/en', cause: error);
      }
      rethrow;
    }

    try {
      onProgress?.call(JobTranslationProgress.translating);
      return Map.fromEntries(
        await Future.wait(
          texts.map((text) async {
            final result =
                (await session.translate(text).timeout(_translationLimit))
                    .trim();
            if (result.isEmpty || result == text.trim()) {
              throw const JobTranslationIncompleteException();
            }
            return MapEntry(text, result);
          }),
        ),
      );
    } finally {
      session.close();
    }
  }
}

class UnavailableJobTranslationService implements JobTranslationService {
  const UnavailableJobTranslationService();

  @override
  Future<TranslatedJobContent> translate(
    JobTranslationRequest request, {
    JobTranslationProgressCallback? onProgress,
  }) {
    throw const JobTranslationUnavailableException();
  }
}

class JobTranslationUnavailableException implements Exception {
  const JobTranslationUnavailableException();
}

class JobTranslationIncompleteException implements Exception {
  const JobTranslationIncompleteException();
}

class JobTranslationContentMissingException implements Exception {
  const JobTranslationContentMissingException();
}

class JobTranslationUnsupportedPlatformException implements Exception {
  const JobTranslationUnsupportedPlatformException();
}

class JobTranslationModelDownloadException implements Exception {
  const JobTranslationModelDownloadException(this.languageCode, {this.cause});

  final String languageCode;
  final Object? cause;
}

class JobTranslationPlatformException implements Exception {
  const JobTranslationPlatformException(this.message);

  final String message;
}
