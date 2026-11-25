import QtQuick
import "../appkit"

Rectangle {
    id: toolbar
    required property var ls
    anchors.top: ls.head.bottom
    x: ls.px(14); width: parent.width - ls.px(28)
    height: ls.toolH
    radius: ls.rc(height / 2)
    color: ls.cField
    Row {
        id: tbLeft
        anchors.left: parent.left; anchors.leftMargin: ls.px(6)
        anchors.verticalCenter: parent.verticalCenter
        spacing: ls.px(2)
        Rectangle {
            width: ls.px(38); height: ls.px(38); radius: ls.rc(width / 2)
            anchors.verticalCenter: parent.verticalCenter
            color: playHov.hovered ? Qt.lighter(ls.cPri, 1.08) : ls.cPri
            Glyph { anchors.centerIn: parent; text: ls.playing ? "pause" : "play_arrow"; size: ls.px(24); color: ls.cOnPri }
            HoverHandler { id: playHov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: ls.togglePlay() }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: ls.px(8); rightPadding: ls.px(6)
            text: ls.fmtT(ls.playT) + "<font color='" + ls.css(ls.cMuted) + "'> / " + ls.fmtT(ls.audioCut ? ls.keptDur : ls.dur) + "</font>"
            textFormat: Text.StyledText
            font.family: ls.fB; font.pixelSize: ls.px(13); font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            color: ls.cText
        }
        Btn {
            width: ls.px(40); height: ls.px(34)
            label: ls.rate === 1 ? "1×" : ls.rate === 0.75 ? "¾×" : "½×"
            active: ls.rate !== 1
            tip: ls.tx("Velocidad de reproducción (para sincronizar con calma)", "Playback speed (to sync calmly)")
            onClicked: ls.cycleRate()
        }
        Sep {}
        Btn { glyph: "arrow_selector_tool"; active: ls.tool === "select"; tip: ls.tx("Seleccionar y mover (V)", "Select and move (V)"); onClicked: ls.tool = "select" }
        Btn { glyph: "content_cut"; active: ls.tool === "razor"; tip: ls.tx("Tijera: clic en la letra divide el bloque, en el audio lo corta (C)", "Razor: click lyrics to split a block, audio to cut it (C)"); onClicked: ls.tool = ls.tool === "razor" ? "select" : "razor" }
        Btn { glyph: "align_horizontal_center"; active: ls.magnet; tip: ls.tx("Imán: pegar al cursor y a los bordes (M · Mayús lo desactiva al arrastrar)", "Magnet: snap to playhead and edges (M · hold Shift to disable)"); onClicked: ls.magnet = !ls.magnet }
        Btn { glyph: "width"; active: ls.stretchMode; tip: ls.tx("Estirar: los bordes de un bloque estiran sus tiempos en vez de recortar (o Alt al arrastrar)", "Stretch: block edges scale its timing instead of trimming (or hold Alt)"); onClicked: ls.stretchMode = !ls.stretchMode }
        Sep {}
        Btn { glyph: "vertical_split"; tip: ls.tx("Dividir el bloque en el cursor (S)", "Split block at playhead (S)"); enabled: ls.blocks.length > 0; onClicked: ls.splitAtTime(ls.playT) }
        Btn { glyph: "join"; tip: ls.tx("Unir bloques seleccionados / con el siguiente (J)", "Join selected blocks / with next (J)"); enabled: ls.blocks.length > 1; onClicked: ls.joinBlocks() }
        Btn { glyph: "my_location"; tip: ls.tx("La línea elegida empieza en el cursor y lo que sigue se mueve con ella (T · Mayús+T solo esa línea)", "Selected line starts at playhead, everything after follows (T · Shift+T only that line)"); enabled: ls.blocks.length > 0; onClicked: ls.markHere(true) }
        Btn { glyph: "playlist_add"; tip: ls.tx("Línea nueva en el cursor (N)", "New line at playhead (N)"); onClicked: ls.addLineAt(ls.playT) }
        Btn { glyph: "cut"; tip: ls.tx("Cortar el audio en el cursor (X)", "Cut audio at playhead (X)"); enabled: !ls.waveErr; onClicked: ls.cutAudioAt(ls.playT) }
        Btn { glyph: "delete"; danger: true; tip: ls.tx("Borrar selección / quitar tramo de audio (Supr)", "Delete selection / remove audio part (Del)"); onClicked: ls.deleteSel() }
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: ls.px(6)
        anchors.verticalCenter: parent.verticalCenter
        spacing: ls.px(2)
        visible: toolbar.width - tbLeft.width > width + ls.px(20)
        Btn { glyph: "zoom_out"; tip: ls.tx("Alejar (−)", "Zoom out (−)"); onClicked: ls.zoomAt(1 / 1.5, ls.viewW / 2) }
        Btn { glyph: "zoom_in"; tip: ls.tx("Acercar (+ · Ctrl+rueda)", "Zoom in (+ · Ctrl+wheel)"); onClicked: ls.zoomAt(1.5, ls.t2x(ls.playT) > 0 && ls.t2x(ls.playT) < ls.viewW ? ls.t2x(ls.playT) : ls.viewW / 2) }
        Btn { glyph: "fit_width"; tip: ls.tx("Ver toda la canción (0)", "Fit whole song (0)"); onClicked: ls.fit() }
        Btn { glyph: "follow_the_signs"; active: ls.follow; tip: ls.tx("Seguir el cursor al reproducir", "Follow playhead while playing"); onClicked: ls.follow = !ls.follow }
    }
}
