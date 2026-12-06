import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "fuzi.media"

  readonly property var mediaService: bar?.shell?.firstPartyServiceFor("fuzi.media")
  readonly property var activePlayer: mediaService ? mediaService.activePlayer : null
  readonly property var sourcePlayers: mediaService ? mediaService.sourcePlayers : []

  readonly property bool hasMedia: mediaService?.hasMedia === true
  readonly property bool playing: activePlayer?.isPlaying === true
  readonly property string title: mediaService?.title || ""
  readonly property string artist: mediaService?.artist || ""
  readonly property string trackText: [title, artist].filter(Boolean).join(" — ")
  readonly property color popupForeground: bar ? bar.foreground : Commons.Color.foreground

  property bool popupOpen: false
  readonly property bool opened: popupOpen
  property var cavaLevels: []
  property real recordAngle: 0

  function open() { if (bar) popupOpen = true }
  function close() { popupOpen = false }
  function updateCava(line) {
    var values = String(line || "").trim().split(/[; ,]+/)
    var next = []
    for (var i = 0; i < values.length; i++) {
      var value = Number(values[i])
      if (!isNaN(value)) next.push(Math.max(0, Math.min(1, value / 100)))
    }
    if (next.length > 0) cavaLevels = next
  }
  function cavaLevel(index) {
    if (!root.playing) return 0.12
    return root.cavaLevels.length > index ? Math.min(1, root.cavaLevels[index] * 1.25) : 0.12
  }
  readonly property real labelPadding: Style.space(8)
  readonly property int minLabelWidth: Style.space(44)
  readonly property real openPanelIndicatorWidth: barLabel.visible ? barLabel.paintedWidth : button.glyphPaintedWidth

  implicitWidth: vertical ? barSize : Math.max(Style.bar.iconSlot,
    Math.min(Style.space(480), Math.max(minLabelWidth, Math.ceil(barLabel.implicitWidth)) + 2 * labelPadding))
  implicitHeight: vertical ? Style.bar.iconSlot : barSize

  BarIconButton {
    id: button
    anchors.fill: parent
    clip: true
    bar: root.bar
    text: barLabel.visible ? "" : "󰝚"
    hasVisualContent: true
    tooltipText: root.trackText || (barLabel.visible ? "" : "Nothing playing")

    Text {
      id: barLabel
      anchors.fill: parent
      anchors.leftMargin: root.labelPadding
      anchors.rightMargin: root.labelPadding
      visible: !root.vertical && width >= root.minLabelWidth
      text: root.mediaService?.lyricLine || root.trackText || "♫  Nothing playing"
      textFormat: Text.PlainText
      color: button.foreground
      font.family: button.fontFamily
      font.pixelSize: Style.font.body
      renderType: Text.NativeRendering
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      elide: Text.ElideRight
      maximumLineCount: 1
      transform: Translate { id: labelOffset }

      Behavior on text {
        enabled: !root.vertical
        SequentialAnimation {
          ParallelAnimation {
            NumberAnimation { target: barLabel; property: "opacity"; to: 0; duration: 90; easing.type: Easing.InQuad }
            NumberAnimation { target: labelOffset; property: "y"; to: -Style.space(3); duration: 90; easing.type: Easing.InQuad }
          }
          // Swap the text while hidden without replacing its binding.
          PropertyAction {}
          PropertyAction { target: labelOffset; property: "y"; value: Style.space(4) }
          ParallelAnimation {
            NumberAnimation { target: barLabel; property: "opacity"; to: 1; duration: 150; easing.type: Easing.OutCubic }
            NumberAnimation { target: labelOffset; property: "y"; to: 0; duration: 150; easing.type: Easing.OutCubic }
          }
        }
      }
    }

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.MiddleButton) {
        if (root.activePlayer && root.mediaService) root.mediaService.runAction("next", false)
      } else {
        if (root.opened) root.close()
        else root.open()
      }
    }

    onWheelMoved: function(delta) {
      if (!root.activePlayer || !root.mediaService) return
      root.mediaService.runAction(delta > 0 ? "previous" : "next", false)
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    centerOnBar: true
    contentWidth: popup.fittedContentWidth(Style.space(360))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      anchors.fill: parent
      spacing: Style.space(10)

      Row {
        id: visualizer
        width: parent.width
        height: Style.space(100)
        spacing: Style.space(28)

        Item {
          id: record
          width: Style.space(82)
          height: width
          anchors.verticalCenter: parent.verticalCenter
          rotation: root.recordAngle
          transform: Translate { x: Style.space(4) }

          BorderSurface {
            anchors.fill: parent
            radius: Style.spacing.labelGap
            clip: true
            color: "#161616"
            borderSpec: Border.controlSpec("normal", root.popupForeground, Commons.Color.accent)

            Image {
              anchors.fill: parent
              anchors.margins: Style.space(5)
              source: root.activePlayer && root.activePlayer.trackArtUrl ? root.activePlayer.trackArtUrl : ""
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              opacity: source !== "" ? 0.9 : 0
            }

            Repeater {
              model: 4
              Rectangle {
                required property int index
                width: parent.width - Style.space(16) - index * Style.space(12)
                height: 1
                radius: 1
                anchors.centerIn: parent
                rotation: index * 45
                color: Util.alpha(root.popupForeground, 0.18)
              }
            }

            Rectangle {
              anchors.centerIn: parent
              width: Style.space(14)
              height: width
              radius: width / 2
              color: root.popupForeground
              border.color: Commons.Color.accent
              border.width: Style.space(2)
            }
          }
        }

        Item {
          id: visualizerInfo
          width: parent.width - record.width - parent.spacing
          height: parent.height
          anchors.verticalCenter: parent.verticalCenter

          Row {
            id: spectrumRow
            width: parent.width
            height: Style.space(52)
            spacing: Style.space(4)
            anchors.verticalCenter: parent.verticalCenter

            Repeater {
              model: 28

              Rectangle {
                required property int index
                width: Math.max(2, Style.space(3))
                height: Style.space(8) + root.cavaLevel(index) * Style.space(45)
                anchors.verticalCenter: parent.verticalCenter
                radius: width / 2
                color: index % 4 === 0 ? Commons.Color.accent : root.popupForeground
                opacity: root.playing ? 0.95 : 0.35

              }
            }
          }

        }
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(6)

        Button {
          iconText: "󰒮"
          width: Style.space(40)
          height: Style.space(36)
          foreground: root.popupForeground
          bordered: true
          horizontalPadding: Style.spacing.controlPaddingX
          verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
          enabled: root.activePlayer?.canGoPrevious === true
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("previous", false, root.mediaService.playerKey(root.activePlayer))
        }

        Button {
          iconText: root.playing ? "󰏤" : "󰐊"
          width: Style.space(40)
          height: Style.space(36)
          foreground: root.popupForeground
          bordered: true
          horizontalPadding: Style.spacing.controlPaddingX
          verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
          iconSize: Style.font.iconLarge
          enabled: !!(root.activePlayer && (root.activePlayer.canTogglePlaying || root.activePlayer.canPlay || root.activePlayer.canPause))
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("playPause", false, root.mediaService.playerKey(root.activePlayer))
        }

        Button {
          iconText: "󰒭"
          width: Style.space(40)
          height: Style.space(36)
          foreground: root.popupForeground
          bordered: true
          horizontalPadding: Style.spacing.controlPaddingX
          verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
          enabled: root.activePlayer?.canGoNext === true
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("next", false, root.mediaService.playerKey(root.activePlayer))
        }
      }

      // Track label
      Column {
        width: parent.width
        spacing: Style.space(2)
        visible: root.hasMedia

        Text {
          width: parent.width
          text: root.title || "Unknown track"
          color: root.popupForeground
          font.family: button.fontFamily
          font.pixelSize: Style.font.body
          font.bold: true
          elide: Text.ElideRight
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.NoWrap
        }
        Text {
          width: parent.width
          text: root.artist
          color: Qt.darker(root.popupForeground, 1.4)
          font.family: button.fontFamily
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight
          horizontalAlignment: Text.AlignHCenter
          visible: text !== ""
        }
      }

      PanelSeparator {
        visible: root.sourcePlayers.length > 0
        foreground: root.popupForeground
      }

      Column {
        id: sourceList
        visible: root.sourcePlayers.length > 0
        width: parent.width
        spacing: Style.space(4)

        Repeater {
          model: root.sourcePlayers

          BorderSurface {
            id: sourceRow
            required property var modelData

            readonly property var player: modelData
            readonly property bool selected: !!root.activePlayer && !!player
              && root.mediaService.playerKey(root.activePlayer) === root.mediaService.playerKey(player)
            readonly property string sourceTitle: player ? (player.trackTitle || player.identity || player.desktopEntry || "Media source") : "Media source"
            readonly property string sourceDetail: player && player.trackArtist ? player.trackArtist : (player && player.identity ? player.identity : "")

            width: sourceList.width
            height: sourceInner.implicitHeight + Style.space(10)
            radius: Style.spacing.labelGap
            color: selected ? Style.selectedFillFor(root.popupForeground, Commons.Color.accent) : "transparent"
            borderSpec: selected ? Border.controlSpec("selected", root.popupForeground, Commons.Color.accent) : Border.none()

            Row {
              id: sourceInner
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              anchors.leftMargin: sourceRow.borderLeft + Style.space(8)
              anchors.rightMargin: sourceRow.borderRight + Style.space(8)
              spacing: Style.space(8)

              Text {
                text: sourceRow.player && sourceRow.player.isPlaying ? "󰏤" : "󰐊"
                color: root.popupForeground
                font.family: button.fontFamily
                font.pixelSize: Style.font.body
                width: Style.space(18)
                horizontalAlignment: Text.AlignHCenter
                anchors.verticalCenter: parent.verticalCenter
              }

              Column {
                width: parent.width - Style.space(26)
                spacing: Style.space(1)
                anchors.verticalCenter: parent.verticalCenter

                Text {
                  text: sourceRow.sourceTitle
                  color: root.popupForeground
                  font.family: button.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  font.bold: sourceRow.selected
                  elide: Text.ElideRight
                  width: parent.width
                }

                Text {
                  text: sourceRow.sourceDetail
                  color: Qt.darker(root.popupForeground, 1.5)
                  font.family: button.fontFamily
                  font.pixelSize: Style.font.caption
                  elide: Text.ElideRight
                  width: parent.width
                  visible: text !== ""
                }
              }
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: if (root.mediaService) root.mediaService.selectPlayer(root.mediaService.playerKey(sourceRow.player))
            }
          }
        }
      }
    }
  }

  Timer {
    interval: 40
    repeat: true
    running: root.popupOpen && root.playing
    onTriggered: root.recordAngle = (root.recordAngle + 2.4) % 360
  }

  Process {
    id: cavaProc
    command: ["cava", "-p", Quickshell.env("FUZI_PATH") + "/config/cava/fuzi-media.conf"]
    running: root.popupOpen && root.playing
    stdout: SplitParser { onRead: function(line) { root.updateCava(line) } }
    onRunningChanged: if (!running) root.cavaLevels = []
  }
}
