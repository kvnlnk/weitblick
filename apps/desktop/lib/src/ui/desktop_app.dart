import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_controller.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/fit_content.dart';
import 'package:weitblick_desktop/src/ui/localization.dart';
import 'package:weitblick_desktop/src/ui/popover.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop/src/ui/welcome_page.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// One window for setup, the popover, the break card and settings.
class WeitblickDesktopApp extends StatefulWidget {
  /// Creates the app for a started [controller].
  const new({required this.controller, super.key, this.owlAssets});

  /// The wired app logic.
  final DesktopController controller;

  /// Preloaded owl assets (tests); loaded from the bundle if `null`.
  final OwlAssets? owlAssets;

  @override
  State<WeitblickDesktopApp> createState() => _WeitblickDesktopAppState();
}

class _WeitblickDesktopAppState extends State<WeitblickDesktopApp> with WidgetsBindingObserver {
  DesktopController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.platformBrightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
  }

  @override
  void didChangePlatformBrightness() {
    _c.platformBrightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    _c.updateSystemLocales(locales ?? const []);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final mode = _c.mode;
        return MaterialApp(
          // A fresh navigator per mode, so pages pushed in the settings (the
          // licenses) never show up in the popover or the card.
          key: ValueKey(mode),
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          theme: weitblickTheme(Brightness.light),
          darkTheme: weitblickTheme(Brightness.dark),
          themeMode: switch (_c.settings.theme) {
            ThemePreference.system => ThemeMode.system,
            ThemePreference.light => ThemeMode.light,
            ThemePreference.dark => ThemeMode.dark,
          },
          locale: _c.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: _content(mode),
        );
      },
    );
  }

  Widget _content(WindowMode mode) {
    switch (mode) {
      case WindowMode.hidden:
        return const SizedBox.shrink();
      case WindowMode.popover:
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () => unawaited(_c.closeWindow()),
          },
          child: Focus(
            autofocus: true,
            child: FitContent(
              alignment: _c.panelEdge == PanelEdge.top ? Alignment.topRight : Alignment.bottomRight,
              onSize: (size) => _c.contentSized(WindowMode.popover, size),
              child: TrayPopover(
                state: _c.state,
                today: _c.today,
                now: _c.now(),
                breakLength: _c.settings.breakLength,
                onStartBreak: _c.startBreakNow,
                onPauseHour: _c.pauseOneHour,
                onResume: _c.resume,
                onSkip: _c.skip,
                onOpenSettings: () => unawaited(_c.openSettings()),
                owlAssets: widget.owlAssets,
              ),
            ),
          ),
        );
      case WindowMode.card:
        final card = _c.presenter.card.value;
        if (card == null) return const SizedBox.shrink();
        return FitContent(
          alignment: Alignment.bottomRight,
          onSize: (size) => _c.contentSized(WindowMode.card, size),
          child: BreakCard(
            state: card,
            interval: _c.settings.interval,
            onSkip: _c.skip,
            onSnooze: _c.snooze,
            owlAssets: widget.owlAssets,
          ),
        );
      case WindowMode.welcome:
        return WelcomePage(
          settings: _c.settings,
          onChanged: _c.editWelcome,
          saving: _c.finishingWelcome,
          saveFailed: _c.welcomeSaveFailed,
          onStart: () => unawaited(_c.finishWelcome()),
          onTryBreak: () => unawaited(_c.finishWelcome(tryBreak: true)),
          traySupported: _c.traySupported,
          owlAssets: widget.owlAssets,
        );
      case WindowMode.settings:
        return SettingsPage(
          settings: _c.settings,
          onChanged: (s) => unawaited(_c.updateSettings(s)),
          version: _c.version,
          diagnostics: _c.diagnostics?.call(),
          owlAssets: widget.owlAssets,
        );
    }
  }
}
