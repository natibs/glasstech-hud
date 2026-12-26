// GlassTech Launcher: search (KRunner/Milou), settings, power. Styled after the concept video:
// bracketed glass frame, glowing cyan outline, line-style cyan icons, Inter type.
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.milou as Milou
import org.kde.plasma.private.sessions as Sessions
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    SystemPalette { id: desktopPalette }
    readonly property bool light: desktopPalette.window.hslLightness > 0.5

    readonly property color cCyan: (root.light ? "#78500f" : "#5fe3ff")
    readonly property color cWhite: (root.light ? "#2d2924" : "#e8fbff")
    readonly property string font: "Inter"
    readonly property string ring: Qt.resolvedUrl(light ? "../images/ring-light.svg" : "../images/ring.svg")
    function cy(a) { return (root.light ? Qt.rgba(0.46, 0.30, 0.05, a) : Qt.rgba(0.373, 0.89, 1, a)); }

    preferredRepresentation: compactRepresentation
    // width of the taskbar this launcher sits in (the panel window); the popup matches it
    property real barWidth: 0
    Plasmoid.icon: ring
    toolTipMainText: "Launcher"
    toolTipSubText: "Search apps, settings and files"

    Sessions.SessionManagement { id: session }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }
    function launch(cmd) { shell.connectSource("setsid " + cmd + " >/dev/null 2>&1 &"); root.expanded = false; }

    function power(action) {
        root.expanded = false;
        const skip = Sessions.SessionManagement.ConfirmationMode.Skip;
        if (action === "restart") session.requestReboot(skip);
        else if (action === "shutdown") session.requestShutdown(skip);
        else if (action === "hibernate") session.hibernate();
        else if (action === "logout") session.requestLogout(Sessions.SessionManagement.ConfirmationMode.ForcePrompt);
    }

    compactRepresentation: MouseArea {
        id: button
        Layout.minimumWidth: Kirigami.Units.iconSizes.medium
        Layout.preferredWidth: height
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        readonly property real panelW: button.Window.width
        onPanelWChanged: root.barWidth = panelW
        Component.onCompleted: root.barWidth = panelW
        Kirigami.Icon {
            id: ringIcon
            anchors.fill: parent
            anchors.margins: Math.round(parent.height * 0.14)
            source: root.ring
            active: button.containsMouse || root.expanded
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true; shadowColor: root.cCyan; shadowBlur: 0.8
                shadowHorizontalOffset: 0; shadowVerticalOffset: 0
                shadowOpacity: button.containsMouse || root.expanded ? 1.0 : 0.55
            }
        }
    }

    fullRepresentation: FocusScope {
        id: full
        readonly property real u: Kirigami.Units.gridUnit / 18
        readonly property real pad: 22 * u
        readonly property real rowH: 56 * u
        readonly property real itemH: 54 * u

        readonly property bool searching: search.text.length > 0
        readonly property real resultsH: searching ? (30 * u + Math.max(1, list.count) * (itemH + 6 * u)) : 0
        readonly property real powerH: powerMenu.shown ? powerMenu.height + 14 * u : 0
        readonly property real targetH: Math.min(Screen.height - 120 * u, 520 * u, pad * 2 + rowH + Math.max(resultsH, powerH))

        // same width as the taskbar (minus the popup's own frame); sensible fallback if unknown
        readonly property real popupW: Math.min(Screen.width - 40 * u, root.barWidth > 200 ? Math.max(380 * u, root.barWidth - 2 * frameInset) : 620 * u)
        readonly property real frameInset: 14.5 * u   // (floating gap 10 + popup frame ~4.5) per side
        Layout.minimumWidth: popupW; Layout.maximumWidth: popupW; Layout.preferredWidth: popupW
        // panel height glides to its target (instant while closed or during the open reveal)
        property real animH: targetH
        Behavior on animH { enabled: root.expanded && !revealAnim.running
                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Layout.minimumHeight: animH; Layout.maximumHeight: animH; Layout.preferredHeight: animH
        focus: true

        property real reveal: 1
        NumberAnimation { id: revealAnim; target: full; property: "reveal"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }

        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) {
                    search.text = "";
                    clearQuery.stop(); full.query = "";
                    full.items = []; full.signature = "";
                    powerMenu.shown = false;
                    revealAnim.restart();
                    search.forceActiveFocus();
                }
            }
        }

        // the model's query lags behind a cleared field, so the old results can fade out first
        property string query: ""
        Timer { id: clearQuery; interval: 200; onTriggered: full.query = "" }
        Milou.ResultsModel { id: results; queryString: full.query; limit: 8 }

        // ---- what's on screen is a snapshot of the model, refreshed only when it really changed ----
        // KRunner resets its model on every keystroke; mirroring it 1:1 would rebuild (and re-animate)
        // the whole list each time. Instead we coalesce bursts, compare by result id, and leave
        // unchanged rows alone. Rows whose content changed update in place and fade in again.
        property var items: []
        property bool waitedEmpty: false
        property string signature: ""
        Timer { id: syncTimer; interval: 70; onTriggered: full.sync() }
        Connections {
            target: results
            function onModelReset() { syncTimer.restart() }
            function onRowsInserted() { syncTimer.restart() }
            function onRowsRemoved() { syncTimer.restart() }
            function onLayoutChanged() { syncTimer.restart() }
            function onDataChanged() { syncTimer.restart() }
        }
        function sync() {
            const n = results.rowCount();
            if (n === 0 && full.query.length > 0 && full.items.length > 0 && !full.waitedEmpty) {
                // probably mid-refill: give the runners one more beat before showing "no matches"
                full.waitedEmpty = true; syncTimer.restart(); return;
            }
            full.waitedEmpty = false;
            const next = [];
            for (let i = 0; i < n; ++i) {
                const ix = results.index(i, 0);
                next.push({
                    row: i,
                    key: String(results.data(ix, Milou.ResultsModel.IdRole) || "") + "|" + String(results.data(ix, Qt.DisplayRole) || ""),
                    display: results.data(ix, Qt.DisplayRole) || "",
                    subtext: results.data(ix, Milou.ResultsModel.SubtextRole) || results.data(ix, Milou.ResultsModel.CategoryRole) || "",
                    icon: results.data(ix, Qt.DecorationRole)
                });
            }
            const sig = next.map(x => x.key + "~" + x.subtext).join("\n");
            if (sig === full.signature) {
                // same results: keep the rows on screen, only refresh model row numbers used for running
                for (let i = 0; i < next.length; ++i) full.items[i].row = next[i].row;
                return;
            }
            full.signature = sig;
            full.items = next;
            if (list.currentIndex >= next.length) list.currentIndex = 0;
        }

        function runIndex(i) {
            if (i < 0 || i >= full.items.length) return;
            const it = full.items[i];
            if (it.row < results.rowCount()) results.run(results.index(it.row, 0));
            root.expanded = false;
        }

        // ================= frame (concept glass: glowing outline + white corner brackets) =================
        Item {
            id: frame
            anchors.fill: parent
            anchors.margins: 0
            opacity: Math.min(1, full.reveal * 1.5)

            Rectangle {   // sheen only; the outline comes from the Plasma glass popup itself
                anchors.fill: parent
                radius: 14 * full.u
                gradient: Gradient {
                    GradientStop { position: 0.0;  color: root.cy(0.08) }
                    GradientStop { position: 0.25; color: root.cy(0.015) }
                    GradientStop { position: 1.0;  color: root.cy(0.03) }
                }
            }
            Repeater {   // corner brackets
                model: [[0, 0, 1, 1], [1, 0, -1, 1], [0, 1, 1, -1], [1, 1, -1, -1]]
                delegate: Item {
                    required property var modelData
                    readonly property real arm: 16 * full.u
                    x: modelData[0] ? frame.width - arm - 1 : 1
                    y: modelData[1] ? frame.height - arm - 1 : 1
                    width: arm; height: arm
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.cCyan; shadowBlur: 0.6
                                                shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                    Rectangle { width: parent.width; height: 2; color: root.cWhite; y: parent.modelData[1] ? parent.height - 2 : 0 }
                    Rectangle { width: 2; height: parent.height; color: root.cWhite; x: parent.modelData[0] ? parent.width - 2 : 0 }
                }
            }
        }

        // ================= content, revealed upward behind a scan line =================
        Item {
            id: clipper
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            height: parent.height * full.reveal
            clip: true

            Item {
                id: content
                width: full.width; height: full.height
                y: clipper.height - full.height
                opacity: Math.min(1, full.reveal * 1.4)

                // ---- top row: search · settings · power ----
                Rectangle {
                    id: box
                    x: full.pad; y: full.pad
                    width: parent.width - 2 * full.pad - 2 * (44 * full.u + 4 * full.u)
                    height: full.rowH
                    color: "transparent"   // bare: only the text and the blinking cursor

                    TextInput {
                        id: search
                        x: 6 * full.u; width: parent.width - 12 * full.u
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.cWhite
                        font.family: root.font; font.pixelSize: 19 * full.u; font.weight: Font.Normal
                        selectionColor: root.cCyan; selectedTextColor: (root.light ? "#fffdf5" : "#02060c")
                        clip: true
                        focus: true
                        cursorDelegate: Rectangle { width: 2; color: root.cCyan
                            layer.enabled: true
                            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.cCyan; shadowBlur: 0.6
                                                        shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                            SequentialAnimation on opacity { loops: Animation.Infinite; running: search.activeFocus
                                NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: 400 }
                                NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: 400 } } }
                        onTextChanged: {
                            list.currentIndex = 0;
                            if (text.length) { clearQuery.stop(); full.query = text; powerMenu.shown = false; }
                            else clearQuery.restart();
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !search.text.length
                            text: "Search apps, files, settings"
                            color: root.cy(0.45)
                            font.family: root.font; font.pixelSize: 19 * full.u; font.weight: Font.Light
                        }
                        Keys.onPressed: (e) => {
                            if (e.key === Qt.Key_Down) { list.incrementCurrentIndex(); e.accepted = true; }
                            else if (e.key === Qt.Key_Up) { list.decrementCurrentIndex(); e.accepted = true; }
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { full.runIndex(Math.max(0, list.currentIndex)); e.accepted = true; }
                            else if (e.key === Qt.Key_Escape) {
                                if (powerMenu.shown) powerMenu.shown = false;
                                else if (search.text.length) search.text = "";
                                else root.expanded = false;
                                e.accepted = true;
                            }
                        }
                    }
                }
                Tile {
                    id: settingsTile
                    x: box.x + box.width + 4 * full.u; y: box.y
                    icon: "configure"
                    onClicked: root.launch("systemsettings")
                }
                Tile {
                    id: powerTile
                    x: settingsTile.x + settingsTile.width + 4 * full.u; y: box.y
                    icon: "system-shutdown"
                    lit: powerMenu.shown
                    onClicked: { powerMenu.shown = !powerMenu.shown; if (powerMenu.shown) search.text = ""; }
                }

                // ---- results ----
                Text {
                    id: head
                    x: full.pad; y: box.y + box.height + 22 * full.u
                    opacity: full.searching ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    text: full.items.length ? "BEST MATCH" : "NO MATCHES"
                    color: root.cy(0.6)
                    font.family: root.font; font.pixelSize: 11 * full.u; font.weight: Font.DemiBold; font.letterSpacing: 3.5 * full.u
                }
                ListView {
                    id: list
                    x: full.pad; width: parent.width - 2 * full.pad
                    y: head.y + 20 * full.u
                    height: parent.height - y - full.pad
                    model: full.items.length      // count only: unchanged rows are never recreated
                    opacity: full.searching ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    clip: true
                    spacing: 6 * full.u
                    currentIndex: 0
                    boundsBehavior: Flickable.StopAtBounds
                    onCountChanged: if (currentIndex < 0 || currentIndex >= count) currentIndex = 0

                    delegate: Item {
                        id: row
                        required property int index
                        readonly property var it: full.items[index] || ({})
                        readonly property string key: it.key || ""
                        readonly property bool current: ListView.isCurrentItem
                        // replay the fade only when this slot now shows a different result
                        onKeyChanged: if (key.length && appeared) { opacity = 0; slide.y = 6 * full.u; appear.restart(); }
                        property bool appeared: false
                        width: ListView.view.width
                        height: full.itemH
                        opacity: 0
                        transform: Translate { id: slide; y: 6 * full.u }
                        Component.onCompleted: { appeared = true; appear.start(); }
                        ParallelAnimation {
                            id: appear
                            SequentialAnimation {
                                PauseAnimation { duration: Math.max(0, Math.min(row.index, 6)) * 28 }
                                NumberAnimation { target: row; property: "opacity"; to: 1; duration: 200; easing.type: Easing.OutCubic }
                            }
                            SequentialAnimation {
                                PauseAnimation { duration: Math.max(0, Math.min(row.index, 6)) * 28 }
                                NumberAnimation { target: slide; property: "y"; to: 0; duration: 240; easing.type: Easing.OutCubic }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 10 * full.u
                            color: root.cy(row.current ? 0.13 : (hover.hovered ? 0.06 : 0))
                            border.width: row.current ? 1 : 0
                            border.color: root.cy(0.5)
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }
                        Kirigami.Icon {   // app icon, tinted to the HUD's cyan line look
                            source: row.it.icon || ""
                            width: 26 * full.u; height: width
                            x: 16 * full.u; anchors.verticalCenter: parent.verticalCenter
                            layer.enabled: true
                            layer.effect: MultiEffect {
                                colorization: row.current ? 0.55 : 0.85
                                colorizationColor: root.cCyan
                                brightness: 0.12
                                shadowEnabled: true; shadowColor: root.cCyan; shadowBlur: 0.45; shadowOpacity: 0.7
                                shadowHorizontalOffset: 0; shadowVerticalOffset: 0
                            }
                        }
                        Column {
                            x: 60 * full.u; width: parent.width - 76 * full.u
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3 * full.u
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                text: row.it.display || ""
                                color: root.cWhite
                                font.family: root.font; font.pixelSize: 16 * full.u; font.weight: Font.Medium
                            }
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                text: row.it.subtext || ""
                                visible: text.length > 0
                                color: root.cy(0.62)
                                font.family: root.font; font.pixelSize: 12 * full.u
                            }
                        }
                        HoverHandler { id: hover; onHoveredChanged: if (hovered) list.currentIndex = row.index }
                        TapHandler { onTapped: full.runIndex(row.index) }
                    }
                }

                // ---- power menu (drops below the power tile) ----
                Rectangle {
                    id: powerMenu
                    property bool shown: false
                    width: 210 * full.u
                    height: col.implicitHeight + 12 * full.u
                    x: powerTile.x + powerTile.width - width
                    y: box.y + box.height + 12 * full.u - (shown ? 0 : 8 * full.u)
                    radius: 12 * full.u
                    color: root.cy(0.05)
                    border.width: 1; border.color: root.cy(0.45)
                    opacity: shown ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                    Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Column {
                        id: col
                        x: 6 * full.u; y: 6 * full.u; width: parent.width - 12 * full.u
                        PowerItem { label: "Restart"; icon: "system-reboot"; onActivated: root.power("restart") }
                        PowerItem { label: "Shut down"; icon: "system-shutdown"; onActivated: root.power("shutdown") }
                        PowerItem { label: "Hibernate"; icon: "system-suspend-hibernate"; enabled: session.canHibernate
                                    onActivated: root.power("hibernate") }
                        PowerItem { label: "Log off"; icon: "system-log-out"; enabled: session.canLogout
                                    onActivated: root.power("logout") }
                    }
                }
            }

            // scan line riding the top edge while revealing
            Rectangle {
                visible: full.reveal < 1
                x: 10 * full.u; width: parent.width - 20 * full.u; height: 1.5
                color: root.cWhite
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -10; width: parent.width; height: 22
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: root.cy(0.35) }
                        GradientStop { position: 1.0; color: "transparent" } } }
            }
        }

        component Tile: Rectangle {
            id: t
            property string icon
            property bool lit: false
            signal clicked()
            width: 44 * full.u; height: full.rowH
            color: "transparent"
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 22 * full.u; height: width
                source: t.icon; isMask: true
                color: t.lit || th.hovered ? root.cWhite : root.cCyan
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.cCyan
                                            shadowBlur: t.lit || th.hovered ? 1.0 : 0.4
                                            shadowOpacity: t.lit || th.hovered ? 1.0 : 0.6
                                            shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            }
            HoverHandler { id: th }
            TapHandler { onTapped: t.clicked() }
        }

        component PowerItem: Rectangle {
            id: pi
            property string label
            property string icon
            signal activated()
            width: parent ? parent.width : 0
            height: 40 * full.u
            radius: 8 * full.u
            opacity: enabled ? 1 : 0.35
            color: root.cy(ph.hovered && enabled ? 0.13 : 0)
            Kirigami.Icon {
                x: 12 * full.u; anchors.verticalCenter: parent.verticalCenter
                width: 18 * full.u; height: width
                source: pi.icon; isMask: true; color: root.cCyan
            }
            Text {
                x: 42 * full.u; anchors.verticalCenter: parent.verticalCenter
                text: pi.label; color: root.cWhite
                font.family: root.font; font.pixelSize: 15 * full.u
            }
            HoverHandler { id: ph }
            TapHandler { enabled: pi.enabled; onTapped: pi.activated() }
        }
    }
}
