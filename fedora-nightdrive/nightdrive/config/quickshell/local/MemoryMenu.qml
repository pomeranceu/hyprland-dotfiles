import QtQuick
import Quickshell
import ".."

// Budík RAM (hyprtheme): obsazení paměti a aplikace, které berou nejvíc (procesy sečtené po aplikacích).
// Data: ~/.local/share/hyprtheme/bin/bar-detail memory
Column {
    id: m
    width: parent ? parent.width : 300
    spacing: 10
    property var d: null
    readonly property int preferredWidth: 360
    function gb(b) { return (b / 1073741824).toFixed(1) }
    function mb(b) { return b >= 1073741824 ? gb(b) + " GB" : Math.round(b / 1048576) + " MB" }
    function color(p) { return p >= 85 ? Theme.danger : (p >= 60 ? Theme.caution : Theme.accent) }
    function refresh() { proc.running = true }
    Component.onCompleted: refresh()
    Timer { interval: 3000; repeat: true; running: true; onTriggered: m.refresh() }
    Sh {
        id: proc
        command: ["bash", "-c", "~/.local/share/hyprtheme/bin/bar-detail memory"]
        onResult: text => { try { m.d = JSON.parse(text) } catch (e) {} }
    }

    MenuHeader { width: parent.width; title: "Paměť" }
    Column {
        visible: m.d !== null
        width: m.width; spacing: 5
        readonly property real frac: m.d ? m.d.used / m.d.total : 0
        Item {
            width: parent.width; height: 18
            Text { anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                   text: "POUŽITO"; color: Theme.text; font { family: Theme.font; pixelSize: 13; letterSpacing: 0.6 } }
            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                   text: m.d ? m.gb(m.d.used) + " / " + m.gb(m.d.total) + " GB" : ""; color: m.color(parent.parent.frac * 100)
                   font { family: Theme.font; pixelSize: 13; bold: true } }
        }
        Rectangle {
            width: parent.width; height: 6; radius: 3; color: Theme.border
            Rectangle { width: parent.width * Math.min(1, parent.parent.frac); height: 6; radius: 3; color: m.color(parent.parent.frac * 100) }
        }
        MenuNote { text: m.d ? "Mezipaměť " + m.gb(m.d.cached) + " GB (uvolní se, když je potřeba)"
                               + (m.d.swapUsed > 0 ? " · swap " + m.mb(m.d.swapUsed) : "") : "" }
    }
    MenuSection { apart: true; title: "Nejvíc paměti"; subtitle: "všechny procesy aplikace dohromady" }
    Column {
        width: parent.width; spacing: 2
        Repeater {
            model: m.d ? m.d.top : []
            delegate: MenuRow {
                required property var modelData
                width: parent.width; height: 28; interactive: false
                label: modelData.name + (modelData.n > 1 ? "  (" + modelData.n + ")" : "")
                detail: m.mb(modelData.rss)
                active: m.d && modelData.rss > m.d.total * 0.15
            }
        }
    }
}
