import QtQuick
import "Motion.js" as Motion
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    readonly property int hudSlot: 0
    HudLayout { owner: root }
    SystemPalette { id: desktopPalette }
    readonly property bool light: desktopPalette.window.hslLightness > 0.5
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

    fullRepresentation: Item {
        id: face
        Layout.minimumWidth: 160; Layout.minimumHeight: 160
        Layout.preferredWidth: 280; Layout.preferredHeight: 280
        readonly property real size: Math.min(width, height)
        readonly property real r: size * 0.40
        readonly property real cx: width / 2
        readonly property real cy: height / 2
        readonly property real hourProgress: (root.now.getMinutes() * 60 + root.now.getSeconds()) / 3600
        readonly property real secRad: ((root.now.getSeconds() / 60) * 360 - 90) * Math.PI / 180

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {   // base ring
                strokeColor: (root.light ? "#2b78500f" : "#2b5fe3ff"); strokeWidth: 2; fillColor: "transparent"
                PathAngleArc { centerX: face.cx; centerY: face.cy; radiusX: face.r; radiusY: face.r; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {   // dotted outer orbit
                strokeColor: (root.light ? "#5578500f" : "#555fe3ff"); strokeWidth: 1; fillColor: "transparent"
                strokeStyle: ShapePath.DashLine; dashPattern: [1, 5]
                PathAngleArc { centerX: face.cx; centerY: face.cy; radiusX: face.r * 1.13; radiusY: face.r * 1.13; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {   // glow under the progress arc
                strokeColor: (root.light ? "#3078500f" : "#305fe3ff"); strokeWidth: face.size * 0.05; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: face.cx; centerY: face.cy; radiusX: face.r; radiusY: face.r; startAngle: -90; sweepAngle: 360 * face.hourProgress }
            }
            ShapePath {   // progress through the hour
                strokeColor: (root.light ? "#78500f" : "#5fe3ff"); strokeWidth: face.size * 0.016; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: face.cx; centerY: face.cy; radiusX: face.r; radiusY: face.r; startAngle: -90; sweepAngle: 360 * face.hourProgress }
            }
        }
        // seconds marker orbiting on the dotted ring
        Rectangle {
            width: face.size * 0.03; height: width; radius: width / 2; color: (root.light ? "#2d2924" : "#e8fbff")
            x: face.cx + Math.cos(face.secRad) * face.r * 1.13 - width / 2
            y: face.cy + Math.sin(face.secRad) * face.r * 1.13 - height / 2
            Behavior on x { enabled: !Motion.reduced && root.now.getSeconds() !== 0; NumberAnimation { duration: 300 } }
            Behavior on y { enabled: !Motion.reduced && root.now.getSeconds() !== 0; NumberAnimation { duration: 300 } }
        }
        Column {
            anchors.centerIn: parent
            spacing: face.size * 0.012
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "LOCAL TIME"; color: (root.light ? "#cd78500f" : "#8c5fe3ff")
                font.pixelSize: face.size * 0.042; font.weight: Font.DemiBold; font.letterSpacing: face.size * 0.014
            }
            Text {
                id: timeText
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(root.now, "HH:mm"); color: (root.light ? "#2d2924" : "#e8fbff")
                font.pixelSize: face.size * 0.22; font.weight: Font.ExtraLight
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: (root.light ? "#da78500f" : "#995fe3ff"); shadowBlur: 0.7; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.now, "ddd · dd MMM").toUpperCase(); color: (root.light ? "#ff78500f" : "#bf5fe3ff")
                font.pixelSize: face.size * 0.05; font.weight: Font.Medium; font.letterSpacing: face.size * 0.01
            }
        }
    }
}
