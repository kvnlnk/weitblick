import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

/// Kind of pairing event (phase 2).
enum SyncEventType {
  /// Heartbeat with the current screen time, every 30 s.
  heartbeat,

  /// A break started.
  breakStarted,

  /// A break finished (with outcome).
  breakFinished,

  /// Daily summary.
  daySummary,
}

/// An event between paired devices (phase 2, T09).
///
/// The exact content of [payload] is defined in T09.
@immutable
final class SyncEvent {
  /// Creates an event.
  const new({
    required this.type,
    required this.deviceId,
    required this.at,
    this.payload = const {},
  });

  /// Kind of event.
  final SyncEventType type;

  /// Sending device.
  final String deviceId;

  /// Time at the sender.
  final DateTime at;

  /// JSON compatible event data.
  final Map<String, Object?> payload;

  @override
  bool operator ==(Object other) =>
      other is SyncEvent &&
      other.type == type &&
      other.deviceId == deviceId &&
      other.at == at &&
      const DeepCollectionEquality().equals(other.payload, payload);

  @override
  int get hashCode => Object.hash(type, deviceId, at, const DeepCollectionEquality().hash(payload));
}

/// Transport for pairing events. Phase 2; only the interface exists for now.
abstract interface class SyncTransport {
  /// Sends an event to the paired devices.
  Future<void> publish(SyncEvent e);

  /// Events received from the other devices.
  Stream<SyncEvent> get events;
}
