import QtQuick
import "../appkit"

Column {
    id: ieTools
    required property var gal
    required property var imgEditor
    anchors.bottom: parent.bottom
    anchors.bottomMargin: gal.px(14)
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: gal.px(10)

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        height: gal.px(48)
        width: ieOpts.width + gal.px(16)
        radius: gal.rc(height / 2)
        color: Qt.rgba(1, 1, 1, 0.08)
        Row {
            id: ieOpts
            anchors.centerIn: parent
            spacing: gal.px(4)
            Repeater {
                model: gal.ieTool === "crop" ? gal.ratios : []
                delegate: Rectangle {
                    id: rb
                    required property var modelData
                    readonly property bool sel: Math.abs(gal.ieRatio - modelData.v) < 0.001
                    height: gal.px(34); width: rbT.implicitWidth + gal.px(24); radius: gal.rc(height / 2)
                    color: sel ? gal.cPrimary : (rbHov.hovered ? Qt.rgba(1, 1, 1, 0.12) : "transparent")
                    Text { id: rbT; anchors.centerIn: parent; text: rb.modelData.label; font.family: gal.fontB; font.pixelSize: gal.px(13); font.weight: Font.DemiBold; color: rb.sel ? gal.cOnPrimary : "white" }
                    HoverHandler { id: rbHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            gal.ieHistory = gal.ieHistory.concat([{ crop: gal.ieCrop }]);
                            gal.ieRatio = rb.modelData.v;
                            gal.ieCrop = gal.ratioRect(imgEditor.iePage.srcW, imgEditor.iePage.srcH, rb.modelData.v);
                        }
                    }
                }
            }
            IconBtn {
                visible: gal.ieTool === "crop"; onDark: true; glyph: "restart_alt"
                onClicked: { gal.ieHistory = gal.ieHistory.concat([{ crop: gal.ieCrop }]); gal.ieRatio = 0; gal.ieCrop = ({ x: 0, y: 0, w: imgEditor.iePage.srcW, h: imgEditor.iePage.srcH }); }
            }
            Repeater {
                model: gal.ieTool !== "crop" ? gal.inkColors : []
                delegate: ColorDot {
                    required property var modelData
                    required property int index
                    dot: modelData
                    sel: gal.ieColor === index
                    onClicked: { gal.ieColor = index; if (gal.ieEditingText) imgEditor.ieTextInput.forceActiveFocus(); }
                }
            }
            Rectangle { visible: gal.ieTool !== "crop"; width: 1; height: gal.px(24); anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.2) }
            Repeater {
                model: gal.ieTool !== "crop" ? 3 : 0
                delegate: Item {
                    required property int index
                    width: gal.px(32); height: gal.px(36)
                    Rectangle {
                        anchors.centerIn: parent
                        width: gal.px(30); height: width; radius: gal.rc(width / 2)
                        color: gal.ieSize === index ? gal.ga(gal.cPrimary, 0.3) : "transparent"
                        Rectangle { anchors.centerIn: parent; width: [6, 10, 15][index]; height: width; radius: gal.rc(width / 2); color: gal.inkColors[gal.ieColor] }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { gal.ieSize = index; if (gal.ieEditingText) imgEditor.ieTextInput.forceActiveFocus(); } }
                }
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: gal.px(8)
        Repeater {
            model: [
                { v: "crop", icon: "crop", label: gal.tx("Recortar", "Crop") },
                { v: "pen", icon: "draw", label: gal.tx("Lápiz", "Pen") },
                { v: "text", icon: "title", label: gal.tx("Texto", "Text") }
            ]
            delegate: Rectangle {
                id: tb
                required property var modelData
                readonly property bool sel: gal.ieTool === modelData.v
                height: gal.px(44); width: tbRow.width + gal.px(30); radius: gal.rc(height / 2)
                color: sel ? gal.cPrimary : (tbHov.hovered ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08))
                Behavior on color { ColorAnimation { duration: gal.themeSwitching ? 0 : 160 } }
                Row {
                    id: tbRow
                    anchors.centerIn: parent
                    spacing: gal.px(8)
                    Glyph { anchors.verticalCenter: parent.verticalCenter; text: tb.modelData.icon; size: gal.px(20); color: tb.sel ? gal.cOnPrimary : "white" }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: tb.modelData.label; font.family: gal.fontB; font.pixelSize: gal.px(13); font.weight: Font.DemiBold; color: tb.sel ? gal.cOnPrimary : "white" }
                }
                HoverHandler { id: tbHov; cursorShape: Qt.PointingHandCursor }
                MouseArea { anchors.fill: parent; onClicked: { gal.ieCommitText(); gal.ieTool = tb.modelData.v; } }
            }
        }
    }
}
