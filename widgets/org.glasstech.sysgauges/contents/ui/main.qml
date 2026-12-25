import QtQuick
import "Motion.js" as Motion
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root
    readonly property int hudSlot: 1
    HudLayout { owner: root }
    SystemPalette { id: desktopPalette }
    readonly property bool light: desktopPalette.window.hslLightness > 0.5
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Sensors.Sensor { id: cpu;  sensorId: "cpu/all/usage";               updateRateLimit: 1000 }
    Sensors.Sensor { id: mem;  sensorId: "memory/physical/usedPercent"; updateRateLimit: 2000 }
    Sensors.Sensor { id: gpu;  sensorId: "gpu/all/usage";               updateRateLimit: 1000 }
    Sensors.Sensor { id: disk; sensorId: "disk/all/usedPercent";        updateRateLimit: 10000 }
    readonly property bool hasGpu: gpu.value !== undefined && gpu.name !== ""
    function pct(s) { var v = Number(s.value); return isNaN(v) ? 0 : Math.max(0, Math.min(100, v)); }
    readonly property var rows: [
        { label: "CPU", value: pct(cpu), color: (root.light ? "#78500f" : "#5fe3ff") },
        { label: "RAM", value: pct(mem), color: (root.light ? "#2d2924" : "#e8fbff") },
        { label: hasGpu ? "GPU" : "DISK", value: hasGpu ? pct(gpu) : pct(disk), color: (root.light ? "#78500f" : "#5fe3ff") }
    ]

    fullRepresentation: Item {
        id: face
        Layout.minimumWidth: 160; Layout.minimumHeight: 200
        Layout.preferredWidth: 280; Layout.preferredHeight: 330
        readonly property real size: Math.min(width, height * 0.85)
        readonly property real cx: width / 2
        readonly property real cy: size / 2
        readonly property real r0: size * 0.42

        Repeater {
            model: 3
            Item {
                anchors.fill: parent
                readonly property real rr: face.r0 - index * face.size * 0.10
                readonly property var row: root.rows[index]
                property real sweep: 270 * row.value / 100
                Behavior on sweep { enabled: !Motion.reduced; NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {   // track
                        strokeColor: (root.light ? "#1f78500f" : "#1f5fe3ff"); strokeWidth: face.size * 0.035; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: face.cx; centerY: face.cy; radiusX: rr; radiusY: rr; startAngle: 135; sweepAngle: 270 }
                    }
                    ShapePath {   // glow
                        strokeColor: (root.light ? Qt.rgba(0.46, 0.30, 0.05, 0.22) : Qt.rgba(0.37, 0.89, 1, 0.22)); strokeWidth: face.size * 0.05; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: face.cx; centerY: face.cy; radiusX: rr; radiusY: rr; startAngle: 135; sweepAngle: sweep }
                    }
                    ShapePath {   // value
                        strokeColor: row.color; strokeWidth: face.size * (index === 1 ? 0.022 : 0.016); fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: face.cx; centerY: face.cy; radiusX: rr; radiusY: rr; startAngle: 135; sweepAngle: sweep }
                    }
                }
            }
        }
        Text {
            x: face.cx - width / 2; y: face.cy - height / 2
            text: "SYS"; color: (root.light ? "#2d2924" : "#e8fbff")
            font.pixelSize: face.size * 0.08; font.weight: Font.Light; font.letterSpacing: face.size * 0.025
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: face.cy + face.r0 * 0.78
            spacing: face.size * 0.012
            Repeater {
                model: root.rows
                Row {
                    spacing: face.size * 0.03
                    Text { width: face.size * 0.16; text: modelData.label; color: (root.light ? "#e778500f" : "#a65fe3ff"); font.family: "monospace"; font.pixelSize: face.size * 0.048; font.weight: Font.DemiBold }
                    Text { width: face.size * 0.14; horizontalAlignment: Text.AlignRight; text: Math.round(modelData.value) + "%"; color: (root.light ? "#2d2924" : "#e8fbff"); font.family: "monospace"; font.pixelSize: face.size * 0.048 }
                }
            }
        }
    }
}
