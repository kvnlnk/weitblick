import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Wraps [child] in a themed app on `surface`.
Widget themed(Widget child, {Brightness brightness = Brightness.light}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: weitblickTheme(brightness),
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(WeitblickSpacing.space4),
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  ),
);

/// Golden tests of [child] in the light and the dark theme: `goldens/<name>_<theme>.png`.
void goldens(String name, Widget Function() child, {Size size = const Size(360, 160)}) {
  for (final brightness in Brightness.values) {
    testWidgets('$name golden, ${brightness.name}', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(themed(child(), brightness: brightness));
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/${name}_${brightness.name}.png'),
      );
    });
  }
}
