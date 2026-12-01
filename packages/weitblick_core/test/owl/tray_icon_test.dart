import 'package:test/test.dart';
import 'package:weitblick_core/weitblick_core.dart';

void main() {
  test('maps progress to 8 ring steps', () {
    expect(trayRingSteps, 8);
    expect(trayRingStep(0), 0);
    expect(trayRingStep(0.124), 0);
    expect(trayRingStep(0.125), 1);
    expect(trayRingStep(0.5), 4);
    expect(trayRingStep(0.874), 6);
    expect(trayRingStep(0.875), 7);
    expect(trayRingStep(0.999), 7);
  });

  test('clamps out-of-range progress', () {
    expect(trayRingStep(-1), 0);
    expect(trayRingStep(1), 7);
    expect(trayRingStep(3), 7);
    expect(trayRingStep(double.nan), 0);
    expect(trayRingStep(double.infinity), 7);
    expect(trayRingStep(1e308), 7);
  });
}
