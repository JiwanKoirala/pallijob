import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

abstract interface class KoreanPronunciationService {
  /// Completes when speech finishes or is stopped.
  Future<void> play(String koreanText);
  Future<void> stop();
}

class KoreanVoiceUnavailable implements Exception {
  const KoreanVoiceUnavailable();
}

class DeviceKoreanPronunciationService implements KoreanPronunciationService {
  DeviceKoreanPronunciationService()
    : _tts = FlutterTts(),
      _platform = defaultTargetPlatform {
    _tts.setStartHandler(() => _started = _active != null);
    _tts.setCompletionHandler(_finishIfStarted);
    _tts.setCancelHandler(_finishIfStarted);
    _tts.setErrorHandler((_) => _finish(StateError('Korean playback failed.')));
  }

  // flutter_tts uses a single method channel for the native synthesizer.
  static final shared = DeviceKoreanPronunciationService();
  static const _language = 'ko-KR';

  final FlutterTts _tts;
  final TargetPlatform _platform;
  Future<void> _commands = Future<void>.value();
  Completer<void>? _active;
  int _request = 0;
  bool _configured = false;
  bool _started = false;

  @override
  Future<void> play(String koreanText) {
    final request = ++_request;
    final playback = Completer<void>();
    unawaited(
      _enqueue(() async {
        try {
          if (request == _request) await _stopActive();
          if (request == _request && !_configured) await _configure();
          if (request != _request) {
            playback.complete();
            return;
          }
          _active = playback;
          _started = false;
          if (await _tts.speak(koreanText) != 1 &&
              identical(_active, playback)) {
            _finish(StateError('Korean playback failed to start.'));
          }
        } catch (error, stack) {
          if (identical(_active, playback)) _active = null;
          if (!playback.isCompleted) playback.completeError(error, stack);
        }
      }),
    );
    return playback.future;
  }

  @override
  Future<void> stop() {
    _request++;
    return _enqueue(_stopActive);
  }

  Future<void> _enqueue(Future<void> Function() command) {
    final result = _commands.then((_) => command());
    _commands = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> _configure() async {
    if (kIsWeb ||
        (_platform != TargetPlatform.iOS &&
            _platform != TargetPlatform.android)) {
      throw const KoreanVoiceUnavailable();
    }
    if (await _tts.isLanguageAvailable(_language) != true ||
        await _tts.setLanguage(_language) != 1) {
      throw const KoreanVoiceUnavailable();
    }
    if (_platform == TargetPlatform.android) {
      final voices = await _tts.getVoices;
      final voice = voices is List
          ? voices
                .whereType<Map>()
                .where(
                  (voice) =>
                      voice['locale'] == _language &&
                      voice['network_required'] == '0' &&
                      voice['name'] is String &&
                      !(voice['features']?.toString() ?? '')
                          .split('\t')
                          .contains('notInstalled'),
                )
                .firstOrNull
          : null;
      if (voice == null ||
          await _tts.setVoice({
                'name': voice['name'] as String,
                'locale': _language,
              }) !=
              1) {
        throw const KoreanVoiceUnavailable();
      }
    }
    await _tts.setSpeechRate(0.40);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    _configured = true;
  }

  Future<void> _stopActive() async {
    final active = _active;
    if (active == null) return;
    final result = await _tts.stop();
    if (result != 1) throw StateError('Korean playback failed to stop.');
    if (identical(_active, active)) _finish();
  }

  void _finishIfStarted() {
    if (_started) _finish();
  }

  void _finish([Object? error]) {
    final active = _active;
    _active = null;
    _started = false;
    if (error == null) {
      active?.complete();
    } else {
      // Recheck voice availability after an engine error.
      _configured = false;
      active?.completeError(error);
    }
  }
}
