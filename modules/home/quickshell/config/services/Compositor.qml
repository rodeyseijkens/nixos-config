pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

import "WindowFocus.js" as WindowFocus

// Compositor: the one place the shell asks Hyprland to bring a window or a
// workspace forward. WindowFocus.js decides what to focus; this module is its
// Hyprland adapter (`hyprctl -j clients` in, `hl.dsp` expressions out).
//
//   Compositor.focusWindow({ pid }, otherwise)    the window that pid owns
//   Compositor.focusWindow({ appClass })          a window of that app class
//   Compositor.focusWorkspace(id)
//
// The latest request wins: a lookup still running answers it, never an
// earlier one. otherwise() runs when no window matches.
Singleton {
  id: compositor

  function focusWindow(request: var, otherwise: var): void { _focus.focusWindow(request, otherwise); }
  function focusWorkspace(id: int): void { _focus.focusWorkspace(id); }

  // QML has no access modifiers: _-prefixed members are internal to this module.
  readonly property var _focus: WindowFocus.create({
    listClients: function() { if (!clientLookup.running) clientLookup.running = true; },
    dispatch: function(expression) { Hyprland.dispatch(expression); }
  })

  Process {
    id: clientLookup
    command: ["hyprctl", "-j", "clients"]
    stdout: StdioCollector {
      onStreamFinished: compositor._focus.clientsListed(text)
    }
  }
}
