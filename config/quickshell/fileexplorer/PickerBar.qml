import QtQuick
import "../appkit"

// File dialog bottom bar: name field (save), filters / choices, cancel / accept
Item {
    id: pb
    required property var fm
    readonly property var pane: fm.activePane
    readonly property real gap: fm.px(12)
    visible: fm.picking
    height: visible ? fm.px(60) : 0
    Component.onCompleted: fm.pickBarRef = pb

    property int _ver: 0
    Connections {
        target: pb.pane
        ignoreUnknownSignals: true
        function onSelVerChanged() { pb._ver++; pb.syncName(); }
        function onPathChanged() { pb._ver++; }
    }
    readonly property var targets: { _ver; return pane && pane.selCount ? pane.targets() : []; }
    readonly property var pickedFiles: targets.filter(function (e) { return !e.d; })
    readonly property var pickedDirs: targets.filter(function (e) { return e.d; })
    readonly property bool inTrash: pane ? pane.isTrash : false
    readonly property string summary: {
        _ver;
        if (!pane) return "";
        if (fm.pickDir) {
            var d = pickedDirs.length ? pickedDirs : null;
            if (d) return d.length === 1 ? d[0].n : fm.countLabel(d.length);
            return fm.prettyPath(pane.path);
        }
        if (pickedFiles.length === 1) return pickedFiles[0].n;
        if (pickedFiles.length > 1) return fm.pickMulti ? fm.countLabel(pickedFiles.length) : pickedFiles[0].n;
        return fm.pickMulti ? fm.tx("Elige uno o varios archivos", "Pick one or more files") : fm.tx("Elige un archivo", "Pick a file");
    }
    readonly property bool canAccept: {
        _ver;
        if (!pane || inTrash || pane.path === "") return false;
        if (fm.pickSave) return fm.pick.saveFiles || nameField.text.trim() !== "";
        if (fm.pickDir) return true;
        return pickedFiles.length > 0 || (targets.length === 1 && targets[0].d);
    }

    function syncName() {
        if (!fm.pickSave || fm.pick.saveFiles || !pane || pane.selCount !== 1) return;
        var f = pickedFiles;
        if (f.length === 1) nameField.text = f[0].n;
    }
    function takeName(p) { nameField.text = fm.baseName(p); accept(); }

    function accept() {
        var pn = pane;
        if (!pn || inTrash || pn.path === "") return;
        var dir = pn.path;
        if (fm.pickSave) {
            if (fm.pick.saveFiles) { fm.pickPaths([dir]); return; }
            var n = nameField.text.trim();
            if (!n) { nameField.input.forceActiveFocus(); return; }
            var full = fm.expandPath(n, dir).replace(/\/+$/, "");
            var ex = null;
            for (var i = 0; i < pn.raw.length; i++) if (pn.raw[i].p === full) { ex = pn.raw[i]; break; }
            if (ex && ex.d) { pn.go(full); nameField.text = ""; return; }
            if (ex) {
                fm.askConfirm(fm.tx("¿Reemplazar archivo?", "Replace file?"),
                    fm.tx("Ya existe «" + ex.n + "» en esta carpeta. Si lo reemplazas se sobrescribirá su contenido.",
                          "A file named “" + ex.n + "” already exists here. Replacing it will overwrite its contents."),
                    fm.tx("Reemplazar", "Replace"), true, function () { fm.pickPaths([full]); });
                return;
            }
            fm.pickPaths([full]);
            return;
        }
        var ts = pn.targets();
        if (fm.pickDir) {
            var ds = ts.filter(function (e) { return e.d; }).map(function (e) { return e.p; });
            fm.pickPaths(ds.length ? (fm.pickMulti ? ds : [ds[0]]) : [dir]);
            return;
        }
        var fs = ts.filter(function (e) { return !e.d; }).map(function (e) { return e.p; });
        if (fs.length) { fm.pickPaths(fm.pickMulti ? fs : [fs[0]]); return; }
        if (ts.length === 1 && ts[0].d) { pn.go(ts[0].p); return; }
        fm.toast(fm.tx("Elige un archivo", "Pick a file"));
    }

    function filterMenu(item) {
        var g = item.mapToItem(null, 0, 0);
        var its = [];
        for (var i = 0; i < fm.pickFilters.length; i++) {
            (function (k) {
                var f = fm.pickFilters[k];
                its.push({ icon: k === fm.pickFilterIdx ? "check" : "filter_list", label: f.name || f.globs.join(", "),
                           fn: function () { fm.pickFilterIdx = k; } });
            })(i);
        }
        fm.openMenu(its, g.x, g.y - fm.px(6));
    }
    function choiceMenu(c, item) {
        var g = item.mapToItem(null, 0, 0);
        var its = c.options.map(function (o) {
            return { icon: pb.choiceVal(c) === o[0] ? "check" : "radio_button_unchecked", label: o[1], fn: function () { pb.setChoice(c, o[0]); } };
        });
        fm.openMenu(its, g.x, g.y - fm.px(6));
    }
    function choiceVal(c) { return fm.pickChoiceVals[c.id] !== undefined ? fm.pickChoiceVals[c.id] : c.value; }
    function setChoice(c, v) { var m = Object.assign({}, fm.pickChoiceVals); m[c.id] = v; fm.pickChoiceVals = m; }
    function optLabel(c) {
        var v = choiceVal(c);
        for (var i = 0; i < c.options.length; i++) if (c.options[i][0] === v) return c.options[i][1];
        return v;
    }

    Timer {
        // after the window's own refocus: put the caret in the name, stem selected
        interval: 260
        running: fm.pickSave && !fm.pick.saveFiles && fm.visible
        onTriggered: {
            nameField.text = fm.pick.name || "";
            nameField.input.forceActiveFocus();
            nameField.input.select(0, fm.stemLen(nameField.text, false));
        }
    }

    Row {
        id: leftRow
        anchors.left: parent.left
        anchors.leftMargin: fm.px(6)
        anchors.right: rightRow.left
        anchors.rightMargin: pb.gap
        anchors.verticalCenter: parent.verticalCenter
        spacing: fm.px(10)

        Rectangle {
            id: appBadge
            visible: fm.pickAppName !== ""
            anchors.verticalCenter: parent.verticalCenter
            height: fm.px(28)
            width: visible ? appRow.width + fm.px(20) : 0
            radius: fm.rc(height / 2)
            color: fm.m3TerCont
            Row {
                id: appRow
                anchors.centerIn: parent
                spacing: fm.px(6)
                Glyph { anchors.verticalCenter: parent.verticalCenter; text: fm.pickSave ? "save" : fm.pickDir ? "folder_open" : "attach_file"; size: fm.px(15); color: fm.m3OnTerCont }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: fm.pickAppName
                    font.family: fm.fontB; font.pixelSize: fm.px(12); font.weight: Font.DemiBold
                    color: fm.m3OnTerCont
                }
            }
        }

        AppField {
            id: nameField
            visible: fm.pickSave && !fm.pick.saveFiles
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(fm.px(160), leftRow.width - appBadge.width - leftRow.spacing * 3 - choiceRow.width)
            height: fm.px(38)
            glyph: "edit"
            placeholder: fm.tx("Nombre del archivo", "File name")
            onAccepted: pb.accept()
            onEscaped: fm.pickCancel()
        }
        Text {
            visible: !nameField.visible
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, leftRow.width - appBadge.width - leftRow.spacing * 3 - choiceRow.width)
            text: fm.pick.saveFiles ? fm.tx("Se guardarán ", "Will save ") + (fm.pick.files || []).length + fm.tx(" archivos en: ", " files in: ") + fm.prettyPath(pb.pane ? pb.pane.path : "")
                                    : pb.summary
            elide: Text.ElideMiddle
            font.family: fm.fontB; font.pixelSize: fm.px(13); font.weight: Font.Medium
            color: fm.cOnSurface
        }

        Row {
            id: choiceRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: fm.px(8)
            Repeater {
                model: fm.pick.choices || []
                delegate: AppPillBtn {
                    id: chBtn
                    required property var modelData
                    readonly property bool isBool: !modelData.options || modelData.options.length === 0
                    readonly property bool on: isBool && pb.choiceVal(modelData) === "true"
                    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    glyph: isBool ? (on ? "check_box" : "check_box_outline_blank") : "tune"
                    label: isBool ? modelData.label : modelData.label + ": " + pb.optLabel(modelData)
                    onClicked: isBool ? pb.setChoice(modelData, on ? "false" : "true") : pb.choiceMenu(modelData, chBtn)
                }
            }
            AppPillBtn {
                id: filterBtn
                visible: fm.pickFilters.length > 0 && !fm.pickDir
                anchors.verticalCenter: parent.verticalCenter
                glyph: "filter_list"
                label: {
                    var f = fm.pickFilters[fm.pickFilterIdx];
                    return f ? (f.name || f.globs.join(", ")) : "";
                }
                enabled: fm.pickFilters.length > 1
                opacity: 1
                onClicked: pb.filterMenu(filterBtn)
            }
        }
    }

    Row {
        id: rightRow
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: fm.px(8)
        AppPillBtn {
            height: fm.px(38)
            label: fm.tx("Cancelar", "Cancel")
            onClicked: fm.pickCancel()
        }
        AppPillBtn {
            height: fm.px(38)
            primary: true
            glyph: fm.pickSave ? "save" : fm.pickDir ? "folder_open" : "check"
            label: fm.pickAcceptLabel
            enabled: pb.canAccept
            onClicked: pb.accept()
        }
    }
}
