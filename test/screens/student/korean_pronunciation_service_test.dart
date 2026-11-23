import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/screens/student/korean_pronunciation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> sendSpeechEvent(String name) => messenger.handlePlatformMessage(
    channel.name,
    const StandardMethodCodec().encodeMethodCall(MethodCall(name)),
    null,
  );

  test(
    'waits for native stop and skips superseded rapid play requests',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final firstStarted = Completer<void>();
      final newestStarted = Completer<void>();
      final stopCalled = Completer<void>();
      final allowStop = Completer<int>();
      final spoken = <String>[];
      final settings = <String, Object?>{};
      messenger.setMockMethodCallHandler(channel, (call) async {
        settings[call.method] = call.arguments;
        switch (call.method) {
          case 'isLanguageAvailable':
            return true;
          case 'speak':
            spoken.add(call.arguments as String);
            (spoken.length == 1 ? firstStarted : newestStarted).complete();
            return 1;
          case 'stop':
            stopCalled.complete();
            return allowStop.future;
          default:
            return 1;
        }
      });
      final speech = DeviceKoreanPronunciationService();
      final first = speech.play('첫 질문입니다.');
      await firstStarted.future;
      await sendSpeechEvent('speak.onStart');

      final second = speech.play('두 번째 질문입니다.');
      await stopCalled.future;
      final newest = speech.play('마지막 질문입니다.');
      expect(spoken, ['첫 질문입니다.']);
      allowStop.complete(1);
      await newestStarted.future;
      await first;
      await second;
      // A cancellation from the stopped voice can arrive before the new voice starts.
      await sendSpeechEvent('speak.onCancel');
      await sendSpeechEvent('speak.onStart');
      await sendSpeechEvent('speak.onComplete');
      await newest;

      expect(spoken, ['첫 질문입니다.', '마지막 질문입니다.']);
      expect(settings['setLanguage'], 'ko-KR');
      expect(settings['setSpeechRate'], 0.40);
      expect(settings['setPitch'], 1.0);
      expect(settings['setVolume'], 1.0);
    },
  );

  test(
    'Android chooses an installed Korean voice and skips network voices',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final started = Completer<void>();
      final settings = <String, Object?>{};
      messenger.setMockMethodCallHandler(channel, (call) async {
        settings[call.method] = call.arguments;
        switch (call.method) {
          case 'isLanguageAvailable':
            return true;
          case 'getVoices':
            return [
              {'name': 'cloud', 'locale': 'ko-KR', 'network_required': '1'},
              {
                'name': 'download',
                'locale': 'ko-KR',
                'network_required': '0',
                'features': 'notInstalled',
              },
              {'name': 'local', 'locale': 'ko-KR', 'network_required': '0'},
            ];
          case 'speak':
            started.complete();
            return 1;
          default:
            return 1;
        }
      });
      final speech = DeviceKoreanPronunciationService();
      final playback = speech.play('안녕하세요.');
      await started.future;
      await speech.stop();
      await playback;
      expect(settings['setVoice'], {'name': 'local', 'locale': 'ko-KR'});
    },
  );

  test(
    'reports a missing Korean device voice without invoking speech',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return false;
      });
      final speech = DeviceKoreanPronunciationService();
      await expectLater(
        speech.play('안녕하세요.'),
        throwsA(isA<KoreanVoiceUnavailable>()),
      );
      expect(calls, ['isLanguageAvailable']);
    },
  );
}
