import 'browser_translator_session.dart';

bool get browserTranslatorSupported => false;

Future<String> browserTranslationAvailability(String source, String target) =>
    Future.value('unavailable');

Future<BrowserTranslatorSession> createBrowserTranslator(
  String source,
  String target,
) async => throw UnsupportedError('Browser translation is unavailable.');
