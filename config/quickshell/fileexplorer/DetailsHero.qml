import QtQuick
import "../appkit"

Rectangle {
    required property var fm
    required property var details
    visible: details.multi || !!details.props
    width: parent.width
    height: fm.px(178)
    radius: fm.rc(20)
    color: fm.bgCont
    clip: true
    Image {
        id: heroImg
        anchors.fill: parent
        anchors.margins: 10
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
        sourceSize: Qt.size(900, 900)
        source: (details.multi || !details.heroEntry || !details.visible) ? ""
              : (fm.isImage(details.heroEntry) ? fm.fileUrl(details.heroEntry.p) : fm.thumbFor(details.heroEntry))
        visible: status === Image.Ready
    }
    FileIcon {
        anchors.centerIn: parent
        visible: !heroImg.visible && !details.multi
        entry: details.heroEntry
        thumb: false
        size: fm.px(96)
    }
    Glyph {
        anchors.centerIn: parent
        visible: details.multi
        text: "library_add_check"
        size: fm.px(56)
        color: fm.cPrimary
    }
}
