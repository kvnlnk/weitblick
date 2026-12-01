import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_desktop/main.dart';

void main() {
  testWidgets('app starts and shows its name', (tester) async {
    await tester.pumpWidget(const WeitblickDesktopApp());
    expect(find.text('Weitblick'), findsOneWidget);
  });
}
