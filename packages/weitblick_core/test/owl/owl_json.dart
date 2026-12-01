import 'dart:io';

/// The animations JSON from `design/mascot/`, the single source of truth.
String readOwlAnimationsJson() =>
    File('../../design/mascot/weitblick-owl-animations.json').readAsStringSync();
