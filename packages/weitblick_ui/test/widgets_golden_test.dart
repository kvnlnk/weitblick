import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import 'helpers.dart';

void main() {
  goldens(
    'progress_ring',
    () => const Row(
      spacing: WeitblickSpacing.space4,
      children: [
        ProgressRing(value: 0.62, child: Text('07:36', style: WeitblickTextStyles.timerSm)),
        ProgressRing(value: 0, size: 64, strokeWidth: 6),
        ProgressRing(value: 1, size: 64, strokeWidth: 6),
      ],
    ),
  );

  goldens(
    'break_progress_bar',
    () => const SizedBox(
      width: 320,
      child: Column(
        spacing: WeitblickSpacing.space4,
        children: [
          BreakProgressBar(value: 0.3, remaining: '0:14'),
          BreakProgressBar(value: 0.75),
        ],
      ),
    ),
    size: const Size(360, 100),
  );

  goldens(
    'stat_tile',
    () => const Row(
      spacing: WeitblickSpacing.space3,
      children: [
        StatTile(value: '14', label: 'Pausen heute'),
        StatTile(value: '4:52', unit: 'Std.', label: 'Bildschirmzeit'),
      ],
    ),
    size: const Size(360, 110),
  );

  goldens(
    'weitblick_chip',
    () => const Row(
      spacing: WeitblickSpacing.space2,
      children: [
        WeitblickChip(label: 'Fokus'),
        WeitblickChip(label: 'Pausiert', tone: WeitblickChipTone.neutral),
        WeitblickChip(label: 'Weitblick', tone: WeitblickChipTone.breakTime),
      ],
    ),
    size: const Size(360, 64),
  );

  goldens(
    'device_card',
    () => SizedBox(
      width: 358,
      child: Column(
        spacing: WeitblickSpacing.space3,
        children: [
          DeviceCard.notPaired(
            title: 'Zählt auf diesem Handy',
            subtitle: 'Optional: PC koppeln für gemeinsame Zeit',
            pairLabel: 'Koppeln',
            onPair: () {},
          ),
          const DeviceCard.paired(
            title: 'Mit deinem PC verbunden',
            subtitle: 'Bildschirmzeit von PC und Handy zusammen',
            connectedSemanticsLabel: 'Verbunden',
          ),
        ],
      ),
    ),
    size: const Size(390, 240),
  );

  goldens(
    'week_bars',
    () => const SizedBox(
      width: 320,
      child: WeekBars(
        values: [9, 12, 0, 14, 7, 11, 5],
        dayLabels: ['Mi', 'Do', 'Fr', 'Sa', 'So', 'Mo', 'Di'],
      ),
    ),
  );

  goldens(
    'buttons',
    () => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WeitblickSpacing.space3,
      children: [
        FilledButton(onPressed: () {}, child: const Text('Pause jetzt starten')),
        OutlinedButton(onPressed: () {}, child: const Text('Für 1 Stunde pausieren')),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(onPressed: () {}, child: const Text('Überspringen')),
        ),
      ],
    ),
    size: const Size(360, 200),
  );

  goldens(
    'typography',
    () => const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weitblick', style: WeitblickTextStyles.title),
        Text('Zeit für Weitblick', style: WeitblickTextStyles.heading),
        Text('Schau 20 Sekunden in die Ferne.', style: WeitblickTextStyles.body),
        Text('um 14:20 Uhr', style: WeitblickTextStyles.bodySm),
        Text('PAUSEN HEUTE', style: WeitblickTextStyles.label),
        Text('07:36', style: WeitblickTextStyles.timerSm),
      ],
    ),
    size: const Size(360, 200),
  );
}
