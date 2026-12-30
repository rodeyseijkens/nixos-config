import QtQuick
import qs.Commons
import "../../../"
import "../../../services"

// MeetingRecorder: the bar's stand-in for Hex's floating recording pill, which
// features/hex.nix hides. Shows a recording as a waveform and its time, with a
// warning when the microphone is silent, then the finished meeting until it is
// dismissed. Clicking it opens the meeting panel, which holds the actions.
Item {
  id: root
  PanelAnchor { panel: "meeting"; target: root }
  implicitWidth: content.implicitWidth
  implicitHeight: content.implicitHeight
  visible: HexMeeting.phase !== ""

  readonly property bool ready: HexMeeting.phase === "ready"
  readonly property bool waiting: HexMeeting.phase === "stopping" || HexMeeting.phase === "transcribing"

  component Label: Text {
    anchors.verticalCenter: parent.verticalCenter
    font.bold: true
    font.family: Colors.fontFamily
    color: Colors.base05
  }

  Row {
    id: content
    spacing: 8
    opacity: root.waiting || mouse.containsMouse ? 0.6 : 1

    Label {
      visible: root.ready
      text: "\uf15c"
      font.pixelSize: 14
      color: Colors.base0C
    }

    // Two crossing traces lit on a grid of dots, after Hex's own indicator.
    Canvas {
      id: wave
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.ready
      width: 78
      height: 18

      readonly property int columns: 31
      readonly property int rows: 7
      readonly property real pitch: 2.5
      readonly property real target: HexMeeting.phase === "recording" ? HexMeeting.level : 0
      property real swing: 0
      property real drift: 0

      // Stops once the line is flat, so a silent meeting repaints nothing.
      Timer {
        interval: 33
        repeat: true
        running: wave.visible && (wave.target > 0 || wave.swing > 0)
        onTriggered: {
          wave.swing += (wave.target - wave.swing) * (wave.target > wave.swing ? 0.4 : 0.15);
          if (wave.target === 0 && wave.swing < 0.01)
            wave.swing = 0;
          if (!Style.reduceMotion)
            wave.drift += interval / 1000;
          wave.requestPaint();
        }
      }

      onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        ctx.fillStyle = Colors.base06;
        var middle = (rows - 1) / 2;
        for (var i = 0; i < columns; i++) {
          var envelope = Math.pow(Math.max(0, Math.cos((i / (columns - 1) - 0.5) * Math.PI)), 0.8);
          var first = Math.sin(i * 0.55 - drift * 5) * swing * envelope * 2.6;
          var second = Math.sin(i * 0.42 + drift * 4 + 1.3) * swing * envelope * 2.2;
          for (var j = 0; j < rows; j++) {
            var distance = Math.min(Math.abs(j - middle - first), Math.abs(j - middle - second));
            var light = Math.max(0, 1 - distance / 1.25) * (0.35 + 0.65 * envelope);
            if (light < 0.05)
              continue;
            ctx.globalAlpha = light;
            ctx.beginPath();
            ctx.arc(1.5 + i * pitch, height / 2 + (j - middle) * pitch, 0.55 + 0.5 * light, 0, 2 * Math.PI);
            ctx.fill();
          }
        }
      }
    }

    Label {
      visible: HexMeeting.microphoneSilent
      text: "\uf131  Microphone is silent"
      color: Colors.base08
    }

    Label {
      text: HexMeeting.phase === "stopping" ? "Stopping…"
        : HexMeeting.phase === "transcribing" ? "Transcribing…"
        : HexMeeting.elapsed
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    hoverEnabled: true
    onClicked: OverlayPanels.toggleFrom(root, "meeting")
  }
}
