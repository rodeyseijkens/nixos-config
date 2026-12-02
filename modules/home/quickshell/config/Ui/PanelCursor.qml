import QtQuick

// PanelCursor: a panel's keyboard cursor, held as data. The panel lists what
// the cursor can rest on as `stops`, top to bottom, and asks `at()` in its
// bindings whether a control has it. Moving, clamping and surviving a model
// change (a row removed under the cursor) live here, so a panel only says what
// its stops are and what Enter or Delete does on each.
//
// A stop is a row: { id, count, home, ...anything the panel wants back }.
//   id     stable across model changes ("card:<key>", "header"), so the cursor
//          stays on the same thing when rows above it come and go
//   count  columns in the row (buttons side by side); 1 when omitted
//   home   the first column: 0, or -1 when the row itself is selectable
//          before its buttons (a card whose actions sit inside it)
// When a row's column count lives in a delegate rather than the model, set
// `countOf` to read it.
//
// A panel can open with no cursor showing (cursorId ""): it stays hidden
// through model changes until something selects a stop, and wake() spends
// the first key press on showing it rather than moving it.
//
// Usage, with PanelKeyCatcher turning keys into these calls:
//   PanelCursor { id: cursor; stops: root.stops }
//   PanelKeyCatcher {
//     onMoveRequested: function(dx, dy) { dy ? cursor.moveRow(dy) : cursor.moveCol(dx) }
//     onJumpRequested: function(d) { d < 0 ? cursor.first() : cursor.last() }
//     onActivateRequested: root.activate(cursor.current, cursor.cursorCol)
//   }
//   Button { hasCursor: cursor.at("header", 0) }
QtObject {
  id: root

  property var stops: []
  property var countOf: function(stop) { return stop && stop.count !== undefined ? stop.count : 1 }

  property string cursorId: ""
  property int cursorCol: 0
  // Where the cursor last was, so a removed row hands it to the one that
  // took its place.
  property int _lastIndex: 0

  readonly property int index: indexOf(cursorId)
  readonly property var current: index >= 0 ? stops[index] : null

  // After every cursor change, for scrolling the stop into view.
  signal moved()
  // A sideways move with no column to go to, for rows where Left/Right
  // adjust a value instead (a setting cycling through its choices).
  signal sidewaysBlocked(var stop, int dx)

  function indexOf(id) {
    for (var i = 0; i < stops.length; i++)
      if (stops[i].id === id) return i
    return -1
  }

  function homeOf(stop) { return stop && stop.home !== undefined ? stop.home : 0 }
  function lastColOf(stop) { return Math.max(homeOf(stop), countOf(stop) - 1) }

  // True when the cursor is on stop `id`, and on column `col` if given.
  function at(id, col) {
    return cursorId === id && (col === undefined || cursorCol === col)
  }

  function select(id, col) {
    var i = indexOf(id)
    if (i < 0) return
    var stop = stops[i]
    cursorId = id
    cursorCol = Math.max(homeOf(stop), Math.min(col === undefined ? homeOf(stop) : col, lastColOf(stop)))
    _lastIndex = i
    moved()
  }

  // Put the cursor on a column of the current stop, clamped to its columns:
  // for a panel whose row just changed width (a menu opened inside it).
  function setCol(col) {
    if (current) select(cursorId, col)
  }

  function selectIndex(i, col) {
    if (stops.length === 0) { cursorId = ""; cursorCol = 0; return }
    select(stops[Math.max(0, Math.min(i, stops.length - 1))].id, col)
  }

  // Up and down stop at the ends rather than wrapping: a held key settles on
  // the first or last row instead of spinning past it.
  function moveRow(dy) {
    if (stops.length === 0) return
    selectIndex(index < 0 ? 0 : index + dy)
  }

  function moveCol(dx) {
    var stop = current
    if (!stop) { selectIndex(0); return }
    var next = cursorCol + dx
    if (next < homeOf(stop) || next > lastColOf(stop)) { sidewaysBlocked(stop, dx); return }
    cursorCol = next
    moved()
  }

  // Show the cursor on stop `id` (the first stop when `id` is missing) if it
  // is not showing yet. True when it woke, so the key that woke it does
  // nothing else.
  function wake(id) {
    if (index >= 0 || stops.length === 0) return false
    if (indexOf(id) >= 0) select(id)
    else selectIndex(0)
    return true
  }

  function first() { selectIndex(0) }
  function last() { selectIndex(stops.length - 1) }

  // Keep the cursor on the same stop when it survives, on the stop that took
  // its place when it doesn't, and within the stop's columns either way. A
  // cursor that is not showing stays hidden.
  function reconcile() {
    if (cursorId === "") return
    if (stops.length === 0) { cursorId = ""; cursorCol = 0; return }
    var i = indexOf(cursorId)
    if (i < 0) { selectIndex(_lastIndex); return }
    _lastIndex = i
    var stop = stops[i]
    var col = Math.max(homeOf(stop), Math.min(cursorCol, lastColOf(stop)))
    if (col !== cursorCol) cursorCol = col
  }

  onStopsChanged: reconcile()
}
