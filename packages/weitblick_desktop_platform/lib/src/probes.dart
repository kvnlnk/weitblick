/// Measures how long the user has not touched keyboard or mouse.
abstract interface class IdleProbe {
  /// Short backend name for diagnostics, e.g. `gnome-mutter`.
  String get name;

  /// Current idle time, or `null` if this backend is not available.
  Future<Duration?> idleTime();
}

/// Tells whether the session is locked.
abstract interface class LockProbe {
  /// Short backend name for diagnostics, e.g. `logind`.
  String get name;

  /// Whether the screen is locked, or `null` if this backend is not available.
  Future<bool?> isLocked();
}

/// Tells whether the user is in a fullscreen app.
abstract interface class FullscreenProbe {
  /// Short backend name for diagnostics, e.g. `x11`.
  String get name;

  /// Whether the focused window is in fullscreen, or `null` if this backend
  /// is not available or cannot tell.
  Future<bool?> isFullscreen();
}
