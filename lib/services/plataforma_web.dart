import 'plataforma_web_stub.dart'
    if (dart.library.js_interop) 'plataforma_web_js.dart'
    as impl;

/// Indica se o navegador é de iPhone ou iPad (Safari ou outro no iOS).
bool navegadorApple() => impl.navegadorApple();
