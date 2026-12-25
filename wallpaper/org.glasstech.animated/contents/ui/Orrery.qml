import QtQuick
import "Motion.js" as Motion
import "Orbits.js" as Sky

Item {
    id: sky
    readonly property real u: Math.max(0.18, width < height*1.15 ? Math.min(width/1120, (height-490)/900) : Math.min((width-540)/960, height/990))
    readonly property bool labels: Qt.application.name === "plasmashell"
    property double epoch: Date.now()
    Timer { interval: 60000; running: sky.visible; repeat: true; onTriggered: sky.epoch = Date.now() }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#e3e1de" }
            GradientStop { position: 0.48; color: "#faf9f6" }
            GradientStop { position: 1; color: "#d4d1cb" }
        }
    }
    // Keep the engraved dial static; only the small highlights animate.
    Item {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -24*sky.u
        width: 960; height: 840
        scale: sky.u
        Canvas {
            anchors.fill: parent
            onPaint: {
                var c=getContext("2d")
                c.reset()
                c.translate(480,420)
                for (var j=0;j<360;j++) {
                    c.rotate(Math.PI/180)
                    c.strokeStyle=j%10 ? "#cbbfa7" : "#977235"
                    c.beginPath(); c.moveTo(0,393); c.lineTo(0,j%10 ? 397 : 403); c.stroke()
                }
                for (var i=0;i<8;i++) {
                    c.beginPath(); c.arc(0,0,132+35*i,0,Math.PI*2)
                    c.strokeStyle=i===2 ? "#b49251" : "#cfc6b6"; c.stroke()
                }
            }
        }
        Repeater {
            model: 8
            delegate: Item {
                required property int index
                readonly property real theta: Sky.longitude(index,sky.epoch)
                readonly property real orbit: 132+35*index
                x: 480+orbit*Math.cos(theta)
                y: 420-orbit*Math.sin(theta)
                Rectangle {
                    visible: index===5
                    anchors.centerIn: parent
                    width: 67; height: 16; radius: 8; rotation: -26
                    color: "transparent"; border.color: "#a88041"; border.width: 2
                }
                Marble {
                    anchors.centerIn: parent
                    width: [12,21,23,16,48,38,29,26][index]
                    seed: index+2
                    gilt: index===1 || index===4 || index===7
                }
                Text {
                    visible: sky.labels && sky.u > 0.50
                    x: Math.cos(parent.theta)>0 ? 30 : -width-30
                    y: index%2 ? -34 : 10
                    text: Sky.bodies[index][0].toUpperCase()
                    color: "#544833"; font.letterSpacing: 1.6; font.pixelSize: 11
                    font.family: "Inter"; font.weight: Font.Medium
                }
            }
        }
        Marble {
            anchors.centerIn: parent; width: 202; seed: 23
            RotationAnimation on rotation {
                running: Motion.frameMs>0 && sky.visible
                from: 0; to: 360; duration: 360000; loops: Animation.Infinite
            }
        }
        Repeater {
            model: 3
            delegate: Item {
                required property int index
                x: 480; y: 420
                RotationAnimation on rotation {
                    running: Motion.frameMs>0 && sky.visible
                    loops: Animation.Infinite; from: 120*index; to: 360+120*index
                    duration: 41000+index*25000
                }
                Rectangle {
                    visible: Motion.frameMs>0
                    x: 129+index*105; width: 6; height: 6; radius: 3
                    color: "#fffce4"; border.color: "#ad8036"
                }
            }
        }
    }
    Text {
        visible: sky.labels; anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top; anchors.topMargin: sky.width < sky.height*1.15 ? sky.height/2 - 450*sky.u - 38 : 22*sky.u
        text: "SOLAR SYSTEM    /    " + Qt.formatDateTime(new Date(sky.epoch),"dd MMM yyyy").toUpperCase()
        color: "#77613d"; font.pixelSize: Math.max(10,12*sky.u); font.letterSpacing: 3
    }
}
