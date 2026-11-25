import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../panels"

// Settings > Components: app icon style, generator options, rebuild and per-app overrides
ESection {
    id: aiSec
    title: tr("ai_title")
    subtitle: tr("ai_title_d")
    headerTrailing: EButton {
        size: "s"; variant: "text"; icon: ""; text: tr("sd_reset")
        onClicked: {
            globalState.appIconStyle = "original"; globalState.appIconStroke = 2.0;
            globalState.appIconSymbolic = true; globalState.appIconFallback = "glyph"; globalState.appIconShape = "Circle";
            globalState.appIconShapeScale = 1.0; globalState.appIconGlyphScale = 1.0; globalState.appIconSizeLinked = true;
            savePrefs();
        }
    }

    readonly property bool m3On: globalState.appIconStyle !== "original"
    property string editKey: ""                       // icon name being overridden
    readonly property var editApp: {
        if (editKey === "") return null;
        if (editKey.indexOf("qs:") === 0) {
            var il = globalState.internalApps;
            for (var j = 0; j < il.length; j++) if ("qs:" + il[j].internal === editKey) return il[j];
            return null;
        }
        var l = globalState.appList;
        for (var i = 0; i < l.length; i++) if (l[i].icon && aiSec.keyOf(l[i].icon) === editKey) return l[i];
        return null;
    }
    property bool showAll: false

    function keyOf(p) { var b = (p || "").split("/").pop(); var d = b.lastIndexOf("."); return d > 0 ? b.substring(0, d) : b; }
    function setShape(key, v) {
        var o = Object.assign({}, globalState.appIconShapeOverrides);
        if (!v) delete o[key]; else o[key] = v;
        globalState.appIconShapeOverrides = o;
        savePrefs();
    }
    // sizes: slider 0..1 <-> 0.5..1.3; linked mode scales both and keeps their ratio
    function toScale(v) { return Math.round((0.5 + v * 0.8) * 20) / 20; }
    function toPos(k) { return (k - 0.5) / 0.8; }
    function clampK(k) { return Math.max(0.5, Math.min(1.3, k)); }
    function setLinked(k) {
        var big = Math.max(globalState.appIconShapeScale, globalState.appIconGlyphScale);
        var f = k / big;
        globalState.appIconShapeScale = clampK(Math.round(globalState.appIconShapeScale * f * 100) / 100);
        globalState.appIconGlyphScale = clampK(Math.round(globalState.appIconGlyphScale * f * 100) / 100);
    }
    function setOverride(key, v) {
        var o = Object.assign({}, globalState.appIconOverrides);
        if (!v || v === "auto") delete o[key]; else o[key] = v;
        globalState.appIconOverrides = o;
        savePrefs();
    }
    readonly property var stats: {
        var idx = globalState.m3IconIndex, s = { auto: 0, symbolic: 0, glyph: 0, none: 0 };
        for (var k in idx) s[idx[k].kind] = (s[idx[k].kind] || 0) + 1;
        return s;
    }
    // preview: the system apps plus the most used apps that have an icon
    readonly property var previewApps: {
        var apps = globalState.appList.filter(function (a) { return !!a.icon; });
        apps.sort(function (a, b) { return globalState.appUsageCount(b) - globalState.appUsageCount(a); });
        return globalState.internalApps.slice(0, 3).concat(apps.slice(0, 9));
    }

    ESegmented {
        Layout.alignment: Qt.AlignHCenter
        size: "s"
        options: [{ value: "original", label: tr("ai_original"), icon: "apps" },
                  { value: "fill", label: tr("ai_fill"), icon: "circle" },
                  { value: "outline", label: tr("ai_outline"), icon: "radio_button_unchecked" }]
        current: globalState.appIconStyle
        onPicked: (v) => setM3("appIconStyle", v)
    }

    // live preview with the real icons
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: aiPrevFlow.implicitHeight + 28
        radius: m3.corner(20)
        color: m3.glassy(m3.surfaceContainerHigh, 0.6)
        Flow {
            id: aiPrevFlow
            x: 14; y: 14; width: parent.width - 28
            spacing: 14
            Repeater {
                model: aiSec.previewApps
                Item {
                    required property var modelData
                    width: 56; height: 70
                    AppIcon {
                        x: 4; width: 48; height: 48
                        iconPath: modelData.icon || ""
                        name: modelData.name || ""
                        glyph: modelData.internal ? (modelData.glyph || "") : ""
                    }
                    Text {
                        y: 52; width: parent.width
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                        color: m3.inkSurfaceVariant
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.name || ""; elide: Text.ElideRight
                    }
                }
            }
        }
    }

    ESettingRow {
        icon: "interests"; label: tr("ai_shape"); desc: tr("ai_shape_d")
        EText { role: "labelLarge"; color: m3.primary; text: globalState.appIconShape }
    }
    AppIconShapePicker {
        Layout.fillWidth: true
        current: globalState.appIconShape
        onPicked: (v) => setM3("appIconShape", v)
    }

    ESettingRow {
        icon: globalState.appIconSizeLinked ? "link" : "link_off"
        label: tr("ai_size"); desc: tr(globalState.appIconSizeLinked ? "ai_size_linked_d" : "ai_size_split_d")
        EButton {
            size: "s"; variant: globalState.appIconSizeLinked ? "filled" : "outlined"
            icon: globalState.appIconSizeLinked ? "link" : "link_off"
            text: tr(globalState.appIconSizeLinked ? "ai_size_linked" : "ai_size_split")
            onClicked: setM3("appIconSizeLinked", !globalState.appIconSizeLinked)
        }
    }
    ESettingRow {
        visible: globalState.appIconSizeLinked
        icon: "photo_size_select_large"; label: tr("ai_size_both")
        ESlider {
            Layout.preferredWidth: 220
            height: 36; trackH: 16; handleHOverride: 32
            value: aiSec.toPos(Math.max(globalState.appIconShapeScale, globalState.appIconGlyphScale))
            bubbleText: Math.round(aiSec.toScale(value) * 100) + "%"
            onMoved: (v) => aiSec.setLinked(aiSec.toScale(v))
            onReleased: savePrefs()
        }
    }
    ESettingRow {
        visible: !globalState.appIconSizeLinked
        opacity: aiSec.m3On ? 1 : 0.45; enabled: aiSec.m3On
        icon: "interests"; label: tr("ai_size_shape")
        ESlider {
            Layout.preferredWidth: 220
            height: 36; trackH: 16; handleHOverride: 32
            value: aiSec.toPos(globalState.appIconShapeScale)
            bubbleText: Math.round(aiSec.toScale(value) * 100) + "%"
            onMoved: (v) => { globalState.appIconShapeScale = aiSec.toScale(v); }
            onReleased: savePrefs()
        }
    }
    ESettingRow {
        visible: !globalState.appIconSizeLinked
        icon: "apps"; label: tr("ai_size_icon")
        ESlider {
            Layout.preferredWidth: 220
            height: 36; trackH: 16; handleHOverride: 32
            value: aiSec.toPos(globalState.appIconGlyphScale)
            bubbleText: Math.round(aiSec.toScale(value) * 100) + "%"
            onMoved: (v) => { globalState.appIconGlyphScale = aiSec.toScale(v); }
            onReleased: savePrefs()
        }
    }

    ESettingRow {
        opacity: aiSec.m3On ? 1 : 0.45; enabled: aiSec.m3On
        icon: "line_weight"; label: tr("ai_stroke"); desc: tr("ai_stroke_d")
        ESlider {
            Layout.preferredWidth: 220
            height: 36; trackH: 16; handleHOverride: 32
            steps: 4
            value: (globalState.appIconStroke - 1) / 2
            bubbleText: (1 + value * 2).toFixed(1)
            onMoved: (v) => { globalState.appIconStroke = Math.round((1 + v * 2) * 2) / 2; }
            onReleased: savePrefs()
        }
    }

    ESettingRow {
        opacity: aiSec.m3On ? 1 : 0.45; enabled: aiSec.m3On
        icon: "auto_awesome"; label: tr("ai_symbolic"); desc: tr("ai_symbolic_d")
        ESwitch { checked: globalState.appIconSymbolic; onToggled: (v) => setM3("appIconSymbolic", v) }
    }

    ESettingRow {
        opacity: aiSec.m3On ? 1 : 0.45; enabled: aiSec.m3On
        icon: "healing"; label: tr("ai_fallback"); desc: tr("ai_fallback_d")
        ESegmented {
            size: "xs"
            options: [{ value: "glyph", label: tr("ai_fb_glyph") }, { value: "letter", label: tr("ai_fb_letter") }, { value: "original", label: tr("ai_original") }]
            current: globalState.appIconFallback
            onPicked: (v) => setM3("appIconFallback", v)
        }
    }

    ESettingRow {
        opacity: aiSec.m3On ? 1 : 0.45; enabled: aiSec.m3On
        icon: globalState.m3IconBusy ? "hourglass_top" : (globalState.m3IconError !== "" ? "error" : "check_circle")
        label: globalState.m3IconBusy ? tr("ai_building").arg(globalState.m3IconDone).arg(globalState.m3IconTotal)
             : globalState.m3IconError !== "" ? tr("ai_failed") : tr("ai_ready")
        desc: globalState.m3IconError !== "" ? globalState.m3IconError + " — " + tr("ai_failed_d")
            : tr("ai_stats").arg(aiSec.stats.auto).arg(aiSec.stats.symbolic).arg(aiSec.stats.glyph + aiSec.stats.none)
        EButton {
            size: "s"; variant: "tonal"; icon: "refresh"; text: tr("ai_rebuild")
            busy: globalState.m3IconBusy
            onClicked: globalState.m3IconRegen += 1
        }
    }

    ESettingRow {
        icon: "tune"; label: tr("ai_per_app"); desc: tr("ai_per_app_d")
        EButton {
            size: "s"; variant: aiSec.showAll ? "filled" : "outlined"
            icon: aiSec.showAll ? "expand_less" : "expand_more"; text: tr("ai_choose")
            onClicked: { aiSec.showAll = !aiSec.showAll; if (!aiSec.showAll) aiSec.editKey = ""; }
        }
    }

    // editor for the picked app
    Rectangle {
        id: aiEditor
        Layout.fillWidth: true
        visible: aiSec.showAll && aiSec.editApp !== null
        implicitHeight: aiEdCol.implicitHeight + 28
        radius: m3.corner(20)
        color: m3.glassy(m3.secondaryContainer, 0.7)
        readonly property string cur: globalState.appIconOverrides[aiSec.editKey] || "auto"
        readonly property var entry: aiSec.editApp && aiSec.editApp.icon ? globalState.m3IconIndex[aiSec.editApp.icon] : undefined
        readonly property bool internal: aiSec.editApp ? !!aiSec.editApp.internal : false
        ColumnLayout {
            id: aiEdCol
            x: 14; y: 14; width: parent.width - 28
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                AppIcon {
                    Layout.preferredWidth: 52; Layout.preferredHeight: 52
                    iconPath: aiSec.editApp ? (aiSec.editApp.icon || "") : ""
                    name: aiSec.editApp ? aiSec.editApp.name : ""
                    glyph: aiSec.editApp && aiSec.editApp.internal ? aiSec.editApp.glyph : ""
                }
                AppIcon {
                    Layout.preferredWidth: 52; Layout.preferredHeight: 52
                    forceOriginal: true
                    iconPath: aiSec.editApp ? (aiSec.editApp.icon || "") : ""
                    name: aiSec.editApp ? aiSec.editApp.name : ""
                    glyph: aiSec.editApp && aiSec.editApp.internal ? aiSec.editApp.glyph : ""
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    EText { role: "titleMedium"; emph: true; text: aiSec.editApp ? aiSec.editApp.name : ""; Layout.fillWidth: true; elide: Text.ElideRight }
                    EText {
                        role: "bodySmall"; color: m3.inkSecondaryContainer; Layout.fillWidth: true; wrapMode: Text.WordWrap
                        readonly property var e: aiEditor.entry
                        text: aiEditor.internal ? tr("ai_kind_system") : !e ? tr("ai_kind_pending") : tr("ai_kind_" + e.kind) + (e.kind === "glyph" || e.kind === "none" ? " (" + e.why + ")" : "")
                    }
                }
            }
            Flow {
                Layout.fillWidth: true
                visible: !aiEditor.internal && aiSec.m3On
                spacing: 8
                Repeater {
                    model: [{ v: "auto", l: tr("ai_ov_auto"), i: "auto_fix_high" }, { v: "glyph", l: tr("ai_fb_glyph"), i: "category" },
                            { v: "letter", l: tr("ai_fb_letter"), i: "title" }, { v: "original", l: tr("ai_original"), i: "image" }]
                    EChip {
                        required property var modelData
                        readonly property string cur: globalState.appIconOverrides[aiSec.editKey] || "auto"
                        text: modelData.l; icon: modelData.i; filter: false
                        selected: modelData.v === "glyph" ? cur.indexOf("glyph:") === 0 : cur === modelData.v
                        onClicked: {
                            if (modelData.v !== "glyph") { aiSec.setOverride(aiSec.editKey, modelData.v); return; }
                            var e = globalState.m3IconIndex[aiSec.editApp.icon];
                            aiSec.setOverride(aiSec.editKey, "glyph:" + ((e && e.glyph) ? e.glyph : "apps"));
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: !aiEditor.internal && aiSec.m3On && (globalState.appIconOverrides[aiSec.editKey] || "").indexOf("glyph:") === 0
                spacing: 10
                EText { role: "labelLarge"; text: tr("ai_symbol_name") }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 36
                    radius: m3.cCtl(10)
                    color: m3.glassy(m3.surfaceContainerHighest, 0.8)
                    TextInput {
                        id: aiSymIn
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
                        color: m3.inkSurface
                        selectByMouse: true
                        validator: RegularExpressionValidator { regularExpression: /[a-z0-9_]{0,48}/ }
                        text: (globalState.appIconOverrides[aiSec.editKey] || "").substring(6)
                        onEditingFinished: if (text !== "") aiSec.setOverride(aiSec.editKey, "glyph:" + text)
                    }
                }
                Text { text: aiSymIn.text; font.family: "Material Symbols Rounded"; font.pixelSize: 26; color: m3.primary }
            }
            EText { role: "bodySmall"; color: m3.inkSecondaryContainer; text: tr("ai_symbol_hint"); Layout.fillWidth: true; wrapMode: Text.WordWrap
                    visible: !aiEditor.internal && aiSec.m3On && (globalState.appIconOverrides[aiSec.editKey] || "").indexOf("glyph:") === 0 }
            EText { role: "labelLarge"; text: tr("ai_shape"); color: m3.inkSecondaryContainer }
            AppIconShapePicker {
                Layout.fillWidth: true
                cell: 36; allowGlobal: true
                current: globalState.appIconShapeOverrides[aiSec.editKey] || ""
                onPicked: (v) => aiSec.setShape(aiSec.editKey, v)
            }
        }
    }

    // app grid (built only while open)
    Loader {
        Layout.fillWidth: true
        active: aiSec.showAll
        visible: active
        sourceComponent: Flow {
            spacing: 6
            Repeater {
                model: globalState.internalApps.concat(globalState.appList.filter(function (a) { return !!a.icon; }))
                Rectangle {
                    required property var modelData
                    readonly property string key: modelData.internal ? "qs:" + modelData.internal : aiSec.keyOf(modelData.icon)
                    readonly property bool sel: aiSec.editKey === key
                    readonly property bool custom: !!globalState.appIconOverrides[key] || !!globalState.appIconShapeOverrides[key]
                    width: 76; height: 84
                    radius: m3.corner(16)
                    color: sel ? m3.glassy(m3.secondaryContainer, 0.8) : (aiCellMa.containsMouse ? m3.glassy(m3.surfaceContainerHighest, 0.6) : "transparent")
                    AppIcon {
                        x: 18; y: 8; width: 40; height: 40
                        iconPath: modelData.icon || ""; name: modelData.name
                        glyph: modelData.internal ? modelData.glyph : ""
                    }
                    Rectangle {
                        visible: parent.custom
                        x: 50; y: 4; width: 14; height: 14; radius: 7
                        color: m3.tertiary
                        Text { anchors.centerIn: parent; text: "edit"; font.family: "Material Symbols Rounded"; font.pixelSize: 10; color: m3.inkTertiary }
                    }
                    EText {
                        y: 54; x: 4; width: parent.width - 8
                        role: "labelSmall"; color: m3.inkSurfaceVariant
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.name; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.WordWrap
                    }
                    MouseArea {
                        id: aiCellMa
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: aiSec.editKey = (aiSec.editKey === parent.key ? "" : parent.key)
                    }
                }
            }
        }
    }
}
