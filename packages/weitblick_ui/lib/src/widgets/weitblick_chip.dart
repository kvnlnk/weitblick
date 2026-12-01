import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/theme.dart';
import 'package:weitblick_ui/src/tokens.g.dart';

/// Color variants of a [WeitblickChip].
enum WeitblickChipTone {
  /// Focus phase: `pine` text on `pine-soft`.
  focus,

  /// Neutral states like "paused": `ink-muted` text on `surface` with a `line` border.
  neutral,

  /// Break is due or running: `on-horizon` text on `horizon`. Only for the break.
  breakTime,
}

/// A small non-interactive status pill, e.g. "Fokus".
class WeitblickChip extends StatelessWidget {
  /// Creates a chip.
  const new({required this.label, super.key, this.tone = WeitblickChipTone.focus});

  /// The text.
  final String label;

  /// The color variant.
  final WeitblickChipTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.weitblickColors;
    final (background, foreground, border) = switch (tone) {
      WeitblickChipTone.focus => (c.pineSoft, c.pine, null),
      WeitblickChipTone.neutral => (c.surface, c.inkMuted, c.line),
      WeitblickChipTone.breakTime => (c.horizon, c.onHorizon, null),
    };
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          border: border == null ? null : Border.all(color: border),
          borderRadius: BorderRadius.circular(WeitblickRadii.full),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: WeitblickSpacing.space3,
            vertical: WeitblickSpacing.space1,
          ),
          child: Text(label, style: WeitblickTextStyles.label.copyWith(color: foreground)),
        ),
      ),
    );
  }
}
