import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/theme.dart';
import 'package:weitblick_ui/src/tokens.g.dart';
import 'package:weitblick_ui/src/widgets/line_icon.dart';

/// The device card of the mobile start screen (design/screens.md M1).
///
/// Not paired: phone icon, title, subtitle and a "pair" link. Paired: monitor icon, title,
/// subtitle and a `pine` dot. All texts come from the app (ARB), the card has none of its own.
class DeviceCard extends StatelessWidget {
  /// The default state: counting on this device only, with an optional link to pair.
  const new notPaired({
    required this.title,
    required this.subtitle,
    required String this.pairLabel,
    required this.onPair,
    super.key,
  }) : paired = false,
       connectedSemanticsLabel = null;

  /// Paired with the other device; screen time of both counts together.
  const new paired({
    required this.title,
    required this.subtitle,
    this.connectedSemanticsLabel,
    super.key,
  }) : paired = true,
       pairLabel = null,
       onPair = null;

  /// Whether a device is paired.
  final bool paired;

  /// First line, e.g. "Zählt auf diesem Handy".
  final String title;

  /// Second line, e.g. "Optional: PC koppeln für gemeinsame Zeit".
  final String subtitle;

  /// Text of the pair link, e.g. "Koppeln" (only when not paired).
  final String? pairLabel;

  /// Called when the pair link is tapped (only when not paired).
  final VoidCallback? onPair;

  /// Screen reader label of the connection dot, e.g. "Verbunden" (only when paired).
  final String? connectedSemanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.weitblickColors;
    final iconBox = DecoratedBox(
      decoration: BoxDecoration(
        color: c.pineSoft,
        borderRadius: BorderRadius.circular(WeitblickRadii.md),
      ),
      child: SizedBox.square(
        dimension: 40,
        child: Center(
          child: WeitblickLineIcon(
            paired ? WeitblickLineIconShape.monitor : WeitblickLineIconShape.phone,
            color: c.pine,
          ),
        ),
      ),
    );

    final Widget trailing;
    if (paired) {
      trailing = Semantics(
        label: connectedSemanticsLabel,
        child: SizedBox.square(
          dimension: minTouchTarget,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(color: c.pine, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 10),
            ),
          ),
        ),
      );
    } else {
      trailing = TextButton(
        onPressed: onPair,
        style: TextButton.styleFrom(foregroundColor: c.pine),
        child: Text(pairLabel!),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(WeitblickRadii.md),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: WeitblickSpacing.space4,
          end: WeitblickSpacing.space2,
          top: WeitblickSpacing.space3,
          bottom: WeitblickSpacing.space3,
        ),
        child: Row(
          children: [
            iconBox,
            const SizedBox(width: WeitblickSpacing.space3),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: WeitblickTextStyles.body.copyWith(
                        color: c.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(subtitle, style: WeitblickTextStyles.bodySm.copyWith(color: c.inkMuted)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: WeitblickSpacing.space2),
            trailing,
          ],
        ),
      ),
    );
  }
}
