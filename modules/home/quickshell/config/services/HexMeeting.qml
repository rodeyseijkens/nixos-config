pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "HexMeeting.js" as Model

// HexMeeting: the meeting Hex is recording, then the finished one until it is
// dismissed or another starts. Levels come from Hex's local API (docs/streams.md
// in anomalyco/hex), which has them only while labs.meeting_api_status is on
// (features/hex.nix); the title and the outcome come from the hex command.
// One poller serves the bar on every monitor.
Singleton {
  id: root

  // "" (nothing to show), "recording", "stopping", "transcribing" or "ready".
  property string phase: ""
  property string meetingId: ""
  property string title: ""
  // How Hex left a ready meeting: "complete", or what went wrong.
  property string outcome: ""
  // The louder of the microphone and the computer's audio, 0 to 1.
  property real level: 0
  readonly property bool microphoneSilent: phase === "recording" && _microphone !== null && _microphone.silent
  property int seconds: 0
  readonly property string elapsed: Model.elapsed(seconds)
  readonly property bool live: phase === "recording" || phase === "stopping"

  // Model.microphone()'s state for the recording.
  property var _microphone: null

  // The meeting became ready and its panel has not been open since.
  property bool _unseen: false

  // Port and token, new each time Hex starts.
  property var _api: null
  property var _request: null
  property double _sentAt: 0

  function stop(): void {
    if (root.phase === "recording" && !stopProc.running)
      stopProc.exec(["hex", "meetings", "stop", "--id", root.meetingId]);
  }

  function openWindow(): void {
    Quickshell.execDetached(["hex", "window", "show", "meetings"]);
  }

  function copyPrompt(): void {
    root._copy("Agent prompt", ["wl-copy", "--", Model.agentPrompt(root.meetingId, root.title, root.live)]);
  }

  function copyTranscript(): void {
    root._copy("Transcript", ["bash", "-c", "text=$(hex meetings show \"$1\" --md) && printf %s \"$text\" | wl-copy", "copy", root.meetingId]);
  }

  function dismiss(): void {
    if (root.live)
      return;
    root.phase = "";
    root.meetingId = "";
  }

  // Title and outcome; a meeting keeps its first title until Hex names it.
  function refresh(): void {
    if (root.meetingId !== "")
      listProc.running = true;
  }

  function _copy(what: string, command: var): void {
    if (copyProc.running)
      return;
    copyProc.what = what;
    copyProc.exec(command);
  }

  function _apply(meeting: var): void {
    if (!meeting) {
      root.level = 0;
      if (root.live)
        root.phase = "transcribing";
      return;
    }
    root.level = meeting.level;
    root._microphone = Model.microphone(root._microphone, meeting, Date.now());
    root.seconds = meeting.seconds;
    root.phase = meeting.stopping ? "stopping" : "recording";
    if (root.meetingId !== meeting.id) {
      root.meetingId = meeting.id;
      root.title = "";
      root.refresh();
    }
  }

  function _applyList(output: string): void {
    var meeting = Model.listed(output, root.meetingId);
    if (meeting === undefined)
      return;
    if (meeting)
      root.title = meeting.title;
    if (root.live)
      return;
    if (!meeting) {
      root.dismiss();
    } else if (meeting.in_progress) {
      root.phase = "transcribing";
    } else {
      root.seconds = Math.floor(meeting.duration_ms / 1000);
      root.outcome = meeting.status;
      if (root.phase !== "ready") {
        root.phase = "ready";
        root._unseen = OverlayPanels.active !== "meeting";
      }
    }
  }

  function _poll(): void {
    if (root._request) {
      if (Date.now() - root._sentAt < 3000)
        return;
      var stuck = root._request;
      root._request = null;
      stuck.abort();
    }
    if (!root._api) {
      root._apply(null);
      apiFile.reload();
      return;
    }
    var request = new XMLHttpRequest();
    request.onreadystatechange = function() {
      if (request.readyState !== XMLHttpRequest.DONE || root._request !== request)
        return;
      root._request = null;
      root._apply(Model.active(request.status, request.responseText, Date.now()));
      // Hex quit, or restarted with another port or token.
      if (request.status === 0 || request.status === 401)
        root._api = null;
    };
    root._request = request;
    root._sentAt = Date.now();
    request.open("GET", "http://127.0.0.1:" + root._api.port + "/meetings/active/levels");
    request.setRequestHeader("Authorization", "Bearer " + root._api.token);
    request.send();
  }

  FileView {
    id: apiFile
    path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/hex/local-api.json"
    printErrors: false
    onLoaded: {
      try {
        root._api = JSON.parse(text());
      } catch (error) {
        root._api = null;
      }
    }
  }

  Timer {
    // Goes on while the bar is hidden: the panel still opens for a ready meeting.
    interval: root.live && Preferences.barVisible ? 50 : 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root._poll()
  }

  // A ready meeting can still change: Hex drops one nobody spoke in just after
  // finishing it, completes an interrupted one when it next starts, and the
  // user can delete it.
  Timer {
    interval: root.phase === "transcribing" ? 1000 : 10000
    running: root.phase === "transcribing" || root.phase === "ready"
    repeat: true
    onTriggered: root.refresh()
  }

  // Opens the panel for a ready meeting, once no other panel is open. It hangs
  // from the bar's widget, which first has to shrink from "Transcribing…" to
  // the finished meeting, hence the delay.
  Timer {
    interval: 100
    running: root._unseen && root.phase === "ready" && OverlayPanels.active === ""
    onTriggered: OverlayPanels.peek("meeting")
  }

  Connections {
    target: OverlayPanels
    function onActiveChanged(): void {
      if (OverlayPanels.active === "meeting")
        root._unseen = false;
    }
  }

  Process {
    id: listProc
    // From the meeting's own start, so it is listed however old it is.
    command: ["hex", "meetings", "list", "--since", parseInt(root.meetingId, 10), "--limit", "200", "--json"]
    stdout: StdioCollector {
      onStreamFinished: root._applyList(text)
    }
  }

  Process {
    id: stopProc
    onExited: function(exitCode) {
      if (exitCode !== 0)
        OsdBus.show({ icon: "\uf130", message: "Hex couldn't stop the recording", duration: 3000 });
    }
  }

  Process {
    id: copyProc
    property string what: ""
    onExited: function(exitCode) {
      OsdBus.show(exitCode === 0
        ? { icon: "\uf0c5", message: copyProc.what + " copied" }
        : { icon: "\uf0c5", message: "Couldn't copy: " + copyProc.what.toLowerCase(), duration: 3000 });
    }
  }
}
