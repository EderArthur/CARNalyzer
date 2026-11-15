import 'package:carnalyzer/services/live_frame_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('preview is bounded, newest-first and coalesces notifications', (
    tester,
  ) async {
    final buffer = LiveFrameBuffer(capacity: 200);
    var notifications = 0;
    buffer.addListener(() => notifications++);
    for (var i = 0; i < 1000; i++) {
      buffer.add(
        LiveFrame(
          receivedAt: DateTime.utc(2026),
          label: '$i',
          payload: '',
          details: '',
        ),
      );
    }
    expect(buffer.totalReceived, 1000);
    expect(buffer.frames, hasLength(200));
    expect(buffer.frames.first.label, '999');
    expect(buffer.frames.last.label, '800');
    expect(notifications, 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(notifications, 1);
    buffer.clear();
    expect(buffer.frames, isEmpty);
    expect(buffer.totalReceived, 0);
    buffer.dispose();
  });
}
