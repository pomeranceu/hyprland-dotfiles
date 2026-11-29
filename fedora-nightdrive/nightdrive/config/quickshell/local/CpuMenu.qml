import QtQuick
import Quickshell
import ".."

// Budík CPU (hyprtheme): vytížení procesoru a aplikace, které ho teď nejvíc berou (za poslední půl vteřinu).
// Data: ~/.local/share/hyprtheme/bin/bar-detail cpu
Column {
    id: m
    width: parent ? parent.width : 300
    spacing: 10
    property var d: null
    readonly property int preferredWidth: 360
    function color(p) { return p >= 85 ? Theme.danger : (p >= 60 ? Theme.caution : Theme.accent) }
    function refresh() { proc.running = true }
    Component.onCompleted: refresh()
    Timer { interval: 2000; repeat: true; running: true; onTriggered: m.refresh() }
    Sh {
        id: proc
        command: ["bash", "-c", "~/.local/share/hyprtheme/bin/bar-detail cpu"]
        onResult: text => { try { m.d = JSON.parse(text) } catch (e) {} }
    }

    MenuHeader { width: parent.width; title: "Procesor" }
    Column {
        visible: m.d !== null
        width: m.width; spacing: 5
        Item {
            width: parent.width; height: 18
            Text { anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                   text: "VYTÍŽENÍ"; color: Theme.text; font { family: Theme.font; pixelSize: 13; letterSpacing: 0.6 } }
            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                   text: m.d ? m.d.cpu + " %" : ""; color: m.color(m.d ? m.d.cpu : 0)
                   font { family: Theme.font; pixelSize: 13; bold: true } }
        }
        Rectangle {
            width: parent.width; height: 6; radius: 3; color: Theme.border
            Rectangle { width: parent.width * Math.min(1, m.d ? m.d.cpu / 100 : 0); height: 6; radius: 3; color: m.color(m.d ? m.d.cpu : 0) }
        }
        MenuNote { text: m.d ? m.d.cores + " jader · zátěž " + m.d.load.join("  ") + " (1, 5, 15 min)" : "" }
    }
    MenuSection { apart: true; title: "Nejvíc procesoru"; subtitle: "1 jádro = 100 %" }
    Column {
        width: parent.width; spacing: 2
        Repeater {
            model: m.d ? m.d.top : []
            delegate: MenuRow {
                required property var modelData
                width: parent.width; height: 28; interactive: false
                label: modelData.name + (modelData.n > 1 ? "  (" + modelData.n + ")" : "")
                detail: modelData.cpu.toFixed(1) + " %"
                active: modelData.cpu >= 50
                danger: modelData.cpu >= 150
            }
        }
    }
}
