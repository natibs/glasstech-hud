import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

// View-only agenda. The only interactive elements are the one-time connect buttons shown before a calendar is set up,
// and "Disconnect calendar" in the right-click menu.
PlasmoidItem {
    id: root
    readonly property int hudSlot: 3
    HudLayout { owner: root }
    SystemPalette { id: desktopPalette }
    readonly property bool light: desktopPalette.window.hslLightness > 0.5
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property string helper: "sh -c '\"$HOME/.local/bin/glasstech-gcal\" "
    property string status: "loading"      // loading | ok | not_connected | waiting | error
    property bool googleAvailable: true     // false when no Google client is installed: only the link option is shown
    property string source: ""              // google | link
    property var events: []
    property string updated: ""
    property string errorText: ""

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var txt = (data["stdout"] || "").trim();
            if (source.indexOf(" fetch") > 0) {
                try {
                    var j = JSON.parse(txt.split("\n").pop());
                    root.status = j.status === "no_client" ? "not_connected" : j.status;
                    if (j.google !== undefined) root.googleAvailable = j.google;
                    if (j.status === "no_client") root.googleAvailable = false;
                    if (j.status === "ok") { root.events = j.events; root.updated = j.updated; root.source = j.source || ""; }
                    root.errorText = j.message || "";
                } catch (e) { root.status = "error"; root.errorText = "helper not found"; }
            } else {
                root.refresh();      // after connect / link-dialog / disconnect
            }
        }
    }
    function refresh() { exec.connectSource(helper + "fetch 7'"); }
    function connectGoogle() { root.status = "waiting"; exec.connectSource(helper + "connect'"); }
    function useLink() { root.status = "waiting"; exec.connectSource(helper + "link-dialog'"); }
    function disconnectAll() { root.events = []; root.status = "loading"; exec.connectSource(helper + "disconnect'"); }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: "Disconnect calendar"
            icon.name: "network-disconnect"
            enabled: root.status === "ok" || root.status === "error"
            onTriggered: root.disconnectAll()
        }
    ]
    Timer { interval: 10 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    function dayLabel(iso, allDay) {
        var d = allDay ? new Date(iso + "T00:00:00") : new Date(iso);
        var t = new Date(); t.setHours(0, 0, 0, 0);
        var dd = new Date(d); dd.setHours(0, 0, 0, 0);
        var diff = Math.round((dd - t) / 86400000);
        if (diff <= 0) return "TODAY";
        if (diff === 1) return "TOMORROW";
        return Qt.formatDate(d, "ddd dd").toUpperCase();
    }
    function timeLabel(e) {
        if (e.allDay) return "ALL DAY";
        return Qt.formatTime(new Date(e.start), "HH:mm");
    }

    fullRepresentation: Rectangle {
        id: card
        Layout.minimumWidth: 260; Layout.minimumHeight: 180
        Layout.preferredWidth: 340; Layout.preferredHeight: 300
        readonly property real u: Math.max(0.7, Math.min(width / 340, 1.6))
        radius: 14 * u
        color: "transparent"
        border.width: 0

        Text {
            id: head
            x: 20 * card.u; y: 16 * card.u
            text: "AGENDA  ·  NEXT 7 DAYS"; color: (root.light ? "#f478500f" : "#b35fe3ff")
            font.pixelSize: 11 * card.u; font.weight: Font.DemiBold; font.letterSpacing: 3 * card.u
        }

        // ----- events (view only: no mouse handling at all) -----
        Column {
            x: 20 * card.u; y: 44 * card.u; width: parent.width - 40 * card.u
            spacing: 7 * card.u
            visible: root.status === "ok"
            Repeater {
                model: root.events.slice(0, Math.max(1, Math.floor((card.height - 70 * card.u) / (34 * card.u))))
                Item {
                    width: parent.width; height: 27 * card.u
                    Rectangle { width: 3 * card.u; height: parent.height; radius: 1.5 * card.u; color: modelData.color; opacity: 0.9 }
                    Text {
                        x: 12 * card.u; y: 0
                        text: root.dayLabel(modelData.start, modelData.allDay) + "  " + root.timeLabel(modelData)
                        color: (root.light ? "#e778500f" : "#a65fe3ff"); font.family: "monospace"; font.pixelSize: 10 * card.u
                    }
                    Text {
                        x: 12 * card.u; y: 12 * card.u; width: parent.width - 12 * card.u
                        text: modelData.title; elide: Text.ElideRight
                        color: (root.light ? "#2d2924" : "#e8fbff"); font.pixelSize: 13 * card.u
                    }
                }
            }
            Text {
                visible: root.events.length === 0
                text: "NOTHING SCHEDULED"; color: (root.light ? "#c178500f" : "#805fe3ff"); font.pixelSize: 12 * card.u; font.letterSpacing: 2 * card.u
            }
        }

        // ----- not connected yet: pick a source -----
        Column {
            anchors.centerIn: parent
            width: parent.width - 40 * card.u
            spacing: 10 * card.u
            visible: root.status !== "ok"
            Text {
                width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                color: (root.light ? "#453a29" : "#cfeaf5"); font.pixelSize: 12 * card.u
                text: root.status === "waiting" ? "Waiting for you to finish in the browser or dialog…"
                    : root.status === "error" ? "Couldn't load events. " + root.errorText
                    : root.status === "loading" ? "Loading…"
                    : "Show your upcoming events here.\nRead-only: this widget can never change your calendar."
            }
            Repeater {
                model: (root.status === "not_connected" || root.status === "error")
                       ? (root.googleAvailable ? [["CONNECT GOOGLE CALENDAR", "google"], ["USE A CALENDAR LINK", "link"]]
                                               : [["USE A CALENDAR LINK", "link"]]) : []
                Rectangle {
                    required property var modelData
                    readonly property bool primary: modelData[1] === "google" || !root.googleAvailable
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: lbl.implicitWidth + 30 * card.u; height: 32 * card.u; radius: 8 * card.u
                    color: ma.containsMouse ? (root.light ? "#4078500f" : "#405fe3ff") : (primary ? (root.light ? "#2678500f" : "#265fe3ff") : "transparent")
                    border.color: primary ? (root.light ? "#da78500f" : "#995fe3ff") : (root.light ? "#5578500f" : "#555fe3ff"); border.width: 1
                    Text { id: lbl; anchors.centerIn: parent; text: modelData[0]; color: (root.light ? "#2d2924" : "#e8fbff"); font.pixelSize: 11 * card.u; font.weight: Font.DemiBold; font.letterSpacing: 1.5 * card.u }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: modelData[1] === "google" ? root.connectGoogle() : root.useLink() }
                }
            }
            Text {
                visible: root.status === "not_connected" && root.googleAvailable
                width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                color: (root.light ? "#c178500f" : "#805fe3ff"); font.pixelSize: 10 * card.u
                text: "A link works with Google, Outlook, Apple and Nextcloud calendars — no sign-in."
            }
        }
    }
}
