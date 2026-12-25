import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    SystemPalette { id: paletteNow }
    Loader {
        anchors.fill: parent
        source: paletteNow.window.hslLightness > 0.5 ? "Orrery.qml" : "Globe.qml"
    }
}
