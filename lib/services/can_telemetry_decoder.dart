import '../models/esp32_telemetry.dart';
import '../models/frame_can.dart';
import '../models/vehicle_network_profile.dart';

/// Aggregates signals from different CAN frames without mixing stale readings.
class CanTelemetryDecoder {
  final VehicleNetworkProfile profile;
  final Duration maxSignalAge;
  final Map<String, ({double value, DateTime at})> _signals = {};
  static const _required = [
    'speedKmh',
    'rpm',
    'odometerKm',
    'coolantTempC',
    'batteryVoltage',
  ];

  CanTelemetryDecoder(
    this.profile, {
    this.maxSignalAge = const Duration(seconds: 5),
  });

  Esp32Telemetry? add(FrameCan frame) {
    if (!profile.isValidated || frame.remoteRequest) return null;
    final values = profile.decode(frame);
    if (values.isEmpty) return null;
    for (final entry in values.entries) {
      if (_required.contains(entry.key)) {
        if (entry.value.isFinite) {
          _signals[entry.key] = (value: entry.value, at: frame.capturedAt);
        } else {
          _signals.remove(entry.key);
        }
      }
    }
    return snapshot(frame.capturedAt);
  }

  Esp32Telemetry snapshot(DateTime at) => Esp32Telemetry.partial({
    for (final entry in _signals.entries)
      if (!at.difference(entry.value.at).isNegative &&
          at.difference(entry.value.at) <= maxSignalAge)
        entry.key: entry.value.value,
  });

  void reset() => _signals.clear();
}
