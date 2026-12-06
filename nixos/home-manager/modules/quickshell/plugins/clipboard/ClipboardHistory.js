function parseList(raw) {
  var rows = []
  var lines = String(raw || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var scope = lines[i].slice(0, 2)
    if (scope !== "p\t" && scope !== "h\t") continue
    var pinned = scope === "p\t"
    var line = lines[i].slice(2)
    var tab = line.indexOf("\t")
    if (tab < 1) continue
    var id = line.slice(0, tab)
    if (!/^\d+$/.test(id)) continue

    var summary = line.slice(tab + 1)
    var binary = /^\[\[ binary data (.+) \]\]$/.exec(summary)
    var image = binary && / \w+ \d+x\d+$/.test(binary[1])
    var type = image ? "image" : binary ? "binary" : decodeFileUri(summary) ? "file" : "text"
    var label = image ? "Image · " + binary[1] : binary ? "Binary data · " + binary[1] : summary
    rows.push({ id: id, key: (pinned ? "p:" : "h:") + id, pinned: pinned, type: type, label: label })
  }
  return rows
}

function decodeFileUri(uri) {
  var value = String(uri || "").trim()
  if (value.indexOf("file://") !== 0) return ""

  var path = value.substring(7)
  if (path.indexOf("localhost/") === 0) path = path.substring(9)
  if (path.charAt(0) !== "/") return ""

  try { return decodeURIComponent(path) } catch (e) { return path }
}

function filePaths(text) {
  var lines = text.trim().split(/\r?\n/)
  var paths = []
  for (var i = 0; i < lines.length; i++) {
    var path = decodeFileUri(lines[i])
    if (!path) return []
    paths.push(path)
  }
  return paths
}

function parsePreview(raw) {
  if (raw.indexOf("data:image/") === 0) return { image: raw, path: "", text: "" }
  var header = "text/plain\n"
  if (raw.indexOf(header) !== 0) return null
  var text = raw.slice(header.length)
  var paths = filePaths(text)
  var imagePath = paths.length === 1 && /\.(png|jpe?g|webp|gif|bmp|tiff?)$/i.test(paths[0]) ? paths[0] : ""
  return { image: "", path: imagePath, text: paths.length ? paths.join("\n") : text }
}

function displayRows(history, query, limit) {
  var needle = String(query || "").trim().toLowerCase()
  var pins = []
  var rows = []
  for (var i = 0; i < history.length; i++) {
    var entry = history[i]
    var searchable = entry.label + (entry.type === "image" ? " screenshot photo" : "")
    if (needle && searchable.toLowerCase().indexOf(needle) < 0) continue
    if (entry.pinned) pins.push(entry)
    else if (rows.length < limit) rows.push(entry)
  }
  return pins.concat(rows)
}

if (typeof module !== "undefined") {
  module.exports = {
    parseList: parseList,
    parsePreview: parsePreview,
    displayRows: displayRows
  }
}
