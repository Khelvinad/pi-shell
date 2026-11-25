import QtQuick
import QtQuick.Shapes
import QtQuick.Window
import "../ui"
import "IconShapes.js" as IconShapes

// App icon in the chosen style: original, or an M3 fill/outline tile with a generated glyph mask
Item {
    id: ai
    property string iconPath: ""
    property string name: ""
    property string glyph: ""                 // internal app symbol (codepoint or ligature name)
    property real glyphScale: 0.6             // same as InternalAppIcon
    property real tileRadius: -1              // < 0: round like the internal app tiles
    property color letterColor: (typeof pal !== "undefined") ? pal.primary : "#888"   // original-style initial
    property var gs: (typeof globalState !== "undefined") ? globalState : null
    property color tileColor: (typeof pal !== "undefined") ? pal.primary : "#888"
    property color inkColor: (typeof pal !== "undefined") ? pal.surfaceLowest : "#000"
    property bool forceOriginal: false
    property color letterBg: "transparent"     // backdrop behind the original-style initial
    property real letterRadius: 6
    // on-screen magnification from ancestors: textures raster at this × DPR (min 2x) to stay sharp
    property real renderScale: 1
    readonly property real px: Math.min(8, Math.max(2, Math.ceil(renderScale * Screen.devicePixelRatio * 2) / 2))   // half steps: no re-raster per pixel of a resize

    readonly property string style: (!gs || forceOriginal) ? "original" : gs.appIconStyle
    readonly property bool m3Style: style === "fill" || style === "outline"
    readonly property string iconKey: {
        var b = iconPath.split("/").pop();
        var d = b.lastIndexOf(".");
        return d > 0 ? b.substring(0, d) : b;
    }
    readonly property var entry: (m3Style && iconPath !== "" && gs) ? gs.m3IconIndex[iconPath] : undefined
    readonly property string override: (m3Style && gs && iconKey !== "") ? (gs.appIconOverrides[iconKey] || "") : ""
    // what to draw: image | letter | tileGlyph | tileMask | tileLetter
    readonly property string mode: {
        if (glyph !== "") return "internal";
        if (!m3Style) return iconPath !== "" ? "image" : "letter";
        if (override === "original") return iconPath !== "" ? "image" : "tileLetter";
        if (override === "letter") return "tileLetter";
        if (override.indexOf("glyph:") === 0) return "tileGlyph";
        if (entry && (entry.kind === "auto" || entry.kind === "symbolic") && entry[style]) return "tileMask";
        if (!entry) return iconPath !== "" ? "image" : "tileLetter";            // not generated yet / generator unavailable
        var fb = gs.appIconFallback;
        if (fb === "original" && iconPath !== "") return "image";
        if (fb === "glyph" && entry && entry.glyph) return "tileGlyph";
        return "tileLetter";
    }
    readonly property bool tiled: mode === "internal" || mode.indexOf("tile") === 0
    // per-app shape key: the icon name, or qs:<id> for the shell's own apps
    readonly property string shapeKey: {
        if (glyph === "") return iconKey;
        var l = gs && gs.internalApps ? gs.internalApps : [];
        for (var i = 0; i < l.length; i++) if (l[i].glyph === glyph) return "qs:" + l[i].internal;
        return "";
    }
    readonly property string shape: {
        if (!gs || !tiled) return "Circle";
        var o = (shapeKey !== "" && gs.appIconShapeOverrides) ? gs.appIconShapeOverrides[shapeKey] : undefined;
        var s = o || gs.appIconShape || "Circle";
        return IconShapes.valid(s) ? s : "Circle";
    }
    readonly property var fit: IconShapes.glyphFit(shape)
    // size prefs: shape = tile, ink = glyph / letter / original image (forceOriginal previews stay 1:1)
    readonly property real shapeK: (tiled && gs && !forceOriginal) ? gs.appIconShapeScale : 1
    readonly property real inkK: (gs && !forceOriginal) ? gs.appIconGlyphScale : 1
    readonly property string symbol: mode === "internal" ? glyph
        : mode === "tileGlyph" ? (override.indexOf("glyph:") === 0 ? override.substring(6) : entry.glyph) : ""

    Rectangle {
        id: aiTile
        anchors.centerIn: parent
        width: ai.width * ai.shapeK; height: ai.height * ai.shapeK
        visible: (ai.tiled && ai.shape === "Circle") || (ai.mode === "letter" && ai.letterBg.a > 0)
        radius: !ai.tiled ? ai.letterRadius : ai.tileRadius >= 0 ? ai.tileRadius : ((typeof m3 !== "undefined") ? m3.cPanel(width / 2) : width / 2)
        color: ai.tiled ? ai.tileColor : ai.letterBg
    }
    // library shape: painted once in white at 2x, tinted on the GPU (palette changes don't repaint)
    Loader {
        anchors.centerIn: parent
        active: ai.tiled && ai.shape !== "Circle"
        sourceComponent: MShape {
            width: Math.round(ai.width * ai.shapeK * ai.px); height: Math.round(ai.height * ai.shapeK * ai.px)
            scale: 1 / ai.px
            from: ai.shape; to: ai.shape; inset: 1.0
            fill: "white"
            layer.enabled: true
            layer.smooth: true; layer.mipmap: true      // drawn at px and shown at 1/px: filter, or the edge goes jagged
            layer.effect: ShaderEffect {
                property variant source
                property color tint: ai.tileColor
                fragmentShader: Qt.resolvedUrl("../ui/shaders/tintmask.frag.qsb")
            }
        }
    }

    Item {
        id: aiGlyphBox
        x: ai.width * ai.shapeK * ai.fit[1]; y: ai.height * ai.shapeK * ai.fit[2]
        width: ai.width; height: ai.height
        scale: ai.tiled ? ai.fit[0] : 1

        Image {
            id: aiMask
            anchors.centerIn: parent
            width: Math.round(ai.width * ai.glyphScale * ai.inkK); height: width   // the PNG keeps a Material em box (glyph in 20/24)
            visible: false
            source: ai.mode === "tileMask" ? "file://" + ai.entry[ai.style] : ""
            sourceSize: Qt.size(Math.min(512, Math.max(32, Math.ceil(width * ai.px))), Math.min(512, Math.max(32, Math.ceil(width * ai.px))))
            smooth: true; mipmap: true; asynchronous: true
        }
        ShaderEffect {
            anchors.fill: aiMask
            visible: ai.mode === "tileMask" && aiMask.status === Image.Ready
            property variant source: aiMask
            property color tint: ai.inkColor
            fragmentShader: Qt.resolvedUrl("../ui/shaders/tintmask.frag.qsb")
        }

        // Material Symbol as a WindingFill path: Text renders outline glyphs wrong or blurry when scaled
        Shape {
            id: aiSym
            TextMetrics { id: aiSymTm; text: ai.symbol; font.family: "Material Symbols Rounded"; font.pixelSize: aiSym.px; font.variableAxes: ({ "FILL": ai.style === "fill" ? 1 : 0 }) }
            readonly property int px: Math.max(8, Math.round(ai.width * ai.glyphScale * ai.inkK))
            anchors.centerIn: parent
            width: px; height: px
            visible: ai.symbol !== ""
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: ai.inkColor
                strokeColor: "transparent"
                fillRule: ShapePath.WindingFill
                // PathText tops the glyph at y: put the baseline at the em box bottom like Text
                PathText {
                    y: aiSym.px + aiSymTm.tightBoundingRect.y
                    text: ai.symbol
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: aiSym.px
                    font.variableAxes: ({ "FILL": ai.style === "fill" ? 1 : 0 })
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: ai.mode === "letter" || ai.mode === "tileLetter"
            text: ai.name.charAt(0).toUpperCase()
            font.family: ai.gs ? ai.gs.fontPrimary : ""
            font.pixelSize: Math.max(7, Math.round(ai.width * ai.inkK * (ai.mode === "tileLetter" ? 0.48 : 0.5)))
            font.weight: Font.Bold
            color: ai.mode === "tileLetter" ? ai.inkColor : ai.letterColor
        }
    }

    Image {
        anchors.centerIn: parent
        width: ai.width * ai.inkK; height: ai.height * ai.inkK
        visible: ai.mode === "image"
        source: ai.mode === "image" ? "file://" + ai.iconPath : ""
        sourceSize: Qt.size(Math.min(512, Math.max(32, Math.ceil(width * ai.px))), Math.min(512, Math.max(32, Math.ceil(height * ai.px))))
        fillMode: Image.PreserveAspectFit
        smooth: true; mipmap: true; asynchronous: true
    }
}
