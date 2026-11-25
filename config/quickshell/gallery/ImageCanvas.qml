import QtQuick
import QtQuick.Shapes

Item {
    id: ieArea
    property alias iePage: iePage
    property alias ieTextInput: ieTextInput
    required property var gal
    required property var imgEditor
    anchors.top: imgEditor.ieTop.bottom
    anchors.bottom: imgEditor.ieTools.top
    anchors.left: parent.left; anchors.right: parent.right
    anchors.margins: gal.px(20)

    Image {
        id: ieProbe     // only to know the real size (with EXIF orientation applied)
        visible: false
        source: gal.imgEdit ? gal.fileUrl(gal.imgEdit.p) : ""
        autoTransform: true
        asynchronous: true
        onStatusChanged: if (status === Image.Ready && gal.imgEdit) gal.ieCrop = ({ x: 0, y: 0, w: implicitWidth, h: implicitHeight })
    }

    Item {
        id: iePage
        readonly property real srcW: Math.max(1, ieProbe.implicitWidth)
        readonly property real srcH: Math.max(1, ieProbe.implicitHeight)
        readonly property real k: Math.min(ieArea.width / srcW, ieArea.height / srcH)
        width: srcW * k; height: srcH * k
        x: (ieArea.width - width) / 2
        y: (ieArea.height - height) / 2
        visible: ieProbe.status === Image.Ready
        clip: true
        Image {
            anchors.fill: parent
            source: ieProbe.source
            autoTransform: true
            asynchronous: true
            smooth: true
            mipmap: true
            fillMode: Image.Stretch
        }
        Repeater {
            model: gal.ieStrokes.length
            delegate: Shape {
                id: ieSt
                required property int index
                readonly property var st: gal.ieStrokes[index]
                readonly property var spts: st ? st.pts.map(function (p) { return Qt.point(p.x * iePage.k, p.y * iePage.k); }) : []
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: ieSt.st ? ieSt.st.c : "transparent"
                    strokeWidth: ieSt.st ? ieSt.st.w * iePage.k : 1
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline { path: ieSt.spts }
                }
            }
        }
        Shape {
            anchors.fill: parent
            visible: gal.ieDrawing
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: gal.inkColors[gal.ieColor]
                strokeWidth: gal.penSizes[gal.ieSize]
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline { path: gal.ieCur.map(function (p) { return Qt.point(p.x * iePage.k, p.y * iePage.k); }) }
            }
        }
        Repeater {
            model: gal.ieTexts.length
            delegate: Text {
                required property int index
                readonly property var tt: gal.ieTexts[index]
                x: tt ? tt.x * iePage.k : 0
                y: tt ? tt.y * iePage.k : 0
                text: tt ? tt.t : ""
                color: tt ? tt.c : "white"
                font.family: gal.fontA
                font.pixelSize: Math.max(4, Math.round((tt ? tt.s : 20) * iePage.k))
                font.weight: Font.Bold
                style: Text.Outline
                styleColor: (tt && tt.c === "#000000") ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(0, 0, 0, 0.55)
            }
        }
        TextInput {
            id: ieTextInput
            visible: gal.ieEditingText
            x: gal.ieTextX * iePage.k
            y: gal.ieTextY * iePage.k
            width: Math.max(gal.px(60), contentWidth + 4)
            color: gal.inkColors[gal.ieColor]
            font.family: gal.fontA
            font.pixelSize: gal.textSizes[gal.ieSize]
            font.weight: Font.Bold
            selectByMouse: true
            Keys.onReturnPressed: gal.ieCommitText()
            Keys.onEnterPressed: gal.ieCommitText()
            Text {
                visible: ieTextInput.text === ""
                text: gal.tx("Escribe…", "Type…")
                color: ieTextInput.color
                opacity: 0.55
                font: ieTextInput.font
            }
        }
    }

    MouseArea {
        x: iePage.x; y: iePage.y; width: iePage.width; height: iePage.height
        enabled: gal.ieTool !== "crop"
        cursorShape: gal.ieTool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
        onPressed: (m) => {
            var sx = m.x / iePage.k, sy = m.y / iePage.k;
            if (gal.ieTool === "text") {
                gal.ieCommitText();
                gal.ieTextX = sx; gal.ieTextY = sy - gal.textSizes[gal.ieSize] * 0.6 / iePage.k;
                ieTextInput.text = "";
                gal.ieEditingText = true;
                ieTextInput.forceActiveFocus();
                return;
            }
            gal.ieCommitText();
            gal.ieCur = [Qt.point(sx, sy), Qt.point(sx + 0.01, sy + 0.01)];
            gal.ieDrawing = true;
        }
        onPositionChanged: (m) => {
            if (!gal.ieDrawing) return;
            var sx = m.x / iePage.k, sy = m.y / iePage.k;
            var p = gal.ieCur, last = p[p.length - 1];
            if (Math.abs(last.x - sx) + Math.abs(last.y - sy) < 1.5 / iePage.k) return;
            gal.ieCur = p.concat([Qt.point(sx, sy)]);
        }
        onReleased: {
            if (!gal.ieDrawing) return;
            gal.ieDrawing = false;
            gal.ieStrokes = gal.ieStrokes.concat([{ c: gal.inkColors[gal.ieColor], w: gal.penSizes[gal.ieSize] / iePage.k, pts: gal.ieCur }]);
            gal.ieHistory = gal.ieHistory.concat(["s"]);
            gal.ieCur = [];
        }
    }

    CropBox {
        anchors.fill: parent
        visible: iePage.visible
        active: gal.ieTool === "crop"
        vx: iePage.x; vy: iePage.y; vw: iePage.width; vh: iePage.height
        srcW: iePage.srcW; srcH: iePage.srcH
        rect: gal.ieCrop
        ratio: gal.ieRatio
        onBegin: gal.ieHistory = gal.ieHistory.concat([{ crop: gal.ieCrop }])
        onEdited: (r) => gal.ieCrop = r
    }
}
