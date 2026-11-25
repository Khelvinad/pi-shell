import QtQuick
import QtQml.Models
import ".."
import "../lockscreen"
import "../panels"
import "../ui"

Item {
    property alias lockAudioModule: lockAudioModule
    property alias lockBigClockCanvas: lockBigClockCanvas
    property alias lockClockStylePopup: lockClockStylePopup
    property alias lockEdColors: lockEdColors
    property alias lockNotifPill: lockNotifPill
    property alias lockPwArea: lockPwArea
    property alias lockSessionRow: lockSessionRow
    property alias lockUserHeader: lockUserHeader
    anchors.fill: parent
    z: 1

    MouseArea {
        anchors.fill: parent
        onClicked: { lockNotifPill.expanded = false; lockClockStylePopup.shown = false; hiddenInput.forceActiveFocus(); }
    }

    Item {
        id: lockContent
        anchors.fill: parent
        scale: 0.97 + 0.03 * lockFadeRoot.opacity
        property bool editMode: false
        property string draggingSlider: ""
        readonly property bool editorDragging: draggingSlider !== ""
        readonly property bool typing: lockState.passwordChars.length > 0
        readonly property bool blurDragging: draggingSlider === "blur"
        readonly property bool horizontalLayout: globalState.lockLayout === "horizontal"
        readonly property real modGap: 14
        readonly property real headerGap: 22
        readonly property real clockGap: 28
        readonly property real audioShift: lockAudioModule.height - lockAudioModule.collapsedH
        // Column: user header, session row, password, audio
        readonly property real stackH: lockUserHeader.height + headerGap + lockSessionRow.height + modGap + lockPwArea.height + modGap + lockAudioModule.collapsedH
        readonly property real availH: height
        readonly property bool layoutAnim: editMode && !editorDragging
        readonly property real hGap:   56 + lockBigClockCanvas.width * 0.12
        readonly property real hGroupX: (width - (lockBigClockCanvas.width + hGap + lockPwArea.width)) / 2
        property real layoutT: horizontalLayout ? 1 : 0
        Behavior on layoutT { NumberAnimation { duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasized } }
        readonly property real _cw: lockBigClockCanvas.width
        readonly property real _vTop: Math.max(0, (availH - _cw - clockGap - stackH) / 2)
        readonly property real _hTop: Math.max(0, (availH - stackH) / 2)
        // Expanded media card: uses the space below first, then lifts the group (at most into the margin)
        function _lift(slack) { return Math.max(0, Math.min(audioShift - slack - 40, slack + 40)); }
        readonly property real _vLift: _lift(_vTop)
        readonly property real _hLift: _lift(_hTop)
        readonly property real _cVx: width / 2
        readonly property real _cVy: _vTop - _vLift + _cw / 2
        readonly property real _mVx: width / 2
        readonly property real _mVy: _vTop - _vLift + _cw + clockGap + stackH / 2
        readonly property real _cHx: hGroupX + _cw / 2
        readonly property real _cHy: availH / 2
        readonly property real _mHx: hGroupX + _cw + hGap + lockPwArea.width / 2
        readonly property real _mHy: _hTop - _hLift + stackH / 2
        readonly property real _pVx: (_cVx + _mVx) / 2
        readonly property real _pVy: (_cVy + _mVy) / 2
        readonly property real _pHx: (_cHx + _mHx) / 2
        readonly property real _pHy: (_cHy + _mHy) / 2
        readonly property real _px: _pVx + (_pHx - _pVx) * layoutT
        readonly property real _py: _pVy + (_pHy - _pVy) * layoutT
        readonly property real _aV: Math.atan2(_cVy - _pVy, _cVx - _pVx)
        readonly property real _aH: Math.atan2(_cHy - _pHy, _cHx - _pHx)
        readonly property real _dA: {
            var d = _aH - _aV;
            while (d > Math.PI) d -= 2 * Math.PI;
            while (d <= -Math.PI) d += 2 * Math.PI;
            return d;
        }
        readonly property real _rV: Math.hypot(_cVx - _pVx, _cVy - _pVy)
        readonly property real _rH: Math.hypot(_cHx - _pHx, _cHy - _pHy)
        readonly property real _ang: _aV + _dA * layoutT
        readonly property real _rad: _rV + (_rH - _rV) * layoutT
        readonly property real clockCX:   _px + Math.cos(_ang) * _rad
        readonly property real clockCY:   _py + Math.sin(_ang) * _rad
        readonly property real modulesCX: _px - Math.cos(_ang) * _rad
        readonly property real modulesCY: _py - Math.sin(_ang) * _rad
        onEditModeChanged: {
            if (!editMode) draggingSlider = "";
            else { lockNotifPill.expanded = false; lockAudioModule.expanded = false; }
        }
        Connections {
            target: globalState
            function onLockScreenActiveChanged() { if (!globalState.lockScreenActive) lockContent.editMode = false; }
        }
        anchors.margins: 48
        opacity: globalState.glassMode ? 0.92 : 1.0
        Behavior on opacity { M3NumberAnim {} }

        Repeater {
            model: [lockBigClockCanvas, lockNotifPill, lockSessionRow.lockPowerBar, lockAudioModule, lockPwArea.pwBarOuter,
            lockPwArea.lockEditBtn, lockClockStylePopup, lockClockEditor, lockOptionsCard]
            delegate: LockShadow {
                required property var modelData
                target: modelData
                space: lockContent
                active: globalState.shellShadowLockOn
            }
        }
        Repeater {
            model: [lockBigClockCanvas, lockNotifPill, lockSessionRow.lockPowerBar, lockAudioModule, lockPwArea.pwBarOuter,
            lockPwArea.lockEditBtn, lockClockStylePopup, lockClockEditor, lockOptionsCard]
            delegate: LockFrost {
                required property var modelData
                target: modelData
                wallpaper: lockWallpaperSrc
                space: lockContent
                active: globalState.glassMode
            }
        }

        LockNotificationPill { id: lockNotifPill }

        LockBigClock { id: lockBigClockCanvas }

        LockClockStylePopup { id: lockClockStylePopup }

        LockSessionRow { id: lockSessionRow }

        LockUserHeader { id: lockUserHeader }

        LockAudioModule { id: lockAudioModule }

        QtObject {
            id: lockEdColors
            property color cPrimary:    pal.primary
            property color cOnPrimary:  pal.colorOnPrimary
            property color cOnSurface:  pal.colorOnSurface
            property color cOnSurfVar:  pal.colorOnSurfVar
            property color cMuted:      pal.muted
            property color cDarkest: {
                var cs = [pal.surface, pal.surfaceDeep, pal.surfaceElevated, pal.surfaceHigh, pal.surfacePop];
                var best = cs[0], bl = 2;
                for (var i = 0; i < cs.length; i++) {
                    var l = 0.2126 * cs[i].r + 0.7152 * cs[i].g + 0.0722 * cs[i].b;
                    if (l < bl) { bl = l; best = cs[i]; }
                }
                return best;
            }
            property color cPopup:      cCard
            property color cCard:       globalState.glassMode ? ga(containerDark(pal.secondaryCont), 0.85) : containerDark(pal.secondaryCont)
            property color cOff:        ga(pal.surfaceDeep, 0.5)
            property color cTrack:      globalState.glassMode ? ga(pal.surfaceDeep, 0.6) : pal.surfaceDeep
            property color cFill:       pal.toggleOn
            property color cThumb:      pal.accent
            property color cThumbBorder: pal.surfaceHigh
            property color cActiveBg:   Qt.rgba(pal.primary.r, pal.primary.g, pal.primary.b, 0.18)
            property color cHoverBg:    Qt.rgba(pal.colorOnSurfVar.r, pal.colorOnSurfVar.g, pal.colorOnSurfVar.b, 0.10)
            readonly property var styles: ["gear", "circle", "digitalV", "digitalH"]
            function cycleStyle(dir) {
                var i = styles.indexOf(globalState.lockClockStyle);
                if (i < 0) i = 0;
                globalState.lockClockStyle = styles[(i + dir + styles.length) % styles.length];
                savePrefs();
            }
        }

        Repeater {
            model: [ { dir: -1, glyph: "" }, { dir: 1, glyph: "" } ]
            Rectangle {
                required property var modelData
                z: 6
                anchors.verticalCenter: lockBigClockCanvas.verticalCenter
                x: modelData.dir < 0 ? lockBigClockCanvas.x - width - 28
                : lockBigClockCanvas.x + lockBigClockCanvas.width + 28
                width: 52; height: 52; radius: m3.cLock(26)
                opacity: lockContent.editMode && !lockContent.editorDragging ? 1 : 0
                visible: opacity > 0.01
                scale: lockContent.editMode ? 1 : 0.6
                Behavior on opacity { M3NumberAnim {} }
                Behavior on scale   { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
                color: lockEdArrowHov.hovered ? lockEdColors.cPrimary : lockEdColors.cCard
                Behavior on color { M3ColorAnim {} }
                Text {
                    anchors.centerIn: parent
                    text: modelData.glyph
                    font.family: "Material Symbols Rounded"; font.pixelSize: 30
                    color: lockEdArrowHov.hovered ? lockEdColors.cOnPrimary : lockEdColors.cOnSurface
                }
                HoverHandler { id: lockEdArrowHov }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: { lockEdColors.cycleStyle(modelData.dir); hiddenInput.forceActiveFocus(); }
                }
            }
        }

        LockClockEditor { id: lockClockEditor }

        LockOptionsCard { id: lockOptionsCard }

        LockPasswordArea { id: lockPwArea }
    }
}
