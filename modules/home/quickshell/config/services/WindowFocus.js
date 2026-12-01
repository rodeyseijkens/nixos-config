.pragma library

// WindowFocus: bring a window forward from what a caller knows about it (the
// pid that owns it, or its app class), or switch workspace. Every request
// replaces the one before it: a click that lands while an earlier lookup is
// still running gets the answer, and the earlier click is dropped.
//
// The compositor sits behind two calls, so tests run this headless with a fake
// client list (tests/qml-tests/run.qml). Compositor.qml wires it to Hyprland:
//   compositor.listClients()   make sure a client listing is on its way; it
//                              lands in clientsListed(). Calling it while a
//                              listing is running must not start another.
//   compositor.dispatch(expr)  run an hl.dsp expression.

function create(compositor) {
  // The request the next client listing answers.
  var latest = null;

  function focusAddress(address) {
    compositor.dispatch('hl.dsp.focus({ window = "address:' + address + '" })');
  }

  function owns(request, client) {
    if (request.pid > 0) return Number(client.pid) === request.pid;
    var wanted = request.appClass.toLowerCase();
    return String(client["class"] || "").toLowerCase() === wanted
      || String(client.initialClass || "").toLowerCase() === wanted;
  }

  return {
    // request: { pid } or { appClass } (case-insensitive). otherwise() runs
    // when no window matches, or straight away when the request names
    // neither; either way the request still replaces an earlier one.
    focusWindow: function(request, otherwise) {
      var pid = Number(request && request.pid || 0);
      var appClass = String(request && request.appClass || "");
      var fallback = typeof otherwise === "function" ? otherwise : null;
      if (pid <= 0 && !appClass) {
        latest = null;
        if (fallback) fallback();
        return;
      }
      latest = { pid: pid, appClass: appClass, otherwise: fallback };
      compositor.listClients();
    },

    focusWorkspace: function(id) {
      latest = null;
      compositor.dispatch("hl.dsp.focus({ workspace = " + Math.floor(Number(id)) + " })");
    },

    // clientsJson: `hyprctl -j clients` output. Anything unreadable counts as
    // no windows, so the caller's fallback still runs.
    clientsListed: function(clientsJson) {
      var request = latest;
      latest = null;
      if (!request) return;
      var clients = [];
      try { clients = JSON.parse(clientsJson); } catch (e) {}
      if (!Array.isArray(clients)) clients = [];
      // The window the user was in most recently wins when several match;
      // Hyprland numbers that history from 0, and a window outside it has none.
      function recency(client) {
        var rank = Number(client.focusHistoryID);
        return rank >= 0 ? rank : Infinity;
      }
      var best = null;
      for (var i = 0; i < clients.length; i++) {
        var client = clients[i];
        if (!client || !client.address || !owns(request, client)) continue;
        if (!best || recency(client) < recency(best)) best = client;
      }
      if (best) focusAddress(best.address);
      else if (request.otherwise) request.otherwise();
    }
  };
}
