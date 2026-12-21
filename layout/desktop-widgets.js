// GlassTech: place the HUD widgets on each desktop (skips any that are already there).
var W = ["org.glasstech.clockring", "org.glasstech.sysgauges", "org.glasstech.infocard", "org.glasstech.agenda", "org.glasstech.netgraph"];
var ds = desktops();
for (var i = 0; i < ds.length; i++) {
    var d = ds[i], have = {}, ws = d.widgets();
    for (var j = 0; j < ws.length; j++) have[ws[j].type] = true;
    var skip = "%%SKIP%%".split(",");      // widgets whose system modules are missing on this machine
    for (var j = 0; j < skip.length; j++) if (skip[j]) have[skip[j]] = true;
    var g = screenGeometry(d.screen);
    var s = Math.max(0.7, Math.min(1.4, Math.min(g.width / 1920, g.height / 1080)));
    var m = Math.round(36 * s);
    if (!have[W[0]]) d.addWidget(W[0], m, m, Math.round(280 * s), Math.round(280 * s));
    if (!have[W[1]]) d.addWidget(W[1], g.width - Math.round(300 * s) - m, m, Math.round(300 * s), Math.round(340 * s));
    if (!have[W[2]]) d.addWidget(W[2], m, m + Math.round(300 * s), Math.round(320 * s), Math.round(180 * s));
    if (!have[W[3]]) d.addWidget(W[3], m, m + Math.round(520 * s), Math.round(320 * s), Math.round(250 * s));
    // network readout sits where the wallpaper's old (decorative) bar panel was: bottom right, above the taskbar
    if (!have[W[4]]) {
        // bottom right, above the taskbar, where the wallpaper's old decorative bar panel was.
        // Plasma won't shrink it below its natural 330 px, so plan with that width.
        var nw = Math.max(330, Math.round(330 * s)), nh = Math.max(170, Math.round(170 * s));
        d.addWidget(W[4], g.width - Math.round(90 * s) - nw, g.height - Math.round(210 * s) - nh, nw, nh);
    }
}
