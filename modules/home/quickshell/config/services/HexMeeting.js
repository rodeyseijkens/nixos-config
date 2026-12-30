.pragma library

// Pure logic behind HexMeeting.qml, tested in tests/qml-tests/run.qml.

// An answer of Hex's /meetings/active/levels → the meeting being recorded, or
// null when there is none. A meeting id starts with its start time in ms.
// level maps the louder track's -50 to -15 dBFS onto 0 to 1.
// microphoneSilent: nothing but exact zeros, or no audio at all, for 15 s. Even
// a quiet room gives a working microphone some noise. The answer's own
// microphone.warning is no use here: Hex only ever sets it on macOS.
function active(status, body, nowMs) {
  if (status !== 200)
    return null;
  try {
    var answer = JSON.parse(body);
    var mic = answer.microphone;
    var rms = Math.max(mic.rms, answer.system.rms);
    var elapsedMs = nowMs - parseInt(answer.id, 10);
    // An age is null until the recording's first audio.
    var longAgo = ageMs => (ageMs === null ? elapsedMs : ageMs) >= 15000;
    return {
      id: String(answer.id),
      stopping: answer.stopping === true,
      microphoneSilent: mic.rms === 0 && !mic.muted && !answer.stopping
        && longAgo(mic.soundAgeMs) && (!mic.stale || longAgo(mic.levelAgeMs)),
      level: rms > 0 ? Math.max(0, Math.min(1, (20 * Math.log10(rms) + 50) / 35)) : 0,
      seconds: Math.max(0, Math.floor(elapsedMs / 1000)) || 0
    };
  } catch (error) {
    return null;
  }
}

// `hex meetings list --json` → the entry of meeting `id`; null when the list
// no longer has it, undefined when the output can't be read.
function listed(output, id) {
  try {
    return JSON.parse(output).meetings.find(meeting => meeting.id === id) || null;
  } catch (error) {
    return undefined;
  }
}

// seconds → "00:17", or "1:02:03" from an hour on.
function elapsed(seconds) {
  var two = n => String(n).padStart(2, "0");
  var minutes = Math.floor(seconds / 60);
  var rest = two(minutes % 60) + ":" + two(seconds % 60);
  return minutes < 60 ? rest : Math.floor(minutes / 60) + ":" + rest;
}

// What Hex's own "Copy agent prompt" says, for a shell with `hex` on its PATH.
function agentPrompt(id, title, recording) {
  return "Use my Hex meeting " + JSON.stringify(title) + " as context."
    + (recording ? " It is still recording.\n\nRead the transcript so far, and again later for what was said since:\n"
                 : "\n\nRead its notes and transcript:\n")
    + "  hex meetings show " + id + " --md\n\n"
    + "Find a topic, then read around the time it came up:\n"
    + "  hex meetings search --meeting " + id + " \"<words>\"\n"
    + "  hex meetings show " + id + " --from <mm:ss> --to <mm:ss> --md\n";
}
