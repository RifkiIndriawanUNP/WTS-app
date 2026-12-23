import 'dart:async';
import 'dart:js_interop';

extension type _Navigator(JSObject _) implements JSObject {
  external bool get onLine;
}

extension type _Window(JSObject _) implements JSObject {
  external void addEventListener(String type, JSFunction listener);
}

@JS('navigator')
external _Navigator get _navigator;

@JS('window')
external _Window get _window;

Future<bool> checkOnline() async => _navigator.onLine;

/// Mengikuti peristiwa `online` / `offline` milik browser.
Stream<bool> onlineChanges() {
  final controller = StreamController<bool>.broadcast();
  void emit() => controller.add(_navigator.onLine);
  _window.addEventListener('online', emit.toJS);
  _window.addEventListener('offline', emit.toJS);
  return controller.stream;
}
