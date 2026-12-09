import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "ydoucare.yt-music"

  readonly property var logic: logicLoader.item
  readonly property bool hasTrack: logic ? logic.hasTrack : false
  readonly property bool playing: logic ? logic.playing : false
  readonly property bool opened: logic ? logic.opened : false
  readonly property bool popoutSwitchClosing: logic ? logic.popoutSwitchClosing : false
  // Suppress Omarchy's extra underline while this widget's popup is open.
  readonly property real openPanelIndicatorWidth: 0.01

  function injectLogic() {
    if (!logic) return
    logic.bar = root.bar
    logic.settings = root.settings
    logic.anchorItem = root
    logic.hostWidget = root
  }
  function open() {
    if (logic) logic.open()
  }
  function close() {
    if (logic) logic.close()
  }
  function toggle() {
    if (logic) logic.toggle()
  }
  function closeForPopoutSwitch() {
    if (logic) logic.closeForPopoutSwitch()
  }

  implicitWidth: 0
  implicitHeight: barSize
  onBarChanged: injectLogic()
  onSettingsChanged: injectLogic()
  onLogicChanged: injectLogic()

  Loader {
    id: logicLoader
    active: true
    visible: false
    source: Qt.resolvedUrl("WidgetLogic.qml")
    onLoaded: {
      root.injectLogic()
      Qt.callLater(root.injectLogic)
    }
  }

  IpcHandler {
    target: "ydoucare.yt-music"

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
  }
}
