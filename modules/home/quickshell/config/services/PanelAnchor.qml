import QtQuick

// PanelAnchor: marks a bar widget as where its overlay panel hangs from, so a
// panel opened without a click (a keybind, `qs ipc call panel toggle …`)
// still sits above its widget on that monitor instead of falling back to the
// placement's margins. Drop one into any widget that opens a panel:
//
//   PanelAnchor { panel: "notifications"; target: root }
//
// Each bar instance registers its own copy; OverlayPanels picks the visible
// one on the screen the panel opens on.
QtObject {
  id: anchor

  property string panel: ""
  property Item target: null

  property string _panel: ""
  property Item _target: null

  function sync() {
    if (anchor._panel !== "" && anchor._target)
      OverlayPanels.unregisterAnchor(anchor._panel, anchor._target)
    anchor._panel = anchor.panel
    anchor._target = anchor.target
    if (anchor._panel !== "" && anchor._target)
      OverlayPanels.registerAnchor(anchor._panel, anchor._target)
  }

  onPanelChanged: sync()
  onTargetChanged: sync()
  Component.onCompleted: sync()
  Component.onDestruction: {
    if (anchor._panel !== "" && anchor._target)
      OverlayPanels.unregisterAnchor(anchor._panel, anchor._target)
  }
}
