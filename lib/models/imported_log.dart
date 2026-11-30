import 'dart:typed_data';

import 'frame_can.dart';

class LogFrameBlock {
  static const capacity = 4096;
  final times = Float64List(capacity);
  final ids = Uint32List(capacity);
  final channels = Uint16List(capacity);
  final flags = Uint8List(capacity);
  final dlcs = Uint8List(capacity);
  final lengths = Uint8List(capacity);
  final data = Uint8List(capacity * 8);
  final Map<int, Uint8List> longData = {};
  int count = 0;
}

class ImportedLog {
  final String name;
  final String format;
  final List<LogFrameBlock> blocks;
  final int count;
  final Map<int, int> channelCounts;
  final Set<String> messageKeys;
  final Map<int, Set<String>> messageKeysByChannel;
  final double firstSeconds;
  final double lastSeconds;
  final bool ordered;
  final int ignored;
  final int fdFrames;

  const ImportedLog({
    required this.name,
    required this.format,
    required this.blocks,
    required this.count,
    required this.channelCounts,
    required this.messageKeys,
    required this.messageKeysByChannel,
    required this.firstSeconds,
    required this.lastSeconds,
    required this.ordered,
    required this.ignored,
    required this.fdFrames,
  });
  double get duration => lastSeconds - firstSeconds;
  LogFrameBlock block(int index) => blocks[index ~/ LogFrameBlock.capacity];
  int offset(int index) => index % LogFrameBlock.capacity;
  double timeAt(int index) => block(index).times[offset(index)];
  int idAt(int index) => block(index).ids[offset(index)];
  int channelAt(int index) => block(index).channels[offset(index)];
  int flagsAt(int index) => block(index).flags[offset(index)];
  FrameCan frameAt(int index) {
    final b = block(index);
    final i = offset(index);
    final bytes =
        b.longData[i] ??
        Uint8List.sublistView(b.data, i * 8, i * 8 + b.lengths[i]);
    return FrameCan(
      logId: 0,
      capturedAt: DateTime.fromMicrosecondsSinceEpoch(
        (b.times[i] * 1000000).round(),
        isUtc: true,
      ),
      canId: b.ids[i],
      extended: b.flags[i] & 1 != 0,
      remoteRequest: b.flags[i] & 2 != 0,
      dlc: b.dlcs[i],
      dataHex: b.flags[i] & 2 != 0
          ? ''
          : bytes
                .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
                .join()
                .toUpperCase(),
      rawPayload: '',
    );
  }
}

class ImportedLogBuilder {
  static const maxFrames = 3000000;
  final String name;
  final String format;
  final List<LogFrameBlock> blocks = [];
  final Map<int, int> channelCounts = {};
  final Set<String> messageKeys = {};
  final Map<int, Set<String>> messageKeysByChannel = {};
  int count = 0;
  int ignored = 0;
  int fdFrames = 0;
  int payloadBytes = 0;
  double first = double.infinity;
  double last = 0;
  double _previous = -double.infinity;
  bool ordered = true;
  ImportedLogBuilder(this.name, this.format);

  void add({
    required double seconds,
    required int id,
    required int channel,
    required int flags,
    required int dlc,
    required List<int> data,
  }) {
    if (!seconds.isFinite ||
        seconds < 0 ||
        id < 0 ||
        id > (flags & 1 != 0 ? 0x1FFFFFFF : 0x7FF) ||
        channel < 0 ||
        channel > 65535 ||
        dlc < 0 ||
        dlc > 64 ||
        data.length > 64) {
      throw const FormatException('Frame CAN inválido no arquivo.');
    }
    if (count >= maxFrames || count * 25 + payloadBytes > 128 * 1024 * 1024) {
      throw const FormatException(
        'Log excede o limite de memória desta versão. Divida o arquivo em trechos menores (até 3 milhões de frames).',
      );
    }
    if (blocks.isEmpty || blocks.last.count == LogFrameBlock.capacity) {
      blocks.add(LogFrameBlock());
    }
    final b = blocks.last;
    final i = b.count++;
    b.times[i] = seconds;
    b.ids[i] = id;
    b.channels[i] = channel;
    b.flags[i] = flags;
    b.dlcs[i] = dlc;
    b.lengths[i] = data.length;
    if (data.length > 8) {
      b.longData[i] = Uint8List.fromList(data);
      payloadBytes += data.length + 96;
    } else {
      b.data.setRange(i * 8, i * 8 + data.length, data);
    }
    if (seconds < _previous) ordered = false;
    _previous = seconds;
    if (seconds < first) first = seconds;
    if (seconds > last) last = seconds;
    if (flags & 4 != 0) fdFrames++;
    channelCounts[channel] = (channelCounts[channel] ?? 0) + 1;
    if (channelCounts.length > 128 || messageKeys.length > 10000) {
      throw const FormatException(
        'O arquivo tem canais ou IDs demais para esta versão. Filtre a captura antes de abrir.',
      );
    }
    final key = '$id:${flags & 1 != 0 ? 1 : 0}';
    if (flags & 14 == 0) {
      messageKeys.add(key);
      messageKeysByChannel.putIfAbsent(channel, () => {}).add(key);
    }
    count++;
  }

  ImportedLog finish() {
    if (count == 0) {
      throw const FormatException(
        'Nenhum frame CAN compatível encontrado. Verifique se é um ASC ou BLF de mensagens CAN.',
      );
    }
    return ImportedLog(
      name: name,
      format: format,
      blocks: blocks,
      count: count,
      channelCounts: Map.unmodifiable(channelCounts),
      messageKeys: Set.unmodifiable(messageKeys),
      messageKeysByChannel: {
        for (final entry in messageKeysByChannel.entries)
          entry.key: Set.unmodifiable(entry.value),
      },
      firstSeconds: first,
      lastSeconds: last,
      ordered: ordered,
      ignored: ignored,
      fdFrames: fdFrames,
    );
  }
}
