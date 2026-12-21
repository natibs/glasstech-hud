import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_city: city.text
    property alias cfg_latitude: lat.text
    property alias cfg_longitude: lon.text
    Kirigami.FormLayout {
        QQC2.TextField { id: city; Kirigami.FormData.label: i18n("City name:") }
        QQC2.TextField { id: lat;  Kirigami.FormData.label: i18n("Latitude:");  placeholderText: "47.37" }
        QQC2.TextField { id: lon;  Kirigami.FormData.label: i18n("Longitude:"); placeholderText: "8.55" }
        QQC2.Label { text: i18n("Weather data: Open-Meteo (open-meteo.com), no account needed."); opacity: 0.7 }
    }
}
