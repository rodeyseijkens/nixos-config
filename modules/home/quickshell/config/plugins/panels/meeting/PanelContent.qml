import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../../"
import "../../../services"

// Meeting panel: what Hex's own recording and finished-meeting popups offer,
// for the meeting the bar shows.
Item {
  id: root

  // ---- host contract -----------------------------------------------------
  property var bar: null
  property var settings: ({})
  property var defaultSettings: ({})
  property string moduleName: "meeting"

  readonly property color foreground: Commons.Color.foreground
  readonly property bool recording: HexMeeting.phase === "recording"
  readonly property bool ready: HexMeeting.phase === "ready"

  function open(): void {
    HexMeeting.refresh();
  }

  implicitHeight: body.implicitHeight + Style.spacing.panelPadding * 2

  // Nothing left to act on: dismissed, or dropped by Hex for having no speech.
  Connections {
    target: HexMeeting
    function onPhaseChanged(): void {
      if (HexMeeting.phase === "")
        OverlayPanels.close();
    }
  }

  component Action: Button {
    width: parent.width
    leftAlign: true
    focusable: true
    iconSize: Style.font.body
    verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
    opacity: enabled ? 1 : 0.4
  }

  BorderSurface {
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Colors.base01
    borderSpec: Border.flat(Colors.base04, 1)
  }

  Column {
    id: body
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.spacing.panelPadding
    spacing: Style.space(4)

    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: HexMeeting.phase === "" ? "No meeting" : HexMeeting.title || "Meeting"
      color: root.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.title
      font.bold: true
      elide: Text.ElideRight
    }

    Text {
      width: parent.width
      bottomPadding: Style.space(6)
      visible: HexMeeting.phase !== ""
      textFormat: Text.PlainText
      text: (root.ready && HexMeeting.outcome !== "complete" ? HexMeeting.outcome : HexMeeting.phase).toUpperCase()
        + " · " + HexMeeting.elapsed
      color: Qt.darker(root.foreground, 1.4)
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 1.2
    }

    Text {
      width: parent.width
      bottomPadding: Style.space(6)
      visible: HexMeeting.microphoneSilent
      textFormat: Text.PlainText
      text: "Hex gets no sound from your microphone, so your side may be missing."
      color: Colors.base08
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      wrapMode: Text.WordWrap
    }

    Action {
      visible: HexMeeting.live
      enabled: root.recording
      iconText: "\uf04d"
      text: "Stop and transcribe"
      foreground: Colors.base08
      onClicked: HexMeeting.stop()
    }

    Action {
      visible: HexMeeting.phase !== ""
      enabled: root.recording || root.ready
      iconText: "\uf0d0"
      text: "Copy agent prompt"
      onClicked: HexMeeting.copyPrompt()
    }

    Action {
      visible: HexMeeting.phase !== ""
      enabled: root.recording || root.ready
      iconText: "\uf0c5"
      text: root.recording ? "Copy transcript so far" : "Copy transcript"
      onClicked: HexMeeting.copyTranscript()
    }

    Action {
      iconText: "\uf08e"
      text: "Open in Hex"
      onClicked: {
        HexMeeting.openWindow();
        OverlayPanels.close();
      }
    }

    Action {
      visible: root.ready
      iconText: "\uf00d"
      text: "Remove from bar"
      onClicked: HexMeeting.dismiss()
    }
  }
}
