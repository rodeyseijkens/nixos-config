// Unit tests for the shell modules that run without Quickshell (services/Lib.qml,
// services/WindowFocus.js, services/HexMeeting.js, notifications/RowLifecycle.js, Ui/PanelCursor.qml,
// the elsewhen model),
// headless via the qtdeclarative `qml` runner: `nix develop -c qml-test`.
// The tests cross the same interface callers do; expected values are
// hand-computed.
import QtQml
import "lib"
import "../../modules/home/quickshell/config/services/WindowFocus.js" as WindowFocus
import "../../modules/home/quickshell/config/services/HexMeeting.js" as HexMeeting
import "../../modules/home/quickshell/config/plugins/notifications/RowLifecycle.js" as RowLifecycle
import "../../modules/home/quickshell/config/plugins/panels/elsewhen/Model.js" as ElsewhenModel

QtObject {
  id: suite
  property Component panelCursor: Component { PanelCursor {} }

  Component.onCompleted: {
    var failures = 0;
    function expect(name, actual, expected) {
      if (actual !== expected) {
        failures++;
        console.log("FAIL " + name + " — got [" + actual + "] want [" + expected + "]");
      }
    }

    var defaultCities = ElsewhenModel.seedDefaultCities(null);
    expect("default city count", defaultCities.length, 6);
    expect("default city order", defaultCities.map(function(city) { return city.label; }).join("|"), "Auckland|Hanoi|Dubai|Amsterdam|New York|Cupertino");
    var homeCities = ElsewhenModel.seedDefaultCities({label: "Home", id: "Europe/London"});
    expect("home row first", homeCities[0].label, "Home");
    expect("Auckland follows home", homeCities[1].label, "Auckland");
    expect("home plus six cities", homeCities.length, 7);
    expect("default units Celsius", ElsewhenModel.resolveUnits("", ElsewhenModel.DEFAULT_UNITS), "C");
    expect("default clock is 24-hour", ElsewhenModel.DEFAULT_HOUR24, true);
    expect("24-hour formatted time", ElsewhenModel.formatTime({hour: 13, minute: 5}, ElsewhenModel.DEFAULT_HOUR24, null), "13:05");

    var homeInAuckland = ElsewhenModel.seedDefaultCities({label: "Home", id: "Pacific/Auckland"});
    expect("home zone and requested Auckland both remain", homeInAuckland.length, 7);
    expect("home stays ahead of Auckland", homeInAuckland[0].label + "|" + homeInAuckland[1].label, "Home|Auckland");
    var namedHomeInAuckland = ElsewhenModel.seedDefaultCities({label: "Auckland", id: "Pacific/Auckland"});
    expect("identical home city is not duplicated", namedHomeInAuckland.length, 6);

    var now = new Date(2026, 9, 1, 12, 0, 0);

    // relTime — NotifServer semantics: <60 "now", <3600 "Nm", <86400 "Nh", else "Nd"
    expect("relTime same instant", Lib.relTime(now, now), "now");
    expect("relTime 59s", Lib.relTime(new Date(now.getTime() - 59 * 1000), now), "now");
    expect("relTime 60s", Lib.relTime(new Date(now.getTime() - 60 * 1000), now), "1m");
    expect("relTime 59m", Lib.relTime(new Date(now.getTime() - 59 * 60 * 1000), now), "59m");
    expect("relTime 60m", Lib.relTime(new Date(now.getTime() - 3600 * 1000), now), "1h");
    expect("relTime 23h", Lib.relTime(new Date(now.getTime() - 23 * 3600 * 1000), now), "23h");
    expect("relTime 24h", Lib.relTime(new Date(now.getTime() - 86400 * 1000), now), "1d");
    expect("relTime no receipt", Lib.relTime(null, now), "");
    expect("relTime no now", Lib.relTime(now, null), "");

    // HexMeeting — Hex's /meetings/active/levels answer and meetings list
    function levels(mic, system) {
      return JSON.stringify({ id: "1700000000000-42", stopping: false, microphone: { rms: mic }, system: { rms: system } });
    }
    var meeting = HexMeeting.active(200, levels(0, 0.1), 1700000017900);
    expect("meeting id", meeting.id, "1700000000000-42");
    expect("meeting time counts from its id", meeting.seconds, 17);
    expect("meeting level is the louder track", meeting.level.toFixed(3), "0.857");
    expect("meeting level in silence", HexMeeting.active(200, levels(0, 0), 1700000000000).level, 0);
    expect("meeting level is capped", HexMeeting.active(200, levels(1, 0), 1700000000000).level, 1);
    // Each step is [seconds, microphone rms, stale]; the answer is for the last.
    function micSilent(steps) {
      var mic = null;
      steps.forEach(function(step) {
        var answer = { id: "1700000000000-42", stopping: false, microphone: { rms: step[1], stale: step[2] === true }, system: { rms: 0.1 } };
        mic = HexMeeting.microphone(mic, HexMeeting.active(200, JSON.stringify(answer), 0), step[0] * 1000);
      });
      return mic.silent;
    }
    expect("microphone with only zeros", micSilent([[0, 0], [15, 0]]), true);
    expect("only zeros for too short", micSilent([[0, 0], [14, 0]]), false);
    expect("only zeros, with a gap", micSilent([[0, 0], [15, 0], [16, 0, true]]), true);
    expect("microphone that never delivers", micSilent([[0, 0, true], [15, 0, true]]), true);
    expect("silent microphone comes back", micSilent([[0, 0], [20, 0], [21, 0.0002]]), false);
    expect("quiet room", micSilent([[0, 0.0002], [60, 0.0002], [61, 0]]), false);
    expect("microphone muted after use", micSilent([[0, 0.1], [1, 0], [600, 0]]), false);
    expect("microphone that stops delivering", micSilent([[0, 0.1], [1, 0, true], [15, 0, true]]), true);
    expect("short gap in delivery", micSilent([[0, 0.1], [600, 0.1], [601, 0, true]]), false);
    expect("next meeting starts over", HexMeeting.microphone({ id: "a", heard: false, workedAt: 0, silent: true }, { id: "b", microphone: { rms: 0, stale: false } }, 20000).silent, false);
    expect("no meeting recording", HexMeeting.active(404, '{"code":"not-recording"}', 0), null);
    expect("broken levels answer", HexMeeting.active(200, "{", 0), null);
    expect("listed meeting", HexMeeting.listed('{"meetings":[{"id":"a"},{"id":"b","title":"B"}]}', "b").title, "B");
    expect("dropped meeting", HexMeeting.listed('{"meetings":[]}', "b"), null);
    expect("broken list keeps waiting", HexMeeting.listed("", "b"), undefined);
    expect("elapsed under an hour", HexMeeting.elapsed(3599), "59:59");
    expect("elapsed past an hour", HexMeeting.elapsed(3723), "1:02:03");

    // calendarCells — October 2026 starts on a Thursday: Mon-first lead is 3
    var oct = Lib.calendarCells(2026, 9);
    expect("oct lead blank", oct[0], 0);
    expect("oct lead blank2", oct[2], 0);
    expect("oct first day", oct[3], 1);
    expect("oct last day", oct[33], 31);
    expect("oct length", oct.length, 34);
    // February 2027: non-leap, starts on a Monday (lead 0), 28 days
    var feb = Lib.calendarCells(2027, 1);
    expect("feb first day", feb[0], 1);
    expect("feb last day", feb[27], 28);
    expect("feb length", feb.length, 28);
    // February 2024: leap year, 29 days, starts on a Thursday (lead 3)
    var leap = Lib.calendarCells(2024, 1);
    expect("leap first day", leap[3], 1);
    expect("leap last day", leap[31], 29);
    expect("leap length", leap.length, 32);

    // parseStats — synthetic /proc snapshot; totals are hand-computed so the
    // expected values are independent of the code under test.
    var snapA = "cpu0 100 0 0 40 0 0 0 0\n16106127360 8589934592\n2000000000 5000000000";
    var r1 = Lib.parseStats(snapA, 0, 0);
    expect("first cpu sentinel", r1.cpuPct, -1);
    // 8 GiB used of 15 GiB (16106127360 bytes) is 53.3%.
    expect("mem pct", r1.memPct, 53);
    expect("mem giB", r1.memUsedGiB, "8.0");
    expect("disk pct", r1.diskPct, 40);
    expect("prev total captured", r1.prevTotal, 140);
    // second sample: total 240 (delta 100), idle 90 (delta 50) → 50% cpu
    var snapB = "cpu0 150 0 0 90 0 0 0 0\n16106127360 8589934592\n2000000000 5000000000";
    var r2 = Lib.parseStats(snapB, r1.prevTotal, r1.prevIdle);
    expect("cpu pct delta", r2.cpuPct, 50);
    // degraded/short snapshot must not move any metric
    var r0 = Lib.parseStats("cpu0 1 2 3", 5, 5);
    expect("short cpu sentinel", r0.cpuPct, -1);
    expect("short mem sentinel", r0.memPct, -1);
    // zero totals are rejected rather than divided
    var rz = Lib.parseStats("cpu0 0 0 0 0 0 0 0 0\n0 0\n0 0", 0, 0);
    expect("zero mem sentinel", rz.memPct, -1);
    expect("zero disk sentinel", rz.diskPct, -1);

    // brightnessPct
    expect("brightness 25%", Lib.brightnessPct(250, 1000), 25);
    expect("brightness 0%", Lib.brightnessPct(0, 1000), 0);
    expect("brightness 100%", Lib.brightnessPct(1000, 1000), 100);

    // WindowFocus — driven through a fake compositor: listClients() only
    // records that a listing was asked for, and the test lands it by hand.
    // The expected hl.dsp expressions are the ones Hyprland 0.57 accepts.
    function fakeCompositor() {
      var fake = { listings: 0, dispatched: [] };
      fake.listClients = function() { fake.listings++; };
      fake.dispatch = function(expression) { fake.dispatched.push(expression); };
      return fake;
    }
    var clients = JSON.stringify([
      { address: "0xa", pid: 10, "class": "Slack", initialClass: "Slack", focusHistoryID: 4 },
      { address: "0xb", pid: 20, "class": "firefox", initialClass: "firefox", focusHistoryID: 1 },
      { address: "0xc", pid: 20, "class": "firefox", initialClass: "firefox", focusHistoryID: 0 },
      { address: "0xd", pid: 30, "class": "spotify-wrapped", initialClass: "Spotify", focusHistoryID: -1 },
      { address: "0xe", pid: 30, "class": "spotify-wrapped", initialClass: "Spotify", focusHistoryID: 6 }
    ]);
    var fallbacks;
    function fallback(name) { return function() { fallbacks.push(name); }; }

    var c = fakeCompositor(); var focus = WindowFocus.create(c); fallbacks = [];
    focus.focusWindow({ pid: 10 }, fallback("slack"));
    expect("pid asks for a listing", c.listings, 1);
    focus.clientsListed(clients);
    expect("pid focuses its window", c.dispatched.join("|"), 'hl.dsp.focus({ window = "address:0xa" })');
    expect("pid match skips fallback", fallbacks.length, 0);

    c = fakeCompositor(); focus = WindowFocus.create(c); fallbacks = [];
    focus.focusWindow({ pid: 10 }, fallback("first"));
    focus.focusWindow({ pid: 20 }, fallback("second"));
    focus.clientsListed(clients);
    expect("later click wins the race", c.dispatched.join("|"), 'hl.dsp.focus({ window = "address:0xc" })');
    expect("earlier click is dropped", fallbacks.length, 0);
    focus.clientsListed(clients);
    expect("a second listing answers nothing", c.dispatched.length, 1);

    c = fakeCompositor(); focus = WindowFocus.create(c); fallbacks = [];
    focus.focusWindow({ pid: 10 }, fallback("pending"));
    focus.focusWindow({ pid: 0 }, fallback("no pid"));
    expect("no pid falls back at once", fallbacks.join("|"), "no pid");
    expect("no pid asks for no listing", c.listings, 1);
    focus.clientsListed(clients);
    expect("no pid cancels the pending lookup", c.dispatched.length + "|" + fallbacks.length, "0|1");

    c = fakeCompositor(); focus = WindowFocus.create(c); fallbacks = [];
    focus.focusWindow({ pid: 99 }, fallback("windowless"));
    focus.clientsListed(clients);
    expect("windowless pid falls back", fallbacks.join("|") + "|" + c.dispatched.length, "windowless|0");
    focus.focusWindow({ pid: 10 }, fallback("garbled"));
    focus.clientsListed("hyprctl: no socket");
    expect("unreadable listing falls back", fallbacks.join("|"), "windowless|garbled");

    c = fakeCompositor(); focus = WindowFocus.create(c);
    focus.focusWindow({ appClass: "FIREFOX" });
    focus.clientsListed(clients);
    expect("class match ignores case, newest window", c.dispatched.join("|"), 'hl.dsp.focus({ window = "address:0xc" })');
    focus.focusWindow({ appClass: "spotify" });
    focus.clientsListed(clients);
    expect("initial class matches, history beats none", c.dispatched[1], 'hl.dsp.focus({ window = "address:0xe" })');
    focus.focusWindow({ appClass: "discord" });
    focus.clientsListed(clients);
    expect("unknown class without fallback is a no-op", c.dispatched.length, 2);

    c = fakeCompositor(); focus = WindowFocus.create(c); fallbacks = [];
    focus.focusWindow({ pid: 10 }, fallback("pending"));
    focus.focusWorkspace(3);
    focus.clientsListed(clients);
    expect("workspace switch", c.dispatched.join("|"), "hl.dsp.focus({ workspace = 3 })");
    expect("workspace switch cancels the window lookup", fallbacks.length, 0);

    // RowLifecycle — driven through fake ports: the display is a plain list,
    // the sender records what it was told, and later() queues until flush().
    function fakeNotifications() {
      var f = { list: [], told: [], released: [], queued: [], changes: 0, refChanges: 0 };
      f.display = {
        insert: function(row) { f.list.unshift({ key: row.key, summary: row.summary, duration: row.duration }); },
        update: function(key, row) {
          f.list.forEach(function(item) { if (item.key === key) { item.summary = row.summary; item.duration = row.duration; } });
        },
        remove: function(key) { f.list = f.list.filter(function(item) { return item.key !== key; }); },
        clear: function() { f.list = []; }
      };
      f.sender = {
        close: function(ref, reason) { f.told.push(ref.name + ":" + reason); },
        release: function(ref) { f.released.push(ref.name); }
      };
      f.later = function(fn) { f.queued.push(fn); };
      f.changed = function(refs) { f.changes++; if (refs) f.refChanges++; };
      f.flush = function() { var queued = f.queued; f.queued = []; queued.forEach(function(fn) { fn(); }); };
      f.shown = function() { return f.list.map(function(item) { return item.summary; }).join("|"); };
      return f;
    }
    function sender(name) { return { name: name }; }
    function arrive(lifecycle, ref, id, summary, extra, muted) {
      return lifecycle.arrive(ref, id, function(key) {
        return Object.assign({ key: key, originalId: id, summary: summary, app: "chat", source: "",
                               groupKey: "app:chat", duration: 8000, transient: false }, extra || {});
      }, function() { return !!muted; });
    }

    var f = fakeNotifications(); var rows = RowLifecycle.create(f);
    var chatA = sender("a"), chatB = sender("b");
    var first = arrive(rows, chatA, 1, "one");
    var second = arrive(rows, chatB, 2, "two");
    expect("new rows go on top", f.shown(), "two|one");
    expect("a new sender object is fresh", first.fresh && second.fresh, true);
    var again = arrive(rows, chatA, 1, "one, edited");
    expect("a replace keeps its key", again.key, first.key);
    expect("a replace is not fresh", again.fresh, false);
    expect("a replace updates in place", f.shown(), "two|one, edited");
    var chatA2 = sender("a2");
    var swapped = arrive(rows, chatA2, 1, "one, new object");
    expect("a new object for a held id keeps the row", swapped.key + "|" + f.list.length, first.key + "|2");
    expect("the replaced object is released", f.released.join("|"), "a");
    arrive(rows, chatA2, 1, "one, muted", null, true);
    expect("a muted replace removes the row", f.shown(), "two");
    expect("a muted replace tells the sender nothing", f.told.length, 0);
    expect("a muted replace releases the object", f.released.join("|"), "a|a2");
    var hushed = arrive(rows, sender("hushed"), 3, "hushed", null, true);
    expect("a muted new row never shows", f.shown(), "two");
    expect("a muted new row is not watched", hushed.fresh, false);
    expect("a muted new row is released", f.released.join("|"), "a|a2|hushed");
    var heard = arrive(rows, sender("heard"), 3, "heard");
    expect("its id comes back as a new row once quiet ends", heard.fresh && f.shown() === "heard|two", true);

    f = fakeNotifications(); rows = RowLifecycle.create(f);
    var plain = arrive(rows, sender("plain"), 10, "plain");
    var copied = arrive(rows, sender("copied"), 11, "copied", { transient: true, groupKey: "toast:x" });
    var refChangesBefore = f.refChanges;
    rows.expire(plain.key);
    expect("expiry leaves the sender objects alone", f.refChanges, refChangesBefore);
    expect("an expired row stays listed", f.shown(), "copied|plain");
    expect("an expired row leaves the deck", rows.inDeck(plain.key), false);
    expect("an expired row stops its clock", f.list[1].duration, 0);
    expect("expiry does not tell the sender", f.told.length, 0);
    expect("the deck front skips expired rows", Object.keys(rows.deckFrontKeys()).join("|"), copied.key);
    rows.expire(copied.key);
    expect("a transient row closes after the event", f.shown(), "copied|plain");
    f.flush();
    expect("a transient row closes", f.shown(), "plain");
    expect("a transient row tells the sender it expired", f.told.join("|"), "copied:expired");

    f = fakeNotifications(); rows = RowLifecycle.create(f);
    var before = arrive(rows, sender("before"), 20, "before");
    var flash = arrive(rows, sender("flash"), 21, "flash", { transient: true });
    rows.panelOpened();
    var during = arrive(rows, sender("during"), 22, "during");
    expect("opening the panel takes every row", rows.inDeck(before.key) || rows.inDeck(flash.key), false);
    expect("a row that arrives in the open panel stays there", rows.inDeck(during.key), false);
    expect("the deck counts no panel rows", rows.groupCount("app:chat"), 0);
    rows.panelClosed(); f.flush();
    expect("closing the panel closes transient rows only", f.shown(), "during|before");
    expect("panel rows do not return to the deck", rows.inDeck(before.key), false);

    f = fakeNotifications(); rows = RowLifecycle.create(f);
    var gone = sender("gone");
    var goneRow = arrive(rows, gone, 30, "gone");
    rows.noteHeight(goneRow.key, 120);
    expect("a new height moves the layout", rows.noteHeight(goneRow.key, 140), true);
    expect("the same height does not", rows.noteHeight(goneRow.key, 140.2), false);
    rows.dismiss(goneRow.key); rows.dismiss(goneRow.key); f.flush();
    expect("dismiss closes once", f.shown() + "|" + f.told.join(","), "|gone:dismissed");
    rows.senderClosed(goneRow.key, gone); f.flush();
    expect("the sender's own close after a dismiss is a no-op", f.told.length + "|" + f.list.length, "1|0");
    expect("a closed row forgets its height", rows.height(goneRow.key), 0);
    var reborn = arrive(rows, sender("reborn"), 30, "reborn");
    expect("a closed id comes back as a new row", reborn.fresh && reborn.key !== goneRow.key, true);

    f = fakeNotifications(); rows = RowLifecycle.create(f);
    var old = sender("old"), current = sender("current");
    var oldRow = arrive(rows, old, 40, "old");
    rows.senderClosed(oldRow.key, sender("stranger")); f.flush();
    expect("a stale sender close is ignored", f.shown(), "old");
    rows.senderClosed(oldRow.key, old);
    var newRow = arrive(rows, current, 40, "current");
    f.flush();
    expect("the sender's close removes the row", f.shown(), "current");
    expect("the sender's close tells nobody", f.told.length, 0);
    var replaced = arrive(rows, current, 40, "current, edited");
    expect("a reused id still maps to its live row", replaced.key + "|" + f.shown(), newRow.key + "|current, edited");

    f = fakeNotifications(); rows = RowLifecycle.create(f);
    var slack1 = arrive(rows, sender("s1"), 50, "s1", { groupKey: "app:slack" });
    var mail = arrive(rows, sender("m"), 51, "m", { groupKey: "app:mail" });
    var slack2 = arrive(rows, sender("s2"), 52, "s2", { groupKey: "app:slack" });
    expect("the deck counts its rows", rows.groupCount("app:slack"), 2);
    expect("each deck fronts its newest row", Object.keys(rows.deckFrontKeys()).sort().join("|"), [slack2.key, mail.key].sort().join("|"));
    rows.expire(slack1.key);
    rows.closeGroup("app:slack"); f.flush();
    expect("closing a deck takes its panel rows too", f.shown(), "m");
    expect("closing a deck tells each sender", f.told.sort().join("|"), "s1:dismissed|s2:dismissed");
    rows.activated(mail.key); f.flush();
    expect("an action closes the row as activated", f.told.indexOf("m:activated") >= 0 && f.list.length === 0, true);

    f = fakeNotifications(); rows = RowLifecycle.create(f);
    arrive(rows, sender("q1"), 60, "q1", { groupKey: "app:quiet" });
    arrive(rows, sender("loud"), 61, "loud", { groupKey: "app:loud" });
    rows.silenceWhere(function(row) { return row.groupKey === "app:quiet"; });
    expect("silencing removes at once", f.shown(), "loud");
    expect("silencing dismisses the sender", f.told.join("|"), "q1:dismissed");
    arrive(rows, sender("loud2"), 62, "loud2");
    rows.clear();
    expect("clear empties the list", f.list.length + "|" + rows.keys().length, "0|0");
    expect("clear dismisses every sender", f.told.slice(1).sort().join("|"), "loud2:dismissed|loud:dismissed");

    // PanelCursor — the keyboard cursor the notifications, audio and
    // bluetooth panels share, driven the way their key handlers drive it.
    // What each cursor handed back as a sideways move it could not make.
    var blocked = [];
    function cursorOver(stops) {
      var made = suite.panelCursor.createObject(null, { stops: stops });
      blocked = [];
      made.sidewaysBlocked.connect(function(stop, dx) { blocked.push(stop.id + ":" + dx); });
      return made;
    }
    function where(cur) { return cur.cursorId + "@" + cur.cursorCol; }
    var abc = [{ id: "a" }, { id: "b" }, { id: "c" }];

    var cur = cursorOver(abc);
    expect("a panel cursor opens hidden", where(cur) + "|" + cur.index, "@0|-1");
    cur.stops = [{ id: "x" }].concat(abc);
    expect("a hidden cursor stays hidden when rows change", cur.cursorId, "");
    expect("waking shows the cursor", cur.wake("b") + "|" + where(cur), "true|b@0");
    expect("waking a shown cursor does nothing", cur.wake("c") + "|" + where(cur), "false|b@0");
    cur = cursorOver(abc);
    cur.wake("gone");
    expect("waking on a missing stop shows the first", where(cur), "a@0");
    cur = cursorOver([]);
    expect("nothing to wake on", cur.wake("a") + "|" + cur.cursorId, "false|");

    cur = cursorOver(abc);
    cur.select("c"); cur.moveRow(1);
    expect("down stops at the last row", where(cur), "c@0");
    cur.moveRow(-1); cur.moveRow(-1); cur.moveRow(-1);
    expect("up stops at the first row", where(cur), "a@0");
    cur.last();
    expect("last", where(cur), "c@0");

    cur = cursorOver([{ id: "dev", count: 2 }, { id: "card", home: -1, count: 2 }]);
    cur.select("dev"); cur.moveCol(1);
    expect("right moves to the second column", where(cur), "dev@1");
    cur.moveCol(1);
    expect("right past the last column is handed back", where(cur) + "|" + blocked.join(","), "dev@1|dev:1");
    cur.moveRow(1);
    expect("a row selectable before its buttons starts on itself", where(cur), "card@-1");
    cur.moveCol(-1);
    expect("left past the row itself is handed back", where(cur) + "|" + blocked.join(","), "card@-1|dev:1,card:-1");
    cur.select("dev", 5);
    expect("a column out of range clamps", where(cur), "dev@1");

    cur = cursorOver(abc);
    cur.select("b");
    cur.stops = [{ id: "c" }, { id: "a" }, { id: "b" }];
    expect("the cursor follows its stop when rows reorder", where(cur) + "|" + cur.index, "b@0|2");
    cur.stops = [{ id: "c" }, { id: "a" }, { id: "z" }, { id: "y" }];
    expect("a removed stop hands the cursor to the one in its place", where(cur), "z@0");
    cur.select("y");
    cur.stops = [{ id: "c" }, { id: "a" }];
    expect("removing the last stop moves the cursor up", where(cur), "a@0");

    cur = cursorOver([{ id: "dev", count: 2 }]);
    cur.select("dev", 1);
    cur.stops = [{ id: "dev", count: 1 }];
    expect("a row losing its button pulls the cursor in", where(cur), "dev@0");
    cur.stops = [];
    expect("no rows hides the cursor", where(cur), "@0");
    cur.stops = abc;
    expect("rows coming back leave it hidden", cur.cursorId, "");

    cur = cursorOver([{ id: "card", home: -1 }]);
    cur.countOf = function(stop) { return 3; };
    cur.select("card", 2);
    expect("countOf decides a row's columns", where(cur), "card@2");

    if (failures === 0) {
      console.log("ALL PASSED");
    } else {
      console.log(failures + " FAILURES");
    }
    Qt.quit();
  }
}
