import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/imported_log.dart';

class LogImportCancelled implements Exception {}

/// Vector ASC text / BLF LOBJ container reader. No Python or network service.
class LogFileParser {
  static const maxFileBytes = 150 * 1024 * 1024;
  static const _fdLengths = [
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    12,
    16,
    20,
    24,
    32,
    48,
    64,
  ];
  final bool Function()? cancelled;
  final void Function(double progress)? onProgress;
  const LogFileParser({this.cancelled, this.onProgress});
  void _check() {
    if (cancelled?.call() == true) throw LogImportCancelled();
  }

  Future<ImportedLog> parse(Uint8List bytes, String name) async {
    if (bytes.isEmpty) throw const FormatException('O arquivo está vazio.');
    if (bytes.length > maxFileBytes) {
      throw const FormatException(
        'Arquivo maior que 150 MB. Divida o log em trechos menores.',
      );
    }
    final blf =
        bytes.length >= 4 &&
        ascii.decode(bytes.sublist(0, 4), allowInvalid: true) == 'LOGG';
    if (name.toLowerCase().endsWith('.blf') && !blf) {
      throw const FormatException('A assinatura do arquivo BLF é inválida.');
    }
    _check();
    final result = blf ? await _blf(bytes, name) : await _asc(bytes, name);
    _check();
    onProgress?.call(1);
    return result;
  }

  Future<ImportedLog> _asc(Uint8List bytes, String name) async {
    final result = ImportedLogBuilder(name, 'ASC');
    var base = 16;
    var relative = false;
    var accumulated = 0.0;
    var carry = '';
    final numeric = RegExp(r'^\s*(\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)\s+(.*)$');
    void line(String line) {
      final lower = line.toLowerCase().trim();
      if (lower.startsWith('base ')) {
        base = lower.startsWith('base dec') ? 10 : 16;
        relative = lower.contains('timestamps relative');
        return;
      }
      if (lower.isEmpty ||
          lower.startsWith('//') ||
          lower.startsWith('date ') ||
          lower.startsWith('begin ') ||
          lower.startsWith('end ')) {
        return;
      }
      final match = numeric.firstMatch(line);
      if (match == null) return;
      var time = double.parse(match.group(1)!);
      final parts = match.group(2)!.trim().split(RegExp(r'\s+'));
      if (relative) {
        accumulated += time;
        time = accumulated;
      }
      try {
        if (parts.length >= 2 &&
            parts[1].toLowerCase() == 'errorframe' &&
            int.tryParse(parts[0]) != null) {
          result.add(
            seconds: time,
            id: 0,
            channel: int.parse(parts[0]),
            flags: 8,
            dlc: 0,
            data: const [],
          );
          return;
        }
        if (parts.length >= 4 &&
            parts[0].toUpperCase() == 'CANFD' &&
            parts[3].toLowerCase() == 'errorframe') {
          result.add(
            seconds: time,
            id: 0,
            channel: int.parse(parts[1]),
            flags: 12,
            dlc: 0,
            data: const [],
          );
          return;
        }
        if (parts.length >= 5 &&
            int.tryParse(parts[0]) != null &&
            (parts[2] == 'Rx' || parts[2] == 'Tx') &&
            (parts[3].toLowerCase() == 'd' || parts[3].toLowerCase() == 'r')) {
          final extended = parts[1].toLowerCase().endsWith('x');
          final id = int.parse(
            extended ? parts[1].substring(0, parts[1].length - 1) : parts[1],
            radix: base,
          );
          final dlc = int.parse(parts[4], radix: base);
          final rtr = parts[3].toLowerCase() == 'r';
          if (dlc > 8 || dlc < 0 || (!rtr && parts.length < 5 + dlc)) {
            throw const FormatException('DLC ASC inválido.');
          }
          final data = rtr
              ? <int>[]
              : [
                  for (var i = 0; i < dlc; i++)
                    int.parse(parts[5 + i], radix: base),
                ];
          if (data.any((byte) => byte < 0 || byte > 255)) {
            throw const FormatException('Byte ASC inválido.');
          }
          result.add(
            seconds: time,
            id: id,
            channel: int.parse(parts[0]),
            flags:
                (extended ? 1 : 0) |
                (rtr ? 2 : 0) |
                (parts[2] == 'Tx' ? 16 : 0),
            dlc: dlc,
            data: data,
          );
        } else if (parts.isNotEmpty && parts[0].toUpperCase() == 'CANFD') {
          // Vector FD ASCII: CANFD channel direction ID name BRS ESI DLC length data.
          var index = 4;
          if (parts.length < 9) {
            throw const FormatException('Registro CAN FD ASC incompleto.');
          }
          final idText = parts[3];
          final ext = idText.toLowerCase().endsWith('x');
          if (int.tryParse(parts[index], radix: base) == null) index++;
          final dlcCode = int.parse(parts[index + 2], radix: base);
          final length = int.parse(parts[index + 3]);
          if (dlcCode < 0 ||
              dlcCode > 15 ||
              length < 0 ||
              length > 64 ||
              parts.length < index + 4 + length) {
            throw const FormatException('Payload CAN FD ASC inválido.');
          }
          final data = [
            for (var i = 0; i < length; i++)
              int.parse(parts[index + 4 + i], radix: base),
          ];
          if (data.any((byte) => byte < 0 || byte > 255)) {
            throw const FormatException('Byte CAN FD inválido.');
          }
          result.add(
            seconds: time,
            id: int.parse(
              ext ? idText.substring(0, idText.length - 1) : idText,
              radix: base,
            ),
            channel: int.parse(parts[1]),
            flags: 4 | (ext ? 1 : 0) | (parts[2] == 'Tx' ? 16 : 0),
            dlc: _fdLengths[dlcCode],
            data: data,
          );
        } else {
          result.ignored++;
        }
      } on FormatException {
        // A numeric CAN data line with an invalid payload is not silently accepted.
        rethrow;
      } on RangeError {
        throw const FormatException('Registro ASC incompleto.');
      }
    }

    for (var offset = 0; offset < bytes.length; offset += 65536) {
      _check();
      final end = (offset + 65536).clamp(0, bytes.length);
      final text =
          carry + latin1.decode(Uint8List.sublistView(bytes, offset, end));
      final lines = text.split('\n');
      carry = lines.removeLast();
      if (carry.length > 1048576) {
        throw const FormatException('Linha ASC excessivamente longa.');
      }
      for (final entry in lines) {
        line(entry.trim());
      }
      onProgress?.call(end / bytes.length);
      await Future<void>.delayed(Duration.zero);
    }
    if (carry.isNotEmpty) line(carry);
    return result.finish();
  }

  Future<ImportedLog> _blf(Uint8List bytes, String name) async {
    if (bytes.length < 72) {
      throw const FormatException('Cabeçalho BLF incompleto.');
    }
    final input = ByteData.sublistView(bytes);
    final headerSize = input.getUint32(4, Endian.little);
    if (headerSize < 72 || headerSize > bytes.length) {
      throw const FormatException('Tamanho de cabeçalho BLF inválido.');
    }
    final declared =
        input.getUint32(16, Endian.little) +
        input.getUint32(20, Endian.little) * 4294967296.0;
    if (declared > bytes.length) {
      throw const FormatException(
        'Arquivo BLF truncado. Copie novamente o log completo.',
      );
    }
    final result = ImportedLogBuilder(name, 'BLF');
    Uint8List tail = Uint8List(0);
    bool signature(Uint8List data, int pos) =>
        pos + 4 <= data.length &&
        data[pos] == 76 &&
        data[pos + 1] == 79 &&
        data[pos + 2] == 66 &&
        data[pos + 3] == 74;
    for (var offset = headerSize; offset < bytes.length;) {
      _check();
      if (offset + 16 > bytes.length || !signature(bytes, offset)) {
        throw const FormatException('Estrutura BLF inválida ou truncada.');
      }
      final size = input.getUint32(offset + 8, Endian.little);
      final type = input.getUint32(offset + 12, Endian.little);
      final outerHeader = input.getUint16(offset + 4, Endian.little);
      if (size < outerHeader ||
          outerHeader < 16 ||
          offset + size > bytes.length) {
        throw const FormatException('Objeto BLF incompleto.');
      }
      if (type == 10) {
        final p = offset + outerHeader;
        if (p + 16 > offset + size) {
          throw const FormatException('Contêiner BLF incompleto.');
        }
        final method = input.getUint16(p, Endian.little);
        final uncompressed = input.getUint32(p + 8, Endian.little);
        if (uncompressed > 16 * 1024 * 1024) {
          throw const FormatException(
            'Contêiner BLF excede o limite de descompressão.',
          );
        }
        final compressed = Uint8List.sublistView(bytes, p + 16, offset + size);
        Uint8List data;
        if (method == 0) {
          data = compressed;
        } else if (method == 2) {
          try {
            data = const ZLibDecoder().decodeBytes(
              compressed,
              verify: true,
              maxOutputSize: 16 * 1024 * 1024,
            );
          } catch (_) {
            throw const FormatException(
              'Falha na descompressão BLF. O arquivo pode estar corrompido.',
            );
          }
        } else {
          throw FormatException(
            'Compressão BLF não suportada (método $method).',
          );
        }
        if (data.length != uncompressed) {
          throw const FormatException(
            'Tamanho descomprimido do BLF não confere.',
          );
        }
        if (tail.isNotEmpty) {
          data =
              (BytesBuilder(copy: false)
                    ..add(tail)
                    ..add(data))
                  .takeBytes();
        }
        final b = ByteData.sublistView(data);
        var pos = 0;
        while (pos + 16 <= data.length) {
          if (!signature(data, pos)) {
            var next = pos + 1;
            while (next < pos + 8 &&
                next + 4 <= data.length &&
                !signature(data, next)) {
              next++;
            }
            if (next + 16 > data.length) break;
            if (!signature(data, next)) {
              throw const FormatException(
                'Assinatura de mensagem BLF inválida.',
              );
            }
            pos = next;
          }
          final objectSize = b.getUint32(pos + 8, Endian.little);
          final objectHeader = b.getUint16(pos + 4, Endian.little);
          final version = b.getUint16(pos + 6, Endian.little);
          final objectType = b.getUint32(pos + 12, Endian.little);
          if (objectSize < objectHeader ||
              objectHeader < 16 ||
              objectSize > 16 * 1024 * 1024) {
            throw const FormatException('Tamanho de mensagem BLF inválido.');
          }
          if (pos + objectSize > data.length) break;
          final end = pos + objectSize;
          if ((version == 1 && objectHeader >= 32) ||
              (version == 2 && objectHeader >= 40)) {
            final timeFlags = b.getUint32(pos + 16, Endian.little);
            final ticks =
                b.getUint32(pos + 24, Endian.little) +
                b.getUint32(pos + 28, Endian.little) * 4294967296.0;
            final time = ticks * (timeFlags == 1 ? 0.00001 : 0.000000001);
            final p = pos + objectHeader;
            final minimumPayload = switch (objectType) {
              1 || 86 => 16,
              73 => 32,
              100 => 84,
              101 => 40,
              _ => 0,
            };
            if (p + minimumPayload > end) {
              throw const FormatException(
                'Payload de mensagem BLF incompleto.',
              );
            }
            if ((objectType == 1 || objectType == 86) && p + 16 <= end) {
              final channel = b.getUint16(p, Endian.little);
              final flags = data[p + 2];
              final dlc = data[p + 3];
              final id = b.getUint32(p + 4, Endian.little);
              if (dlc > 8) {
                throw const FormatException('DLC CAN clássico BLF inválido.');
              }
              final remote = flags & 128 != 0;
              result.add(
                seconds: time,
                id: id & 0x1FFFFFFF,
                channel: channel,
                flags:
                    (id >= 0x80000000 ? 1 : 0) |
                    (remote ? 2 : 0) |
                    (flags & 1 != 0 ? 16 : 0),
                dlc: dlc,
                data: remote
                    ? const []
                    : Uint8List.sublistView(data, p + 8, p + 8 + dlc),
              );
            } else if (objectType == 73 && p + 32 <= end) {
              final id = b.getUint32(p + 16, Endian.little);
              final dlc = data[p + 10].clamp(0, 8);
              result.add(
                seconds: time,
                id: id & 0x1FFFFFFF,
                channel: b.getUint16(p, Endian.little),
                flags: 8 | (id >= 0x80000000 ? 1 : 0),
                dlc: dlc,
                data: Uint8List.sublistView(data, p + 24, p + 24 + dlc),
              );
            } else if (objectType == 100 && p + 84 <= end) {
              final id = b.getUint32(p + 4, Endian.little);
              final code = data[p + 3];
              final length = data[p + 14];
              if (code > 15 || length > 64) {
                throw const FormatException('DLC CAN FD BLF inválido.');
              }
              result.add(
                seconds: time,
                id: id & 0x1FFFFFFF,
                channel: b.getUint16(p, Endian.little),
                flags:
                    (data[p + 13] & 1 != 0 ? 4 : 0) |
                    (data[p + 2] & 128 != 0 ? 2 : 0) |
                    (id >= 0x80000000 ? 1 : 0) |
                    (data[p + 2] & 1 != 0 ? 16 : 0),
                dlc: _fdLengths[code],
                data: Uint8List.sublistView(data, p + 20, p + 20 + length),
              );
            } else if (objectType == 101 && p + 40 <= end) {
              final id = b.getUint32(p + 4, Endian.little);
              final fdFlags = b.getUint32(p + 12, Endian.little);
              final code = data[p + 1];
              final length = data[p + 2];
              if (code > 15 || length > 64) {
                throw const FormatException('Payload CAN FD BLF inválido.');
              }
              final payload = Uint8List(length);
              final payloadEnd = data[p + 35] == 0 ? end : pos + data[p + 35];
              final available = (payloadEnd - p - 40).clamp(0, length);
              payload.setRange(0, available, data, p + 40);
              result.add(
                seconds: time,
                id: id & 0x1FFFFFFF,
                channel: data[p],
                flags:
                    (fdFlags & 4096 != 0 ? 4 : 0) |
                    (id >= 0x80000000 ? 1 : 0) |
                    (fdFlags & 16 != 0 ? 2 : 0) |
                    (data[p + 34] != 0 ? 16 : 0),
                dlc: _fdLengths[code],
                data: payload,
              );
            } else {
              result.ignored++;
            }
          } else {
            result.ignored++;
          }
          pos = end;
        }
        tail = Uint8List.fromList(data.sublist(pos));
      } else {
        result.ignored++;
      }
      offset += size + size % 4;
      onProgress?.call((offset / bytes.length).clamp(0.0, 1.0));
      await Future<void>.delayed(Duration.zero);
    }
    if (tail.length > 3) {
      throw const FormatException('Última mensagem BLF está incompleta.');
    }
    return result.finish();
  }
}
