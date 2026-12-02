import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_break_presenter.dart';
import 'package:weitblick_desktop/src/app/format.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/ui/surface_card.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// The break card (D3) in the bottom right corner.
///
/// Fades in from below in 200 ms, without motion when the system asks to
/// reduce it. Running: the picked owl animation on `horizon-soft`, countdown
/// and the buttons. Done: "Gut gemacht" with "celebrate" on `pine-soft`.
class BreakCard extends StatefulWidget {
  /// Creates the card.
  const new({
    required this.state,
    required this.interval,
    required this.onSkip,
    required this.onSnooze,
    super.key,
    this.owlAssets,
  });

  /// Content width from design/screens.md D3.
  static const double width = 400;

  /// Duration of the entrance.
  static const entrance = Duration(milliseconds: 200);

  /// What to show.
  final BreakCardState state;

  /// The work interval (for "Weiter geht's in 20 Minuten").
  final Duration interval;

  /// "Überspringen".
  final VoidCallback onSkip;

  /// "In 5 Min. erinnern".
  final VoidCallback onSnooze;

  /// Preloaded owl assets (tests); loaded from the bundle if `null`.
  final OwlAssets? owlAssets;

  @override
  State<BreakCard> createState() => _BreakCardState();
}

class _BreakCardState extends State<BreakCard> with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: BreakCard.entrance,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _entrance,
    curve: Curves.easeOutCubic,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.weitblickColors;
    final card = widget.state;
    final done = card.done;

    final owl = done
        ? OwlSprite.animation(
            OwlAnimationSet.celebrate,
            key: const ValueKey('celebrate'),
            loop: false,
            semanticLabel: l10n.owlLabel,
            assets: widget.owlAssets,
          )
        : OwlSprite.animation(
            card.animation,
            key: ValueKey(card.animation),
            semanticLabel: l10n.owlLabel,
            assets: widget.owlAssets,
          );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: done ? colors.pineSoft : colors.horizonSoft,
                borderRadius: BorderRadius.circular(WeitblickRadii.md),
              ),
              child: owl,
            ),
            const SizedBox(width: WeitblickSpacing.space4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    done ? l10n.cardDoneTitle : l10n.cardTitle,
                    style: WeitblickTextStyles.heading.copyWith(color: colors.ink),
                  ),
                  const SizedBox(height: WeitblickSpacing.space1),
                  Text(
                    done
                        ? l10n.cardDoneBody(widget.interval.inMinutes)
                        : l10n.cardBody(card.length.inSeconds),
                    style: WeitblickTextStyles.bodySm.copyWith(color: colors.inkMuted),
                  ),
                  if (!done) ...[
                    const SizedBox(height: WeitblickSpacing.space3),
                    BreakProgressBar(
                      value: card.progress,
                      remaining: TimeFormat.breakRemaining(card.remaining),
                      semanticsLabel: l10n.cardProgressLabel,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (!done) ...[
          const SizedBox(height: WeitblickSpacing.space3),
          // Side by side; stacked at the right edge when large text does not fit.
          OverflowBar(
            alignment: MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.end,
            spacing: WeitblickSpacing.space2,
            overflowSpacing: WeitblickSpacing.space2,
            children: [
              TextButton(onPressed: widget.onSkip, child: Text(l10n.skip)),
              OutlinedButton(onPressed: widget.onSnooze, child: Text(l10n.snooze)),
            ],
          ),
        ],
      ],
    );

    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(_curve),
        child: SurfaceCard(width: BreakCard.width, child: content),
      ),
    );
  }
}
