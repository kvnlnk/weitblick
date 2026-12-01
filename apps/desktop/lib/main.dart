import 'package:material_ui/material_ui.dart';

void main() => runApp(const WeitblickDesktopApp());

/// Placeholder root widget until T07 builds the tray app.
class WeitblickDesktopApp extends StatelessWidget {
  /// Creates the app.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Weitblick',
      home: Scaffold(body: Center(child: Text('Weitblick'))),
    );
  }
}
