pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Quickshell.Io

Item {
  id: root

  property bool active: false
  property var player: null
  property string requestedKey: ""
  property var response: null
  property real position: 0

  readonly property string trackKey: {
    if (!active || !player || !player.trackTitle || !player.trackArtist) return ""
    var duration = player.lengthSupported ? Math.round(player.length) : 0
    return JSON.stringify([player.trackTitle, player.trackArtist, player.trackAlbum || "", duration])
  }
  readonly property var lines: response && response.key === trackKey ? response.lines : []
  readonly property bool timed: lines.length > 0 && lines[0].t >= 0 && player?.positionSupported === true
  readonly property string currentLine: {
    if (!timed) return lines.length > 0 ? lines[0].text : ""
    for (var i = lines.length - 1; i >= 0; i--) {
      if (lines[i].t <= position + 0.05) return lines[i].text
    }
    return ""
  }

  function requestTrack() {
    requestedKey = trackKey
  }

  function syncPosition() {
    position = player?.positionSupported === true ? player.position : 0
  }

  onTrackKeyChanged: Qt.callLater(requestTrack)
  onPlayerChanged: syncPosition()

  function commandFor(key) {
    var track = JSON.parse(key)
    var args = [
      "curl", "-fsS", "--max-time", "12",
      "-A", "fuzi-shell/1.0 (https://github.com/fuzi)",
      "-H", "Accept: application/json",
      "-G", "https://lrclib.net/api/get",
      "--data-urlencode", "track_name=" + track[0],
      "--data-urlencode", "artist_name=" + track[1]
    ]
    if (track[2]) args.push("--data-urlencode", "album_name=" + track[2])
    if (track[3] >= 1 && track[3] <= 3600)
      args.push("--data-urlencode", "duration=" + track[3])
    return args
  }

  function parseLrc(raw) {
    var lines = []
    var chunks = raw.split(/\r?\n/)
    for (var i = 0; i < chunks.length; i++) {
      // One line can carry multiple timestamps; an empty cue clears the bar.
      var stamp = /\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]/g
      var stamps = []
      var match
      var end = 0
      while ((match = stamp.exec(chunks[i])) !== null) {
        stamps.push(Number(match[1]) * 60 + Number(match[2]) + (match[3] ? Number("0." + match[3]) : 0))
        end = stamp.lastIndex
      }
      var text = chunks[i].slice(end).trim()
      for (var j = 0; j < stamps.length; j++) lines.push({ t: stamps[j], text: text })
    }
    return lines.sort(function(a, b) { return a.t - b.t })
  }

  function parseLyrics(raw) {
    var data
    try { data = JSON.parse(raw) } catch (e) { return [] }
    if (!data || data.instrumental) return []
    var synced = typeof data.syncedLyrics === "string" ? parseLrc(data.syncedLyrics) : []
    if (synced.some(function(line) { return line.text !== "" })) return synced
    var plain = typeof data.plainLyrics === "string" ? data.plainLyrics.split(/\r?\n/) : []
    var firstLine = plain.find(function(line) { return line.trim() !== "" })
    return firstLine ? [{ t: -1, text: firstLine.trim() }] : []
  }

  // Replacing the delegate stops the previous request. Also check its key
  // because stdout can finish while a track change is being processed.
  Instantiator {
    model: root.requestedKey ? [root.requestedKey] : []
    delegate: Process {
      id: request
      required property string modelData

      command: root.commandFor(modelData)
      running: true
      stdout: StdioCollector {
        onStreamFinished: {
          if (request.modelData !== root.trackKey) return
          root.syncPosition()
          root.response = { key: request.modelData, lines: root.parseLyrics(text) }
        }
      }
    }
  }

  Connections {
    target: root.player
    function onPositionChanged() { root.syncPosition() }
    function onPositionSupportedChanged() { root.syncPosition() }
    function onIsPlayingChanged() { root.syncPosition() }
  }

  Timer {
    interval: 250
    repeat: true
    running: root.timed && root.player?.isPlaying === true
    onTriggered: root.syncPosition()
  }
}
