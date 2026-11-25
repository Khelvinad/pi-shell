import QtQuick

// Builds its settings page only while that section is shown, so hidden pages cost no bindings
Loader {
    property string section
    anchors.fill: parent
    active: settingsPopup.activeSection === section
}
