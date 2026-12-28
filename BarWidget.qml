pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "jonaprieto.trackpad"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  readonly property string version: "2.1.0"
  property bool menuOpen: false
  property bool popupOpen: false
  property bool gestures: false
  property bool failed: false
  property var values: [0, true, false, "prevWindow", "nextWindow", "nextTab", "prevTab", "prevSpace", "nextSpace", "overview", "desktop", "apps", "desktop"]
  readonly property var choices: ["prevWindow", "nextWindow", "nextTab", "prevTab", "prevSpace", "nextSpace", "moveLeft", "moveRight", "overview", "apps", "menu", "desktop", "console", "full", "off"].map(key => ({value: key, label: strings.t(key)}))
  Overview { id: overview }
  GlobalShortcut {
    appid: "trackpad"
    name: "overview"
    description: "Trackpad window overview"
    onPressed: {
      root.close()
      overview.visible = !overview.visible
    }
  }
  readonly property string helper: Qt.resolvedUrl("settings.py").toString().replace(/^file:\/\//, "")
  function close() {
    popupOpen = false
    menuOpen = false
  }
  function openSettings() {
    menuOpen = false
    popupOpen = true
    if (!worker.running) {
      worker.command = ["python3", root.helper]
      worker.running = true
    }
  }
  function change(index, value) {
    if (worker.running || failed) return
    let next = values.slice()
    next[index] = value
    worker.command = ["python3", helper, JSON.stringify(next)]
    worker.running = true
  }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  Process {
    id: worker
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.trim()) root.values = JSON.parse(text)
      }
    }
    onExited: code => root.failed = code !== 0
  }
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰟸"
    tooltipText: strings.t("title")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.popupOpen = false
        root.menuOpen = !root.menuOpen
      } else if (root.popupOpen) {
        root.close()
      } else {
        root.openSettings()
      }
    }
  }
  PopupCard {
    id: menu
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.menuOpen
    padding: Style.space(8)
    contentWidth: menu.fittedContentWidth(Style.space(160))
    contentHeight: menu.fittedContentHeight(menuColumn.implicitHeight)
    Column {
      id: menuColumn
      width: parent.width
      PopupMenuRow {
        text: strings.t("restart")
        enabled: !worker.running
        onTriggered: {
          root.close()
          root.gestures = false
          root.failed = false
          root.openSettings()
        }
      }
      PopupMenuRow {
        text: strings.t("quit")
        enabled: !worker.running
        onTriggered: {
          root.close()
          root.bar.run("omarchy plugin disable jonaprieto.trackpad")
        }
      }
    }
  }
  component Caption: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  component Setting: Toggle {
    required property int slot
    width: column.width
    foreground: Commons.Color.popups.text
    checked: root.values[slot]
    onClicked: root.change(slot, !checked)
  }
  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(400))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)
    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)
      Caption { text: strings.t("title"); font.bold: true; font.pixelSize: Style.font.subtitle }
      Row {
        width: parent.width
        Button { width: parent.width/2; text: strings.t("point"); selected: !root.gestures; onClicked: root.gestures = false }
        Button { width: parent.width/2; text: strings.t("gestures"); selected: root.gestures; onClicked: root.gestures = true }
      }
      Caption { visible: root.failed; text: strings.t("error"); width: parent.width; wrapMode: Text.Wrap }
      Column {
        visible: !root.gestures
        width: parent.width
        spacing: Style.space(5)
        Caption { text: strings.t("speed"); font.bold: true }
        PanelSlider {
          width: parent.width
          bar: root.bar
          minimum: -10
          maximum: 10
          integer: true
          step: 1
          tickCount: 21
          value: root.values[0]
          onReleased: value => root.change(0, Math.round(value))
        }
        Item {
          width: parent.width
          height: slow.implicitHeight
          Caption { id: slow; text: strings.t("slow") }
          Caption { anchors.right: parent.right; text: strings.t("fast") }
        }
        Setting { slot: 1; label: strings.t("tap") }
        Setting { slot: 2; label: strings.t("natural") }
      }
      Column {
        visible: root.gestures
        width: parent.width
        spacing: Style.space(4)
        Caption { text: strings.t("history"); opacity: 0.8 }
        Repeater {
          model: 10
          delegate: Item {
            id: row
            required property int index
            width: column.width
            height: picker.implicitHeight
            Caption {
              anchors.verticalCenter: parent.verticalCenter
              text: Commons.I18n.formatNumber(row.index < 4 ? 3 : 4) + "   " +
                    (row.index < 8 ? ["←","→","↑","↓"][row.index % 4] :
                     strings.t(row.index === 8 ? "pinchin" : "pinchout"))
            }
            Dropdown {
              id: picker
              anchors.right: parent.right
              width: parent.width - Style.space(114)
              showLabel: false
              enabled: !worker.running && !root.failed
              options: root.choices
              value: root.values[row.index + 3] || "off"
              onChanged: value => root.change(row.index + 3, value)
            }
          }
        }
      }
      Caption {
        anchors.right: parent.right
        text: "v" + root.version
        opacity: 0.5
        font.pixelSize: Style.font.caption
      }
    }
  }
}
