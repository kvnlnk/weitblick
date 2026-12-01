/// What the user chose in the break UI.
enum BreakAction {
  /// Start the break now (e.g. from the phone notification).
  startNow,

  /// Skip the break.
  skip,

  /// Remind again in 5 minutes.
  snooze,
}

/// Shows a break. Desktop: card in the bottom right corner. Phone: notification.
abstract interface class BreakPresenter {
  /// Shows the break with owl [animation] and break [length].
  Future<void> showBreak({required String animation, required Duration length});

  /// Updates the remaining time (once per second).
  Future<void> updateRemaining(Duration remaining);

  /// Shows the finished state ("Gut gemacht", animation "geschafft").
  Future<void> showDone();

  /// Hides the UI.
  Future<void> hide();

  /// User actions (broadcast).
  Stream<BreakAction> get actions;
}
