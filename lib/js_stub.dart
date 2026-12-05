// Stub implementation of dart:js to allow native tests and compilation to run.
// This is conditionally loaded when dart.library.js is not available.

class JsContext {
  dynamic callMethod(String method, [List? args]) {
    // No-op on native platforms
    return null;
  }
}

final context = JsContext();
