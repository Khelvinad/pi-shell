import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../ui"

Item {
    id: sdMusicPage
    property alias mmEmailField: musicTrSection.mmEmailField
    anchors.fill: parent
    visible: settingsPopup.activeSection === "music"

    // shellSavePrefs, not savePrefs: inside MusicPlayer its own savePrefs would shadow the shell's
    function setPref(key, v) { globalState[key] = v; shellSavePrefs(); }

    readonly property string trVenv: "$HOME/.local/share/qs-music/tr-venv"
    property string trState: "checking"
    Process {
        id: trCheck
        command: ["bash", "-c",
            "V=\"" + sdMusicPage.trVenv + "\"; " +
            "if [ -x \"$V/bin/python\" ] && \"$V/bin/python\" -c 'import deep_translator' 2>/dev/null; then echo ready; " +
            "elif python3 -c 'import deep_translator' 2>/dev/null; then echo ready; else echo missing; fi"]
        stdout: SplitParser { onRead: (l) => { if (sdMusicPage.trState !== "installing") sdMusicPage.trState = l.trim() === "ready" ? "ready" : "missing"; } }
    }
    Process {
        id: trInstall
        command: ["bash", "-c",
            "V=\"" + sdMusicPage.trVenv + "\"; rm -rf \"$V\" && python3 -m venv \"$V\" && " +
            "\"$V/bin/pip\" install -q --disable-pip-version-check deep-translator && " +
            "\"$V/bin/python\" -c 'import deep_translator'"]
        onExited: (code) => { sdMusicPage.trState = code === 0 ? "ready" : "failed"; }
    }
    Process {
        id: trClear
        command: ["bash", "-c", "rm -rf \"${XDG_CACHE_HOME:-$HOME/.cache}/qs-music/lyrics-tr\""]
    }
    function trRecheck() { if (trState !== "installing" && !trCheck.running) { trState = "checking"; trCheck.running = true; } }
    onVisibleChanged: if (visible) { trRecheck(); mmEmailLoad.running = true; }
    Component.onCompleted: if (visible) { trRecheck(); mmEmailLoad.running = true; }

    readonly property string mmEmailFile: "${XDG_DATA_HOME:-$HOME/.local/share}/qs-music/mymemory-email"
    property string mmEmail: ""
    property string mmEmailMsg: ""
    function mmEmailValid(e) { return /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(e); }
    function mmEmailSave(e) {
        e = e.trim();
        if (e !== "" && !mmEmailValid(e)) { mmEmailMsg = "invalid"; return; }
        mmEmailSaver.value = e;
        mmEmailSaver.stdinEnabled = true;
        mmEmailSaver.running = true;
        mmEmailSaver.write(e);
        mmEmailSaver.stdinEnabled = false;
    }
    Process {
        id: mmEmailLoad
        command: ["bash", "-c", "cat \"" + sdMusicPage.mmEmailFile + "\" 2>/dev/null"]
        stdout: SplitParser { onRead: (l) => { sdMusicPage.mmEmail = l.trim(); mmEmailField.text = sdMusicPage.mmEmail; } }
    }
    Process {
        id: mmEmailSaver
        property string value: ""
        command: ["bash", "-c",
            "F=\"" + sdMusicPage.mmEmailFile + "\"; C=\"${XDG_CACHE_HOME:-$HOME/.cache}/qs-music\"; " +
            "mkdir -p \"$(dirname \"$F\")\"; umask 077; v=$(cat); " +
            "if [ -z \"$v\" ]; then rm -f \"$F\"; else printf '%s\\n' \"$v\" > \"$F\"; chmod 600 \"$F\"; fi; " +
            "rm -f \"$C/mymemory-quota\""]
        stdinEnabled: true
        onExited: {
            sdMusicPage.mmEmail = value;
            sdMusicPage.mmEmailMsg = value === "" ? "removed" : "saved";
            globalState.playUiClick();
        }
    }

    EPage {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 12; anchors.bottomMargin: 16

        ESection {
            title: tr("mus_fscava")
            subtitle: tr("mus_fscava_d")
            icon: ""
            ESettingRow {
                icon: ""
                label: tr("mus_fscava_enable")
                desc: tr("mus_fscava_enable_d")
                ESwitch {
                    checked: globalState.musicFsCavaEnabled
                    onToggled: { sdMusicPage.setPref("musicFsCavaEnabled", !globalState.musicFsCavaEnabled); globalState.playUiClick(); }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                opacity: globalState.musicFsCavaEnabled ? 1 : 0.4
                enabled: globalState.musicFsCavaEnabled
                ESettingRow {
                    icon: ""; label: tr("mus_fscava_height"); desc: Math.round(globalState.musicFsCavaHeight * 100) + " %"
                    FractionSlider {
                        Layout.preferredWidth: 280
                        value: (globalState.musicFsCavaHeight - 0.15) / 0.45
                        trackH: 14; handleHOverride: 20; height: 22
                        activeColor: pal.toggleOn
                        inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                        steps: 9
                        showBubble: true
                        bubbleText: Math.round(globalState.musicFsCavaHeight * 100) + "%"
                        onFracMoved: (frac) => sdMusicPage.setPref("musicFsCavaHeight", Math.round((0.15 + frac * 0.45) * 20) / 20)
                    }
                }
                ESettingRow {
                    icon: ""; label: tr("mus_fscava_intensity"); desc: Math.round(globalState.musicFsCavaIntensity * 100) + " %"
                    FractionSlider {
                        Layout.preferredWidth: 280
                        value: (globalState.musicFsCavaIntensity - 0.3) / 1.3
                        trackH: 14; handleHOverride: 20; height: 22
                        activeColor: pal.toggleOn
                        inactiveColor: globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
                        steps: 13
                        showBubble: true
                        bubbleText: Math.round(globalState.musicFsCavaIntensity * 100) + "%"
                        onFracMoved: (frac) => sdMusicPage.setPref("musicFsCavaIntensity", Math.round((0.3 + frac * 1.3) * 10) / 10)
                    }
                }
                ESettingRow {
                    icon: ""; label: tr("mus_fscava_waves")
                    SegmentedPill {
                        Layout.preferredWidth: 180
                        segHeight: 28
                        options: [{ value: 1, label: "1" }, { value: 2, label: "2" }, { value: 3, label: "3" }]
                        current: globalState.musicFsCavaWaves
                        onPicked: (v) => sdMusicPage.setPref("musicFsCavaWaves", v)
                        trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
                        selectedColor: pal.primary
                        textColor: pal.colorOnSurfVar
                        selectedTextColor: pal.colorOnPrimary
                        iconColor: pal.primary
                    }
                }
                ESettingRow {
                    icon: ""; label: tr("mus_fscava_fps")
                    SegmentedPill {
                        Layout.preferredWidth: 240
                        segHeight: 28
                        options: [{ value: 20, label: "20" }, { value: 30, label: "30" }, { value: 40, label: "40" }, { value: 60, label: "60" }]
                        current: globalState.musicFsCavaFps
                        onPicked: (v) => sdMusicPage.setPref("musicFsCavaFps", v)
                        trackColor: m3.glassy(m3.surfaceContainerHighest, 0.6)
                        selectedColor: pal.primary
                        textColor: pal.colorOnSurfVar
                        selectedTextColor: pal.colorOnPrimary
                        iconColor: pal.primary
                    }
                }
            }
        }

        MusicTranslationSection { id: musicTrSection;  }
    }
}
