import QtQuick

// A notification card wired to NotificationService: what every surface does
// with a card, said once. The deck (ToastHost.qml) and the panel
// (PanelContent.qml) set only where the card sits and how it is drawn there.
Toast {
  id: card

  now: NotificationService.now
  actions: {
    NotificationService.refsRevision;
    return NotificationService.actionsFor(row.key);
  }
  snoozeChoices: NotificationService.snoozeOptions()
  groupCount: NotificationService.groupCountFor(row)

  onTargetHeightChanged: NotificationService.noteHeight(row.key, targetHeight)
  Component.onCompleted: NotificationService.noteHeight(row.key, targetHeight)

  onExpired: NotificationService.expire(row.key)
  // The close control on a shut stack closes the stack. In the panel every
  // row is the panel's, so no card there fronts a shut stack.
  onDismissed: NotificationService.dismissStackFor(row)
  onActivated: NotificationService.activate(row.key)
  onGroupToggled: NotificationService.toggleGroupFor(row)
  onSnoozeRequested: function(duration) { NotificationService.snoozeSource(row, duration) }
  onReplySubmitted: function(text) {
    if (NotificationService.sendInlineReply(row.key, text))
      NotificationService.dismiss(row.key)
  }
  onActionInvoked: function(identifier) { NotificationService.invokeAction(row.key, identifier) }
  onExecInvoked: function(index) { NotificationService.runExecAction(row.key, index) }
  onCodeCopied: function(code) { NotificationService.copyCode(code) }
}
