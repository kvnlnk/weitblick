import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

void main() {
  registerWeitblickFontLicenses();
  runApp(const GalleryApp());
}

/// Shows every shared widget of `weitblick_ui` in the light and the dark theme side by side.
///
/// The sample texts are German like the real app; in the apps they come from ARB files.
class GalleryApp extends StatelessWidget {
  /// Creates the gallery.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weitblick UI',
      debugShowCheckedModeBanner: false,
      theme: weitblickTheme(Brightness.light),
      darkTheme: weitblickTheme(Brightness.dark),
      home: const Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            child: Wrap(
              children: [
                ThemedGallery(brightness: Brightness.light),
                ThemedGallery(brightness: Brightness.dark),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// All widgets in one theme.
class ThemedGallery extends StatefulWidget {
  /// Creates the gallery for [brightness].
  const new({required this.brightness, super.key});

  /// Which theme to show.
  final Brightness brightness;

  @override
  State<ThemedGallery> createState() => _ThemedGalleryState();
}

class _ThemedGalleryState extends State<ThemedGallery> {
  double _progress = 0.62;
  bool _paired = false;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: weitblickTheme(widget.brightness),
      child: Builder(
        builder: (context) {
          final c = context.weitblickColors;
          final text = Theme.of(context).textTheme;
          return ColoredBox(
            color: c.surface,
            child: SizedBox(
              width: 420,
              child: Padding(
                padding: const EdgeInsets.all(WeitblickSpacing.space6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: WeitblickSpacing.space4,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('Weitblick', style: text.headlineLarge)),
                        const WeitblickChip(label: 'Fokus'),
                      ],
                    ),
                    Center(
                      child: ProgressRing(
                        value: _progress,
                        size: 200,
                        strokeWidth: 14,
                        semanticsLabel: 'Zeit bis zur nächsten Pause',
                        child: Text(
                          '07:36',
                          style: WeitblickTextStyles.timerSm.copyWith(color: c.ink),
                        ),
                      ),
                    ),
                    Slider(
                      value: _progress,
                      onChanged: (v) => setState(() => _progress = v),
                      semanticFormatterCallback: (v) => '${(v * 100).round()} %',
                    ),
                    BreakProgressBar(value: _progress, remaining: '0:14'),
                    if (_paired)
                      const DeviceCard.paired(
                        title: 'Mit deinem PC verbunden',
                        subtitle: 'Bildschirmzeit von PC und Handy zusammen',
                        connectedSemanticsLabel: 'Verbunden',
                      )
                    else
                      DeviceCard.notPaired(
                        title: 'Zählt auf diesem Handy',
                        subtitle: 'Optional: PC koppeln für gemeinsame Zeit',
                        pairLabel: 'Koppeln',
                        onPair: () => setState(() => _paired = true),
                      ),
                    const Row(
                      spacing: WeitblickSpacing.space3,
                      children: [
                        Expanded(
                          child: StatTile(value: '14', label: 'Pausen'),
                        ),
                        Expanded(
                          child: StatTile(value: '2', label: 'übersprungen'),
                        ),
                        Expanded(
                          child: StatTile(value: '4:52', label: 'Std. Schirm'),
                        ),
                      ],
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(WeitblickSpacing.space4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: WeitblickSpacing.space3,
                          children: [
                            Text('Pausen, letzte 7 Tage', style: text.titleMedium),
                            const WeekBars(
                              values: [9, 12, 0, 14, 7, 11, 5],
                              dayLabels: ['Mi', 'Do', 'Fr', 'Sa', 'So', 'Mo', 'Di'],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Wrap(
                      spacing: WeitblickSpacing.space2,
                      children: [
                        WeitblickChip(label: 'Fokus'),
                        WeitblickChip(label: 'Pausiert', tone: WeitblickChipTone.neutral),
                        WeitblickChip(label: 'Weitblick', tone: WeitblickChipTone.breakTime),
                      ],
                    ),
                    FilledButton(onPressed: () {}, child: const Text('Pause jetzt starten')),
                    OutlinedButton(
                      onPressed: () => setState(() => _paired = false),
                      child: const Text('Für 1 Stunde pausieren'),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(onPressed: () {}, child: const Text('Überspringen')),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
