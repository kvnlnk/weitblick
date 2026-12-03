import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_desktop/src/ui/fit_content.dart';

void main() {
  Future<List<Size>> pump(WidgetTester tester, {required double windowHeight}) async {
    tester.view
      ..physicalSize = Size(200, windowHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sizes = <Size>[];
    final taps = <String>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: FitContent(
          alignment: Alignment.topRight,
          onSize: sizes.add,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 160, height: 400),
              GestureDetector(
                onTap: () => taps.add('bottom'),
                child: const SizedBox(key: Key('bottom'), width: 160, height: 44),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    return sizes;
  }

  testWidgets('reports the natural content size', (tester) async {
    final sizes = await pump(tester, windowHeight: 600);
    expect(sizes, [const Size(160, 444)]);
  });

  testWidgets('a window shorter than the content scrolls, so the bottom stays reachable', (
    tester,
  ) async {
    final sizes = await pump(tester, windowHeight: 200);
    expect(tester.takeException(), isNull);
    expect(sizes, [const Size(160, 444)], reason: 'the natural size, not the window size');

    await tester.dragUntilVisible(
      find.byKey(const Key('bottom')),
      find.byType(Scrollable),
      const Offset(0, -100),
    );
    expect(tester.getRect(find.byKey(const Key('bottom'))).bottom, lessThanOrEqualTo(200));
  });
}
