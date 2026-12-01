import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Loads the real owl assets once, outside the fake-async zone of widget tests.
Future<OwlAssets> loadOwlAssetsForTest() {
  TestWidgetsFlutterBinding.ensureInitialized();
  return OwlAssets.load();
}

/// Wraps [child] in a 1x view with optional reduced motion.
Widget owlHost(Widget child, {bool disableAnimations = false}) => MediaQuery(
  data: MediaQueryData(devicePixelRatio: 1, disableAnimations: disableAnimations),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: RepaintBoundary(child: child)),
  ),
);

/// Sets the test view to 1x so goldens are one image pixel per logical pixel.
void useOneXView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(200, 200);
  addTearDown(tester.view.reset);
}
