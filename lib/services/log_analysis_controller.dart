import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../models/dbc_catalog.dart';
import '../models/imported_log.dart';
import 'log_file_parser.dart';

class SignalPoint {
  final double seconds;
  final double? value;
  const SignalPoint(this.seconds, this.value);
}

/// Retains first/min/max/last and an invalid marker per time bin.
class _EnvelopeBucket {
  SignalPoint? _first, _last, _min, _max, _invalid;
  void add(SignalPoint point) {
    if (_first == null || point.seconds < _first!.seconds) _first = point;
    if (_last == null || point.seconds > _last!.seconds) _last = point;
    if (point.value == null) {
      _invalid ??= point;
    } else {
      if (_min?.value == null || point.value! < _min!.value!) _min = point;
      if (_max?.value == null || point.value! > _max!.value!) _max = point;
    }
  }

  List<SignalPoint> get points => <SignalPoint>{
    if (_first != null) _first!,
    if (_min != null) _min!,
    if (_max != null) _max!,
    if (_last != null) _last!,
    if (_invalid != null) _invalid!,
  }.toList()..sort((a, b) => a.seconds.compareTo(b.seconds));
}

class _Envelope {
  final double start;
  final double span;
  final Map<int, _EnvelopeBucket> _bins = {};
  final List<SignalPoint> points = [];
  _Envelope(this.start, this.span);
  void add(SignalPoint point) {
    final bin = (((point.seconds - start) / span * 1500).floor()).clamp(
      0,
      1499,
    );
    _bins.putIfAbsent(bin, () => _EnvelopeBucket()).add(point);
  }

  void flush() {
    points.addAll(_bins.values.expand((bucket) => bucket.points));
  }
}

class LogAnalysisController extends ChangeNotifier {
  ImportedLog? log;
  bool useFile = false;
  bool loading = false;
  double progress = 0;
  String stage = '';
  String? error;
  int? channel;
  Map<String, List<SignalPoint>> traces = {};
  Map<String, DbcValue> cursorValues = {};
  double? cursorSeconds;
  ({double start, double end, double cursor})? savedView;
  bool building = false;
  bool _cancelled = false;
  bool _disposed = false;
  int _generation = 0;
  int _cursorGeneration = 0;
  DateTime _lastNotify = DateTime.fromMillisecondsSinceEpoch(0);

  void _emit({bool force = false}) {
    if (_disposed) return;
    final now = DateTime.now();
    if (force || now.difference(_lastNotify).inMilliseconds >= 50) {
      _lastNotify = now;
      notifyListeners();
    }
  }

  void cancel() {
    _cancelled = true;
  }

  void setSource(bool file) {
    useFile = file && log != null;
    _emit(force: true);
  }

  void setChannel(int value) {
    _cursorGeneration++;
    channel = value;
    traces = {};
    cursorValues = {};
    cursorSeconds = null;
    building = false;
    _generation++;
    _emit(force: true);
  }

  void closeFile() {
    _generation++;
    _cursorGeneration++;
    log = null;
    traces = {};
    cursorValues = {};
    useFile = false;
    cursorSeconds = null;
    building = false;
    savedView = null;
    _emit(force: true);
  }

  Future<bool> pickAndOpen() async {
    if (loading) return false;
    loading = true;
    _cancelled = false;
    error = null;
    progress = 0;
    stage = 'Escolha um arquivo ASC ou BLF';
    _emit(force: true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['asc', 'asci', 'ascii', 'blf', 'txt'],
        dialogTitle: 'Abrir log CAN',
      );
      if (file == null || _cancelled || _disposed) return false;
      final size = await file.length();
      if (size != null && size > LogFileParser.maxFileBytes) {
        throw const FormatException(
          'Arquivo maior que 150 MB. Divida o log em trechos menores.',
        );
      }
      stage = 'Lendo ${file.name}';
      _emit(force: true);
      final buffer = BytesBuilder(copy: false);
      var received = 0;
      await for (final chunk in file.readAsByteStream()) {
        if (_cancelled || _disposed) throw LogImportCancelled();
        received += chunk.length;
        if (received > LogFileParser.maxFileBytes) {
          throw const FormatException('Arquivo maior que 150 MB.');
        }
        buffer.add(chunk);
        progress = size == null || size == 0 ? 0 : received / size * 0.15;
        _emit();
      }
      return await _parse(buffer.takeBytes(), file.name);
    } on LogImportCancelled {
      return false;
    } on FormatException catch (failure) {
      error = failure.message;
      return false;
    } catch (_) {
      error =
          'Não foi possível abrir o arquivo. Verifique o acesso e tente novamente.';
      return false;
    } finally {
      loading = false;
      stage = _cancelled ? 'Abertura cancelada' : '';
      _emit(force: true);
    }
  }

  Future<bool> openBytes(Uint8List bytes, String name) async {
    if (loading) return false;
    loading = true;
    _cancelled = false;
    error = null;
    progress = 0;
    _emit(force: true);
    try {
      return await _parse(bytes, name);
    } on LogImportCancelled {
      return false;
    } on FormatException catch (failure) {
      error = failure.message;
      return false;
    } catch (_) {
      error = 'O arquivo não pôde ser interpretado.';
      return false;
    } finally {
      loading = false;
      _emit(force: true);
    }
  }

  Future<bool> _parse(Uint8List bytes, String name) async {
    stage = 'Indexando frames de $name';
    _emit(force: true);
    final result = await LogFileParser(
      cancelled: () => _cancelled || _disposed,
      onProgress: (value) {
        progress = 0.15 + value * 0.85;
        _emit();
      },
    ).parse(bytes, name);
    if (_cancelled || _disposed) return false;
    return _accept(result);
  }

  bool _accept(ImportedLog result) {
    _cursorGeneration++;
    cursorSeconds = null;
    savedView = null;
    building = false;
    log = result;
    final channels = result.channelCounts.keys.toList()..sort();
    channel = channels.first;
    useFile = true;
    traces = {};
    cursorValues = {};
    _generation++;
    _emit(force: true);
    return true;
  }

  Future<void> buildTraces(
    DbcCatalog catalog,
    Set<String> keys,
    double start,
    double end,
  ) async {
    final dataset = log;
    final selectedChannel = channel;
    final generation = ++_generation;
    if (dataset == null || end <= start) return;
    building = true;
    _emit(force: true);
    final ids = {
      for (final key in keys)
        if (catalog.signals[key] != null) catalog.signals[key]!.messageId,
    };
    final envelopes = {
      for (final key in keys) key: _Envelope(start, end - start),
    };
    final before = <String, SignalPoint>{};
    final after = <String, SignalPoint>{};
    var index = dataset.ordered
        ? _lowerBound(dataset, (start - 5).clamp(0, double.infinity))
        : 0;
    for (; index < dataset.count; index++) {
      final time = dataset.timeAt(index);
      if (dataset.ordered && time > end + 5) break;
      if (time >= start - 5 &&
          time <= end + 5 &&
          dataset.channelAt(index) == selectedChannel &&
          dataset.flagsAt(index) & 14 == 0 &&
          ids.contains(dataset.idAt(index))) {
        final frame = dataset.frameAt(index);
        final values = catalog.decode(frame, keys);
        for (final value in values.entries) {
          final point = SignalPoint(time, value.value.value);
          if (time < start) {
            if (!before.containsKey(value.key) ||
                time > before[value.key]!.seconds) {
              before[value.key] = point;
            }
          } else if (time > end) {
            if (!after.containsKey(value.key) ||
                time < after[value.key]!.seconds) {
              after[value.key] = point;
            }
          } else {
            envelopes[value.key]?.add(point);
          }
        }
        if (dataset.ordered && after.length == keys.length) break;
      }
      if (index % 8192 == 0) {
        await Future<void>.delayed(Duration.zero);
        if (_disposed || generation != _generation) return;
      }
    }
    for (final entry in envelopes.entries) {
      if (before[entry.key] != null) entry.value.add(before[entry.key]!);
      if (after[entry.key] != null) entry.value.add(after[entry.key]!);
      entry.value.flush();
    }
    if (generation != _generation || _disposed) return;
    traces = {
      for (final item in envelopes.entries)
        item.key: item.value.points
          ..sort((a, b) => a.seconds.compareTo(b.seconds)),
    };
    building = false;
    _emit(force: true);
  }

  int _lowerBound(ImportedLog data, double time) {
    var lo = 0;
    var hi = data.count;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (data.timeAt(mid) < time) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  Future<void> inspectCursor(
    DbcCatalog catalog,
    Set<String> keys,
    double time,
  ) async {
    final dataset = log;
    final generation = ++_cursorGeneration;
    if (dataset == null) return;
    cursorSeconds = null;
    final values = <String, DbcValue>{};
    final timestamps = <String, double>{};
    final ids = {
      for (final key in keys)
        if (catalog.signals[key] != null) catalog.signals[key]!.messageId,
    };
    var index = dataset.ordered
        ? (_lowerBound(dataset, time + 0.0000001) - 1)
        : dataset.count - 1;
    for (; index >= 0; index--) {
      final at = dataset.timeAt(index);
      if (dataset.ordered && at < time - 5) break;
      if (at <= time &&
          at >= time - 5 &&
          dataset.channelAt(index) == channel &&
          dataset.flagsAt(index) & 14 == 0 &&
          ids.contains(dataset.idAt(index))) {
        final decoded = catalog.decode(dataset.frameAt(index), keys);
        for (final entry in decoded.entries) {
          if (!timestamps.containsKey(entry.key) ||
              at > timestamps[entry.key]!) {
            values[entry.key] = entry.value;
            timestamps[entry.key] = at;
          }
        }
        if (dataset.ordered && values.length == keys.length) break;
      }
      if (index % 8192 == 0) {
        await Future<void>.delayed(Duration.zero);
        if (_disposed || generation != _cursorGeneration) return;
      }
    }
    if (!_disposed && generation == _cursorGeneration) {
      cursorValues = values;
      cursorSeconds = time;
      _emit(force: true);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelled = true;
    _generation++;
    _cursorGeneration++;
    super.dispose();
  }
}
