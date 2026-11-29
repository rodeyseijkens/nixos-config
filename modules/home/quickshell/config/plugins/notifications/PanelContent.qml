import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../"
import "../../services"
import "."

// Active notifications, quiet controls and config-backed preferences. Closed
// notifications are discarded; there is no Recent or History view.
//
// Keyboard: the panel takes keys as it opens (SUPER+N). ↑↓/jk move between
// the header, cards and snoozed sources; ←→/hl step through a card's buttons;
// Enter does what a click would; Backspace/Delete dismisses; 1–9 runs a card's
// numbered button; s opens its snooze menu; Alt+C clears all, Alt+D toggles Do
// Not Disturb, Alt+S shows settings; Esc closes.
Item {
  id: root

  property var bar: null
  property var settings: ({})
  property var defaultSettings: NotificationService.defaultSettings
  property string moduleName: "notifications"
  property bool showSettings: false

  readonly property var snoozeRows: {
    var out = []
    for (var key in NotificationService.snoozes)
      out.push({ key: key, until: NotificationService.snoozes[key] })
    return out.sort(function(a, b) { return a.key.localeCompare(b.key) })
  }
  readonly property bool hasAnything: NotificationService.toastRows.length > 0 || snoozeRows.length > 0

  readonly property string stateLine: {
    var bits = []
    if (NotificationService.dnd)
      bits.push("Do Not Disturb")
    else
      bits.push(NotificationService.toastRows.length + " active")
    if (snoozeRows.length > 0)
      bits.push(snoozeRows.length + (snoozeRows.length === 1 ? " source snoozed" : " sources snoozed"))
    return bits.join(" · ")
  }

  // The panel grows with its cards instead of reserving a fixed hole, up to
  // the height the screen can spare. Beyond that the list itself scrolls.
  readonly property real maxPanelHeight: Math.max(Style.space(360), Screen.height - Style.space(120))

  readonly property real activeListHeight: {
    var rows = NotificationService.toastRows
    var total = 0
    for (var i = 0; i < rows.length; i++) {
      total += (NotificationService.heights[rows[i].key] || Style.space(72))
      if (i < rows.length - 1)
        total += Style.spacing.sm
    }
    return Math.min(total, maxPanelHeight - Style.space(220))
  }

  implicitWidth: Style.space(380)
  implicitHeight: Math.min(maxPanelHeight, content.implicitHeight + Style.spacing.panelPadding * 2)

  function timeLeft(until) {
    var mins = Math.max(1, Math.ceil((Number(until) - Date.now() / 1000) / 60))
    if (mins < 60) return mins + "m"
    var hours = Math.floor(mins / 60)
    var rest = mins % 60
    return rest ? hours + "h " + rest + "m" : hours + "h"
  }

  // ------------------------------------------------------------ keyboard --
  // Everything the cursor can rest on, top to bottom (see Ui/PanelCursor.qml).
  readonly property var headerControls: showSettings ? ["settings"]
    : NotificationService.toastRows.length > 0 ? ["clear", "settings", "dnd"] : ["settings", "dnd"]

  readonly property var stops: {
    var out = [{ id: "header", count: headerControls.length }]
    if (showSettings)
      return out.concat([{ id: "set:countdown" }, { id: "set:sensitive" }, { id: "set:shareOffer" }])
    if (NotificationService.sharePrompt)
      out.push({ id: "share", count: NotificationService.snoozeOptions().length + 1 })
    var rows = NotificationService.toastRows
    // A card is selectable itself (column -1) before its buttons.
    for (var i = 0; i < rows.length; i++)
      out.push({ id: "card:" + rows[i].key, kind: "card", key: rows[i].key, index: i, home: -1 })
    for (var j = 0; j < snoozeRows.length; j++)
      out.push({ id: "snooze:" + snoozeRows[j].key, kind: "snooze", key: snoozeRows[j].key })
    if (snoozeRows.length > 1)
      out.push({ id: "wakeAll" })
    return out
  }

  PanelCursor {
    id: cursor
    stops: root.stops
    // A card's columns are its buttons, or its snooze choices while that
    // menu is open; both live on the delegate.
    countOf: function(stop) {
      if (!stop) return 0
      if (stop.kind !== "card") return stop.count !== undefined ? stop.count : 1
      var item = root.cardItem(stop)
      if (!item) return 0
      return item.snoozeMenuOpen ? item.snoozeChoices.length : item.allDeeds.length
    }
    onMoved: {
      var stop = cursor.current
      if (stop && stop.kind === "card") list.positionViewAtIndex(stop.index, ListView.Contain)
      // A snooze menu belongs to the card it was opened on.
      for (var i = 0; i < list.count; i++) {
        var item = list.itemAtIndex(i)
        if (item && item.snoozeMenuOpen && !item.selected) item.snoozeMenuOpen = false
      }
    }
    onSidewaysBlocked: function(stop, dx) {
      if (stop.id.indexOf("set:") === 0) root.adjustSetting(stop.id, dx)
    }
  }

  function cardItem(stop) {
    return stop && stop.kind === "card" ? list.itemAtIndex(stop.index) : null
  }

  // PanelHost calls this every time the panel opens.
  function open() {
    var rows = NotificationService.toastRows
    if (rows.length > 0) cursor.select("card:" + rows[0].key)
    else cursor.select("header")
    focusKeys()
  }

  function focusKeys() {
    Qt.callLater(function() { keys.forceActiveFocus() })
  }

  onShowSettingsChanged: cursor.select("header", headerControls.indexOf("settings"))

  function runHeader(control) {
    if (control === "clear") NotificationService.clear()
    else if (control === "settings") root.showSettings = !root.showSettings
    else if (control === "dnd") NotificationService.toggleDnd()
  }

  function adjustSetting(id, dir) {
    if (id === "set:countdown")
      NotificationService.updateSettings({ showCountdown: !NotificationService.option("showCountdown") })
    else if (id === "set:shareOffer")
      NotificationService.updateSettings({ offerSnoozeWhenSharing: !NotificationService.option("offerSnoozeWhenSharing") })
    else if (id === "set:sensitive") {
      var values = ["off", "mask", "redact"]
      var at = values.indexOf(NotificationService.option("sensitiveFilter"))
      NotificationService.updateSettings({ sensitiveFilter: values[(at + (dir < 0 ? -1 : 1) + values.length) % values.length] })
    }
  }

  function activateCursor() {
    var stop = cursor.current
    var col = cursor.cursorCol
    if (!stop) return
    if (stop.id === "header") { runHeader(headerControls[col]); return }
    if (stop.id === "share") {
      var options = NotificationService.snoozeOptions()
      if (col < options.length) NotificationService.snoozeAll(options[col].value)
      NotificationService.dismissSharePrompt()
      return
    }
    if (stop.kind === "card") {
      var item = cardItem(stop)
      if (!item) return
      if (item.snoozeMenuOpen) {
        var choice = col >= 0 ? item.snoozeChoices[col] : null
        item.snoozeMenuOpen = false
        cursor.cursorCol = -1
        if (choice) item.snoozeRequested(choice.value)
        return
      }
      if (col >= 0) { item.doDeed(item.allDeeds[col]); return }
      // Same as a click: a closed stack opens first, anything else is
      // activated, which takes you to its window, so the panel steps aside.
      if (!item.expanded && item.deckFront && item.groupCount > 1) { item.groupToggled(); return }
      item.activated()
      OverlayPanels.close()
      return
    }
    if (stop.kind === "snooze") { NotificationService.unsnoozeSource(stop.key); return }
    if (stop.id === "wakeAll") { NotificationService.unsnoozeAll(); return }
    if (stop.id.indexOf("set:") === 0) adjustSetting(stop.id, 1)
  }

  function deleteAtCursor() {
    var stop = cursor.current
    if (!stop) return
    if (stop.kind === "snooze") { NotificationService.unsnoozeSource(stop.key); return }
    if (stop.kind !== "card") return
    // Hand the cursor to the next card (or the one above) before this one
    // goes, so clearing a run of cards is one key held down.
    var rows = NotificationService.toastRows
    var next = rows[stop.index + 1] || rows[stop.index - 1]
    NotificationService.dismiss(stop.key)
    if (next) cursor.select("card:" + next.key)
    else cursor.select("header")
  }

  function toggleSnoozeMenu() {
    var item = cardItem(cursor.current)
    if (!item) return
    item.snoozeMenuOpen = !item.snoozeMenuOpen
    cursor.cursorCol = item.snoozeMenuOpen ? 0 : -1
  }

  function backOut() {
    var item = cardItem(cursor.current)
    if (item && item.snoozeMenuOpen) { toggleSnoozeMenu(); return }
    OverlayPanels.close()
  }

  function handleText(t, modifiers) {
    var key = t.toLowerCase()
    if (modifiers & Qt.AltModifier) {
      if (key === "c") NotificationService.clear()
      else if (key === "d") NotificationService.toggleDnd()
      else if (key === "s") root.showSettings = !root.showSettings
      return
    }
    if (modifiers & (Qt.ControlModifier | Qt.MetaModifier)) return
    var item = cardItem(cursor.current)
    if (!item) return
    if (t === "s") { toggleSnoozeMenu(); return }
    var n = "123456789".indexOf(t)
    if (n >= 0 && !item.snoozeMenuOpen && n < item.allDeeds.length) item.doDeed(item.allDeeds[n])
  }

  PanelKeyCatcher {
    id: keys
    anchors.fill: parent
    backspaceDeletes: true
    onMoveRequested: function(dx, dy) { dy !== 0 ? cursor.moveRow(dy) : cursor.moveCol(dx) }
    onJumpRequested: function(direction) { direction < 0 ? cursor.first() : cursor.last() }
    onActivateRequested: root.activateCursor()
    onDeleteRequested: root.deleteAtCursor()
    onCloseRequested: root.backOut()
    onTextKey: function(t, modifiers) { root.handleText(t, modifiers) }
  }

  function bellGlyph() {
    if (NotificationService.dnd) return "\u{f009b}"      // bell off
    if (snoozeRows.length > 0) return "\u{f00a0}"        // bell with Z
    return "\u{f009a}"                                   // bell
  }

  BorderSurface {
    anchors.fill: parent
    color: Colors.base01
    borderSpec: Border.flat(Colors.base04, 1)
    radius: Style.cornerRadius

    Column {
      id: content
      anchors.fill: parent
      anchors.margins: Style.spacing.panelPadding
      spacing: Style.spacing.sm

      PanelHero {
        width: parent.width
        title: root.showSettings ? "Notification settings" : "Notifications"
        meta: root.showSettings ? "PREFERENCES" : root.stateLine
        foreground: Colors.base05
        iconOpacity: NotificationService.dnd || root.snoozeRows.length > 0 ? 1 : 0.75

        iconComponent: Component {
          Item {
            implicitWidth: Style.font.displayLarge
            implicitHeight: Style.font.displayLarge

            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: root.bellGlyph()
              color: NotificationService.dnd ? Commons.Color.urgent
                   : root.snoozeRows.length > 0 ? Commons.Color.notifications.countdown
                   : Colors.base05
              font.family: Style.font.family
              font.pixelSize: Style.font.displayLarge
            }
          }
        }

        trailingControl: Component {
          Row {
            spacing: Style.space(4)

            PanelActionButton {
              anchors.verticalCenter: parent.verticalCenter
              visible: !root.showSettings && NotificationService.toastRows.length > 0
              iconText: "\u{f0187}"
              tooltipText: "Clear all notifications (Alt+C)"
              hasCursor: cursor.at("header", root.headerControls.indexOf("clear"))
              foreground: Colors.base05
              onClicked: NotificationService.clear()
            }

            PanelActionButton {
              anchors.verticalCenter: parent.verticalCenter
              iconText: root.showSettings ? "\u{f0141}" : "\u{f0493}"
              tooltipText: root.showSettings ? "Done" : "Notification settings (Alt+S)"
              hasCursor: cursor.at("header", root.headerControls.indexOf("settings"))
              foreground: Colors.base05
              onClicked: root.showSettings = !root.showSettings
            }

            ToggleSwitch {
              anchors.verticalCenter: parent.verticalCenter
              visible: !root.showSettings
              // On means notifications come through; off is Do Not Disturb.
              checked: !NotificationService.dnd
              hasCursor: cursor.at("header", root.headerControls.indexOf("dnd"))
              onToggled: NotificationService.toggleDnd()
            }
          }
        }
      }

      // ---------------------------------------------------------- settings --
      Column {
        width: parent.width
        spacing: Style.spacing.sm
        visible: root.showSettings

        PanelSeparator { foreground: Colors.base05; width: parent.width }

        PanelSectionHeader {
          text: "PREFERENCES"
          foreground: Colors.base05
        }

        Row {
          width: parent.width
          height: Style.spacing.controlHeight
          spacing: Style.spacing.sm
          Text {
            width: parent.width - countdown.width - parent.spacing
            text: "Expiry progress bar"
            color: Colors.base05
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            anchors.verticalCenter: parent.verticalCenter
          }
          ToggleSwitch {
            id: countdown
            hasCursor: cursor.at("set:countdown")
            checked: NotificationService.option("showCountdown")
            onToggled: NotificationService.updateSettings({ showCountdown: !NotificationService.option("showCountdown") })
          }
        }

        Row {
          width: parent.width
          height: Style.spacing.controlHeight
          spacing: Style.spacing.sm
          Text {
            width: parent.width - sensitive.width - parent.spacing
            text: "Sensitive text"
            color: Colors.base05
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            anchors.verticalCenter: parent.verticalCenter
          }
          Button {
            id: sensitive
            text: NotificationService.option("sensitiveFilter")
            hasCursor: cursor.at("set:sensitive")
            bordered: true
            onClicked: {
              var values = ["off", "mask", "redact"]
              var at = values.indexOf(NotificationService.option("sensitiveFilter"))
              NotificationService.updateSettings({ sensitiveFilter: values[(at + 1) % values.length] })
            }
          }
        }

        Row {
          width: parent.width
          height: Style.spacing.controlHeight
          spacing: Style.spacing.sm
          Text {
            width: parent.width - shareOffer.width - parent.spacing
            text: "Offer snooze while sharing"
            color: Colors.base05
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            anchors.verticalCenter: parent.verticalCenter
          }
          ToggleSwitch {
            id: shareOffer
            hasCursor: cursor.at("set:shareOffer")
            checked: NotificationService.option("offerSnoozeWhenSharing")
            onToggled: NotificationService.updateSettings({ offerSnoozeWhenSharing: !NotificationService.option("offerSnoozeWhenSharing") })
          }
        }

        PanelSeparator { foreground: Colors.base05; width: parent.width }

        PanelSectionHeader {
          text: "KEYBOARD"
          foreground: Colors.base05
        }

        Repeater {
          model: [
            { keys: "↑↓  j k", what: "Move between cards" },
            { keys: "←→  h l", what: "Step through a card's buttons" },
            { keys: "Enter", what: "Open, or press the highlighted button" },
            { keys: "⌫  Del", what: "Dismiss the highlighted card" },
            { keys: "1–9", what: "Press a card's numbered button" },
            { keys: "s", what: "Snooze menu for the highlighted card" },
            { keys: "Alt+C", what: "Clear all notifications" },
            { keys: "Alt+D", what: "Toggle Do Not Disturb" },
            { keys: "Alt+S", what: "Show or hide these settings" },
            { keys: "Esc", what: "Close the panel" }
          ]
          Row {
            required property var modelData
            width: parent.width
            spacing: Style.spacing.sm
            Text {
              id: keyLabel
              width: Style.space(84)
              text: modelData.keys
              textFormat: Text.PlainText
              color: Commons.Color.accent
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              font.bold: true
            }
            Text {
              width: parent.width - keyLabel.width - parent.spacing
              text: modelData.what
              textFormat: Text.PlainText
              color: Qt.darker(Colors.base05, 1.2)
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              elide: Text.ElideRight
            }
          }
        }
      }

      // ------------------------------------------------------- sharing offer --
      Column {
        width: parent.width
        visible: !root.showSettings && NotificationService.sharePrompt
        spacing: Style.spacing.xs

        PanelSeparator { foreground: Colors.base05; width: parent.width }
        PanelSectionHeader {
          text: "SHARING DETECTED"
          foreground: Colors.base05
        }
        Text {
          width: parent.width
          text: "Snooze notifications while sharing?"
          color: Qt.darker(Colors.base05, 1.4)
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.WordWrap
        }
        Row {
          spacing: Style.spacing.xs
          Repeater {
            model: NotificationService.snoozeOptions()
            Button {
              required property var modelData
              required property int index
              text: modelData.label
              hasCursor: cursor.at("share", index)
              bordered: true
              fontSize: Style.font.caption
              verticalPadding: Style.spacing.hairline
              onClicked: {
                NotificationService.snoozeAll(modelData.value)
                NotificationService.dismissSharePrompt()
              }
            }
          }
          Button {
            text: "Not now"
            hasCursor: cursor.at("share", NotificationService.snoozeOptions().length)
            bordered: true
            fontSize: Style.font.caption
            verticalPadding: Style.spacing.hairline
            onClicked: NotificationService.dismissSharePrompt()
          }
        }
      }

      // ------------------------------------------------------ active cards --
      Column {
        width: parent.width
        spacing: Style.spacing.xs
        visible: !root.showSettings

        PanelSeparator { foreground: Colors.base05; width: parent.width }

        Item {
          width: parent.width
          height: Math.max(activeHeading.implicitHeight, Style.space(18))

          PanelSectionHeader {
            id: activeHeading
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "ACTIVE · " + NotificationService.toastRows.length
            foreground: Colors.base05
          }
        }

        Text {
          width: parent.width
          visible: NotificationService.toastRows.length === 0
          text: "No active notifications."
          color: Qt.darker(Colors.base05, 1.4)
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.WordWrap
        }

        ListView {
          id: list
          width: parent.width
          height: root.activeListHeight
          visible: NotificationService.toastRows.length > 0
          clip: true
          spacing: Style.spacing.sm
          boundsBehavior: Flickable.StopAtBounds
          model: ScriptModel { values: NotificationService.toastRows }

          delegate: Toast {
            id: liveCard
            required property var modelData
            // A delegate can outlive its row for a frame while it leaves;
            // the empty snapshot keeps every binding below from reading null.
            row: modelData || ({})
            selected: cursor.at("card:" + row.key)
            deedCursor: selected ? cursor.cursorCol : -1
            // The reply field took the keys; give them back when it closes.
            onReplyOpenChanged: if (!replyOpen) root.focusKeys()
            cardWidth: ListView.view ? ListView.view.width : Style.space(300)
            place: ({ y: 0, scale: 1, opacity: 1, z: 1, front: true, hidden: false, height: 0 })
            scene: null
            sole: true
            // A transient row keeps its own clock even while the panel is
            // open, so it cannot become permanent just because it was read.
            paused: row.transient !== true
            now: NotificationService.now
            actions: {
              NotificationService.refsRevision;
              return NotificationService.actionsFor(row.key);
            }
            snoozeChoices: NotificationService.snoozeOptions()
            expanded: NotificationService.openGroup === "" || NotificationService.openGroup === NotificationService.groupKeyFor(row)
            groupCount: NotificationService.groupCountFor(row)
            deckFront: true
            onTargetHeightChanged: NotificationService.noteHeight(row.key, targetHeight)
            Component.onCompleted: NotificationService.noteHeight(row.key, targetHeight)
            onExpired: NotificationService.expire(row.key)
            onActivated: NotificationService.activate(row.key)
            onDismissed: NotificationService.dismiss(row.key)
            onGroupToggled: NotificationService.toggleGroupFor(row)
            onActionInvoked: function(identifier) { NotificationService.invokeAction(row.key, identifier); }
            onExecInvoked: function(index) { NotificationService.runExecAction(row.key, index); }
            onCodeCopied: function(code) { NotificationService.copyCode(code); }
            onReplySubmitted: function(text) {
              if (NotificationService.sendInlineReply(row.key, text))
                NotificationService.dismiss(row.key)
            }
            onSnoozeRequested: function(duration) { NotificationService.snoozeSource(row, duration) }
          }
        }
      }

      // ---------------------------------------------------- snoozed sources --
      Column {
        width: parent.width
        spacing: Style.spacing.xs
        visible: !root.showSettings

        PanelSeparator { foreground: Colors.base05; width: parent.width }

        PanelSectionHeader {
          text: "SNOOZED SOURCES"
          foreground: Colors.base05
        }

        Text {
          width: parent.width
          visible: root.snoozeRows.length === 0
          text: "No snoozed sources. Snooze a source from its notification card."
          color: Qt.darker(Colors.base05, 1.4)
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.WordWrap
        }

        Repeater {
          model: root.snoozeRows
          Row {
            required property var modelData
            width: parent.width
            spacing: Style.spacing.sm
            Text {
              width: parent.width - wake.width - parent.spacing
              text: NotificationService.sourceLabel(modelData.key) + " · " + root.timeLeft(modelData.until)
              color: Colors.base05
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              elide: Text.ElideRight
              anchors.verticalCenter: parent.verticalCenter
            }
            Button {
              id: wake
              text: "Wake"
              hasCursor: cursor.at("snooze:" + modelData.key)
              bordered: true
              fontSize: Style.font.caption
              verticalPadding: Style.spacing.hairline
              onClicked: NotificationService.unsnoozeSource(modelData.key)
            }
          }
        }

        Button {
          visible: root.snoozeRows.length > 1
          text: "Wake all"
          hasCursor: cursor.at("wakeAll")
          bordered: true
          fontSize: Style.font.caption
          verticalPadding: Style.spacing.hairline
          onClicked: NotificationService.unsnoozeAll()
        }
      }
    }
  }
}
