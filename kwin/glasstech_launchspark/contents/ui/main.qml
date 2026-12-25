// GlassTech Spark — KWin declarative script (Plasma 6).
// When a window opens, a short-lived, click-through overlay draws a spark that flies from the
// pointer to the window's top-left corner. The light-trace effect starts its corner flash and
// outline beam right when the spark lands (it reserves the same 25% "lead" of its timeline).
import QtQuick
import org.kde.kwin
import org.kde.plasma.core as PlasmaCore

Item {
    id: root
    SystemPalette { id: paletteNow }
    readonly property bool light: KWin.readConfig("Light", paletteNow.window.hslLightness > 0.5)

    // must match the trace effect: lead = 25% of its open duration (default 1100 ms)
    readonly property int openMs: KWin.readConfig("Duration", 1100)
    readonly property int flightMs: Math.round(openMs * 0.25)
    readonly property var skip: /(plasmashell|krunner|spectacle|xwaylandvideobridge|org\.kde\.plasma|ksmserver|kscreenlocker|polkit|kwin)/i

    function candidate(w) {
        if (!w || !(w.normalWindow || w.dialog) || w.popupWindow) return false;
        if (w.caption === "glasstech-spark") return false;
        if (skip.test((w.resourceClass || "") + " " + (w.resourceName || ""))) return false;
        return true;
    }
    function eio(x) { return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2; }

    Connections {
        target: Workspace
        function onWindowAdded(w) {
            if (!root.candidate(w)) return;
            const c = Workspace.cursorPos;
            const g = w.frameGeometry;
            sparkComponent.createObject(root, { fromX: c.x, fromY: c.y, toX: g.x, toY: g.y });
        }
    }

    Component {
        id: sparkComponent

        PlasmaCore.Dialog {
            id: win
            property real fromX
            property real fromY
            property real toX
            property real toY
            property real k: 0                       // 0..1 flight progress
            // cover the whole desktop so KWin's placement can't shift the overlay
            readonly property rect area: Workspace.virtualScreenGeometry
            readonly property real ox: area.x
            readonly property real oy: area.y

            title: "glasstech-spark"
            flags: Qt.WindowStaysOnTopHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus
            outputOnly: true                         // KWin: never takes input
            backgroundHints: PlasmaCore.Dialog.NoBackground
            location: PlasmaCore.Types.Floating
            x: ox
            y: oy
            visible: true

            mainItem: Item {
                width: win.area.width
                height: win.area.height

                Canvas {
                    id: cv
                    anchors.fill: parent
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const hk = root.eio(win.k), tk = root.eio(Math.max(0, win.k - 0.25));
                        const hx = win.fromX + (win.toX - win.fromX) * hk - win.ox, hy = win.fromY + (win.toY - win.fromY) * hk - win.oy;
                        const tx = win.fromX + (win.toX - win.fromX) * tk - win.ox, ty = win.fromY + (win.toY - win.fromY) * tk - win.oy;
                        ctx.globalAlpha = win.k > 0.92 ? (1 - win.k) / 0.08 : 1;
                        ctx.lineCap = "round";
                        // trail: soft glow, then a bright core
                        const grad = ctx.createLinearGradient(tx, ty, hx, hy);
                        grad.addColorStop(0, (root.light ? "rgba(183,125,31,0)" : "rgba(95,227,255,0)"));
                        grad.addColorStop(1, (root.light ? "rgba(183,125,31,0.55)" : "rgba(95,227,255,0.55)"));
                        ctx.strokeStyle = grad; ctx.lineWidth = 7;
                        ctx.beginPath(); ctx.moveTo(tx, ty); ctx.lineTo(hx, hy); ctx.stroke();
                        const core = ctx.createLinearGradient(tx, ty, hx, hy);
                        core.addColorStop(0, (root.light ? "rgba(255,237,175,0)" : "rgba(232,251,255,0)"));
                        core.addColorStop(1, (root.light ? "rgba(255,237,175,0.95)" : "rgba(232,251,255,0.95)"));
                        ctx.strokeStyle = core; ctx.lineWidth = 2;
                        ctx.beginPath(); ctx.moveTo(tx, ty); ctx.lineTo(hx, hy); ctx.stroke();
                        // head
                        const rg = ctx.createRadialGradient(hx, hy, 0, hx, hy, 22);
                        rg.addColorStop(0, (root.light ? "rgba(255,237,175,1)" : "rgba(232,251,255,1)"));
                        rg.addColorStop(0.18, (root.light ? "rgba(255,202,95,0.85)" : "rgba(150,240,255,0.85)"));
                        rg.addColorStop(0.5, (root.light ? "rgba(183,125,31,0.25)" : "rgba(95,227,255,0.25)"));
                        rg.addColorStop(1, (root.light ? "rgba(183,125,31,0)" : "rgba(95,227,255,0)"));
                        ctx.fillStyle = rg;
                        ctx.beginPath(); ctx.arc(hx, hy, 22, 0, 2 * Math.PI); ctx.fill();
                    }
                }
            }

            onKChanged: cv.requestPaint()

            NumberAnimation on k {
                from: 0; to: 1
                duration: root.flightMs
                running: true
                onFinished: win.destroy()
            }
        }
    }
}
