// GlassTech: floating, centered HUD taskbar. Replaces bottom panels (your previous layout is in the install backup).
var ICON = "%%ICON%%";
var MONO = "%%MONO%%";
var ps = panels();
for (var i = 0; i < ps.length; i++) { if (ps[i].location == "bottom") ps[i].remove(); }
var p = new Panel;
p.location = "bottom";
p.height = Math.round(gridUnit * 2.9);
p.floating = true;
p.alignment = "center";
p.lengthMode = "fit";
p.hiding = "none";
p.opacity = "translucent";

var LAUNCHER = "%%LAUNCHER%%";   // GlassTech launcher, or Kickoff when its search module is missing
var k = LAUNCHER == "org.glasstech.launcher" ? p.addWidget(LAUNCHER) : null;
if (!k) { k = p.addWidget("org.kde.plasma.kickoff"); k.currentConfigGroup = ["General"]; k.writeConfig("icon", ICON); }

var t = p.addWidget("org.kde.plasma.icontasks");
t.currentConfigGroup = ["General"];
t.writeConfig("launchers", "%%LAUNCHERS%%");
t.writeConfig("iconSpacing", 2);
t.writeConfig("maxStripes", 1);

p.addWidget("org.kde.plasma.marginsseparator");
p.addWidget("org.kde.plasma.systemtray");

var c = p.addWidget("org.kde.plasma.digitalclock");
c.currentConfigGroup = ["Appearance"];
c.writeConfig("showDate", true);
c.writeConfig("dateFormat", "custom");
c.writeConfig("customDateFormat", "ddd dd.MM");
c.writeConfig("dateDisplayFormat", 2);   // date below time
c.writeConfig("use24hFormat", 2);
c.writeConfig("showSeconds", 0);
c.writeConfig("autoFontAndSize", false);
c.writeConfig("fontFamily", MONO);
c.writeConfig("fontWeight", 400);
c.writeConfig("fontSize", 11);
