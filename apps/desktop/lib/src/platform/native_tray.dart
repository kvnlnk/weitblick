import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:screen_retriever/screen_retriever.dart';
import 'package:tray_manager/tray_manager.dart' as tm;
import 'package:weitblick_desktop/src/app/tray_view.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';

/// [TrayPort] on `tray_manager` (a StatusNotifierItem on Linux, a notification
/// area icon on Windows).
///
/// Linux panels report no clicks on the icon itself; they open the context
/// menu, so the menu starts with an entry that opens the popover.
final class NativeTray implements TrayPort {
  /// Still register the icon when the panel is starting up. The native
  /// implementation retries registration when a watcher appears.
  new({required this._hasWatcher});

  final bool _hasWatcher;
  tm.TrayIcon? _icon;
  // Menus and their items stay referenced while shown; the previous menu is
  // released after the next one is attached (a click handler may replace the
  // menu from inside the clicked item's own callback).
  tm.Menu? _menu;
  List<tm.MenuItem> _items = const [];
  final Map<String, tm.Image> _images = {};
  final _clicks = StreamController<void>.broadcast();
  final WindowsShellTheme? _shellTheme = Platform.isWindows ? WindowsShellTheme() : null;

  @override
  bool get isSupported => _hasWatcher && tm.TrayManager.instance.isSupported();

  @override
  int get iconSize => Platform.isWindows
      ? windowsIconSize(DisplayManager.instance.getPrimary()?.scaleFactor ?? 1)
      : TrayView.iconSize;

  /// The icon size for a display scale: Windows draws tray icons at 16 logical
  /// pixels, and scaling the owl down looks better than scaling it up.
  static int windowsIconSize(double scale) => TrayView.iconSizes.firstWhere(
    (size) => size >= 16 * scale,
    orElse: () => TrayView.iconSizes.last,
  );

  @override
  Brightness? get panelBrightness => switch (_shellTheme?.isTaskbarLight()) {
    null => null,
    true => Brightness.light,
    false => Brightness.dark,
  };

  @override
  Stream<void> get clicks => _clicks.stream;

  /// Where the icon is on the screen, or `null` if the panel does not tell
  /// (Linux).
  Rect? get bounds {
    final bounds = _icon?.getBounds().toRect();
    return bounds == null || bounds.isEmpty ? null : bounds;
  }

  tm.TrayIcon get _tray {
    final existing = _icon;
    if (existing != null) return existing;
    final created = tm.TrayIcon.create();
    if (created == null) throw StateError('Unable to create the tray icon');
    // On Windows the icon reports clicks, also the one that opens the menu,
    // only while it has a listener.
    created.addListener((event) {
      if (event is tm.TrayIconClickedEvent && !_clicks.isClosed) _clicks.add(null);
    });
    return _icon = created;
  }

  @override
  Future<void> update({required String iconAsset, required String tooltip}) async {
    final image = _images[iconAsset] ??=
        tm.ImageAsset.fromAsset(iconAsset) ??
        (throw ArgumentError.value(iconAsset, 'iconAsset', 'tray icon not found'));
    _tray
      ..icon = image
      ..setTooltip(tooltip)
      ..setVisible(true);
  }

  @override
  Future<void> setMenu(List<TrayMenuEntry> entries) async {
    final menu = tm.Menu.create();
    if (menu == null) return;
    final items = <tm.MenuItem>[];
    for (final entry in entries) {
      if (entry.isSeparator) {
        menu.addSeparator();
        continue;
      }
      final item = tm.MenuItem.createWithLabelAndType(entry.label!, tm.MenuItemType.normal);
      if (item == null) continue;
      final onSelected = entry.onSelected;
      item.addListener((event) {
        if (event is tm.MenuItemClickedEvent) onSelected?.call();
      });
      menu.addItem(item);
      items.add(item);
    }
    _tray
      ..setContextMenu(menu)
      ..setContextMenuTrigger(tm.ContextMenuTrigger.rightClicked);
    final oldMenu = _menu;
    final oldItems = _items;
    _menu = menu;
    _items = items;
    Timer.run(() {
      for (final item in oldItems) {
        item.dispose();
      }
      oldMenu?.dispose();
    });
  }

  @override
  Future<void> dispose() async {
    _icon?.setVisible(false);
    _icon?.dispose();
    _icon = null;
    for (final item in _items) {
      item.dispose();
    }
    _items = const [];
    _menu?.dispose();
    _menu = null;
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    await _clicks.close();
  }
}
