// GlassTech Network: real traffic, styled like the HUD readout panels.
// One bar per second (download, cyan) with upload as a thin white core; auto-scaled.
import QtQuick
import "Motion.js" as Motion
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root
    readonly property int hudSlot: 4
    HudLayout { owner: root }
    SystemPalette { id: desktopPalette }
    readonly property bool light: desktopPalette.window.hslLightness > 0.5
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property int slots: 24
    property var downHist: []
    property var upHist: []
    property real scaleMax: 32768

    Sensors.Sensor { id: down; sensorId: "network/all/download"; updateRateLimit: 1000 }
    Sensors.Sensor { id: up;   sensorId: "network/all/upload";   updateRateLimit: 1000 }

    function rate(v) {
        v = Number(v) || 0;
        if (v >= 1073741824) return (v / 1073741824).toFixed(1) + " GB/s";
        if (v >= 1048576) return (v / 1048576).toFixed(1) + " MB/s";
        if (v >= 1024) return Math.round(v / 1024) + " KB/s";
        return Math.round(v) + " B/s";
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            const d = root.downHist.slice(), u = root.upHist.slice();
            d.push(Number(down.value) || 0); u.push(Number(up.value) || 0);
            while (d.length > root.slots) d.shift();
            while (u.length > root.slots) u.shift();
            root.downHist = d; root.upHist = u;
            // scale: recent peak with headroom, never below 32 KB/s, eases down slowly
            const peak = Math.max(32768, Math.max.apply(null, d.concat(u)) * 1.15);
            root.scaleMax = peak > root.scaleMax ? peak : root.scaleMax * 0.9 + peak * 0.1;
        }
    }

    fullRepresentation: Item {
        id: card
        Layout.minimumWidth: 240; Layout.minimumHeight: 120
        Layout.preferredWidth: 330; Layout.preferredHeight: 170
        readonly property real u: Math.min(width / 330, height / 170)
        readonly property color cy: (root.light ? "#78500f" : "#5fe3ff")
        function cya(a) { return (root.light ? Qt.rgba(0.46, 0.30, 0.05, a) : Qt.rgba(0.373, 0.89, 1, a)); }
        function wha(a) { return root.light ? Qt.rgba(0.15,0.14,0.13,a) : Qt.rgba(0.804, 0.941, 1, a); }

        // frame: hairline box with a bright tab on the top edge (same as the wallpaper's readouts)
        Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: card.wha(0.25) }
        Rectangle { x: 0; y: 0; width: 40 * card.u; height: 2; color: card.wha(0.6) }

        Text {
            x: 14 * card.u; y: 14 * card.u
            text: "NETWORK"
            color: card.wha(0.55)
            font.family: "Inter"; font.pixelSize: 10 * card.u; font.weight: Font.DemiBold; font.letterSpacing: 2 * card.u
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 14 * card.u; y: 13 * card.u
            spacing: 12 * card.u
            Text { text: "↓ " + root.rate(down.value); color: card.cy; font.family: "monospace"; font.pixelSize: 10 * card.u }
            Text { text: "↑ " + root.rate(up.value); color: card.wha(0.85); font.family: "monospace"; font.pixelSize: 10 * card.u }
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 14 * card.u; y: 32 * card.u
            text: "PEAK " + root.rate(root.scaleMax / 1.15)
            color: card.wha(0.3)
            font.family: "monospace"; font.pixelSize: 8 * card.u
        }

        // bars
        Item {
            id: chart
            x: 16 * card.u; y: 46 * card.u
            width: parent.width - 32 * card.u
            height: parent.height - y - 18 * card.u
            readonly property real slotW: width / root.slots

            Repeater {
                model: root.slots
                delegate: Item {
                    required property int index
                    // newest sample on the right; empty slots on the left until history fills up
                    readonly property int hi: index - (root.slots - root.downHist.length)
                    readonly property real dv: (hi >= 0 ? root.downHist[hi] : 0) || 0
                    readonly property real uv: (hi >= 0 ? root.upHist[hi] : 0) || 0
                    readonly property bool newest: index === root.slots - 1
                    x: index * chart.slotW
                    width: chart.slotW; height: chart.height

                    Rectangle {   // download
                        width: Math.max(2, parent.width * 0.62); x: (parent.width - width) / 2
                        height: Math.max(1, chart.height * Math.min(1, parent.dv / root.scaleMax))
                        anchors.bottom: parent.bottom
                        color: parent.newest ? card.wha(0.85) : card.cya(0.45)
                        Behavior on height { enabled: !Motion.reduced; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {   // upload (thin core)
                        width: Math.max(1, parent.width * 0.2); x: (parent.width - width) / 2
                        height: parent.uv > 0 ? Math.max(1, chart.height * Math.min(1, parent.uv / root.scaleMax)) : 0
                        anchors.bottom: parent.bottom
                        color: card.wha(0.9)
                        Behavior on height { enabled: !Motion.reduced; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: -1; width: parent.width; height: 1; color: card.wha(0.2) }
        }
    }
}
