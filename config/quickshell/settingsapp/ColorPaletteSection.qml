import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

ESection {
    title: tr("sd_color_source")
    subtitle: tr("sd_color_source_d")
    icon: ""
    ESettingRow {
        icon: ""; label: tr("color_mode")
        SegmentedPill {
            Layout.preferredWidth: 220
            options: [{ value: "light", label: tr("light"), icon: "" }, { value: "dark", label: tr("dark"), icon: "" }]
            current: globalState.colorMode
            onPicked: (v) => setColorMode(v)
            selectedColor: pal.primary; selectedTextColor: pal.colorOnPrimary
            textColor: pal.colorOnSurfVar; iconColor: pal.primary
        }
    }
    ESettingRow {
        icon: ""; label: tr("palette_source")
        SegmentedPill {
            Layout.preferredWidth: 300
            options: [{ value: "matugen", label: tr("palette_source_matugen") }, { value: "preset", label: tr("palette_source_preset") }]
            current: globalState.paletteSource
            onPicked: (v) => setPaletteSource(v)
            selectedColor: pal.primary; selectedTextColor: pal.colorOnPrimary
            textColor: pal.colorOnSurfVar; iconColor: pal.primary
        }
    }
    PresetSwatches {
        id: presetSwatches
        visible: globalState.paletteSource === "preset"
    }
    Item {
        id: editorReveal
        readonly property bool shown: presetSwatches.visible && presetSwatches.editorOpen
        readonly property real h: Math.max(0, Math.min(1, revH.value))
        Spring { id: revH; target: editorReveal.shown ? 1 : 0; token: "spatialDefault"; eps: 0.002 }
        Spring { id: revO; target: editorReveal.shown ? 1 : 0; token: "effectsDefault"; eps: 0.004 }
        Layout.fillWidth: true
        Layout.topMargin: -16 * (1 - h)
        implicitHeight: presetEditor.implicitHeight * h
        visible: shown || revH.value > 0.002
        clip: true
        PresetColorEditor {
            id: presetEditor
            width: parent.width
            y: -32 * (1 - editorReveal.h)
            opacity: Math.max(0, Math.min(1, revO.value))
            scale: 0.97 + 0.03 * editorReveal.h
            transformOrigin: Item.Top
        }
    }
    ESettingRow {
        visible: globalState.paletteSource === "preset"
        icon: "\ue30a"; label: tr("preset_apply_quickshell")
        ESwitch {
            checked: globalState.presetApplyQuickshell
            onToggled: setPresetApplyQuickshell(!globalState.presetApplyQuickshell)
        }
    }
    ESettingRow {
        visible: globalState.paletteSource === "preset"
        icon: "\ueb8e"; label: tr("preset_apply_kitty")
        ESwitch {
            checked: globalState.presetApplyKitty
            onToggled: setPresetApplyKitty(!globalState.presetApplyKitty)
        }
    }
    ESettingRow {
        readonly property bool presetOwnsKitty: globalState.paletteSource === "preset" && globalState.presetApplyKitty
        enabled: !presetOwnsKitty
        opacity: presetOwnsKitty ? 0.4 : 1.0
        icon: "\ueb8e"; label: tr("term_palette")
        desc: presetOwnsKitty ? tr("term_palette_preset_note") : tr("term_palette_d")
        SegmentedPill {
            Layout.preferredWidth: 320
            options: [{ value: "pywal",      label: tr("term_palette_pywal") },
            { value: "matugen",    label: tr("term_palette_matugen") },
            { value: "matugen_bg", label: tr("term_palette_bg") }]
            current: globalState.termPaletteMode
            onPicked: (v) => setTermPaletteMode(v)
            selectedColor: pal.primary; selectedTextColor: pal.colorOnPrimary
            textColor: pal.colorOnSurfVar; iconColor: pal.primary
        }
    }
}
