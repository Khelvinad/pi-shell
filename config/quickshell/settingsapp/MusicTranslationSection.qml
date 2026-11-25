import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

ESection {
    property alias mmEmailField: mmEmailField
    title: tr("mus_tr")
    subtitle: tr("mus_tr_d")
    icon: ""
    ESettingRow {
        icon: globalState.musicLyricsTrMode === "inv" ? "\ue8d5" : globalState.musicLyricsTrMode === "sub" ? "" : globalState.musicLyricsTrMode === "replace" ? "" : ""
        label: tr("mus_tr_mode")
        desc: tr(globalState.musicLyricsTrMode === "inv" ? "mus_tr_inv_d" : globalState.musicLyricsTrMode === "sub" ? "mus_tr_sub_d" : globalState.musicLyricsTrMode === "replace" ? "mus_tr_replace_d" : "mus_tr_off_d")
        SegmentedPill {
            Layout.preferredWidth: 440
            segHeight: 28
            options: [{ value: "off", label: tr("mus_tr_off") }, { value: "replace", label: tr("mus_tr_replace") }, { value: "sub", label: tr("mus_tr_sub") }, { value: "inv", label: tr("mus_tr_inv") }]
            current: globalState.musicLyricsTrMode
            onPicked: (v) => sdMusicPage.setPref("musicLyricsTrMode", v)
            trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
            selectedColor: pal.primary
            textColor: pal.colorOnSurfVar
            selectedTextColor: pal.colorOnPrimary
            iconColor: pal.primary
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        opacity: globalState.musicLyricsTrMode !== "off" ? 1 : 0.4
        enabled: globalState.musicLyricsTrMode !== "off"
        EText {
            Layout.fillWidth: true
            Layout.topMargin: 6
            text: tr("mus_tr_lang")
            role: "labelLarge"; emph: true
            color: m3.inkSurfaceVariant
        }
        SegmentedPill {
            Layout.fillWidth: true
            columns: 5
            segHeight: 28
            fontSize: Math.round(11 * globalState.fontScale)
            options: i18n.languages.map(function(l) { return { value: l.code, label: l.name }; })
            current: globalState.musicLyricsTrTarget
            onPicked: (v) => sdMusicPage.setPref("musicLyricsTrLang", v)
            trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
            selectedColor: pal.primary
            textColor: pal.colorOnSurfVar
            selectedTextColor: pal.colorOnPrimary
            iconColor: pal.primary
        }
        ESettingRow {
            icon: ""
            label: tr("mus_tr_engine_sel")
            desc: tr(globalState.musicLyricsTrEngine === "google" ? "mus_tr_eng_google_d"
                   : globalState.musicLyricsTrEngine === "mymemory" ? "mus_tr_eng_mm_d" : "mus_tr_eng_auto_d")
            SegmentedPill {
                Layout.preferredWidth: 330
                segHeight: 28
                options: [{ value: "auto", label: tr("mus_tr_eng_auto") }, { value: "google", label: "Google" }, { value: "mymemory", label: "MyMemory" }]
                current: globalState.musicLyricsTrEngine
                onPicked: (v) => sdMusicPage.setPref("musicLyricsTrEngine", v)
                trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
                selectedColor: pal.primary
                textColor: pal.colorOnSurfVar
                selectedTextColor: pal.colorOnPrimary
                iconColor: pal.primary
            }
        }
        ESettingRow {
            visible: globalState.musicLyricsTrEngine !== "google"
            icon: "\ue0be"
            label: tr("mus_tr_email")
            desc: sdMusicPage.mmEmailMsg === "invalid" ? tr("mus_tr_email_invalid")
                : sdMusicPage.mmEmail !== "" ? tr("mus_tr_email_on") : tr("mus_tr_email_d")
            RowLayout {
                spacing: 6
                Rectangle {
                    Layout.preferredWidth: 240
                    height: 34; radius: m3.corner(10)
                    color: m3.glassy(m3.surfaceContainerHighest, 0.6)
                    border.width: 1
                    border.color: sdMusicPage.mmEmailMsg === "invalid" ? pal.error : mmEmailField.activeFocus ? pal.primary : "transparent"
                    TextInput {
                        id: mmEmailField
                        anchors.fill: parent
                        anchors.leftMargin: 10; anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
                        color: pal.colorOnSurface
                        selectByMouse: true
                        inputMethodHints: Qt.ImhEmailCharactersOnly | Qt.ImhNoAutoUppercase
                        onTextEdited: sdMusicPage.mmEmailMsg = ""
                        Keys.onReturnPressed: sdMusicPage.mmEmailSave(text)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: mmEmailField.text === "" && !mmEmailField.activeFocus
                            text: tr("mus_tr_email_ph")
                            font: mmEmailField.font
                            color: pal.muted
                        }
                    }
                }
                EButton {
                    size: "s"; variant: "tonal"
                    text: tr("mus_tr_email_save")
                    enabled: !mmEmailSaver.running && mmEmailField.text.trim() !== sdMusicPage.mmEmail
                    onClicked: sdMusicPage.mmEmailSave(mmEmailField.text)
                }
                EButton {
                    visible: sdMusicPage.mmEmail !== ""
                    size: "s"; variant: "text"
                    text: tr("mus_tr_clear")
                    enabled: !mmEmailSaver.running
                    onClicked: { mmEmailField.text = ""; sdMusicPage.mmEmailSave(""); }
                }
            }
        }
    }
    ESettingRow {
        opacity: globalState.musicLyricsTrMode !== "off" ? 1 : 0.4
        enabled: globalState.musicLyricsTrMode !== "off"
        icon: "\ue0b9"
        label: tr("mus_tr_ctx")
        desc: tr("mus_tr_ctx_d")
        ESwitch {
            checked: globalState.musicLyricsTrContext
            onToggled: { sdMusicPage.setPref("musicLyricsTrContext", !globalState.musicLyricsTrContext); globalState.playUiClick(); }
        }
    }
    ESettingRow {
        icon: sdMusicPage.trState === "ready" ? "" : sdMusicPage.trState === "checking" || sdMusicPage.trState === "installing" ? "" : ""
        label: tr("mus_tr_engine")
        desc: tr(sdMusicPage.trState === "ready" ? "mus_tr_ready"
               : sdMusicPage.trState === "checking" ? "mus_tr_checking"
               : sdMusicPage.trState === "installing" ? "mus_tr_installing"
               : sdMusicPage.trState === "failed" ? "mus_tr_failed" : "mus_tr_missing")
        EButton {
            visible: sdMusicPage.trState !== "ready" && sdMusicPage.trState !== "checking"
            size: "s"; variant: "tonal"
            icon: ""
            text: tr(sdMusicPage.trState === "installing" ? "mus_tr_installing" : "mus_tr_install")
            busy: sdMusicPage.trState === "installing"
            enabled: sdMusicPage.trState !== "installing"
            onClicked: { sdMusicPage.trState = "installing"; trInstall.running = true; }
        }
    }
    ESettingRow {
        readonly property string st: globalState.musicLyricsTrStatus
        visible: globalState.musicLyricsTrMode !== "off"
        icon: st === "ok" ? "\ue86c" : st === "" ? "\ue88e" : "\ue002"
        label: tr("mus_tr_status")
        desc: tr(st === "ok" ? "mus_tr_st_ok" : st === "google" ? "mus_tr_st_google" : st === "quota" ? "mus_tr_st_quota"
               : st === "both" ? "mus_tr_st_both" : st === "missing" ? "mus_tr_missing" : st === "error" ? "mus_tr_st_error" : "mus_tr_st_none")
    }
    ESettingRow {
        icon: ""; label: tr("mus_tr_cache"); desc: tr("mus_tr_cache_d")
        EButton {
            size: "s"; variant: "text"
            text: tr("mus_tr_clear")
            enabled: !trClear.running
            onClicked: { trClear.running = true; globalState.playUiClick(); }
        }
    }
    EText {
        Layout.fillWidth: true
        text: tr("mus_tr_vpn")
        role: "bodySmall"
        color: pal.mutedDeep
        wrapMode: Text.WordWrap
    }
}
