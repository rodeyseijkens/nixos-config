// Pure functions over notifications: what to keep from one, and how to write
// an update through to the row a card draws.
.pragma library
.import "Security.js" as Security
.import "Markup.js" as Markup
.import "Detect.js" as Detect

var QSIMAGE = /^image:\/\/qsimage\/[0-9]+\/[0-9]+$/

// Everything a card draws and a history entry needs, read defensively from an
// arbitrary sender.
function snapshot(n, key, urgencyEnum) {
  var expire = n.expireTimeout === undefined || n.expireTimeout === null
    ? -1 : Number(n.expireTimeout)
  if (!isFinite(expire)) expire = -1
  // `-i some-icon` arrives as image "image://icon/some-icon": a theme name to
  // look up, not a picture (drawn raw it is a checkerboard). Pull the name out
  // before the qsimage check discards it. An absolute path (Chromium's site
  // icon) is kept as that path, once it passes Security.localImagePath.
  var img = Security.bounded(n.image, 256)
  var named = ""
  if (img.indexOf("image://icon/") === 0 && !/^image:\/\/icon\/(?:\/|file:)/i.test(img)) {
    named = img.substring("image://icon/".length)
    img = ""
  } else if (!QSIMAGE.test(img)) {
    // Read whole: a path cut short names another file.
    img = Security.localImagePath(n.image)
  }
  var hints = n.hints || {}
  var raw = { app: Security.bounded(n.appName, Security.MAX_APP_NAME), summary: Security.bounded(n.summary, Security.MAX_SUMMARY),
              body: Security.bounded(n.body, Security.MAX_BODY) }
  // The real source, and the body with the browser's origin anchor lifted off.
  // Detection scans the lifted body so Chrome does not offer to open the site
  // it announced itself with.
  var id = Markup.identify(raw)
  var found = Detect.scan(id.summary, id.body)
  // The hint may arrive as a list, which normalise() would read as no string.
  var argv = Security.parseExecArgv(hints["shell-exec-argv"])
  var actions = Security.parseExecActions(hints["shell-actions"])
  return normalise({
    key: key,
    originalId: n.id || 0,
    // A terminal relaying a notification owns a window; its pid says which.
    senderPid: Number(hints["sender-pid"] || 0) || 0,
    execArgv: argv ? JSON.stringify(argv) : "",
    execActions: actions ? JSON.stringify(actions) : "",
    hasInlineReply: n.hasInlineReply === true,
    inlineReplyPlaceholder: Security.bounded(n.inlineReplyPlaceholder, Security.MAX_ACTION_LABEL),
    glyph: hints["shell-glyph"],
    transient: hints["transient"] === true || hints["transient"] === 1,
    app: raw.app,
    // Else the desktop-entry hint, which names the app's .desktop file and so,
    // usually, its icon. normalise() drops it when it is a path (Chrome's).
    appIcon: Security.bounded(n.appIcon || named || n.desktopEntry, 256),
    summary: id.summary,
    body: id.body,
    // What the sender sent, so a replay keeps the source anchor.
    rawBody: raw.body,
    source: id.source,
    code: found.code,
    codes: found.codes,
    phone: found.phone,
    phones: found.phones,
    link: found.link,
    image: img,
    urgency: typeof n.urgency === "number" ? n.urgency : urgencyEnum.Normal,
    expireTimeout: expire,
    ts: Date.now() / 1000
  })
}

// The fields an in-place update (replaces_id) must write through to the row.
var ROLES = ["originalId", "senderPid", "execArgv", "execActions", "hasInlineReply", "inlineReplyPlaceholder", "glyph", "transient", "app", "appIcon", "summary", "body", "rawBody", "bodyRich",
             "bodyLine", "source", "groupKey", "image", "urgency",
             "expireTimeout", "duration", "ts",
             "code", "codes", "phone", "phones", "link"]

function applyTo(model, index, row) {
  var current = model.get(index)
  for (var i = 0; i < ROLES.length; i++) {
    var role = ROLES[i]
    if (current[role] !== row[role]) model.setProperty(index, role, row[role])
  }
}

// Every field a row can have, with its default. A ListModel fixes its roles
// from the first row it sees and silently drops keys that row lacked, so every
// row goes through normalise() and carries every field.
var SHAPE = {
  key: "", originalId: 0, senderPid: 0, execArgv: "", execActions: "", hasInlineReply: false, inlineReplyPlaceholder: "", glyph: "", transient: false, app: "", appIcon: "", summary: "", body: "",
  bodyRich: "", bodyLine: "", rawBody: "", source: "", groupKey: "", image: "",
  code: "", codes: "", phone: "", phones: "", link: "",
  urgency: 1, expireTimeout: -1, duration: 0, ts: 0,
  restored: false
}

function normalise(row) {
  var out = {}
  for (var k in SHAPE) {
    var value = row ? row[k] : undefined
    if (typeof SHAPE[k] === "string") out[k] = Security.bounded(value, Security.MAX_BODY)
    else if (typeof SHAPE[k] === "number") out[k] = typeof value === "number" && isFinite(value) ? value : SHAPE[k]
    else out[k] = value === true
  }
  out.app = out.app.slice(0, Security.MAX_APP_NAME)
  out.summary = out.summary.slice(0, Security.MAX_SUMMARY)
  out.source = out.source.slice(0, Security.MAX_SOURCE)
  out.appIcon = /^[a-zA-Z0-9_.-]{1,256}$/.test(out.appIcon) ? out.appIcon : ""
  out.link = Security.safeHttpUrl(out.link)
  out.glyph = Security.safeGlyph(out.glyph)
  var argv = Security.parseExecArgv(out.execArgv)
  out.execArgv = argv ? JSON.stringify(argv) : ""
  var actions = Security.parseExecActions(out.execActions)
  out.execActions = actions ? JSON.stringify(actions) : ""
  out.codes = out.codes.split(" ").slice(0, Security.MAX_CODES).join(" ")
  out.phones = out.phones.split(" ").slice(0, 2).join(" ")
  // qsimage is in-process pixels; anything else must be a local path the
  // policy accepts, kept in its one canonical spelling.
  out.image = QSIMAGE.test(out.image) ? out.image : Security.localImagePath(out.image)
  // Derived fields are recomputed, never trusted: a stored row from an older
  // build picks up today's rendering and grouping rules.
  out.bodyRich = Markup.render(out.body)
  out.bodyLine = Markup.oneLine(out.body)
  out.groupKey = Markup.regroup(out)
  return out
}

// What a redacted row says, stored in English like any stored value and
// translated where it is shown.
var REDACTED_SUMMARY = "Verification notification"
var REDACTED_BODY = "[redacted]"

function redacted(row) {
  return !!row && row.summary === REDACTED_SUMMARY && (row.body === REDACTED_BODY || row.bodyLine === REDACTED_BODY)
}
