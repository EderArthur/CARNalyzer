import 'dart:convert';
import 'dart:typed_data';

import '../models/entrada_log.dart';
import '../models/frame_can.dart';
import '../models/frame_telemetria.dart';

/// Gera arquivos legíveis fora do app a partir de uma sessão gravada.
///
/// - CSV: separador `;` e vírgula decimal, com BOM UTF-8 (abre direto no
///   Excel em português).
/// - ASC: formato texto Vector, aceito pelo CANalyzer/CANoe e pelo próprio
///   importador do CARNalyzer.
/// - JSON: cópia fiel do que está no banco.
class ExportadorLog {
  const ExportadorLog._();

  static const _bom = [0xEF, 0xBB, 0xBF];

  static String nomeBase(EntradaLog log) {
    final vehicle = _slug(log.vehicle);
    final date = _slug(log.timestamp);
    return 'carnalyzer_${log.id ?? 'log'}_${vehicle}_$date';
  }

  static String _slug(String text) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
    const to = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      final char = String.fromCharCode(rune);
      final index = from.indexOf(char);
      buffer.write(index >= 0 ? to[index] : char);
    }
    return buffer
        .toString()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '')
        .toLowerCase();
  }

  static String _num(double value, int decimals) =>
      value.toStringAsFixed(decimals).replaceAll('.', ',');

  static String _local(DateTime value) {
    final l = value.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final ms = l.millisecond.toString().padLeft(3, '0');
    return '${two(l.day)}/${two(l.month)}/${l.year} '
        '${two(l.hour)}:${two(l.minute)}:${two(l.second)}.$ms';
  }

  static String _cell(String value) {
    if (value.contains(';') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static Uint8List _csv(List<List<String>> rows) {
    final text = rows.map((row) => row.map(_cell).join(';')).join('\r\n');
    return Uint8List.fromList([..._bom, ...utf8.encode('$text\r\n')]);
  }

  static Uint8List csvTelemetria(List<FrameTelemetria> frames) {
    final start = frames.isEmpty ? null : frames.first.capturedAt;
    return _csv([
      [
        'data_hora',
        'tempo_s',
        'velocidade_kmh',
        'rpm',
        'odometro_km',
        'temp_agua_c',
        'bateria_v',
      ],
      for (final f in frames)
        [
          _local(f.capturedAt),
          _num(f.capturedAt.difference(start!).inMicroseconds / 1e6, 3),
          _num(f.speedKmh, 1),
          _num(f.rpm, 0),
          _num(f.odometerKm, 2),
          _num(f.coolantTempC, 1),
          _num(f.batteryVoltage, 2),
        ],
    ]);
  }

  static Uint8List csvCan(List<FrameCan> frames) {
    final times = _temposRelativos(frames);
    return _csv([
      [
        'data_hora',
        'tempo_s',
        'timestamp_esp32_ms',
        'id',
        'tipo',
        'rtr',
        'dlc',
        'dados_hex',
      ],
      for (var i = 0; i < frames.length; i++)
        [
          _local(frames[i].capturedAt),
          _num(times[i], 6),
          frames[i].deviceTimestampMs?.toString() ?? '',
          frames[i].formattedCanId,
          frames[i].extended ? 'Estendido' : 'Padrão',
          frames[i].remoteRequest ? 'Sim' : 'Não',
          '${frames[i].dlc}',
          _bytesSeparados(frames[i].dataHex),
        ],
    ]);
  }

  static String _bytesSeparados(String hex) =>
      [for (var i = 0; i + 1 < hex.length; i += 2) hex.substring(i, i + 2)]
          .join(' ')
          .toUpperCase();

  /// Tempo de cada frame em segundos desde o primeiro. Usa o relógio do
  /// ESP32 quando todos os frames o possuem, por ser mais preciso que o
  /// horário de recepção no app.
  static List<double> _temposRelativos(List<FrameCan> frames) {
    if (frames.isEmpty) return const [];
    final device = frames.every((f) => f.deviceTimestampMs != null);
    if (device) {
      final first = frames.first.deviceTimestampMs!;
      return [for (final f in frames) (f.deviceTimestampMs! - first) / 1000];
    }
    final first = frames.first.capturedAt;
    return [
      for (final f in frames)
        f.capturedAt.difference(first).inMicroseconds / 1e6,
    ];
  }

  static const _dias = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _meses = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _dataVector(DateTime value) {
    final l = value.toLocal();
    final h12 = l.hour % 12 == 0 ? 12 : l.hour % 12;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${_dias[l.weekday - 1]} ${_meses[l.month - 1]} ${two(l.day)} '
        '${two(h12)}:${two(l.minute)}:${two(l.second)}.'
        '${l.millisecond.toString().padLeft(3, '0')} '
        '${l.hour < 12 ? 'am' : 'pm'} ${l.year}';
  }

  static Uint8List asc(EntradaLog log, List<FrameCan> frames) {
    final start = frames.isEmpty ? DateTime.now() : frames.first.capturedAt;
    final date = _dataVector(start);
    final times = _temposRelativos(frames);
    final out = StringBuffer()
      ..writeln('date $date')
      ..writeln('base hex  timestamps absolute')
      ..writeln('internal events logged')
      ..writeln('// version 9.0.0')
      ..writeln('// CARNalyzer: ${_ascii(log.vehicle)} - log ${log.id ?? '-'}')
      ..writeln('Begin Triggerblock $date');
    for (var i = 0; i < frames.length; i++) {
      final f = frames[i];
      final id =
          f.canId.toRadixString(16).toUpperCase() + (f.extended ? 'x' : '');
      final time = times[i].toStringAsFixed(6).padLeft(11);
      final data = f.remoteRequest ? '' : ' ${_bytesSeparados(f.dataHex)}';
      out.writeln(
        '$time 1  ${id.padRight(15)} Rx   ${f.remoteRequest ? 'r' : 'd'} '
        '${f.dlc}$data',
      );
    }
    out.writeln('End TriggerBlock');
    return Uint8List.fromList(latin1.encode(_latin1(out.toString())));
  }

  static String _ascii(String text) => _slug(text).replaceAll('-', ' ');

  static String _latin1(String text) =>
      String.fromCharCodes(text.runes.map((r) => r <= 0xFF ? r : 0x3F));

  static Uint8List json(
    EntradaLog log,
    List<FrameTelemetria> frames,
    List<FrameCan> canFrames,
  ) {
    final text = const JsonEncoder.withIndent('  ').convert({
      'exportado_em': DateTime.now().toUtc().toIso8601String(),
      'log': {'id': log.id, ...log.toMap()},
      'log_frames': [
        for (final f in frames) {'id': f.id, ...f.toMap()},
      ],
      'can_frames': [
        for (final f in canFrames) {'id': f.id, ...f.toMap()},
      ],
    });
    return Uint8List.fromList(utf8.encode(text));
  }
}
