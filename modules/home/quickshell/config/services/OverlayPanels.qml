pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// OverlayPanels: which overlay panel is open and on which monitor. Bar
// widgets call toggle()/open(); PanelHost renders the active panel through a
// single ScreenPopup. Popups read the readonly state and never write it.
Singleton {
  id: root

  property string _active: ""
  property string _screenName: ""
  property real _anchorX: -1
  property bool _peeking: false

  readonly property string active: _active
  readonly property string screenName: _screenName
  readonly property real anchorX: _anchorX
  // The open panel came up by itself (see peek()).
  readonly property bool peeking: _peeking

  // Bar widgets each panel hangs from, by panel name (see PanelAnchor.qml).
  // A panel opened without an anchor (keybind, IPC) uses the one on its screen.
  property var _anchors: ({})

  function registerAnchor(name: string, item): void {
    var list = (root._anchors[name] || []).filter(function(i) { return i && i !== item; });
    list.push(item);
    root._anchors[name] = list;
  }

  function unregisterAnchor(name: string, item): void {
    if (!root._anchors[name]) return;
    root._anchors[name] = root._anchors[name].filter(function(i) { return i && i !== item; });
  }

  function _anchorXFor(name: string, screenName: string, anchorX: var): real {
    if (anchorX !== undefined && anchorX !== null && anchorX >= 0)
      return anchorX;
    var list = root._anchors[name] || [];
    for (var i = 0; i < list.length; i++) {
      if (!list[i] || !list[i].visible) continue;
      var context = root.contextFrom(list[i]);
      if (context.screenName === screenName && context.anchorX >= 0)
        return context.anchorX;
    }
    return -1;
  }

  function _resolveScreen(name: var): string {
    if (name !== undefined && name !== null && name !== "")
      return name;
    if (root._screenName !== "")
      return root._screenName;
    var all = Quickshell.screens;
    return all.length > 0 ? (all[0].name ?? "") : "";
  }

  function isOpen(name: string, screen: var): bool {
    if (root._active !== name)
      return false;
    if (screen === undefined || screen === null || screen === "")
      return true;
    return root._screenName === screen;
  }

  // Derive the host monitor and screen-local x coordinate from the clicked
  // item. Popup callers use this instead of carrying bar-screen geometry.
  function contextFrom(item): var {
    var window = item && item.QsWindow ? item.QsWindow.window : null;
    var screen = window ? window.screen : null;
    var content = window ? window.contentItem : null;
    var point = item && content ? content.mapFromItem(item, item.width / 2, 0) : null;
    return {
      screenName: screen ? (screen.name ?? "") : "",
      anchorX: point ? Math.round(point.x) : -1
    };
  }

  function toggleFrom(item, name: string): void {
    var context = contextFrom(item);
    toggle(name, context.screenName, context.anchorX);
  }

  // anchorX is the screen x of the widget that opened the panel, so the
  // popup can sit above it. Keyboard/API callers omit it and get the panel's
  // registered bar widget on that screen; with none, -1 centres the popup
  // with the placement's own margins.
  function open(name: string, screenName: var, anchorX: real): void {
    // A peeking panel's window is up without the keyboard and can't get it later.
    if (root._peeking)
      root.close();
    root._screenName = root._resolveScreen(screenName);
    root._anchorX = root._anchorXFor(name, root._screenName, anchorX);
    root._active = name;
  }

  // Shows a panel nobody asked for, on the monitor in use. PanelHost leaves the
  // keyboard with the window that has it and closes the panel after a while. A
  // panel that is already open stays.
  function peek(name: string): void {
    if (root._active !== "")
      return;
    var monitor = Hyprland.focusedMonitor;
    root._screenName = root._resolveScreen(monitor ? monitor.name : "");
    root._anchorX = root._anchorXFor(name, root._screenName);
    root._peeking = true;
    root._active = name;
  }

  function toggle(name: string, screenName: var, anchorX: real): void {
    var s = root._resolveScreen(screenName);
    if (root._active === name && root._screenName === s)
      root.close();
    else
      root.open(name, s, anchorX);
  }

  function close(): void {
    root._active = "";
    root._screenName = "";
    root._anchorX = -1;
    root._peeking = false;
  }
}
