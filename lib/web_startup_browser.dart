import 'dart:js_interop';

@JS('pallijobStartup')
external JSFunction? get _startup;

void markWebStartup(String milestone) {
  _startup?.callAsFunction(null, milestone.toJS);
}
