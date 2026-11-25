import QtQuick
import "ColorMath.js" as CM

// Magnified pixel grid around the pick point, with HEX and RGB readouts
Item {
    id: lp
    property var block: []
    property string hex: "#000000"
    readonly property int cells: 11
    readonly property int zoom: 12
    readonly property real side: cells * zoom
    width: Math.max(side + 8, info.width)
    height: side + 8 + 10 + info.height

    Rectangle {
        id: frame
        width: lp.side + 8; height: width
        radius: m3.cPanel(18)
        color: pal.surfaceHigh
        Canvas {
            id: grid
            x: 4; y: 4; width: lp.side; height: lp.side
            readonly property var block: lp.block
            onBlockChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d"), z = lp.zoom, r = Math.max(0, frame.radius - 4);
                ctx.reset();
                ctx.beginPath(); ctx.roundedRect(0, 0, width, height, r, r); ctx.clip();
                for (var i = 0; i < lp.block.length; i++) {
                    if (lp.block[i] === "") continue;
                    ctx.fillStyle = lp.block[i];
                    ctx.fillRect((i % lp.cells) * z, Math.floor(i / lp.cells) * z, z, z);
                }
                ctx.strokeStyle = "rgba(0,0,0,0.18)"; ctx.lineWidth = 1;
                ctx.beginPath();
                for (var k = 1; k < lp.cells; k++) {
                    ctx.moveTo(k * z + 0.5, 0); ctx.lineTo(k * z + 0.5, height);
                    ctx.moveTo(0, k * z + 0.5); ctx.lineTo(width, k * z + 0.5);
                }
                ctx.stroke();
            }
            Rectangle {
                x: (lp.cells - 1) / 2 * lp.zoom - 1; y: x
                width: lp.zoom + 2; height: width
                color: "transparent"
                border.width: 2; border.color: CM.inkOn(lp.hex)
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: 2; border.color: lp.hex
        }
    }

    Rectangle {
        id: info
        y: frame.height + 10
        width: Math.max(frame.width, infoRow.implicitWidth + 24); height: 48
        radius: m3.cPanel(24)
        color: pal.surfaceHigh
        Row {
            id: infoRow
            anchors.centerIn: parent
            spacing: 10
            Rectangle { width: 26; height: 26; radius: m3.cPanel(13); color: lp.hex; border.width: 1; border.color: pal.colorOnSurface; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: lp.hex; color: pal.colorOnSurface; font.family: globalState.fontPrimary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.DemiBold }
                Text { text: CM.rgbText(lp.hex); color: pal.colorOnSurfVar; font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale) }
            }
        }
    }
}
