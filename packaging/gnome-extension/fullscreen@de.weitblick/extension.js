import Gio from 'gi://Gio';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const OBJECT_PATH = '/de/weitblick/Fullscreen';
const INTERFACE = `
<node>
  <interface name="de.weitblick.Fullscreen">
    <method name="IsFullscreen">
      <arg type="b" direction="out" name="fullscreen"/>
    </method>
  </interface>
</node>`;

// Answers a single yes/no question on the session bus. No titles, app names or
// window lists leave the shell.
export default class WeitblickFullscreenExtension extends Extension {
    enable() {
        this._dbus = Gio.DBusExportedObject.wrapJSObject(INTERFACE, this);
        this._dbus.export(Gio.DBus.session, OBJECT_PATH);
    }

    disable() {
        this._dbus?.unexport();
        this._dbus = null;
    }

    IsFullscreen() {
        return global.display.focus_window?.is_fullscreen() ?? false;
    }
}
