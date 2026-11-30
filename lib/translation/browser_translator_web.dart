import 'dart:js_interop';

import 'browser_translator_session.dart';

@JS('globalThis.Translator')
external JSObject? get _translator;

@JS('Translator.availability')
external JSPromise<JSString> _availability(_TranslationOptions options);

@JS('Translator.create')
external JSPromise<_Translator> _create(_TranslationOptions options);

extension type _TranslationOptions._(JSObject _) implements JSObject {
  external factory _TranslationOptions({
    required JSString sourceLanguage,
    required JSString targetLanguage,
  });
}

extension type _Translator(JSObject _) implements JSObject {
  external JSPromise<JSString> translate(JSString text);
  external void destroy();
}

bool get browserTranslatorSupported => _translator != null;

_TranslationOptions _options(String source, String target) =>
    _TranslationOptions(
      sourceLanguage: source.toJS,
      targetLanguage: target.toJS,
    );

Future<String> browserTranslationAvailability(
  String source,
  String target,
) async => (await _availability(_options(source, target)).toDart).toDart;

Future<BrowserTranslatorSession> createBrowserTranslator(
  String source,
  String target,
) async => _Session(await _create(_options(source, target)).toDart);

class _Session implements BrowserTranslatorSession {
  _Session(this._session);

  final _Translator _session;

  @override
  Future<String> translate(String text) async =>
      (await _session.translate(text.toJS).toDart).toDart;

  @override
  void close() => _session.destroy();
}
