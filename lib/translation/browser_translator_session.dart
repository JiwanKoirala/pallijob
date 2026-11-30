abstract interface class BrowserTranslatorSession {
  Future<String> translate(String text);
  void close();
}
