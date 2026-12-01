.pragma library
.import "Layout.js" as Layout

// RowLifecycle: every notification row from arrival to close, in one place.
//
// A row arrives (new, or replacing one the sender still holds), may be muted
// on the way in, leaves the deck for the panel when it expires or is read
// there, and closes when someone dismisses it, acts on it, or the sender
// withdraws it. A transient row ("Copied to clipboard") closes instead of
// parking in the panel. All per-row state lives here: the snapshot, the
// sender's live object, whether the panel has taken it over, and the card's
// measured height.
//
// The outside world sits behind four ports, so tests run this headless
// (tests/qml-tests/run.qml) and NotificationService.qml wires them to Qt:
//   display.insert(row)          a new row goes on top of the list
//   display.update(key, row)     write a changed row through to its card
//   display.remove(key)          a row leaves the list
//   display.clear()
//   sender.close(ref, reason)    tell the sender its notification closed:
//                                "expired", or "dismissed"/"activated"
//   sender.release(ref)          stop tracking a sender object we dropped
//   later(fn)                    run fn once the current event is handled
//   changed(refs)                rows or deck membership changed; refs is
//                                true when a sender object came or went
//
// Rows are newest first. Keys are ours; originalId is the sender's id, which
// a replace (replaces_id) reuses while the sender still holds the row.

function create(ports) {
  var display = ports.display;
  var sender = ports.sender;
  var order = [];          // row keys, newest first
  var rows = {};           // key -> row snapshot
  var refs = {};           // key -> the sender's live notification object
  var originalKeys = {};   // sender's id -> key
  var panelOnly = {};      // key -> true once the panel has taken the row
  var heights = {};        // key -> measured card height
  var panelOpen = false;
  var seed = 0;

  function has(key) { return order.indexOf(key) >= 0; }

  function nextKey() {
    var key;
    do {
      seed += 1;
      key = "n" + Date.now().toString(36) + seed.toString(36);
    } while (rows[key] || refs[key]);
    return key;
  }

  function forget(key) {
    var row = rows[key];
    if (row && row.originalId && originalKeys[row.originalId] === key)
      delete originalKeys[row.originalId];
    delete refs[key];
    delete rows[key];
    delete panelOnly[key];
    delete heights[key];
  }

  function drop(key) {
    var at = order.indexOf(key);
    if (at >= 0) {
      order.splice(at, 1);
      display.remove(key);
    }
    forget(key);
  }

  // Closing waits for the current event, so the card that asked finishes
  // handling its click first; by then the row may already be gone.
  function close(key, reason) {
    var ref = refs[key];
    ports.later(function() {
      if (!has(key)) return;
      drop(key);
      ports.changed(true);
      if (ref) sender.close(ref, reason);
    });
  }

  function keysWhere(test) {
    return order.filter(function(key) { return test(rows[key]); });
  }

  function groupKeyOf(key) { return Layout.groupKeyFor(rows[key]); }

  function expire(key) {
    if (!has(key)) return;
    var row = rows[key];
    row.duration = 0;
    display.update(key, row);
    if (row.transient === true) {
      close(key, "expired");
      return;
    }
    panelOnly[key] = true;
    ports.changed(false);
  }

  return {
    // makeRow(key) builds the snapshot for the key the row will have, and
    // mutedFor(row) says whether quiet keeps it off screen. fresh is true when
    // this sender object is new to us, so the caller starts watching it.
    arrive: function(ref, originalId, makeRow, mutedFor) {
      var id = Number(originalId) || 0;
      var held = id ? originalKeys[id] : "";
      var existing = held && refs[held] ? held : "";
      var key = existing || nextKey();
      var row = makeRow(key);
      var previous = refs[key];
      refs[key] = ref;
      if (previous && previous !== ref) sender.release(previous);
      rows[key] = row;
      if (!existing && id) originalKeys[id] = key;
      if (mutedFor(row)) {
        drop(key);
        sender.release(ref);
        ports.changed(true);
        return { key: key, fresh: !existing };
      }
      if (has(key)) {
        display.update(key, row);
      } else {
        order.unshift(key);
        display.insert(row);
      }
      // Anything that arrives while the panel is open was read there.
      if (panelOpen) panelOnly[key] = true;
      ports.changed(true);
      return { key: key, fresh: !existing };
    },

    // The sender closed it (or the server dropped it). A stale object, one a
    // replace or a close already let go of, is ignored.
    senderClosed: function(key, ref) {
      if (refs[key] !== ref) return;
      delete refs[key];
      ports.changed(true);
      ports.later(function() {
        if (!has(key)) return;
        drop(key);
        ports.changed(true);
      });
    },

    // A card that times out leaves the desktop but stays in the panel; the
    // sender is not told. A transient row closes instead.
    expire: expire,

    dismiss: function(key) { if (has(key)) close(key, "dismissed"); },
    // The sender's action ran (or the card's own command did).
    activated: function(key) { close(key, "activated"); },

    // Every row of one deck, including those already in the panel.
    closeGroup: function(groupKey) {
      var keys = keysWhere(function(row) { return Layout.groupKeyFor(row) === groupKey; });
      for (var i = 0; i < keys.length; i++) close(keys[i], "dismissed");
    },

    // Quiet took over (Do Not Disturb, a snooze): the rows go now, and the
    // senders are told they were dismissed.
    silenceWhere: function(test) {
      var keys = keysWhere(test);
      if (!keys.length) return;
      for (var i = 0; i < keys.length; i++) {
        var ref = refs[keys[i]];
        drop(keys[i]);
        if (ref) sender.close(ref, "dismissed");
      }
      ports.changed(true);
    },

    clear: function() {
      for (var i = 0; i < order.length; i++) {
        var ref = refs[order[i]];
        if (ref) sender.close(ref, "dismissed");
      }
      order = [];
      rows = {};
      refs = {};
      originalKeys = {};
      panelOnly = {};
      heights = {};
      display.clear();
      ports.changed(true);
    },

    // Opening the panel takes over every row on screen; they never return to
    // the deck. Closing it takes the transient rows with it, since the
    // panel's cards were the only clock they had.
    panelOpened: function() {
      panelOpen = true;
      var changed = false;
      for (var i = 0; i < order.length; i++) {
        if (panelOnly[order[i]]) continue;
        panelOnly[order[i]] = true;
        changed = true;
      }
      if (changed) ports.changed(false);
    },
    panelClosed: function() {
      panelOpen = false;
      var keys = keysWhere(function(row) { return row.transient === true; });
      for (var i = 0; i < keys.length; i++) expire(keys[i]);
    },

    // True when the height changed enough to move the layout.
    noteHeight: function(key, height) {
      var value = Math.max(1, Number(height) || 0);
      if (Math.abs((heights[key] || 0) - value) < 0.5) return false;
      heights[key] = value;
      return true;
    },

    has: has,
    row: function(key) { return rows[key] || null; },
    ref: function(key) { return refs[key] || null; },
    keys: function() { return order.slice(); },
    inDeck: function(key) { return has(key) && !panelOnly[key]; },
    height: function(key) { return heights[key] || 0; },
    heights: function() { return Object.assign({}, heights); },

    // Rows still on the desktop in one deck.
    groupCount: function(groupKey) {
      var count = 0;
      for (var i = 0; i < order.length; i++)
        if (!panelOnly[order[i]] && groupKeyOf(order[i]) === groupKey) count += 1;
      return count;
    },

    // The card each deck shows in front: its newest row still on the desktop.
    deckFrontKeys: function() {
      var out = {}, seen = {};
      for (var i = 0; i < order.length; i++) {
        var key = order[i];
        if (panelOnly[key]) continue;
        var group = groupKeyOf(key);
        if (seen[group]) continue;
        seen[group] = true;
        out[key] = true;
      }
      return out;
    }
  };
}
