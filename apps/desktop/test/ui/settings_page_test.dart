import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';

void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  /// Pumps the page in a tall view (everything visible) and returns the saves.
  Future<List<WeitblickSettings>> pumpSettings(
    WidgetTester tester, [
    WeitblickSettings settings = const WeitblickSettings(),
  ]) async {
    useView(tester, const Size(560, 1800));
    final saved = <WeitblickSettings>[];
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 560,
          height: 1800,
          child: StatefulBuilder(
            builder: (context, setState) => SettingsPage(
              settings: saved.lastOrNull ?? settings,
              onChanged: (s) => setState(() => saved.add(s)),
              version: '0.1.0',
              diagnostics: const ActivityDiagnostics(
                idleBackend: 'GNOME Mutter',
                lockBackend: null,
              ),
              owlAssets: owl,
            ),
          ),
        ),
      ),
    );
    return saved;
  }

  testWidgets('shows every section and field of D4', (tester) async {
    await pumpSettings(tester);

    for (final text in [
      'Rhythmus',
      'Arbeitsintervall',
      '20 Min.',
      'Pausenlänge',
      '20 Sek.',
      'Leerlauf zählt als Pause ab',
      '5 Min.',
      'Ruhezeiten',
      'Ruhezeiten nutzen',
      'Verhalten',
      'Mit dem System starten',
      'Erinnerung bei Vollbild-Apps verschieben',
      'Ton bei der Erinnerung',
      'Darstellung',
      'System',
      'Hell',
      'Dunkel',
      'Handy koppeln (optional)',
      'Koppeln',
      'kommt bald',
      'Über Weitblick',
      'Version 0.1.0',
      'Eulen sind weitsichtig. Darum ist sie unser Maskottchen.',
      'Leerlauf-Erkennung: GNOME Mutter',
      'Sperr-Erkennung: nicht verfügbar',
      'Lizenzen anzeigen',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.byType(Slider), findsNWidgets(3));
  });

  testWidgets('pairing is visible but not available yet', (tester) async {
    await pumpSettings(tester);
    final button = tester.widget<OutlinedButton>(
      find.ancestor(of: find.text('Koppeln'), matching: find.byType(OutlinedButton)),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('switches save at once', (tester) async {
    final saved = await pumpSettings(tester);

    await tester.tap(find.text('Mit dem System starten'));
    await tester.pump();
    expect(saved.last.launchAtStartup, isFalse);

    await tester.tap(find.text('Ton bei der Erinnerung'));
    await tester.pump();
    expect(saved.last.sound, isFalse);

    await tester.tap(find.text('Dunkel'));
    await tester.pump();
    expect(saved.last.theme, ThemePreference.dark);
  });

  testWidgets('the interval slider saves whole minutes when released', (tester) async {
    final saved = await pumpSettings(tester);
    final slider = find.byType(Slider).first;
    // Drag to the right end: 60 minutes.
    await tester.drag(slider, const Offset(600, 0));
    await tester.pump();
    expect(saved.single.interval, WeitblickSettings.intervalMax);
  });

  testWidgets('quiet hours: on with a sensible default, weekdays toggle', (tester) async {
    final saved = await pumpSettings(tester);
    expect(find.text('Von'), findsNothing);

    await tester.tap(find.text('Ruhezeiten nutzen'));
    await tester.pump();
    expect(saved.last.quietHours, [SettingsPage.defaultQuietHours]);
    expect(find.text('22:00'), findsOneWidget);
    expect(find.text('07:00'), findsOneWidget);

    await tester.tap(find.text('So'));
    await tester.pump();
    expect(saved.last.quietHours.single.weekdays, {1, 2, 3, 4, 5, 6});
  });

  testWidgets('weekday chips are at least 44 px high', (tester) async {
    await pumpSettings(
      tester,
      const WeitblickSettings(quietHours: [SettingsPage.defaultQuietHours]),
    );
    expect(tester.getSize(find.byType(FilterChip).first).height, greaterThanOrEqualTo(44));
  });
}
