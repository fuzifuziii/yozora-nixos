import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQml.Models
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ClipboardHistory.js" as ClipboardHistory

Item {
  id: root

  property string sourceDir: ""
  property bool opened: false
  property string filterText: ""
  property int selectedIndex: 0
  property bool cursorActive: false
  property bool clearConfirmOpen: false
  property var history: []
  property var rows: []
  property string historyToken: ""
  property string rawHistory: ""
  property string historyError: ""
  property string actionError: ""
  property bool pinJumpPending: false
  readonly property var selectedEntry: rows[selectedIndex] || null
  readonly property var selectionPreview: previewReader.object?.preview ?? null
  readonly property string selectionImage: selectionPreview?.image || (selectionPreview?.path ? Util.fileUrl(selectionPreview.path) : "")
  readonly property string helperPath: (sourceDir || Quickshell.shellDir + "/plugins/clipboard") + "/cliphist.sh"
  // Shares the [menu] surface tokens — themes that style the menu also
  // style the clipboard. Selected-row colors composed in the
  // singleton so consumers drop them straight into Rectangle bindings.
  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  property color scrim: Commons.Color.menu.scrim
  property color selectedBackground: Commons.Color.menu.selectedBackground
  property color selectedText: Commons.Color.menu.selectedText
  readonly property int cornerRadius: Style.cornerRadius
  property string fontFamily: Style.font.menuFamily
  property int contentMargin: Style.spacing.panelPadding
  property int headerHeight: Math.max(Style.space(34), Style.font.title + Style.spacing.controlPaddingY * 2)
  property int contentSpacing: Style.spacing.md
  property int cardWidth: Math.min(Style.space(875), panel.width - Style.gapsOut * 2)
  property int cardHeight: Math.min(Style.space(600), panel.height - Style.gapsOut * 2)
  property int rowHeight: Math.max(Style.space(50), Style.font.body + Style.font.caption + Style.spacing.rowPaddingX * 2)

  function open(payloadJson) {
    root.filterText = ""
    root.selectedIndex = 0
    root.cursorActive = true
    root.historyToken = ""
    root.rawHistory = ""
    root.history = []
    root.rows = []
    root.historyError = ""
    root.actionError = ""
    root.pinJumpPending = false
    root.opened = true
    root.disarmPointer()
    root.refreshHistory()
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.cancelClearHistory()
    root.opened = false
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open("{}")
  }

  function cliphistCommand(action, entry) {
    var args = ["bash", root.helperPath, action]
    if (action === "list") args.push(root.historyToken)
    else if (entry) args.push(entry.id, entry.type, entry.pinned ? "pin" : "history")
    return args
  }

  function loadHistory(raw) {
    var header = raw.indexOf("\n")
    if (header < 0) return // no changes since the last poll
    root.historyToken = raw.slice(0, header)
    var list = raw.slice(header + 1)
    if (list === root.rawHistory) return
    var selectedKey = root.selectedEntry?.key
    var jumpToTop = root.pinJumpPending
    root.rawHistory = list
    root.history = ClipboardHistory.parseList(list)
    root.pinJumpPending = false
    if (jumpToTop) root.selectedIndex = 0
    root.rebuildDisplay(jumpToTop ? "" : selectedKey)
    if (jumpToTop) Qt.callLater(function() { resultList.positionViewAtBeginning() })
  }

  function refreshHistory() {
    if (root.opened && !historyProc.running && !actionProc.running) historyProc.running = true
  }

  function runAction(action, entry) {
    if (actionProc.running) return
    root.actionError = ""
    actionProc.action = action
    actionProc.command = root.cliphistCommand(action, entry)
    actionProc.running = true
  }

  function requestClearHistory() {
    if (!root.history.some(function(entry) { return !entry.pinned })) return
    clearConfirm.selectedIndex = 1
    root.clearConfirmOpen = true
  }

  function cancelClearHistory() {
    root.clearConfirmOpen = false
    root.disarmPointer()
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function confirmClearHistory() {
    root.selectedIndex = 0
    root.cursorActive = false
    root.cancelClearHistory()
    root.runAction("wipe")
  }

  function removeDisplayIndex(index) {
    var entry = root.rows[index]
    if (!entry) return
    if (entry.pinned) {
      root.actionError = "Unpin this entry before deleting it"
      return
    }
    root.disarmPointer()
    root.runAction("delete", entry)
  }

  function togglePin(index) {
    var entry = root.rows[index]
    if (!entry) return
    root.selectAbsolute(index)
    root.runAction(entry.pinned ? "unpin" : "pin", entry)
  }

  function rebuildDisplay(selectedKey) {
    root.rows = ClipboardHistory.displayRows(root.history, root.filterText, 50)
    var position = selectedKey ? root.rows.findIndex(function(entry) { return entry.key === selectedKey }) : -1
    root.selectedIndex = position >= 0 ? position : Math.max(0, Math.min(root.selectedIndex, root.rows.length - 1))

    Qt.callLater(function() {
      if (root.rows.length > 0) resultList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
    })
  }

  function select(delta) {
    var count = root.rows.length
    if (count === 0) return
    root.disarmPointer()
    if (!cursorActive) {
      cursorActive = true
      selectedIndex = delta < 0 ? count - 1 : 0
    } else {
      selectedIndex = (selectedIndex + delta + count) % count
    }
    resultList.positionViewAtIndex(selectedIndex, ListView.Contain)
  }

  function selectAbsolute(index) {
    if (root.rows.length === 0) return
    root.disarmPointer()
    root.cursorActive = true
    root.selectedIndex = Math.max(0, Math.min(index, root.rows.length - 1))
    resultList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
  }

  function setFilter(nextFilter) {
    root.actionError = ""
    root.filterText = nextFilter
    root.selectedIndex = 0
    root.cursorActive = true
    root.disarmPointer()
    root.rebuildDisplay()
  }

  function disarmPointer() {
    pointerGate.reset()
  }

  function selectFromPointer(index, item, mouse) {
    if (!pointerGate.moved(item, mouse)) return
    root.cursorActive = true
    root.selectedIndex = index
  }

  function copyIndex(index) {
    var entry = root.rows[index]
    if (entry) root.runAction("copy", entry)
  }

  function openIndex(index) {
    var entry = root.rows[index]
    if (!entry) return
    root.close()
    Quickshell.execDetached(root.cliphistCommand("open", entry))
  }

  PointerMoveGate {
    id: pointerGate
    referenceItem: card
  }

  // Session-level wl-paste watchers feed cliphist even while the picker is closed.
  Process {
    id: historyProc
    command: root.cliphistCommand("list")
    stdout: StdioCollector { id: historyOutput }
    onExited: function(exitCode) {
      if (!root.opened) return
      if (exitCode === 0) {
        root.historyError = ""
        root.loadHistory(historyOutput.text)
      } else {
        root.historyError = "Cannot read cliphist history"
        root.historyToken = ""
        root.rawHistory = ""
        root.history = []
        root.rebuildDisplay()
      }
    }
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.opened
    onTriggered: root.refreshHistory()
  }

  // Only decode the selected item. Switching rows destroys the old reader,
  // so a late result cannot be shown as the preview of another item.
  Instantiator {
    id: previewReader
    model: root.opened && root.selectedEntry ? [root.selectedEntry] : []
    delegate: Process {
      required property var modelData
      readonly property var preview: ClipboardHistory.parsePreview(previewOutput.text)
      command: root.cliphistCommand("preview", modelData)
      running: true
      stdout: StdioCollector { id: previewOutput }
    }
  }

  Process {
    id: actionProc
    property string action: ""
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.actionError = ({
          copy: "Could not copy this entry",
          pin: "Could not pin this entry",
          unpin: "Could not unpin this entry"
        })[action] || "Could not update cliphist history"
      } else if (action === "copy") {
        root.close()
      } else {
        if (action === "pin") root.pinJumpPending = true
        Qt.callLater(root.refreshHistory)
      }
    }
  }

  PanelWindow {
    id: panel
    visible: root.opened
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "fuzi-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.close()
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      radius: root.cornerRadius
      anchors.centerIn: parent
      color: root.background
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keyCatcher
        anchors.fill: parent
        z: root.clearConfirmOpen ? 20 : 0
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (root.clearConfirmOpen) {
            if (clearConfirm.handleKey(event)) event.accepted = true
            return
          }

          if (event.key === Qt.Key_Escape) {
            if (root.filterText) root.setFilter("")
            else root.close()
            event.accepted = true
          } else if (event.key === Qt.Key_P && event.modifiers === Qt.ControlModifier) {
            root.togglePin(root.selectedIndex)
            event.accepted = true
          } else if (Util.editsFilter(event, root.filterText)) {
            root.setFilter(Util.editedFilter(event, root.filterText))
            event.accepted = true
          } else if (event.key === Qt.Key_Delete) {
            if (event.modifiers & Qt.ShiftModifier) root.requestClearHistory()
            else root.removeDisplayIndex(root.selectedIndex)
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            root.select(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_Down) {
            root.select(1)
            event.accepted = true
          } else if (event.key === Qt.Key_PageUp) {
            root.select(-6)
            event.accepted = true
          } else if (event.key === Qt.Key_PageDown) {
            root.select(6)
            event.accepted = true
          } else if (event.key === Qt.Key_Home) {
            root.selectAbsolute(0)
            event.accepted = true
          } else if (event.key === Qt.Key_End) {
            root.selectAbsolute(root.rows.length - 1)
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.cursorActive && (event.modifiers & Qt.AltModifier)) root.openIndex(root.selectedIndex)
            else if (root.cursorActive) root.copyIndex(root.selectedIndex)
            else if (root.rows.length > 0) root.cursorActive = true
            event.accepted = true
          } else if (event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) {
            root.setFilter(root.filterText + event.text)
            event.accepted = true
          }
        }

        ConfirmDialog {
          id: clearConfirm

          anchors.fill: parent
          opened: root.clearConfirmOpen
          z: 10
          message: "Clear cliphist history? Pinned items are kept."
          confirmText: "Delete"
          background: root.background
          foreground: root.foreground
          scrim: root.scrim
          selectedBackground: root.selectedBackground
          selectedText: root.selectedText
          fontFamily: root.fontFamily
          cornerRadius: root.cornerRadius
          onCanceled: root.cancelClearHistory()
          onConfirmed: root.confirmClearHistory()
        }
      }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: root.contentSpacing

        Rectangle {
          width: parent.width
          height: root.headerHeight
          radius: root.cornerRadius
          color: "transparent"

          Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.actionError || root.filterText || Style.searchPlaceholder
            textFormat: Text.PlainText
            color: root.foreground
            opacity: root.actionError || root.filterText ? 1 : 0.58
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            elide: Text.ElideRight
          }
        }

        Item {
          width: parent.width
          height: parent.height - root.headerHeight - root.contentSpacing

          Row {
            anchors.fill: parent
            spacing: 0

            Item {
              width: parent.width / 2
              height: parent.height
              clip: true

              ListView {
                id: resultList
                anchors.fill: parent
                anchors.rightMargin: root.contentMargin
                model: root.rows
                clip: true
                spacing: Style.space(4)
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                  id: row
                  required property int index
                  required property var modelData

                  readonly property bool hasCursor: root.cursorActive && index === root.selectedIndex

                  width: ListView.view.width
                  height: root.rowHeight
                  radius: root.cornerRadius
                  color: hasCursor ? root.selectedBackground : "transparent"

                  Row {
                    anchors.left: parent.left
                    anchors.right: pinButton.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: Style.space(12)
                    anchors.rightMargin: Style.space(6)
                    anchors.topMargin: Style.space(8)
                    anchors.bottomMargin: Style.space(8)
                    spacing: Style.space(10)

                    Text {
                      id: typeIcon
                      visible: row.modelData.type !== "text"
                      width: visible ? parent.height : 0
                      height: parent.height
                      text: row.modelData.type === "image" ? "󰋩" : "󰈔"
                      color: row.hasCursor ? root.selectedText : root.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.title
                      horizontalAlignment: Text.AlignHCenter
                      verticalAlignment: Text.AlignVCenter
                    }

                    Text {
                      width: parent.width - (typeIcon.visible ? typeIcon.width + parent.spacing : 0)
                      height: parent.height
                      text: row.modelData.label
                      textFormat: Text.PlainText
                      color: row.hasCursor ? root.selectedText : root.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.title
                      opacity: row.modelData.type === "text" ? 1.0 : 0.72
                      elide: Text.ElideRight
                      wrapMode: Text.NoWrap
                      verticalAlignment: Text.AlignVCenter
                    }
                  }

                  MouseArea {
                    anchors.left: parent.left
                    anchors.right: pinButton.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: function(mouse) {
                      root.selectFromPointer(row.index, row, mouse)
                    }
                    onClicked: {
                      root.cursorActive = true
                      root.selectedIndex = row.index
                      root.copyIndex(row.index)
                    }
                  }

                  Button {
                    id: pinButton
                    anchors.right: parent.right
                    anchors.rightMargin: Style.space(6)
                    anchors.verticalCenter: parent.verticalCenter
                    iconText: "\uf08d"
                    iconSize: Style.font.body
                    fontFamily: root.fontFamily
                    foreground: row.hasCursor ? root.selectedText : root.foreground
                    horizontalPadding: Style.space(8)
                    verticalPadding: Style.space(4)
                    selected: row.modelData.pinned
                    enabled: !actionProc.running
                    opacity: selected || row.hasCursor || hot ? 1 : 0.55
                    tooltipText: selected ? "Unpin (Ctrl+P)" : "Pin (Ctrl+P)"
                    onClicked: root.togglePin(row.index)
                  }
                }
              }
            }

            Item {
              width: parent.width / 2
              height: parent.height
              clip: true

              Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Style.normalBorderWidth
                color: Util.alpha(root.border, 0.28)
              }

              Text {
                visible: root.selectedEntry !== null && !root.selectionImage
                anchors.fill: parent
                anchors.leftMargin: root.contentMargin
                anchors.rightMargin: 0
                anchors.topMargin: 0
                anchors.bottomMargin: 0
                text: root.selectionPreview?.text ?? root.selectedEntry?.label ?? ""
                textFormat: Text.PlainText
                color: root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.title
                wrapMode: Text.WrapAnywhere
                elide: Text.ElideRight
                verticalAlignment: Text.AlignTop
              }

              Image {
                visible: root.selectionImage !== ""
                anchors.fill: parent
                anchors.leftMargin: root.contentMargin
                anchors.rightMargin: 0
                anchors.topMargin: 0
                anchors.bottomMargin: 0
                source: root.selectionImage
                sourceSize.width: width
                sourceSize.height: height
                cache: false
                fillMode: Image.PreserveAspectFit
                verticalAlignment: Image.AlignTop
                asynchronous: true
                smooth: true
              }
            }
          }

          Column {
            anchors.centerIn: parent
            spacing: Style.space(8)
            visible: root.rows.length === 0

            Text {
              text: "󰅌"
              color: root.selectedText
              opacity: 0.8
              font.family: root.fontFamily
              font.pixelSize: Style.font.displayLarge
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
            }

            Text {
              text: root.historyError || (root.history.length === 0 ? "Clipboard is empty" : "No matches for “" + root.filterText + "”")
              textFormat: Text.PlainText
              color: root.foreground
              opacity: 0.7
              font.family: root.fontFamily
              font.pixelSize: Style.font.title
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
            }
          }
        }
      }
    }
  }
}
