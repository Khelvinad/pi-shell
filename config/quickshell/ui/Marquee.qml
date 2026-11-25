import QtQuick

// In a single-line Text: overflowing text stays cut for a second, then scrolls as an endless carousel
Item {
    id: mq
    readonly property Text t: parent as Text
    property real gap: 32
    property real speed: 36            // px per second
    property int startDelay: 1000
    readonly property real natural: t ? t.implicitWidth : 0
    readonly property bool overflow: t !== null && t.wrapMode === Text.NoWrap && t.width > 8
                                     && t.text !== "" && natural > t.width + 1
    readonly property bool shown: t !== null && t.visible
                                  && (Window.window === null || Window.window.visible)
    readonly property bool want: overflow && shown
    property bool running: false
    property bool hidden: false
    property real offset: 0
    property real l0: 0
    property real span: 0
    property color c0: "transparent"
    width: 0; height: 0

    // A host "Behavior on color" fades the swap and reports the faded value; keep the last known color
    function setHidden(v) { hidden = v }
    function restart() {
        anim.stop(); setHidden(false); running = false; offset = 0
        if (want) delay.restart(); else delay.stop()
    }
    function sync() {
        // Let the host's own color binding come back for a moment and read it
        setHidden(false)
        if (t.color.a > 0.02 || c0.a <= 0.02) c0 = t.color
        l0 = t.leftPadding
        span = natural - t.leftPadding - t.rightPadding + gap
        setHidden(true)
    }
    onWantChanged: restart()
    onNaturalChanged: if (running || delay.running) restart()
    Connections {
        target: mq.t
        function onTextChanged() { mq.restart() }
    }

    Timer {
        id: delay
        interval: mq.startDelay
        onTriggered: {
            if (!mq.want) return
            mq.sync()
            mq.running = true
            anim.restart()
        }
    }
    NumberAnimation {
        id: anim
        target: mq; property: "offset"
        from: 0; to: mq.span
        duration: Math.max(1, mq.span / mq.speed * 1000)
        onFinished: {
            if (!mq.running) return
            mq.sync()
            mq.offset = 0
            anim.restart()
        }
    }

    Binding { target: mq.t; property: "clip"; value: true; when: mq.overflow; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: mq.t; property: "horizontalAlignment"; value: Text.AlignLeft; when: mq.overflow; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: mq.t; property: "color"; value: "transparent"; when: mq.hidden; restoreMode: Binding.RestoreBindingOrValue }

    Loader {
        active: mq.running
        sourceComponent: Item {
            MarqueeCopy { host: mq; x: mq.l0 - mq.offset }
            MarqueeCopy { host: mq; x: mq.l0 - mq.offset + mq.span }
        }
    }
}
