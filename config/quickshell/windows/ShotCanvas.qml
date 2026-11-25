import QtQuick
import QtQuick.Shapes
import ".."
import "../windows"

Item {
    id: shotCanvas
    property alias shotTextInput: shotTextInput
    visible: shot.has
    x: shot.sx; y: shot.sy
    width: Math.max(1, shot.sw); height: Math.max(1, shot.sh)
    clip: true
    Image {
        x: -shot.sx; y: -shot.sy
        width: shot.width; height: shot.height
        source: shotFrozenImg.source
        cache: false
        smooth: true
        fillMode: Image.Stretch
    }
    Repeater {
        model: shot.strokes.length
        delegate: Shape {
            id: shotStrokeDel
            required property int index
            readonly property var st: shot.strokes[index]
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: shotStrokeDel.st ? shotStrokeDel.st.c : "transparent"
                strokeWidth: shotStrokeDel.st ? shotStrokeDel.st.w : 1
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline { path: shotStrokeDel.st ? shotStrokeDel.st.pts : [] }
            }
        }
    }
    Shape {
        id: shotCurStroke
        anchors.fill: parent
        visible: shot.drawing
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: shot.curColor
            strokeWidth: shot.sizes[globalState.shotSizeIdx]
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: shot.curPts }
        }
    }
    Repeater {
        model: shot.texts.length
        delegate: Text {
            required property int index
            readonly property var tt: shot.texts[index]
            x: tt ? tt.x : 0; y: tt ? tt.y : 0
            text: tt ? tt.t : ""
            color: tt ? tt.c : "white"
            font.family: globalState.fontPrimary
            font.pixelSize: tt ? tt.s : 20
            font.weight: Font.Bold
            style: Text.Outline
            styleColor: (tt && tt.c === "#000000") ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(0, 0, 0, 0.55)
        }
    }
    TextInput {
        id: shotTextInput
        visible: shot.editingText
        x: shot.editX; y: shot.editY
        width: Math.max(40, contentWidth + 4)
        color: shot.curColor
        font.family: globalState.fontPrimary
        font.pixelSize: shot.textSizes[globalState.shotSizeIdx]
        font.weight: Font.Bold
        selectByMouse: true
        Keys.onReturnPressed: shot.commitText()
        Keys.onEnterPressed: shot.commitText()
        Keys.onEscapePressed: shot.cancelText()
        Text {
            visible: shotTextInput.text === ""
            text: tr("shot_text_ph")
            color: shotTextInput.color
            opacity: 0.55
            font: shotTextInput.font
        }
    }
}
