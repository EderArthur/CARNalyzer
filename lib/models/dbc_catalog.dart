import 'dart:convert';

import 'frame_can.dart';

class DbcSignal {
  final int messageId;
  final bool extended;
  final String messageName;
  final int messageLength;
  final String name;
  final int start;
  final int length;
  final bool littleEndian;
  final bool signed;
  final bool isFloat;
  final double scale;
  final double offset;
  final double? minimum;
  final double? maximum;
  final String unit;
  final String comment;
  final Map<String, String> choices;
  final Set<String> invalidValues;
  final String? multiplexer;
  final List<int>? multiplexerIds;

  DbcSignal.fromJson(Map<String, dynamic> message, Map<String, dynamic> signal)
    : messageId = message['id'] as int,
      extended = message['extended'] as bool,
      messageName = message['name'] as String,
      messageLength = message['length'] as int,
      name = signal['name'] as String,
      start = signal['start'] as int,
      length = signal['length'] as int,
      littleEndian = signal['littleEndian'] as bool,
      signed = signal['signed'] as bool,
      isFloat = signal['float'] as bool,
      scale = (signal['scale'] as num).toDouble(),
      offset = (signal['offset'] as num).toDouble(),
      minimum = (signal['minimum'] as num?)?.toDouble(),
      maximum = (signal['maximum'] as num?)?.toDouble(),
      unit = unidadeLegivel(signal['unit'] as String),
      comment = signal['comment'] as String,
      choices = Map<String, String>.from(signal['choices'] as Map),
      invalidValues = Set<String>.from(signal['invalidValues'] as List),
      multiplexer = signal['multiplexer'] as String?,
      multiplexerIds = (signal['multiplexerIds'] as List?)?.cast<int>();

  String get key => '$messageId:${extended ? 1 : 0}:$name';
  String get hexId => '0x${messageId.toRadixString(16).toUpperCase()}';
  // Current hardware uses Classical CAN. Large diagnostic bit blobs are not
  // interpreted as approximate double values, especially on the Web target.
  bool get supported =>
      !isFloat && length > 0 && length <= 53 && messageLength <= 8;
  String get unsupportedReason => messageLength > 8
      ? 'Exige transporte CAN FD'
      : isFloat
      ? 'Ponto flutuante DBC não suportado'
      : 'Campo bruto acima de 53 bits';

  BigInt? rawValue(List<int> data) {
    if (!supported || data.length < messageLength) return null;
    var raw = BigInt.zero;
    var bit = start;
    for (var index = 0; index < length; index++) {
      final position = littleEndian ? start + index : bit;
      if (position < 0 || position >= data.length * 8) return null;
      final value = (data[position ~/ 8] >> (position % 8)) & 1;
      if (littleEndian) {
        raw |= BigInt.from(value) << index;
      } else {
        raw = (raw << 1) | BigInt.from(value);
        bit = bit % 8 == 0 ? bit + 15 : bit - 1;
      }
    }
    if (signed && (raw & (BigInt.one << (length - 1))) != BigInt.zero) {
      raw -= BigInt.one << length;
    }
    return raw;
  }
}

class DbcValue {
  final double? value;
  final String? label;
  const DbcValue(this.value, {this.label});
}

class DbcCatalog {
  final String source;
  final String sha256;
  final Map<String, DbcSignal> signals;
  final Map<String, Map<String, DbcSignal>> _messages;

  DbcCatalog._(this.source, this.sha256, this.signals, this._messages);

  factory DbcCatalog.fromJson(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    if (json['version'] != 1) {
      throw const FormatException('Versão do catálogo DBC incompatível.');
    }
    final signals = <String, DbcSignal>{};
    final messages = <String, Map<String, DbcSignal>>{};
    for (final entry in json['messages'] as List) {
      final message = entry as Map<String, dynamic>;
      final messageSignals = <String, DbcSignal>{};
      for (final entry in message['signals'] as List) {
        final signal = DbcSignal.fromJson(
          message,
          entry as Map<String, dynamic>,
        );
        signals[signal.key] = signal;
        messageSignals[signal.name] = signal;
      }
      messages['${message['id']}:${message['extended'] == true ? 1 : 0}'] =
          messageSignals;
    }
    return DbcCatalog._(
      json['source'] as String,
      json['sha256'] as String,
      Map.unmodifiable(signals),
      messages,
    );
  }

  Map<String, DbcValue> decode(FrameCan frame, Set<String> selected) {
    if (frame.remoteRequest) return const {};
    final message = _messages['${frame.canId}:${frame.extended ? 1 : 0}'];
    if (message == null ||
        frame.dataHex.length != frame.dlc * 2 ||
        !RegExp(r'^[0-9a-fA-F]*$').hasMatch(frame.dataHex)) {
      return const {};
    }
    final data = [
      for (var i = 0; i < frame.dataHex.length; i += 2)
        int.parse(frame.dataHex.substring(i, i + 2), radix: 16),
    ];
    final rawCache = <String, BigInt?>{};
    BigInt? raw(DbcSignal signal) =>
        rawCache.putIfAbsent(signal.name, () => signal.rawValue(data));
    bool active(DbcSignal signal, Set<String> path) {
      if (!path.add(signal.name)) return false;
      if (signal.multiplexer == null) return true;
      final parent = message[signal.multiplexer];
      if (parent == null || !active(parent, path)) return false;
      final value = raw(parent);
      return value != null &&
          (signal.multiplexerIds?.contains(value.toInt()) ?? false);
    }

    final result = <String, DbcValue>{};
    for (final signal in message.values) {
      if (!selected.contains(signal.key) || !signal.supported) continue;
      final value = raw(signal);
      if (!active(signal, {})) continue;
      if (value == null) {
        result[signal.key] = const DbcValue(null);
        continue;
      }
      // Known cross-signal validity from the supplied wheel-speed message.
      final unavailableWheelSpeed =
          signal.messageId == 0x38D &&
          signal.name == 'VITESSE_VEHICULE_ROUES' &&
          ((data[6] >> 2) & 3) != 1;
      final physical = value.toDouble() * signal.scale + signal.offset;
      final invalid =
          signal.invalidValues.contains('$value') ||
          unavailableWheelSpeed ||
          !physical.isFinite ||
          (signal.minimum != null && physical < signal.minimum! - 1e-8) ||
          (signal.maximum != null && physical > signal.maximum! + 1e-8);
      result[signal.key] = DbcValue(
        invalid ? null : physical,
        label: signal.choices['$value'],
      );
    }
    return result;
  }
}

/*
Unidades do DBC escritas do jeito que aparecem no app. O arquivo mistura
inglês, francês e grafias diferentes ("Degree C", "Degré", "Km/h"), e "NA"
ou "-" significam que o sinal não tem unidade.
*/
const _unidades = {
  'NA': '',
  '-': '',
  'Degree C': '°C',
  'DEGREE C': '°C',
  'Degré': '°',
  'Degree/s': '°/s',
  'Degré/s': '°/s',
  'Km': 'km',
  'Km/h': 'km/h',
  'rpm': 'RPM',
  'KPa': 'kPa',
  'm/s2': 'm/s²',
  'W/m2': 'W/m²',
  'Ohm': 'Ω',
  'ohm': 'Ω',
  'mOhm': 'mΩ',
  'Hrs': 'h',
  'mins': 'min',
  'secs': 's',
  'day': 'dia',
  'Day': 'dia',
  'Month': 'mês',
};

String unidadeLegivel(String unidade) => _unidades[unidade.trim()] ?? unidade;
