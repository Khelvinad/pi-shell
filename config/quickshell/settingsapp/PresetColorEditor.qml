import QtQuick
import QtQuick.Layouts
import "../ui"
import "../colorpick/ColorMath.js" as CM

// New preset from the color wheel or the screen eyedropper; "Add color" saves and applies it
Rectangle {
    id: pce
    readonly property string hex: colorPalettes.current
    Layout.fillWidth: true
    implicitHeight: pceRow.implicitHeight + 40
    radius: m3.corner(24)
    color: m3.glassy(m3.surfaceContainerHigh, 0.6)

    function setRgb(t) {
        var p = String(t).replace(/rgb|\(|\)/gi, "").split(/[\s,]+/).filter(function (x) { return x !== ""; }).map(Number);
        if (p.length === 3 && p.every(function (n) { return n >= 0 && n <= 255; })) colorPalettes.setHex(CM.rgbToHex(p[0], p[1], p[2]));
    }

    RowLayout {
        id: pceRow
        x: 20; y: 20; width: pce.width - 40
        spacing: 28
        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            spacing: 16
            ColorWheel {
                Layout.preferredWidth: 240; Layout.preferredHeight: 240
                hue: colorPalettes.hue; sat: colorPalettes.sat; val: colorPalettes.val
                onMoved: (h, s) => colorPalettes.setHsv(h, s, colorPalettes.val)
            }
            EText { text: tr("cp_brightness") + "  ·  " + Math.round(colorPalettes.val * 100) + " %"; role: "labelLarge"; color: m3.inkSurfaceVariant }
            ColorToneSlider {
                Layout.preferredWidth: 240
                value: colorPalettes.val
                toColor: CM.hsvToHex(colorPalettes.hue, colorPalettes.sat, 1)
                onMoved: (v) => colorPalettes.setHsv(colorPalettes.hue, colorPalettes.sat, v)
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 12
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 96
                radius: m3.corner(24)
                color: pce.hex
                border.width: 1; border.color: m3.alpha(m3.outlineVariant, 0.7)
                EText { x: 18; y: 14; text: pce.hex; role: "titleLarge"; emph: true; color: CM.inkOn(pce.hex) }
                EText { x: 18; y: 50; text: "rgb(" + CM.rgbText(pce.hex) + ")"; role: "bodyMedium"; color: CM.inkOn(pce.hex) }
            }
            ColorValueRow { label: "HEX"; value: pce.hex; editable: true; onSubmitted: (t) => colorPalettes.setHex(t) }
            ColorValueRow { label: "RGB"; value: CM.rgbText(pce.hex); editable: true; onSubmitted: (t) => pce.setRgb(t) }
            Flow {
                Layout.fillWidth: true
                spacing: 8
                EButton { text: tr("cp_eyedropper"); icon: "colorize"; variant: "tonal"; onClicked: colorPicker.start("settings") }
                EButton { text: tr("cp_add"); icon: "add"; onClicked: setPresetPalette(colorPalettes.addPreset(pce.hex)) }
                EButton {
                    visible: globalState.presetPaletteKey.indexOf("custom_") === 0
                    text: tr("cp_remove"); icon: "delete"; variant: "outlined"
                    onClicked: colorPalettes.removePreset(globalState.presetPaletteKey)
                }
            }
            EText { text: tr("cp_harmonies"); role: "titleSmall"; Layout.topMargin: 6 }
            ColorHarmonyRow {}
            EText { text: tr("cp_remove_hint"); role: "bodySmall"; color: m3.inkSurfaceVariant; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        }
    }
}
