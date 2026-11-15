import 'dart:convert';

/// Reassembles newline-delimited UTF-8 packets across BLE notifications.
/// Drops an entire oversized packet, rather than parsing its trailing bytes.
class BleLineDecoder {
  final int maxPacketBytes;
  final List<int> _bytes = [];
  bool _discarding = false;
  int rejectedPackets = 0;

  BleLineDecoder({this.maxPacketBytes = 4096});

  List<String> add(List<int> chunk) {
    final lines = <String>[];
    for (final byte in chunk) {
      if (byte == 10) {
        if (!_discarding && _bytes.isNotEmpty) {
          try {
            final line = utf8.decode(_bytes).trim();
            if (line.isNotEmpty) lines.add(line);
          } on FormatException {
            rejectedPackets++;
          }
        }
        _bytes.clear();
        _discarding = false;
      } else if (!_discarding && byte != 13) {
        _bytes.add(byte);
        if (_bytes.length > maxPacketBytes) {
          _bytes.clear();
          _discarding = true;
          rejectedPackets++;
        }
      }
    }
    return lines;
  }

  void reset() {
    _bytes.clear();
    _discarding = false;
  }
}
