import QtQuick
import ".."
import "../ui"
import "../controlcenter"

// Sound page: output and mic sliders, output device pill, player and EQ context chips
WxPage {
    id: sp
    property bool vert: false
    property bool pickerOpen: false
    onShownChanged: { pickerOpen = false; if (shown) refreshAudioOutputs(); }

    Column {
        width: sp.width
        spacing: 12
        // fades out under the device picker (its rounded corners would show the titles)
        opacity: sp.pickerOpen ? 0 : 1
        Behavior on opacity { M3NumberAnim { duration: m3.durFast } }

        Repeater {
            model: [
                { key: "out", title: tr("mx_output") },
                { key: "mic", title: tr("mx_mic") }
            ]
            Column {
                required property var modelData
                required property int index
                readonly property bool out: modelData.key === "out"
                width: sp.width
                spacing: 6
                opacity: sp.st(index)
                transform: Translate { y: (1 - sp.st(index)) * 14 }
                Item {
                    width: parent.width
                    height: tTitle.implicitHeight
                    Text {
                        id: tTitle
                        text: modelData.title
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                        color: m3.inkSurfaceVariant
                    }
                    Text {
                        anchors.right: parent.right
                        text: slider.muted ? tr("mx_muted") : Math.round(slider.value * 100) + "%"
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
                        color: slider.muted ? m3.error : m3.primary
                    }
                }
                CcMuteSlider {
                    id: slider
                    readonly property real value: (parent.out ? globalState.rawVolumeValue : globalState.rawMicVolume) / 100
                    width: parent.width
                    height: 40
                    muted: parent.out ? globalState.isMuted : globalState.isMicMuted
                    icon: parent.out ? (muted ? "" : "") : (muted ? "" : "")
                    level: value
                    activeColor: muted ? Qt.darker(pal.error, 1.8) : pal.toggleOn
                    // lighter empty track: the default one blends into the card background
                    inactiveColor: m3.cardTileHi
                    onToggleMute: parent.out ? globalState.toggleMute() : globalState.toggleMicMute()
                    onPctMoved: (v) => { if (parent.out) setVolumePercent(v); else setMicPercent(v); }
                }
                MxOutputPill {
                    visible: parent.out
                    width: parent.width
                    open: sp.pickerOpen
                    onToggle: sp.pickerOpen = !sp.pickerOpen
                }
            }
        }

        Flow {
            width: sp.width
            spacing: 6
            opacity: sp.st(2)
            transform: Translate { y: (1 - sp.st(2)) * 14 }
            Repeater {
                model: [
                    { icon: "equalizer", text: globalState.eqPreset !== "" ? globalState.eqPreset : tr("mx_custom") },
                    { icon: "graphic_eq", text: globalState.mediaLyricsSynced ? tr("mx_synced") : "" }
                ]
                Rectangle {
                    required property var modelData
                    visible: modelData.text !== ""
                    height: 28
                    width: Math.min(sp.width, cRow.implicitWidth + 20)
                    radius: m3.cCtl(10)
                    color: "transparent"
                    border.width: 1
                    border.color: m3.outlineVariant
                    Row {
                        id: cRow
                        anchors.centerIn: parent
                        spacing: 5
                        EIcon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 15; color: m3.inkSurfaceVariant }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, sp.width - 44)
                            text: modelData.text
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                            color: m3.inkSurface
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }

    MxOutputPicker {
        width: sp.width
        height: sp.height
        open: sp.pickerOpen
        onClose: sp.pickerOpen = false
    }
}
