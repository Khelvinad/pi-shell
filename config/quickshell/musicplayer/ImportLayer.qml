import QtQuick
import QtQuick.Layouts
import "../appkit"
import "../ui" as RcUi

Item {
    id: impLayer
    required property var mp
    anchors.fill: parent
    z: 150
    readonly property bool shown: mp.impOpen || (mp.impHover && !mp.edOpen)
    readonly property bool hot: mp.impHover
    visible: opacity > 0.01
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    Rectangle { anchors.fill: parent; color: "#000000"; opacity: mp.glass ? 0.0 : 0.55 }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onClicked: if (!mp.impBusy) mp.impOpen = false
        onWheel: (wheel) => { wheel.accepted = true; }
    }

    Rectangle {
        id: impCard
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, mp.px(580))
        height: impCol.implicitHeight + 64
        radius: mp.rc(28)
        color: mp.m3High
        scale: impLayer.shown ? (impLayer.hot ? 1.03 : 1) : 0.94
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (wheel) => { wheel.accepted = true; } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 12
            radius: mp.rc(20)
            color: mp.cPrimary
            opacity: impLayer.hot ? 0.12 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
        Canvas {
            anchors.fill: parent
            anchors.margins: 12
            property color lineColor: impLayer.hot ? mp.cPrimary : mp.cMuted
            property bool solid: impLayer.hot
            onLineColorChanged: requestPaint()
            onSolidChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = lineColor;
                ctx.lineWidth = solid ? 2.5 : 2;
                ctx.setLineDash(solid ? [] : [10, 7]);
                ctx.beginPath();
                ctx.roundedRect(1, 1, width - 2, height - 2, mp.rc(20), mp.rc(20));
                ctx.stroke();
            }
        }
        Rectangle {
            anchors.top: parent.top; anchors.right: parent.right
            anchors.topMargin: 22; anchors.rightMargin: 22
            width: 32; height: 32; radius: mp.rc(16)
            visible: !mp.impBusy
            color: impCloseHov.hovered ? mp.cSurfVar : "transparent"
            Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 140 } }
            Glyph { anchors.centerIn: parent; text: "close"; size: 18 }
            HoverHandler { id: impCloseHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mp.impOpen = false }
        }

        ColumnLayout {
            id: impCol
            anchors.left: parent.left; anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 44; anchors.rightMargin: 44
            spacing: 14

            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 76; Layout.preferredHeight: 76
                ShapeView {
                    mp: impLayer.mp
                    anchors.fill: parent
                    visible: !mp.impBusy
                    from: "Cookie9Sided"; to: "Sunny"
                    t: impLayer.hot ? 1 : 0
                    rot: impLayer.hot ? 30 : 0
                    Behavior on t { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                    Behavior on rot { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                    fill: impLayer.hot ? mp.cPrimary : mp.cPrimCont
                    Glyph {
                        anchors.centerIn: parent
                        text: impLayer.hot ? "download" : "library_music"
                        size: 38
                        color: impLayer.hot ? mp.cOnPrimary : mp.m3OnPrimCont
                    }
                }
                MorphLoader { mp: impLayer.mp; anchors.centerIn: parent; size: 56; fillColor: mp.cPrimary; visible: mp.impBusy; running: visible }
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: mp.impState === "picking" ? mp.tx("Elige los archivos en la ventana del selector…", "Pick the files in the file picker…")
                    : mp.impState === "copying" ? (mp.importMode === "copy" ? mp.tx("Importando música…", "Importing music…") : mp.tx("Añadiendo a la biblioteca…", "Adding to library…"))
                    : impLayer.hot ? mp.tx("Suelta para añadir", "Drop to add")
                    : mp.tx("Arrastra aquí tus canciones o carpetas", "Drag your songs or folders here")
                font.family: mp.fontA
                font.pixelSize: mp.px(19)
                font.weight: Font.DemiBold
                color: mp.cOnSurface
            }
            Text {
                Layout.fillWidth: true
                visible: mp.impState === "copying" && mp.impTotal > 0
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle; RcUi.Marquee {}
                text: mp.impDone + " / " + mp.impTotal + "  ·  " + mp.impCur
                font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cOnSurfVar
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 40; Layout.rightMargin: 40
                spacing: 10
                visible: !mp.impBusy && !impLayer.hot
                Rectangle { Layout.fillWidth: true; height: 1; color: mp.cMutedDeep }
                Text { text: mp.tx("o", "or"); font.family: mp.fontB; font.pixelSize: mp.px(12); color: mp.cMuted }
                Rectangle { Layout.fillWidth: true; height: 1; color: mp.cMutedDeep }
            }
            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: mp.px(8)
                visible: !impLayer.hot
                enabled: !mp.impBusy
                PillBtn { mp: impLayer.mp; glyph: "folder_open"; label: mp.tx("Buscar en el explorador", "Browse files"); primary: true; implicitHeight: mp.px(48); onClicked: mp.impPick("audio") }
                PillBtn { mp: impLayer.mp; glyph: "create_new_folder"; label: mp.tx("Carpeta", "Folder"); implicitHeight: mp.px(48); onClicked: mp.impPick("dir") }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: impMsgRow.implicitHeight + 18
                radius: mp.rc(14)
                visible: mp.impState === "done" && mp.impMsg !== "" && !impLayer.hot
                readonly property color kindColor: mp.impKind === "ok" ? mp.cPositive : mp.impKind === "warn" ? mp.cAccent : mp.cError
                color: Qt.rgba(kindColor.r, kindColor.g, kindColor.b, 0.14)
                RowLayout {
                    id: impMsgRow
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    spacing: 10
                    Glyph { text: mp.impKind === "ok" ? "check_circle" : mp.impKind === "warn" ? "info" : "error"; size: 18; color: parent.parent.kindColor }
                    Text {
                        Layout.fillWidth: true
                        text: mp.impMsg
                        wrapMode: Text.WordWrap
                        font.family: mp.fontB; font.pixelSize: mp.px(14)
                        color: mp.cOnSurface
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; height: 1; color: mp.cMutedDeep; opacity: 0.6 }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    text: mp.tx("Al añadir:", "When adding:")
                    font.family: mp.fontB; font.pixelSize: mp.px(12); font.weight: Font.Medium
                    color: mp.cOnSurfVar
                }
                Seg {
                    mp: impLayer.mp
                    Layout.fillWidth: true
                    segHeight: mp.px(36)
                    enabled: !mp.impBusy
                    current: mp.importMode
                    options: [
                        { value: "copy", label: mp.tx("Copiar a Música", "Copy to Music"), icon: "content_copy" },
                        { value: "add", label: mp.tx("Dejar donde están", "Keep in place"), icon: "link" }
                    ]
                    onPicked: (v) => mp.importMode = v
                }
            }

            Text {
                text: mp.tx("Formatos compatibles", "Supported formats")
                font.family: mp.fontB; font.pixelSize: mp.px(12); font.weight: Font.Medium
                color: mp.cOnSurfVar
            }
            Repeater {
                model: [
                    { icon: "graphic_eq", label: mp.tx("Con pérdida", "Lossy"), exts: ["MP3", "M4A", "AAC", "OGG", "OPUS", "WMA"] },
                    { icon: "high_quality", label: mp.tx("Sin pérdida", "Lossless"), exts: ["FLAC", "WAV", "AIFF", "ALAC", "APE", "WV"] },
                    { icon: "queue_music", label: mp.tx("Listas", "Playlists"), exts: ["M3U", "M3U8"] }
                ]
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 8
                    Glyph { text: modelData.icon; size: 16; color: mp.cPrimary; Layout.preferredWidth: 20 }
                    Text {
                        text: modelData.label
                        font.family: mp.fontB; font.pixelSize: mp.px(12)
                        color: mp.cOnSurfVar
                        Layout.preferredWidth: 96
                        elide: Text.ElideRight; RcUi.Marquee {}
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: modelData.exts
                            delegate: Rectangle {
                                required property string modelData
                                width: impChipTxt.implicitWidth + 16
                                height: 22; radius: mp.rc(11)
                                color: mp.cSurfVar
                                Text {
                                    id: impChipTxt
                                    anchors.centerIn: parent
                                    text: modelData
                                    font.family: mp.fontB; font.pixelSize: mp.px(11); font.weight: Font.Medium
                                    color: mp.cOnSurfVar
                                }
                            }
                        }
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                Layout.topMargin: 2
                text: mp.importMode === "copy"
                      ? mp.tx("Los archivos se copiarán a ", "Files will be copied to ") + mp.prettyPath(mp.libDirs[0] || mp.musicDir) + mp.tx(" (las carpetas mantienen su estructura; los duplicados se omiten).", " (folders keep their structure; duplicates are skipped).")
                      : mp.tx("Se añadirán a la biblioteca sin moverlos de su sitio.", "They'll be added to the library without moving them.")
                font.family: mp.fontB; font.pixelSize: mp.px(11)
                color: mp.cMuted
                wrapMode: Text.WordWrap
            }
        }
    }
}
