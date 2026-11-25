import QtQuick

Item {
    required property var gal

    function openImageEditor(it) {
        gal.viewPlayer.pause();
        gal.ieStrokes = []; gal.ieTexts = []; gal.ieHistory = []; gal.ieCur = [];
        gal.ieEditingText = false; gal.ieDrawing = false; gal.ieBusy = false;
        gal.ieTool = "crop"; gal.ieRatio = 0;
        gal.ieCrop = ({ x: 0, y: 0, w: 1, h: 1 });
        gal.imgEdit = it;
    }
    function closeImageEditor() { gal.imgEdit = null; gal.keyCatcher.forceActiveFocus(); }
    function ieUndo() {
        if (gal.ieEditingText) { gal.ieEditingText = false; return; }
        if (!gal.ieHistory.length) return;
        var h = gal.ieHistory.slice(), k = h.pop();
        gal.ieHistory = h;
        if (k === "s") gal.ieStrokes = gal.ieStrokes.slice(0, -1);
        else if (k === "t") gal.ieTexts = gal.ieTexts.slice(0, -1);
        else if (k && k.crop) gal.ieCrop = k.crop;
    }
    function ieCommitText() {
        if (!gal.ieEditingText) return;
        var t = gal.ieTextInput.text;
        gal.ieEditingText = false;
        if (t.trim() !== "") {
            gal.ieTexts = gal.ieTexts.concat([{ x: gal.ieTextX, y: gal.ieTextY, t: t, c: gal.inkColors[gal.ieColor], s: gal.textSizes[gal.ieSize] / gal.iePage.k }]);
            gal.ieHistory = gal.ieHistory.concat(["t"]);
        }
        gal.keyCatcher.forceActiveFocus();
    }
    function ieSave(replace) {
        if (gal.ieBusy || !gal.imgEdit) return;
        gal.ieCommitText();
        gal.ieBusy = true;
        var src = gal.imgEdit.p, crop = gal.ieCrop, w = gal.iePage.srcW, h = gal.iePage.srcH;
        var full = crop.x <= 0.5 && crop.y <= 0.5 && Math.abs(crop.w - w) < 1 && Math.abs(crop.h - h) < 1;
        gal.call("tmp_path", {}, function (ok, d) {
            if (!ok) { gal.ieBusy = false; gal.toast(d, true); return; }
            var tmp = d.path;
            gal.iePage.grabToImage(function (res) {
                if (!res.saveToFile(tmp)) { gal.ieBusy = false; gal.toast(gal.tx("No se pudo exportar la imagen", "Couldn't export the image"), true); return; }
                gal.call("image_finalize", { tmp: tmp, src: src, replace: replace, crop: full ? null : crop }, function (ok2, d2) {
                    gal.ieBusy = false;
                    if (!ok2) { gal.toast(d2, true); return; }
                    gal.toast(replace ? gal.tx("Imagen guardada", "Image saved") : gal.tx("Copia guardada", "Copy saved"));
                    gal.closeImageEditor();
                    gal.closeViewer();
                    gal.rescan();
                });
            }, Qt.size(Math.round(w), Math.round(h)));
        });
    }
    function openVideoEditor(it) {
        gal.viewPlayer.pause();
        gal.veBusy = false; gal.veProgress = 0; gal.veCropOn = false; gal.veRatio = 0;
        gal.veDur = 0; gal.veW = 0; gal.veH = 0; gal.veStart = 0; gal.veEnd = 0;
        gal.vidEdit = it;
        gal.vePlayer.source = gal.fileUrl(it.p);
        gal.call("vinfo", { path: it.p }, function (ok, d) {
            if (!ok || !gal.vidEdit) return;
            gal.veW = d.w || 0; gal.veH = d.h || 0;
            if (d.dur) { gal.veDur = d.dur; gal.veEnd = d.dur; }
            gal.veCrop = ({ x: 0, y: 0, w: gal.veW, h: gal.veH });
        });
    }
    function closeVideoEditor() {
        if (gal.veBusy && gal.veJob) gal.call("cancel", { job: gal.veJob });
        gal.vePlayer.stop();
        gal.vePlayer.source = "";
        gal.vidEdit = null;
        gal.keyCatcher.forceActiveFocus();
    }
    function veSave(replace) {
        if (gal.veBusy || !gal.vidEdit) return;
        if (!gal.hasFfmpeg) { gal.toast(gal.tx("Instala ffmpeg para editar vídeos", "Install ffmpeg to edit videos"), true); return; }
        gal.vePlayer.pause();
        gal.veBusy = true; gal.veProgress = 0;
        var args = { path: gal.vidEdit.p, start: gal.veStart, end: gal.veEnd, replace: replace };
        if (gal.veCropOn && !(gal.veCrop.x <= 0 && gal.veCrop.y <= 0 && gal.veCrop.w >= gal.veW && gal.veCrop.h >= gal.veH)) args.crop = gal.veCrop;
        gal.veJob = gal.call("video_edit", args, function (ok, d) {
            gal.veBusy = false;
            gal.veJob = 0;
            if (!ok) { if (d !== "cancelled") gal.toast(d, true); return; }
            gal.toast(gal.tx("Vídeo guardado", "Video saved"));
            gal.closeVideoEditor();
            gal.closeViewer();
            gal.rescan();
        }, function (ev) {
            if (ev.event === "job" && ev.progress !== undefined) gal.veProgress = ev.progress;
        });
    }
    function editCurrent() {
        if (!gal.viewItem || gal.viewItem.tid) return;
        if (gal.viewItem.k === "image") gal.openImageEditor(gal.viewItem);
        else gal.openVideoEditor(gal.viewItem);
    }
}
