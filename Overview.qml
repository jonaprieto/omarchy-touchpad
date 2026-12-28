pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons

PanelWindow {
  id: panel
  visible: false
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  WlrLayershell.namespace: "trackpad-overview"
  color: Qt.alpha(Commons.Color.popups.background, 0.94)
  property var windows: []
  onVisibleChanged: {
    if (!visible) {
      windows = []
      return
    }
    windows = Hyprland.toplevels.values.filter(w =>
      w.wayland && w.workspace && w.workspace.id > 0 && /^(0x)?[0-9a-f]+$/i.test(w.address)
    ).sort((a,b) => a.workspace.id - b.workspace.id || (a.address < b.address ? -1 : 1))
    grid.forceActiveFocus()
  }
  function selectWindow(address) {
    if (!/^(0x)?[0-9a-f]+$/i.test(address)) return
    const target = "address:0x" + address.replace(/^0x/i, "")
    panel.visible = false
    Qt.callLater(function() {
      Hyprland.dispatch('function() local w = hl.get_window("' + target +
        '") if not w then return end hl.dispatch(hl.dsp.focus({window = "' + target +
        '"})) if w.floating then hl.dispatch(hl.dsp.window.alter_zorder({mode="top",window=w})) end end')
    })
  }
  MouseArea {
    anchors.fill: parent
    onClicked: panel.visible = false
  }
  GridView {
    id: grid
    anchors.fill: parent
    anchors.margins: Style.space(32)
    focus: true
    clip: true
    model: panel.windows
    cellWidth: width / Math.max(1, Math.min(count, 3, Math.floor(width / Style.space(300))))
    cellHeight: height / Math.max(1, Math.min(3, Math.ceil(count * cellWidth / width)))
    Keys.onEscapePressed: panel.visible = false
    Keys.onReturnPressed: if (currentItem) currentItem.choose()
    delegate: Rectangle {
      id: tile
      required property var modelData
      required property int index
      width: grid.cellWidth - Style.space(12)
      height: grid.cellHeight - Style.space(12)
      color: Commons.Color.popups.background
      border.color: GridView.isCurrentItem ? Commons.Color.accent : Commons.Color.popups.border
      border.width: GridView.isCurrentItem ? 2 : 1
      radius: Style.cornerRadius
      function choose() {
        panel.selectWindow(String(modelData.address))
      }
      ScreencopyView {
        anchors { top: parent.top; bottom: title.top; left: parent.left; right: parent.right; margins: Style.space(12) }
        captureSource: tile.modelData?.wayland ?? null
        paintCursor: false
        live: false
      }
      Text {
        id: title
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: Style.space(12) }
        width: parent.width - Style.space(24)
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        elide: Text.ElideRight
        text: Commons.I18n.formatNumber(tile.modelData?.workspace?.id || 0) + "  ·  " + (tile.modelData?.wayland?.title || tile.modelData?.wayland?.appId || "").slice(0, 256)
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        color: Commons.Color.popups.text
      }
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: grid.currentIndex = tile.index
        onClicked: tile.choose()
      }
    }
  }
}
