import 'package:web/web.dart' as web;

bool navegadorApple() {
  final agent = web.window.navigator.userAgent.toLowerCase();
  return agent.contains('iphone') ||
      agent.contains('ipad') ||
      agent.contains('ipod');
}
