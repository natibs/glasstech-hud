import QtQuick
import "Motion.js" as Motion
import org.kde.plasma.plasmoid

Item {
    id: root

    // Base art is designed on a 1920x1080 grid and shown "cover"-fitted (same as PreserveAspectCrop).
    readonly property bool portrait: width < height * 1.15 || width > height * 2.1
    readonly property real s: portrait ? Math.min(width / 850, height / 1090) : Math.max(width / 1920, height / 1080)
    readonly property real ox: width/2 - (portrait ? 1180 : 960)*s
    readonly property real oy: height/2 - (portrait ? 470 : 540)*s
    readonly property real startMs: Date.now()
    property real t: 0                       // seconds since start
    readonly property real spin: 2 * Math.PI / 120   // one globe turn every 2 minutes
    // On the lock screen (kscreenlocker_greet) and login screen the big clock sits on top of
    // the art, so drop the decorative text/number layers there. Desktop (plasmashell) keeps them.
    readonly property bool clean: Qt.application.name !== "plasmashell"

    Rectangle { anchors.fill: parent; color: "#03101b" }

    Image {
        x: root.ox; y: root.oy; width: 1920*root.s; height: 1080*root.s
        source: Qt.resolvedUrl(root.clean || root.portrait ? "../images/base-clean.jpg" : "../images/base.jpg")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        cache: true
    }

    // Blend the cropped blueprint into the unused margins on tall and wide screens.
    Repeater {
        model: root.portrait ? 4 : 0
        Rectangle {
            x: root.ox + (index === 3 ? 1800 : 0)*root.s
            y: root.oy + (index === 1 ? 960 : 0)*root.s
            width: (index < 2 ? 1920 : 120)*root.s
            height: (index < 2 ? 120 : 1080)*root.s
            gradient: Gradient {
                orientation: index < 2 ? Gradient.Vertical : Gradient.Horizontal
                GradientStop { position: 0; color: index%2 ? "#0003101b" : "#03101b" }
                GradientStop { position: 1; color: index%2 ? "#03101b" : "#0003101b" }
            }
        }
    }

    // ---- faint diagonal light sweep (every ~35 s) ----
    // light sweep: 26 s pass, then 9 s rest; driven by the shared clock (no 60 fps animation)
    readonly property real sweepPhase: {
        var p = Math.min(1, (t % 35) / 26);
        return 0.5 - 0.5 * Math.cos(Math.PI * p);
    }
    Item {
        anchors.fill: parent
        clip: true
        Rectangle {
            width: 460 * root.s
            height: root.height * 2.4
            y: -root.height * 0.7
            x: -900 * root.s + root.sweepPhase * (root.width + 1500 * root.s)
            rotation: 18
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#005fe3ff" }
                GradientStop { position: 0.5; color: "#125fe3ff" }
                GradientStop { position: 1.0; color: "#005fe3ff" }
            }
        }
    }

    // ---- dust particles drifting up, very faint ----
    Repeater {
        model: 34
        Rectangle {
            readonly property real seed: ((index * 97) % 101) / 101
            readonly property real px: (index * 0.6180339) % 1
            readonly property real ph: (index * 0.377) % 1
            width: (1 + index % 3) * root.s
            height: width
            radius: width / 2
            color: "#cdf0ff"
            x: root.width * px + Math.sin(root.t * 0.2 + index) * 8 * root.s
            y: root.height * (1 - ((ph + root.t * (0.003 + 0.004 * seed)) % 1))
            opacity: 0.10 + 0.14 * (0.5 + 0.5 * Math.sin(root.t * 0.7 + index * 1.3))
        }
    }

    // ---- rotating globe meridians, breathing core, orbit marker ----
    Canvas {
        id: globe
        readonly property real bx: 820
        readonly property real by: 200
        x: root.ox + bx * root.s
        y: root.oy + by * root.s
        width: 720 * root.s
        height: 540 * root.s
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Cooperative

        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            if (width <= 0 || height <= 0) return;
            var S = root.s, t = root.t;
            var R = 220, tilt = 0.38, rot = t * root.spin;
            var ct = Math.cos(tilt), st = Math.sin(tilt);
            function P(lat, lon) {
                var cl = Math.cos(lat);
                var x = cl * Math.cos(lon + rot), y = Math.sin(lat), z = cl * Math.sin(lon + rot);
                return [x * R, (y * ct - z * st) * R, y * st + z * ct];
            }
            ctx.save();
            ctx.scale(S, S);
            ctx.translate(1180 - bx, 470 - by);

            // breathing core glow
            var a = 0.07 + 0.05 * (0.5 + 0.5 * Math.sin(t * 0.45));
            var g = ctx.createRadialGradient(0, 0, 0, 0, 0, 250);
            g.addColorStop(0, "rgba(95,227,255," + a.toFixed(3) + ")");
            g.addColorStop(1, "rgba(95,227,255,0)");
            ctx.fillStyle = g;
            ctx.beginPath(); ctx.arc(0, 0, 250, 0, Math.PI * 2); ctx.fill();

            // meridians: back half dim, front half brighter
            ctx.lineWidth = 1;
            for (var i = 0; i < 18; i++) {
                var lon = i / 18 * Math.PI * 2;
                for (var pass = 0; pass < 2; pass++) {
                    ctx.strokeStyle = pass === 0 ? "rgba(205,240,255,0.06)" : "rgba(205,240,255,0.17)";
                    ctx.beginPath();
                    var drawing = false;
                    for (var j = 0; j <= 48; j++) {
                        var p = P(-Math.PI / 2 + j / 48 * Math.PI, lon);
                        var front = p[2] >= 0;
                        if ((pass === 1) === front) {
                            if (drawing) ctx.lineTo(p[0], p[1]); else { ctx.moveTo(p[0], p[1]); drawing = true; }
                        } else drawing = false;
                    }
                    ctx.stroke();
                }
            }

            // one highlighted meridian, front half only
            ctx.strokeStyle = "rgba(95,227,255,0.55)";
            ctx.lineWidth = 1.6;
            ctx.beginPath();
            var d2 = false;
            for (var k = 0; k <= 48; k++) {
                var q = P(-Math.PI / 2 + k / 48 * Math.PI, 0.4);
                if (q[2] >= 0) { if (d2) ctx.lineTo(q[0], q[1]); else { ctx.moveTo(q[0], q[1]); d2 = true; } }
                else d2 = false;
            }
            ctx.stroke();

            // data points riding on the globe (front side only)
            for (var n = 0; n < 9; n++) {
                var dp = P(Math.sin(n * 1.7) * 1.1, n * 0.7);
                if (dp[2] < 0) continue;
                var fade = Math.min(1, dp[2] * 3);
                ctx.fillStyle = "rgba(232,251,255," + (0.9 * fade).toFixed(3) + ")";
                ctx.beginPath(); ctx.arc(dp[0], dp[1], 2.3, 0, Math.PI * 2); ctx.fill();
                ctx.strokeStyle = "rgba(95,227,255," + (0.45 * fade).toFixed(3) + ")";
                ctx.lineWidth = 1;
                ctx.beginPath(); ctx.arc(dp[0], dp[1], 6 + 2.5 * Math.sin(t * 1.2 + n), 0, Math.PI * 2); ctx.stroke();
            }

            // orbit marker creeping along the dashed orbit
            var oa = t * 0.09, rr = -0.25;
            var ex = Math.cos(oa) * R * 1.45, ey = Math.sin(oa) * R * 0.42;
            var mx = ex * Math.cos(rr) - ey * Math.sin(rr), my = ex * Math.sin(rr) + ey * Math.cos(rr);
            ctx.fillStyle = "rgba(95,227,255,0.18)";
            ctx.beginPath(); ctx.arc(mx, my, 8, 0, Math.PI * 2); ctx.fill();
            ctx.fillStyle = "rgba(232,251,255,0.95)";
            ctx.beginPath(); ctx.arc(mx, my, 3, 0, Math.PI * 2); ctx.fill();

            ctx.restore();
        }
    }

    // live readout under the model bracket
    Text {
        visible: !root.clean && !root.portrait
        x: root.ox + 1450 * root.s - width
        y: root.oy + 751 * root.s
        font.family: "monospace"
        font.pixelSize: Math.max(8, 11 * root.s)
        color: "#995fe3ff"
        text: "ROT " + ((root.t * root.spin * 57.2958) % 360).toFixed(1) + "°   ALT +0.38   NODES 1,284"
    }

    // Keep the initial globe frame on software renderers.
    Timer {
        interval: Math.max(1, Motion.frameMs)
        running: Motion.frameMs > 0 && root.visible
        repeat: true
        onTriggered: {
            root.t = (Date.now() - root.startMs) / 1000;
            globe.requestPaint();
        }
    }
}
