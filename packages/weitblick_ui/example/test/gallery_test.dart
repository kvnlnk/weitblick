import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';
import 'package:weitblick_ui_example/main.dart';

void main() {
  testWidgets('gallery shows every widget in both themes', (tester) async {
    tester.view
      ..physicalSize = const Size(900, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GalleryApp());

    expect(find.byType(ThemedGallery), findsNWidgets(2));
    for (final type in [ProgressRing, BreakProgressBar, DeviceCard, StatTile, WeekBars]) {
      expect(find.byType(type), findsAtLeastNWidgets(2), reason: '$type');
    }

    await tester.tap(find.text('Koppeln').first);
    await tester.pump();
    expect(find.text('Mit deinem PC verbunden'), findsOneWidget);
  });
}
