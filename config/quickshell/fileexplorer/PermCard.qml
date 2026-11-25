import QtQuick
import "../appkit"
import "../ui" as RcUi

DCard {
    required property var fm
    required property var details
    visible: !details.multi && !!details.props
    title: fm.tx("Permisos", "Permissions")
    glyph: "lock"
    Row {
        spacing: 6
        Item { width: fm.px(82); height: fm.px(18) }
        Repeater {
            model: [fm.tx("Leer", "Read"), fm.tx("Escribir", "Write"), fm.tx("Ejecutar", "Execute")]
            delegate: Text {
                required property var modelData
                width: fm.px(44)
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                font.family: fm.fontB
                font.pixelSize: fm.px(10)
                font.weight: Font.DemiBold
                color: fm.cMuted
            }
        }
    }
    Repeater {
        model: [
            { label: fm.tx("Propietario", "Owner"), r: 256, w: 128, x: 64 },
            { label: fm.tx("Grupo", "Group"), r: 32, w: 16, x: 8 },
            { label: fm.tx("Otros", "Others"), r: 4, w: 2, x: 1 }
        ]
        delegate: Row {
            required property var modelData
            spacing: 6
            readonly property bool canEdit: !!details.props && details.props.mine
            Text {
                width: fm.px(82)
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.label
                elide: Text.ElideRight; RcUi.Marquee {}
                font.family: fm.fontB
                font.pixelSize: fm.px(11.5)
                color: fm.cOnSurface
            }
            PermBox { on: details.bit(modelData.r) && details.editMode >= 0; editable: parent.canEdit; onToggled: details.flip(modelData.r) }
            PermBox { on: details.bit(modelData.w) && details.editMode >= 0; editable: parent.canEdit; onToggled: details.flip(modelData.w) }
            PermBox { on: details.bit(modelData.x) && details.editMode >= 0; editable: parent.canEdit; onToggled: details.flip(modelData.x) }
        }
    }
    Text {
        topPadding: 4
        text: (details.props ? (details.props.dir ? "d" : "-") : "") + details.symbolic(details.editMode)
              + "    " + ("000" + details.editMode.toString(8)).slice(-3)
              + (details.editMode !== details.curMode ? fm.tx("   (sin aplicar)", "   (not applied)") : "")
        font.family: fm.mono
        font.pixelSize: fm.px(11.5)
        color: details.editMode !== details.curMode ? fm.cPrimary : fm.cOnSurfVar
    }
    Row {
        visible: !!details.props && details.props.dir && details.props.mine
        spacing: 8
        PermBox {
            width: fm.px(34); height: fm.px(24)
            on: details.recursive
            onToggled: details.recursive = !details.recursive
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: fm.tx("Aplicar también al contenido", "Apply to contents too")
            font.family: fm.fontB
            font.pixelSize: fm.px(11.5)
            color: fm.cOnSurfVar
        }
    }
    Text {
        visible: !!details.props && !details.props.mine
        width: parent.width
        wrapMode: Text.Wrap
        text: fm.tx("Solo el propietario (", "Only the owner (") + (details.props ? details.props.owner : "") + fm.tx(") puede cambiar los permisos.", ") can change permissions.")
        font.family: fm.fontB
        font.pixelSize: fm.px(11)
        color: fm.cMuted
    }
    Row {
        visible: !!details.props && details.props.mine
        spacing: 6
        topPadding: 2
        AppPillBtn {
            glyph: "check"
            label: details.applying ? fm.tx("Aplicando…", "Applying…") : fm.tx("Aplicar", "Apply")
            primary: true
            enabled: !details.applying && (details.editMode !== details.curMode || details.recursive)
            onClicked: details.applyPerm()
        }
        AppPillBtn {
            glyph: "undo"
            label: fm.tx("Restablecer", "Reset")
            enabled: details.editMode !== details.curMode
            onClicked: details.editMode = details.curMode
        }
    }
}
