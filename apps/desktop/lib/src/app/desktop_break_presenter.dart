import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:weitblick_core/weitblick_core.dart';

/// What the break card (D3) shows.
@immutable
final class BreakCardState {
  /// Creates a card state.
  const new({
    required this.animation,
    required this.length,
    required this.remaining,
    this.done = false,
  });

  /// Owl animation picked for this break.
  final String animation;

  /// Length of the break.
  final Duration length;

  /// Remaining break time.
  final Duration remaining;

  /// The break is over ("Gut gemacht").
  final bool done;

  /// Progress of the break from 0 to 1.
  double get progress {
    if (done || length <= Duration.zero) return 1;
    final value = 1 - remaining.inMicroseconds / length.inMicroseconds;
    return value.clamp(0, 1).toDouble();
  }

  /// Copy with changed fields.
  BreakCardState copyWith({Duration? remaining, bool? done}) => BreakCardState(
    animation: animation,
    length: length,
    remaining: remaining ?? this.remaining,
    done: done ?? this.done,
  );

  @override
  bool operator ==(Object other) =>
      other is BreakCardState &&
      other.animation == animation &&
      other.length == length &&
      other.remaining == remaining &&
      other.done == done;

  @override
  int get hashCode => Object.hash(animation, length, remaining, done);

  @override
  String toString() => 'BreakCardState($animation, $remaining / $length, done: $done)';
}

/// The desktop [BreakPresenter]: holds the state of the break card.
///
/// It does not touch the window itself; the `DesktopController` watches
/// [card] and shows the window as a card (without taking the focus) while it
/// is not `null`. The card's buttons call [skip] and [snooze].
final class DesktopBreakPresenter implements BreakPresenter {
  final _actions = StreamController<BreakAction>.broadcast();

  /// The card to show, `null` when hidden.
  final ValueNotifier<BreakCardState?> card = ValueNotifier(null);

  @override
  Stream<BreakAction> get actions => _actions.stream;

  @override
  Future<void> showBreak({required String animation, required Duration length}) async {
    card.value = BreakCardState(animation: animation, length: length, remaining: length);
  }

  @override
  Future<void> updateRemaining(Duration remaining) async {
    final current = card.value;
    if (current == null || current.done) return;
    card.value = current.copyWith(remaining: remaining);
  }

  @override
  Future<void> showDone() async {
    final current = card.value;
    if (current == null) return;
    card.value = current.copyWith(remaining: Duration.zero, done: true);
  }

  @override
  Future<void> hide() async => card.value = null;

  /// The user skipped the break.
  void skip() => _send(BreakAction.skip);

  /// The user wants to be reminded in 5 minutes.
  void snooze() => _send(BreakAction.snooze);

  void _send(BreakAction action) {
    if (!_actions.isClosed) _actions.add(action);
  }

  /// Releases the stream and the notifier.
  Future<void> dispose() async {
    card.dispose();
    await _actions.close();
  }
}
