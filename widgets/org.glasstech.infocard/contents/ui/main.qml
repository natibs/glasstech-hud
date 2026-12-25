import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    readonly property int hudSlot: 2
    HudLayout { owner: root }
    SystemPalette { id: desktopPalette }
    readonly property bool light: desktopPalette.window.hslLightness > 0.5
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string temp: "--"
    property string condition: "LOADING"
    property string wind: ""
    property var spark: []          // next 24 hourly temperatures
    property bool failed: false

    function wmo(c) {
        if (c === 0) return "CLEAR"; if (c <= 2) return "PARTLY CLOUDY"; if (c === 3) return "OVERCAST";
        if (c <= 48) return "FOG"; if (c <= 57) return "DRIZZLE"; if (c <= 67) return "RAIN"; if (c <= 77) return "SNOW";
        if (c <= 82) return "SHOWERS"; if (c <= 86) return "SNOW SHOWERS"; return "THUNDERSTORM";
    }
    function refresh() {
        var url = "https://api.open-meteo.com/v1/forecast?latitude=" + Plasmoid.configuration.latitude +
                  "&longitude=" + Plasmoid.configuration.longitude +
                  "&current=temperature_2m,weather_code,wind_speed_10m&hourly=temperature_2m&forecast_days=2&timezone=auto";
        var x = new XMLHttpRequest();
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            if (x.status !== 200) { root.failed = true; root.condition = "OFFLINE"; return; }
            try {
                var d = JSON.parse(x.responseText);
                root.failed = false;
                root.temp = Math.round(d.current.temperature_2m) + "°";
                root.condition = wmo(d.current.weather_code);
                root.wind = "WIND " + Math.round(d.current.wind_speed_10m) + " KM/H";
                var key = d.current.time.substring(0, 13), i0 = 0;
                for (var i = 0; i < d.hourly.time.length; i++) if (d.hourly.time[i].substring(0, 13) === key) { i0 = i; break; }
                root.spark = d.hourly.temperature_2m.slice(i0, i0 + 24);
            } catch (e) { root.failed = true; root.condition = "NO DATA"; }
        };
        x.open("GET", url); x.send();
    }
    Timer { interval: 15 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Connections { target: Plasmoid.configuration; function onValueChanged() { root.refresh(); } }

    fullRepresentation: Rectangle {
        id: card
        Layout.minimumWidth: 240; Layout.minimumHeight: 140
        Layout.preferredWidth: 320; Layout.preferredHeight: 180
        readonly property real u: Math.min(width / 320, height / 180)
        radius: 14 * u
        color: "transparent"
        border.width: 0

        Text { x: 22 * u; y: 18 * u; text: Plasmoid.configuration.city.toUpperCase(); color: (root.light ? "#f478500f" : "#b35fe3ff"); font.pixelSize: 12 * u; font.weight: Font.DemiBold; font.letterSpacing: 4 * u }
        Text { x: 20 * u; y: 36 * u; text: root.temp; color: (root.light ? "#2d2924" : "#e8fbff"); font.pixelSize: 48 * u; font.weight: Font.ExtraLight }
        Text { x: 22 * u; y: 104 * u; text: root.condition + (root.wind ? "  ·  " + root.wind : ""); color: (root.light ? "#da78500f" : "#995fe3ff"); font.pixelSize: 11 * u; font.weight: Font.Medium; font.letterSpacing: 1.2 * u }

        // 24h temperature sparkline
        Item {
            id: sp
            x: 150 * u; y: 30 * u; width: 150 * u; height: 60 * u
            readonly property real lo: root.spark.length ? Math.min.apply(null, root.spark) : 0
            readonly property real hi: root.spark.length ? Math.max.apply(null, root.spark) : 1
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                visible: root.spark.length > 1
                ShapePath {
                    strokeColor: (root.light ? "#78500f" : "#5fe3ff"); strokeWidth: 1.6 * card.u; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin
                    PathPolyline {
                        path: {
                            var pts = [], n = root.spark.length, span = Math.max(1, sp.hi - sp.lo);
                            for (var i = 0; i < n; i++) pts.push(Qt.point(i / (n - 1) * sp.width, sp.height - 4 - (root.spark[i] - sp.lo) / span * (sp.height - 8)));
                            return pts;
                        }
                    }
                }
            }
            Text { anchors.right: parent.right; anchors.top: parent.bottom; anchors.topMargin: 2 * card.u; text: "NEXT 24H  " + Math.round(sp.lo) + "°/" + Math.round(sp.hi) + "°"; color: (root.light ? "#c178500f" : "#805fe3ff"); font.family: "monospace"; font.pixelSize: 9 * card.u; visible: root.spark.length > 1 }
        }
    }
}
