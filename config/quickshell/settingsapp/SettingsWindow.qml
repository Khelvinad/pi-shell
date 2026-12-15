import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../settings"
import "../panels"

Window {
    id: settingsWindow
    property alias kbPage: settingsSidebar.kbPage
    property alias sdMotionPage: settingsSidebar.sdMotionPage
    property alias sdMusicPage: settingsSidebar.sdMusicPage
    property alias settingsAppearancePage: settingsSidebar.settingsAppearancePage
    property int inst: (typeof winId === "number") ? winId : 0
    property bool extraOpen: true
    property string extraSection: "home"
    readonly property bool winOpen: inst === 0 ? globalState.settingsOpen : extraOpen
    readonly property string section: inst === 0 ? globalState.settingsSection : extraSection
    function setSection(v) { if (inst === 0) globalState.settingsSection = v; else extraSection = v; }
    function closeWin() {
        if (inst === 0) { globalState.settingsOpen = false; return; }
        extraOpen = false;
        var n = inst;
        Qt.callLater(function() { globalState.closeAppExtra("settings", n); });
    }
    title:   "Pi Shell Settings"
    visible: winOpen && !colorPicker.hideSettings
    color:   "transparent"
    width:   1100
    height:  800
    minimumWidth:  700
    minimumHeight: 500

    onClosing: (close) => { settingsWindow.closeWin(); }
    onVisibleChanged: if (!visible && settingsWindow.winOpen && !colorPicker.hideSettings) settingsWindow.closeWin()

    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (globalState.wpDeleteConfirm !== "")
            globalState.wpDeleteConfirm = "";
            else if (globalState.wpImportOpen && globalState.wpImportState !== "picking" && globalState.wpImportState !== "copying")
            globalState.wpImportOpen = false;
            else if (!globalState.wpImportOpen && settingsWindow.section !== "home")
            settingsWindow.setSection("home");
            else if (!globalState.wpImportOpen)
            settingsWindow.closeWin();
        }
    }

    Rectangle {
        id: settingsPopup
        anchors.fill: parent
        radius: 0
        color: globalState.alloyGlassEnabled ? ga(pal.alloyRaised, globalState.alloyGlassOpacity) : pal.alloyRaised
        Behavior on color { M3ColorAnim {} }
        clip:   true

        MouseArea {
            anchors.fill: parent
            onWheel: (event) => {
                if (settingsPopup.activeSection === "wallpaper" && settingsAppearancePage) {
                    const maxY = Math.max(0, settingsAppearancePage.appearanceFlick.contentHeight - settingsAppearancePage.appearanceFlick.height);
                    const step = (event.angleDelta.y / 120) * 48;
                    settingsAppearancePage.appearanceFlick.contentY = Math.max(0, Math.min(settingsAppearancePage.appearanceFlick.contentY - step, maxY));
                }
            }
        }

        readonly property string activeSection: settingsWindow.section

        Connections {
            target: globalState
            function onSettingsWpBrowseChanged() { if (globalState.settingsWpBrowse && settingsAppearancePage) settingsAppearancePage.appearanceFlick.contentY = 0; }
        }
        Component.onCompleted: if (globalState.settingsWpBrowse && settingsAppearancePage) settingsAppearancePage.appearanceFlick.contentY = 0

        property var sections: [
        { id: "home",             icon: "\ue1bd", label: tr("sd_home"),       sub: tr("set_sub_home")        },
        { id: "wallpaper",        icon: "\ue3f4", label: tr("settings_section_wallpaper"), sub: tr("set_sub_wallpaper"), group: "personal", gap: true },
        { id: "color",            icon: "\ue3b7", label: tr("sd_color"),      sub: tr("set_sub_color"),       group: "personal" },
        { id: "type",             icon: "\ue262", label: tr("sd_type"),       sub: tr("set_sub_type"),        group: "personal" },
        { id: "shapes",           icon: "\ue836", label: tr("sd_shapes"),     sub: tr("set_sub_shapes"),      group: "personal" },
        { id: "alloy",            icon: "\ue3b7", label: "Theme studio", sub: "Wallpaper colors and Alloy controls", group: "personal" },
        { id: "activity",         icon: "\ue8b8", label: "Activity", sub: "Profiles, focus, automation and notes", group: "desktop" },
        { id: "privacy",          icon: "\ue8e8", label: "Privacy", sub: "Current camera and microphone activity", group: "system" },
        { id: "motion",           icon: "\ue71c", label: tr("sd_motion"),     sub: tr("set_sub_motion"),      group: "personal" },
        { id: "components",       icon: "\ue429", label: tr("sd_components"), sub: tr("set_sub_components"),  group: "personal" },
        { id: "windows",          icon: "\uf088", label: tr("settings_section_windows"), sub: tr("set_sub_windows"), group: "desktop", gap: true },
        { id: "infinite desktop", icon: "\ue871", label: tr("canvas"),        sub: tr("set_sub_canvas"),      group: "desktop" },
        { id: "keyboard",         icon: "\ue312", label: tr("sd_keyboard"),   sub: tr("set_sub_keyboard"),    group: "desktop" },
        { id: "sound",            icon: "\ue050", label: tr("settings_section_sound"), sub: tr("set_sub_sound"), group: "media", gap: true },
        { id: "music",            icon: "\ue030", label: tr("settings_section_music"), sub: tr("set_sub_music"), group: "media" },
        { id: "screen record",    icon: "\ue04b", label: tr("screen_record"), sub: tr("set_sub_record"),      group: "media" },
        { id: "gaming hub",       icon: "\uea28", label: tr("gaming_hub"),    sub: tr("set_sub_gaming"),      group: "media" },
        { id: "account",          icon: "\ue7fd", label: tr("sd_account"),    sub: tr("set_sub_account"),     group: "system", gap: true },
        { id: "connections",      icon: "\ueb55", label: tr("connections"),   sub: tr("set_sub_connections"), group: "system" },
        { id: "displays",         icon: "\ue30c", label: tr("sys_displays"),  sub: tr("set_sub_displays"),    group: "system" },
        { id: "language",         icon: "\ue894", label: tr("sd_region"),     sub: tr("set_sub_language"),   group: "system" },
        { id: "power",            icon: "\ue8ac", label: tr("sd_power"), sub: tr("set_sub_power"),       group: "system" },
        { id: "system",           icon: "\ue88e", label: tr("about"), sub: tr("set_sub_system"),    group: "system" }
        ]

        readonly property var groupDefs: [
        { key: "personal", title: tr("set_group_personal"), sub: tr("set_group_personal_d") },
        { key: "desktop",  title: tr("set_group_desktop"),  sub: tr("set_group_desktop_d")  },
        { key: "media",    title: tr("set_group_media"),    sub: tr("set_group_media_d")    },
        { key: "system",   title: tr("set_group_system"),   sub: tr("set_group_system_d")   }
        ]
        function groupTitle(k) {
            for (var i = 0; i < groupDefs.length; i++) if (groupDefs[i].key === k) return groupDefs[i].title;
            return "";
        }
        function sectionById(id) {
            for (var i = 0; i < sections.length; i++) if (sections[i].id === id) return sections[i];
            return null;
        }
        function sectionsInGroup(k) {
            return sections.filter(function(s) { return s.group === k; });
        }
        function goHome() { settingsWindow.setSection("home"); }
        function sectionSummary(id) {
            switch (id) {
                case "wallpaper": {
                    var e = globalState.currentWallpaperEntry;
                    return e ? e.name + (e.animated ? " · " + globalState.wallpaperFpsLimit + " fps" : "") : tr("set_sub_wallpaper");
                }
                case "color": return (globalState.paletteSource === "preset" ? tr("palette_source_preset") : tr("palette_source_matugen")) + " · " + (globalState.colorMode === "light" ? tr("light") : tr("dark")) + (globalState.glassMode ? " · " + tr("glass_mode") : "");
                case "type": return globalState.fontPrimary + " · " + globalState.fontSecondary + " · " + Math.round(globalState.fontScale * 100) + " %";
                case "shapes": return m3.accentShape;
                case "motion": return (m3.expressive ? tr("motion_expressive") : tr("motion_standard")) + " · ×" + m3.speed.toFixed(2) + " · " + tr("sd_bounce").toLowerCase() + " ×" + m3.bounce.toFixed(2);
                case "components": return (m3.wavy ? tr("sd_wavy_on") : tr("sd_wavy_off")) + " · " + tr("sd_thickness").toLowerCase() + " " + m3.progressThickness + " px · " + tr("sd_corners").toLowerCase() + " ×" + m3.cornerScale.toFixed(1);
                case "sound": return (globalState.uiSoundsEnabled ? tr("ui_sounds") : tr("notification_sound")) + " · " + tr("notification_sound_volume").toLowerCase() + " " + Math.round(globalState.notificationSoundVolume) + " %";
                case "language": {
                    var ln = globalState.language;
                    for (var i = 0; i < i18n.languages.length; i++) if (i18n.languages[i].code === globalState.language) { ln = i18n.languages[i].name; break; }
                    return ln + " · " + (globalState.clockFormat24h ? "24h" : "12h") + " · " + (globalState.weatherLocManual ? globalState.weatherLocLabel : tr("wloc_auto"));
                }
                case "windows": return tr(globalState.layoutMode === "master" ? "layout_master" : "layout_dwindle") + " · " + tr("border_size").toLowerCase() + " " + globalState.borderSize + " px · " + tr("corner_rounding").toLowerCase() + " " + globalState.cornerRounding + " px";
                case "music": {
                    var parts = [];
                    if (globalState.musicFsCavaEnabled) parts.push(tr("mus_fscava_waves") + " " + globalState.musicFsCavaWaves);
                    if (globalState.musicLyricsTrMode !== "off") {
                        var tl = globalState.musicLyricsTrTarget;
                        for (var j = 0; j < i18n.languages.length; j++) if (i18n.languages[j].code === tl) { tl = i18n.languages[j].name; break; }
                        parts.push(tr(globalState.musicLyricsTrMode === "sub" ? "mus_tr_sub" : globalState.musicLyricsTrMode === "inv" ? "mus_tr_inv" : "mus_tr_replace") + " → " + tl);
                    }
                    return parts.length ? parts.join(" · ") : tr("set_sub_music");
                }
                case "keyboard": return kbCurLayout === "" ? tr("set_sub_keyboard") : kbLayoutDesc(kbCurLayout) + (kbCurVariant !== "" ? " · " + kbVariantDesc(kbCurLayout, kbCurVariant) : "") + (kbHyprBinds.length ? " · " + (kbHyprBinds.length + kbInfiniteBinds.length) + " " + tr("kb_sc_title").toLowerCase() : "");
                case "system": return globalState.fetchOS || tr("set_sub_system");
                case "displays": return globalState.fetchDisplay || tr("set_sub_displays");
                case "power": return tr("set_sub_power");
                case "account": return globalState.userDisplayName || tr("set_sub_account");
                default: { var s = sectionById(id); return s ? s.sub : ""; }
            }
        }

        property bool railExpanded: false

        SettingsBody { id: settingsSidebar;  }

        WpImportLayer { id: wpImportLayer;  }

        DropArea {
            id: wpImportDropArea
            anchors.fill: parent
            z: 200
            onEntered: (drag) => {
                if (!drag.hasUrls || wpImportProcess.running) { drag.accepted = false; return; }
                drag.accept(Qt.CopyAction);
                globalState.wpImportDragHover = true;
            }
            onExited: globalState.wpImportDragHover = false
            onDropped: (drop) => wpImportHandleDrop(drop)
        }
    }

    // Palette reveal target: the main pane (the window's root item has no parent for the layer effect)
    RevealLayer { placeByCompositor: true; target: settingsPopup }
}
