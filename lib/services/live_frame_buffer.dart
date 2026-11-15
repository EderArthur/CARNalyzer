import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/frame_can.dart';

class LiveFrame {
  final DateTime receivedAt;
  final String label;
  final String payload;
  final String details;

  const LiveFrame({
    required this.receivedAt,
    required this.label,
    required this.payload,
    required this.details,
  });

  factory LiveFrame.can(
    FrameCan frame, {
    required bool simulation,
    double? speed,
  }) => LiveFrame(
    receivedAt: frame.capturedAt,
    label: frame.formattedCanId,
    payload: frame.dataHex,
    details:
        '${simulation ? 'SIMULAÇÃO • ' : ''}'
        '${frame.extended ? 'EXT' : 'STD'} • DLC ${frame.dlc}'
        '${frame.remoteRequest ? ' • RTR' : ''}'
        '${speed == null ? '' : ' • ${speed.toStringAsFixed(2)} km/h'}',
  );
}

/// A bounded UI preview, independent of the complete SQLite recording.
/// Notifications are coalesced so a busy bus does not redraw the UI per frame.
class LiveFrameBuffer extends ChangeNotifier {
  final int capacity;
  final ListQueue<LiveFrame> _frames = ListQueue();
  Timer? _notification;
  int totalReceived = 0;

  LiveFrameBuffer({this.capacity = 200}) : assert(capacity > 0);

  List<LiveFrame> get frames => List.unmodifiable(_frames.toList().reversed);

  void add(LiveFrame frame) {
    totalReceived++;
    if (_frames.length == capacity) _frames.removeFirst();
    _frames.addLast(frame);
    _notification ??= Timer(const Duration(milliseconds: 100), () {
      _notification = null;
      notifyListeners();
    });
  }

  void clear() {
    _notification?.cancel();
    _notification = null;
    totalReceived = 0;
    _frames.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _notification?.cancel();
    super.dispose();
  }
}
