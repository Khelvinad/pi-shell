import QtQuick
import QtQuick.Effects
import "../ui"

// Lyric line that slides in and always fits whole, at the largest size and narrowest balanced width
Item {
    id: lff
    property string text: ""
    property color color: pal.colorOnSurface
    property string fontFamily: globalState.fontPrimary
    property real fontSize: 20          // upper bound
    property real minSize: 7
    property int weight: Font.Black
    property bool italic: false
    property int align: Text.AlignHCenter
    property int valign: Text.AlignVCenter
    property int _slot: 0
    property bool _ready: false
    property var _lay: [blank(""), blank("")]
    // Drop shadow per line, so fading a line fades text and shadow together
    property bool shadow: false
    readonly property real _sp: shadow ? 14 : 0      // clip room so the shadow is not cut at the box edge

    function blank(t) { return { t: t, px: Math.max(minSize, Math.floor(fontSize)), w: width, any: false }; }
    // glyph ink can overhang the advance box (heavy weights, italics): keep that much free at each side
    function inkPad(px) { return px * (italic ? 0.12 : 0.05); }
    function fits(px, w) {
        lffM.font.pixelSize = px;
        lffM.width = w - 2 * inkPad(px);
        return lffM.contentWidth <= lffM.width + 0.5 && lffM.contentHeight <= height;
    }
    function layout(t) {
        var W = width;
        if (t === "" || W < 8 || height < 4) return blank(t);
        lffM.text = t;
        var lo = Math.floor(minSize), hi = Math.max(lo, Math.floor(fontSize)), best = -1;
        while (lo <= hi) {
            var mid = (lo + hi) >> 1;
            if (fits(mid, W)) { best = mid; lo = mid + 1; } else hi = mid - 1;
        }
        if (best < 0) return { t: t, px: Math.floor(minSize), w: W, any: true };
        fits(best, W);
        var lines = lffM.lineCount, wlo = W * 0.35, whi = W;
        if (lines > 1) {
            while (whi - wlo > 1) {
                var wm = (wlo + whi) / 2;
                if (fits(best, wm) && lffM.lineCount <= lines) whi = wm; else wlo = wm;
            }
        }
        return { t: t, px: best, w: Math.min(W, Math.ceil(whi) + 1), any: false };
    }
    function relayout() { _lay = [layout(_lay[0].t), layout(_lay[1].t)]; }

    Component.onCompleted: { _slot = 0; _lay = [layout(text), blank("")]; _ready = true; }
    onTextChanged: {
        if (!_ready) return;
        var l = _lay.slice();
        _slot = 1 - _slot;
        l[_slot] = layout(text);
        _lay = l;
        lffSp.snap(0); lffSp.target = 1;
    }
    onWidthChanged: Qt.callLater(relayout)
    onHeightChanged: Qt.callLater(relayout)
    onFontSizeChanged: Qt.callLater(relayout)
    onFontFamilyChanged: Qt.callLater(relayout)
    onWeightChanged: Qt.callLater(relayout)
    onItalicChanged: Qt.callLater(relayout)

    Text {
        id: lffM
        visible: false
        wrapMode: Text.WordWrap
        font.family: lff.fontFamily; font.weight: lff.weight; font.italic: lff.italic
    }
    Spring { id: lffSp; target: 1; stiffness: 300; dampingRatio: 1; eps: 0.002 }
    Item {
        x: -lff._sp; y: -lff._sp
        width: lff.width + 2 * lff._sp; height: lff.height + 2 * lff._sp
        clip: true
        Repeater {
            model: 2
            Text {
                required property int index
                readonly property var lay: lff._lay[index]
                readonly property bool front: index === lff._slot
                width: lay.w
                height: lff.height
                x: lff._sp + (lff.align === Text.AlignLeft ? 0 : lff.align === Text.AlignRight ? lff.width - width : (lff.width - width) / 2)
                y: lff._sp + (front ? (1 - lffSp.value) * lff.height * 0.45 : -lffSp.value * lff.height * 0.45)
                opacity: front ? Math.min(1, lffSp.value * 1.4) : Math.max(0, 1 - lffSp.value * 1.6)
                text: lay.t
                horizontalAlignment: lff.align
                verticalAlignment: lff.valign
                wrapMode: lay.any ? Text.WrapAnywhere : Text.WordWrap
                leftPadding: lff.inkPad(lay.px); rightPadding: leftPadding
                font.family: lff.fontFamily
                font.pixelSize: lay.px
                font.weight: lff.weight
                font.italic: lff.italic
                color: lff.color
                layer.enabled: lff.shadow && lff.visible && opacity > 0 && lay.t !== ""
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: "#000000"
                    shadowOpacity: 0.4
                    shadowBlur: 0.3
                    blurMax: 12
                    shadowVerticalOffset: Math.max(1, Math.round(lay.px * 0.04))
                }
            }
        }
    }
}
