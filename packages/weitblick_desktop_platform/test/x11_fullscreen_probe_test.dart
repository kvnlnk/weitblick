import 'package:test/test.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';

// The answers of a real X server are checked by hand, see example/main.dart.
void main() {
  test('is unavailable without an X server', () async {
    final probe = X11FullscreenProbe(display: 'unix:/nonexistent/weitblick-test:0');
    expect(await probe.isFullscreen(), isNull);
    expect(await probe.isFullscreen(), isNull, reason: 'stays unavailable');
  });

  test('is unavailable after close()', () async {
    final probe = X11FullscreenProbe()..close();
    expect(await probe.isFullscreen(), isNull);
    probe.close();
  });

  test('is named after what it can see', () {
    expect(X11FullscreenProbe().name, 'x11');
    expect(X11FullscreenProbe(seesAllWindows: false).name, 'xwayland');
  });
}
