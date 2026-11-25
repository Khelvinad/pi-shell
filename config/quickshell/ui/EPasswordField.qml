import QtQuick
import QtQuick.Layouts

// Password box: hidden text shows the lockscreen's shapes (PwShapeRow), eye toggles plain text, arrow goes on
Rectangle {
    id: apf
    property alias text: apfInput.text
    property string placeholder: ""
    property string icon: "key"
    property bool error: false
    property string nextIcon: "arrow_forward"
    property bool busy: false
    property bool showNext: true
    property bool plain: false              // e.g. polkit asks for a visible (non-secret) answer
    property real shakeX: 0
    readonly property alias input: apfInput
    function shake() { apfShake.restart(); }
    SequentialAnimation {
        id: apfShake
        NumberAnimation { target: apf; property: "shakeX"; to: -12; duration: 60 }
        NumberAnimation { target: apf; property: "shakeX"; to: 12; duration: 60 }
        NumberAnimation { target: apf; property: "shakeX"; to: -8; duration: 50 }
        NumberAnimation { target: apf; property: "shakeX"; to: 8; duration: 50 }
        NumberAnimation { target: apf; property: "shakeX"; to: 0; duration: 40 }
    }
    transform: Translate { x: apf.shakeX }
    signal accepted()
    function clear() { apfInput.text = ""; apfInput.reveal = apf.plain; }
    function focusIn() { apfInput.forceActiveFocus(); }
    Layout.fillWidth: true
    implicitHeight: 52
    radius: m3.corner(26)
    property color fieldColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
    color: fieldColor
    border.width: apf.error || apfInput.activeFocus ? 2 : 0
    border.color: apf.error ? m3.error : m3.primary
    EIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: apf.icon; color: apf.error ? m3.error : m3.inkSurfaceVariant }
    TextInput {
        id: apfInput
        property bool reveal: apf.plain
        x: 52; width: parent.width - 52 - apfTrail.width - 12
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        echoMode: reveal ? TextInput.Normal : TextInput.Password
        // hidden: the glyph row below stands in for the text (input keeps focus and keys)
        opacity: reveal ? 1 : 0
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText
        color: m3.inkSurface; font.family: m3.fontBody; font.pixelSize: Math.round(15 * m3.fs)
        selectByMouse: true; clip: true
        selectionColor: m3.primary; selectedTextColor: m3.inkPrimary
        onAccepted: if (text !== "") apf.accepted()
    }
    PwShapeRow {
        x: apfInput.x; width: apfInput.width
        anchors.verticalCenter: parent.verticalCenter
        height: 30
        alignLeft: true
        visible: !apfInput.reveal
        count: apfInput.length
        color: apf.error ? m3.error : m3.primary
    }
    EText {
        x: apfInput.x
        anchors.verticalCenter: parent.verticalCenter
        visible: apfInput.text === ""
        role: "bodyLarge"; color: m3.inkSurfaceVariant
        text: apf.placeholder
    }
    MouseArea {
        x: apfInput.x; width: apfInput.width; height: parent.height
        visible: !apfInput.reveal
        cursorShape: Qt.IBeamCursor
        onClicked: apfInput.forceActiveFocus()
    }
    Row {
        id: apfTrail
        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        EIconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: !apf.plain
            icon: apfInput.reveal ? "visibility_off" : "visibility"
            onClicked: { apfInput.reveal = !apfInput.reveal; apfInput.forceActiveFocus(); }
        }
        EIconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: apf.showNext
            icon: apf.nextIcon
            variant: "tonal"
            busy: apf.busy
            enabled: apfInput.text !== "" && !apf.busy
            opacity: enabled ? 1 : 0.35
            onClicked: apf.accepted()
        }
    }
}
