import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/format.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/ui/flush_text_button.dart';
import 'package:weitblick_desktop/src/ui/language_picker.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// The settings (D4). Every change is saved at once through [onChanged].
class SettingsPage extends StatefulWidget {
  /// Creates the page.
  const new({
    required this.settings,
    required this.onChanged,
    super.key,
    this.version = '',
    this.diagnostics,
    this.owlAssets,
  });

  /// Window size from design/screens.md D4.
  static const Size windowSize = Size(560, 640);

  /// Quiet hours suggested when the user switches them on.
  static const defaultQuietHours = TimeWindow(
    start: DayTime(22, 0),
    end: DayTime(7, 0),
    weekdays: TimeWindow.everyDay,
  );

  /// The stored settings.
  final WeitblickSettings settings;

  /// Saves changed settings.
  final ValueChanged<WeitblickSettings> onChanged;

  /// App version for "Über Weitblick".
  final String version;

  /// Idle, lock and fullscreen backends for "Über Weitblick", `null` if unknown.
  final ActivityDiagnostics? diagnostics;

  /// Preloaded owl assets (tests); loaded from the bundle if `null`.
  final OwlAssets? owlAssets;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // Slider values while dragging; saved when the drag ends.
  double? _interval;
  double? _breakLength;
  double? _restThreshold;
  bool _detailsOpen = false;

  WeitblickSettings get _s => widget.settings;

  void _save(WeitblickSettings next) => widget.onChanged(next);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.weitblickColors;

    return Scaffold(
      body: FocusRingReveal(
        child: ListView(
          padding: const EdgeInsets.all(WeitblickSpacing.space6),
          children: [
            Text(l10n.traySettings, style: WeitblickTextStyles.title.copyWith(color: colors.ink)),
            const SizedBox(height: WeitblickSpacing.space6),
            _Section(
              title: l10n.sectionRhythm,
              children: [
                _SliderRow(
                  label: l10n.settingInterval,
                  value: _interval ?? _s.interval.inMinutes.toDouble(),
                  min: WeitblickSettings.intervalMin.inMinutes.toDouble(),
                  max: WeitblickSettings.intervalMax.inMinutes.toDouble(),
                  divisions: 45,
                  format: (v) => l10n.minutesValue(v.round()),
                  onChanged: (v) => setState(() => _interval = v),
                  onChangeEnd: (v) {
                    setState(() => _interval = null);
                    _save(_s.copyWith(interval: Duration(minutes: v.round())));
                  },
                ),
                _SliderRow(
                  label: l10n.settingBreakLength,
                  value: _breakLength ?? _s.breakLength.inSeconds.toDouble(),
                  min: WeitblickSettings.breakLengthMin.inSeconds.toDouble(),
                  max: WeitblickSettings.breakLengthMax.inSeconds.toDouble(),
                  divisions: 10,
                  format: (v) => l10n.secondsValue(v.round()),
                  onChanged: (v) => setState(() => _breakLength = v),
                  onChangeEnd: (v) {
                    setState(() => _breakLength = null);
                    _save(_s.copyWith(breakLength: Duration(seconds: v.round())));
                  },
                ),
                _SliderRow(
                  label: l10n.settingRestThreshold,
                  value: _restThreshold ?? _s.restThreshold.inMinutes.toDouble(),
                  min: WeitblickSettings.restThresholdMin.inMinutes.toDouble(),
                  max: WeitblickSettings.restThresholdMax.inMinutes.toDouble(),
                  divisions: 28,
                  format: (v) => l10n.minutesValue(v.round()),
                  onChanged: (v) => setState(() => _restThreshold = v),
                  onChangeEnd: (v) {
                    setState(() => _restThreshold = null);
                    _save(_s.copyWith(restThreshold: Duration(minutes: v.round())));
                  },
                ),
              ],
            ),
            _Section(title: l10n.sectionQuiet, children: _quietHours(context, l10n)),
            _Section(
              title: l10n.sectionBehavior,
              children: [
                KeyboardFocusRing(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingAutostart),
                    value: _s.launchAtStartup,
                    onChanged: (v) => _save(_s.copyWith(launchAtStartup: v)),
                  ),
                ),
                KeyboardFocusRing(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingFullscreen),
                    subtitle: Text(l10n.settingFullscreenHint),
                    value: _s.postponeOnFullscreen,
                    onChanged: (v) => _save(_s.copyWith(postponeOnFullscreen: v)),
                  ),
                ),
                KeyboardFocusRing(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingSound),
                    value: _s.sound,
                    onChanged: (v) => _save(_s.copyWith(sound: v)),
                  ),
                ),
              ],
            ),
            _Section(
              title: l10n.sectionAppearance,
              children: [
                KeyboardFocusRing(
                  child: SegmentedButton<ThemePreference>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: ThemePreference.system, label: Text(l10n.themeSystem)),
                      ButtonSegment(value: ThemePreference.light, label: Text(l10n.themeLight)),
                      ButtonSegment(value: ThemePreference.dark, label: Text(l10n.themeDark)),
                    ],
                    selected: {_s.theme},
                    onSelectionChanged: (v) => _save(_s.copyWith(theme: v.single)),
                  ),
                ),
                const SizedBox(height: WeitblickSpacing.space4),
                LanguagePicker(
                  value: _s.language,
                  onChanged: (v) => _save(_s.copyWith(language: v)),
                ),
              ],
            ),
            _Section(
              title: l10n.sectionPairing,
              children: [
                Text(
                  l10n.pairingBody,
                  style: WeitblickTextStyles.bodySm.copyWith(color: colors.inkMuted),
                ),
                const SizedBox(height: WeitblickSpacing.space3),
                // Pairing arrives in phase 2 (T09); until then no dead button.
                WeitblickChip(label: l10n.comingSoon, tone: WeitblickChipTone.neutral),
              ],
            ),
            _Section(title: l10n.sectionAbout, children: _about(context, l10n)),
          ],
        ),
      ),
    );
  }

  List<Widget> _quietHours(BuildContext context, AppLocalizations l10n) {
    final colors = context.weitblickColors;
    final window = _s.quietHours.firstOrNull;
    void setWindow(TimeWindow w) => _save(_s.copyWith(quietHours: [w, ..._s.quietHours.skip(1)]));

    final weekdayLabels = [
      l10n.weekdayMon,
      l10n.weekdayTue,
      l10n.weekdayWed,
      l10n.weekdayThu,
      l10n.weekdayFri,
      l10n.weekdaySat,
      l10n.weekdaySun,
    ];

    return [
      KeyboardFocusRing(
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingQuietEnabled),
          subtitle: Text(l10n.settingQuietHint),
          value: window != null,
          onChanged: (on) => _save(
            _s.copyWith(quietHours: on ? const [SettingsPage.defaultQuietHours] : const []),
          ),
        ),
      ),
      if (window != null) ...[
        const SizedBox(height: WeitblickSpacing.space2),
        Row(
          children: [
            Text(
              l10n.settingQuietFrom,
              style: WeitblickTextStyles.bodySm.copyWith(color: colors.ink),
            ),
            const SizedBox(width: WeitblickSpacing.space2),
            _TimeButton(
              time: window.start,
              onPicked: (t) =>
                  setWindow(TimeWindow(start: t, end: window.end, weekdays: window.weekdays)),
            ),
            const SizedBox(width: WeitblickSpacing.space4),
            Text(
              l10n.settingQuietTo,
              style: WeitblickTextStyles.bodySm.copyWith(color: colors.ink),
            ),
            const SizedBox(width: WeitblickSpacing.space2),
            _TimeButton(
              time: window.end,
              onPicked: (t) =>
                  setWindow(TimeWindow(start: window.start, end: t, weekdays: window.weekdays)),
            ),
          ],
        ),
        const SizedBox(height: WeitblickSpacing.space3),
        Wrap(
          spacing: WeitblickSpacing.space1,
          children: [
            for (var day = DateTime.monday; day <= DateTime.sunday; day++)
              FilterChip(
                materialTapTargetSize: MaterialTapTargetSize.padded,
                showCheckmark: false,
                label: Text(weekdayLabels[day - 1]),
                selected: window.weekdays.contains(day),
                onSelected: (on) {
                  final days = {...window.weekdays};
                  if (on) {
                    days.add(day);
                  } else {
                    // Quiet hours without a day would never apply.
                    if (days.length <= 1) return;
                    days.remove(day);
                  }
                  setWindow(TimeWindow(start: window.start, end: window.end, weekdays: days));
                },
              ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _about(BuildContext context, AppLocalizations l10n) {
    final colors = context.weitblickColors;
    final muted = WeitblickTextStyles.bodySm.copyWith(color: colors.inkMuted);
    final diagnostics = widget.diagnostics;
    String backend(String? name) => name ?? l10n.aboutBackendNone;
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OwlSprite.pose(
            OwlPose.far,
            size: 40,
            semanticLabel: l10n.owlLabel,
            assets: widget.owlAssets,
          ),
          const SizedBox(width: WeitblickSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aboutVersion(widget.version),
                  style: WeitblickTextStyles.bodySm.copyWith(color: colors.ink),
                ),
                Text(l10n.aboutOwlFact, style: muted),
                Text(l10n.aboutPrivacy, style: muted),
                // What a missing backend means for the user, in plain words.
                if (diagnostics != null &&
                    (diagnostics.idleBackend == null ||
                        diagnostics.lockBackend == null ||
                        diagnostics.fullscreenBackend == null)) ...[
                  const SizedBox(height: WeitblickSpacing.space2),
                  if (diagnostics.idleBackend == null)
                    Text(l10n.aboutIdleMissing, style: muted.copyWith(color: colors.ink)),
                  if (diagnostics.lockBackend == null)
                    Text(l10n.aboutLockMissing, style: muted.copyWith(color: colors.ink)),
                  if (diagnostics.fullscreenBackend == null)
                    Text(l10n.aboutFullscreenMissing, style: muted.copyWith(color: colors.ink)),
                ],
              ],
            ),
          ),
        ],
      ),
      if (diagnostics != null)
        // Backend names help with support requests; everyone else can skip them.
        KeyboardFocusRing(
          child: ExpansionTile(
            title: Text(
              l10n.aboutTechnicalDetails,
              style: WeitblickTextStyles.bodySm.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: WeitblickSpacing.space2),
            expandedAlignment: AlignmentDirectional.centerStart,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            shape: const Border(),
            collapsedShape: const Border(),
            onExpansionChanged: (open) => setState(() => _detailsOpen = open),
            trailing: AnimatedRotation(
              turns: _detailsOpen ? 0.5 : 0,
              duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              child: WeitblickLineIcon(
                WeitblickLineIconShape.chevronDown,
                size: 20,
                color: colors.inkMuted,
              ),
            ),
            children: [
              Text(l10n.aboutIdleBackend(backend(diagnostics.idleBackend)), style: muted),
              Text(l10n.aboutLockBackend(backend(diagnostics.lockBackend)), style: muted),
              Text(
                l10n.aboutFullscreenBackend(backend(diagnostics.fullscreenBackend)),
                style: muted,
              ),
            ],
          ),
        )
      else
        const SizedBox(height: WeitblickSpacing.space2),
      FlushTextButton(
        onPressed: () => showLicensePage(
          context: context,
          applicationName: l10n.appTitle,
          applicationVersion: widget.version,
        ),
        label: l10n.aboutLicenses,
        atEnd: false,
      ),
    ];
  }
}

/// A titled group of settings on a card.
class _Section extends StatelessWidget {
  const new({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: WeitblickSpacing.space4),
      child: Card(
        // The focus ring of the flush licenses link reaches the card's edge.
        borderOnForeground: false,
        child: Padding(
          padding: const EdgeInsets.all(WeitblickSpacing.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: WeitblickTextStyles.heading.copyWith(color: colors.ink)),
              ),
              const SizedBox(height: WeitblickSpacing.space3),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled slider with its current value.
class _SliderRow extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.format,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) format;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    final v = value.clamp(min, max);
    // Merged, so the visible label also names the slider for screen readers.
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: WeitblickTextStyles.bodySm.copyWith(color: colors.ink)),
              ),
              // The slider reports its value itself.
              ExcludeSemantics(
                child: Text(
                  format(v),
                  style: WeitblickTextStyles.bodySm.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          KeyboardFocusRing(
            // The label sits right above the slider's 44 px touch area.
            inset: const EdgeInsets.symmetric(vertical: FocusRingMetrics.extent),
            child: Slider(
              value: v,
              min: min,
              max: max,
              divisions: divisions,
              label: format(v),
              semanticFormatterCallback: format,
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows a time of day and lets the user pick another one.
class _TimeButton extends StatelessWidget {
  const new({required this.time, required this.onPicked});

  final DayTime time;
  final ValueChanged<DayTime> onPicked;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: time.hour, minute: time.minute),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
        );
        if (picked != null) onPicked(DayTime(picked.hour, picked.minute));
      },
      child: Text(TimeFormat.clock(DateTime(2000, 1, 1, time.hour, time.minute))),
    );
  }
}
