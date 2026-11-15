import 'frame_can.dart';

/// Vehicle-specific decoding boundary. Populate only from validated captures/DBC.
/// A raw CAN identifier alone does not establish its signal layout or bus.
abstract interface class VehicleNetworkProfile {
  String get name;
  bool get isValidated;
  Map<String, double> decode(FrameCan frame);
}

/// Wheel speed from SC_W2_MASTER_VEHICLE_MHEV_T3_v9.0.dbc, ABR_38D.
/// Only this signal is mapped; other networks/variants require their own profile.
class Sear2NetworkProfile implements VehicleNetworkProfile {
  const Sear2NetworkProfile();

  @override
  String get name => 'SEAR2';

  @override
  bool get isValidated => true;

  @override
  Map<String, double> decode(FrameCan frame) {
    if (frame.canId != 0x38D ||
        frame.extended ||
        frame.remoteRequest ||
        frame.dlc != 8 ||
        frame.dataHex.length != 16 ||
        !RegExp(r'^[0-9a-fA-F]{16}$').hasMatch(frame.dataHex)) {
      return const {};
    }
    final raw = int.parse(frame.dataHex.substring(0, 4), radix: 16);
    // VVH_INDISP: 51|2@0+, 1 = speed information available.
    final availability =
        (int.parse(frame.dataHex.substring(12, 14), radix: 16) >> 2) & 3;
    return {
      'speedKmh': raw == 0xFFFF || availability != 1 ? double.nan : raw * 0.01,
    };
  }
}

/// Adapter for mappings verified against the exact vehicle and physical bus.
/// Decoders return telemetry keys (speedKmh, rpm, etc.) in engineering units.
class MappedVehicleNetworkProfile implements VehicleNetworkProfile {
  @override
  final String name;
  @override
  final bool isValidated;
  final Map<int, Map<String, double> Function(FrameCan)> _decoders;

  MappedVehicleNetworkProfile({
    required this.name,
    required this.isValidated,
    required Map<int, Map<String, double> Function(FrameCan)> decoders,
  }) : _decoders = Map.unmodifiable(decoders);

  @override
  Map<String, double> decode(FrameCan frame) {
    if (!isValidated || frame.remoteRequest) return const {};
    try {
      return _decoders[frame.canId]?.call(frame) ?? const {};
    } on FormatException {
      return const {};
    } on RangeError {
      return const {};
    }
  }
}
