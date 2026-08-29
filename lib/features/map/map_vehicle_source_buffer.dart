import 'dart:async';

import 'package:cargo_mobile/data/data.dart';

typedef MapVehicleSourceWriter = Future<void> Function(List<Vehicle> vehicles);

/// Buffers the latest vehicle snapshot until the native Mapbox source exists.
///
/// Style loading and repository loading race on a cold launch. This small
/// coordinator guarantees that whichever completes first, the newest snapshot
/// is eventually written after [attach]. Updates received while a write is in
/// flight are coalesced and written immediately afterwards.
class MapVehicleSourceBuffer {
  List<Vehicle> _latest = const <Vehicle>[];
  MapVehicleSourceWriter? _writer;
  int _revision = 0;
  int _writtenRevision = -1;
  Future<void>? _draining;

  List<Vehicle> get latest => _latest;

  void stage(Iterable<Vehicle> vehicles) {
    _latest = List<Vehicle>.unmodifiable(vehicles);
    _revision += 1;
    if (_writer != null) _scheduleDrain().ignore();
  }

  Future<void> attach(MapVehicleSourceWriter writer) {
    _writer = writer;
    _writtenRevision = -1;
    return _scheduleDrain();
  }

  void detach() {
    _writer = null;
    _writtenRevision = -1;
  }

  Future<void> _scheduleDrain() {
    final active = _draining;
    if (active != null) return active;

    final operation = _drain();
    _draining = operation;
    return operation.whenComplete(() {
      if (identical(_draining, operation)) _draining = null;
      if (_writer != null && _writtenRevision < _revision) {
        _scheduleDrain().ignore();
      }
    });
  }

  Future<void> _drain() async {
    while (true) {
      final writer = _writer;
      if (writer == null) return;
      if (_writtenRevision >= _revision) return;
      final snapshot = _latest;
      final snapshotRevision = _revision;
      await writer(snapshot);
      if (!identical(writer, _writer)) continue;
      _writtenRevision = snapshotRevision;
    }
  }
}
