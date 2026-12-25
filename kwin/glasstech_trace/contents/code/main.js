/*
 * GlassTech Light Trace — KWin scripted effect (Plasma 6).
 * The window is rendered offscreen and drawn through contents/shaders/trace.frag,
 * which paints the beam, corner flash and scan line on top of the window itself.
 */
"use strict";

var SKIP = /(plasmashell|krunner|spectacle|xwaylandvideobridge|org\.kde\.plasma|ksmserver|kscreenlocker|polkit)/i;

var trace = {
    loadConfig: function () {
        effect.setUniform(trace.shader, "lightMode", effect.readConfig("Light", false) ? 1.0 : 0.0);
        trace.openMs = animationTime(effect.readConfig("Duration", 1100));
        trace.closeMs = animationTime(effect.readConfig("CloseDuration", 480));
        trace.flipY = effect.readConfig("FlipY", false) ? 1.0 : 0.0;
    },
    candidate: function (w) {
        if (!w || !w.visible) return false;
        if (!(w.normalWindow || w.dialog)) return false;
        if (w.popupWindow || w.outline || w.lockScreen || w.skipsCloseAnimation) return false;
        if (SKIP.test(w.windowClass || "") || w.caption === "glasstech-spark") return false;
        return true;
    },
    setGeometry: function (w, lead) {
        effect.setUniform(trace.shader, "lead", lead);
        var eg = w.expandedGeometry, fg = w.geometry;
        if (!eg || eg.width <= 0 || eg.height <= 0) { eg = fg; }
        effect.setUniform(trace.shader, "frameRect", [
            (fg.x - eg.x) / eg.width,
            (fg.y - eg.y) / eg.height,
            (fg.x + fg.width - eg.x) / eg.width,
            (fg.y + fg.height - eg.y) / eg.height]);
        effect.setUniform(trace.shader, "frameSize", [fg.width, fg.height]);
        effect.setUniform(trace.shader, "flipY", trace.flipY);
    },
    run: function (w, from, to, ms, lead) {
        trace.setGeometry(w, lead);
        return animate({
            window: w,
            duration: ms,
            animations: [{
                type: Effect.ShaderUniform,
                fragmentShader: trace.shader,
                uniform: "progress",
                from: from,
                to: to,
                curve: QEasingCurve.Linear
            }]
        });
    },
    windowAdded: function (w) {
        if (effects.hasActiveFullScreenEffect || !trace.candidate(w)) return;
        if (effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
        w.setData(Effect.WindowAddedGrabRole, true);
        w.glasstechTrace = trace.run(w, 0.0, 1.0, trace.openMs, 0.25);
    },
    windowClosed: function (w) {
        if (effects.hasActiveFullScreenEffect || !trace.candidate(w)) return;
        if (effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
        if (w.glasstechTrace) { cancel(w.glasstechTrace); delete w.glasstechTrace; }
        w.setData(Effect.WindowClosedGrabRole, true);
        w.glasstechTrace = trace.run(w, 1.0, 0.0, trace.closeMs, 0.0);
    },
    windowDataChanged: function (w, role) {
        // another effect took the window (e.g. a fullscreen effect) — stand down
        if (role === Effect.WindowAddedGrabRole && effect.isGrabbed(w, role) && w.glasstechTrace) {
            cancel(w.glasstechTrace); delete w.glasstechTrace;
        }
    },
    animationEnded: function (w) {
        delete w.glasstechTrace;
        w.setData(Effect.WindowAddedGrabRole, null);
    },
    init: function () {
        trace.shader = effect.addFragmentShader(Effect.MapTexture | Effect.Modulate, "trace.frag");
        trace.loadConfig();
        effect.configChanged.connect(trace.loadConfig);
        effect.animationEnded.connect(trace.animationEnded);
        effects.windowAdded.connect(trace.windowAdded);
        effects.windowClosed.connect(trace.windowClosed);
    }
};

trace.init();
