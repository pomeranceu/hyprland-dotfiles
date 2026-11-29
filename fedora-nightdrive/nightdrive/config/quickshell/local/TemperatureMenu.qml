import QtQuick
import Quickshell
import ".."

// Budík teploty (hyprtheme): všechna čidla, nejteplejší nahoře. Apple Silicon pod Linuxem čidlo procesoru nemá,
// budík v liště ukazuje nejteplejší z nich. Data: ~/.local/share/hyprtheme/bin/bar-detail temperature
Column {
    id: m
    width: parent ? parent.width : 300
    spacing: 10
    property var d: null
    readonly property int preferredWidth: 320
    function refresh() { proc.running = true }
    Component.onCompleted: refresh()
    Timer { interval: 5000; repeat: true; running: true; onTriggered: m.refresh() }
    Sh {
        id: proc
        command: ["bash", "-c", "~/.local/share/hyprtheme/bin/bar-detail temperature"]
        onResult: text => { try { m.d = JSON.parse(text) } catch (e) {} }
    }

    MenuHeader { width: parent.width; title: "Teplota" }
    Column {
        width: parent.width; spacing: 2
        Repeater {
            model: m.d ? m.d.temps : []
            delegate: MenuRow {
                required property var modelData
                width: parent.width; height: 28; interactive: false
                icon: "thermometer"
                label: modelData.label
                detail: modelData.c.toFixed(1) + " °C"
                active: modelData.c >= 55
                danger: modelData.c >= 70
            }
        }
    }
    MenuNote { width: parent.width; text: "Čidlo procesoru Linux na Apple Silicon zatím nemá; v liště je nejteplejší čidlo." }
}
