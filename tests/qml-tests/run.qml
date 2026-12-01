// Unit tests for the shell modules that run without Quickshell (services/Lib.qml,
// services/WindowFocus.js, the elsewhen model) — headless via the qtdeclarative
// `qml` runner: `nix develop tests -c qml-test`. The tests
// cross the same interface callers do; expected values are hand-computed.
import QtQml
import "lib"
import "../../modules/home/quickshell/config/services/WindowFocus.js" as WindowFocus
import "../../modules/home/quickshell/config/plugins/panels/elsewhen/Model.js" as ElsewhenModel

QtObject {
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

    if (failures === 0) {
      console.log("ALL PASSED");
    } else {
      console.log(failures + " FAILURES");
    }
    Qt.quit();
  }
}
