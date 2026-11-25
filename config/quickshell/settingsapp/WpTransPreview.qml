import QtQuick
import QtQuick.Layouts
import Quickshell
import "../ui"
import "../services/wp-trans.js" as WpTrans

// Live loop of the awww transition on a demo screen: dark scheme to light and back, like the palette reveal
Item {
    id: wtp
    property bool active: true
    property bool playing: true
    property bool flip: false
    property real t: -0.35
    property var res: WpTrans.resolve(cfg, Math.random, "")
    readonly property var scr: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    readonly property real sw: scr && scr.width > 0 ? scr.width : 1920
    readonly property real sh: scr && scr.height > 0 ? scr.height : 1080
    readonly property real fps: globalState.wpTransFps > 0 ? globalState.wpTransFps : 60
    readonly property var cfg: ({
        type: globalState.wpTransType, angle: globalState.wpTransAngle,
        posX: globalState.wpTransPosX, posY: globalState.wpTransPosY,
        duration: globalState.wpTransDuration, bezier: globalState.wpTransBezier,
        fps: globalState.wpTransFps, wave: globalState.wpTransWave
    })
    readonly property real total: res.type === "none" ? 0.4 : (res.type === "simple" ? 128 / fps : cfg.duration)
    readonly property real timeFrac: WpTrans.usesCurve(res.type) ? Math.max(0, Math.min(1, t / Math.max(0.01, cfg.duration))) : 0
    readonly property string resolvedType: res.type
    readonly property string pickedType: res.pick
    Layout.fillWidth: true
    Layout.maximumWidth: Math.round(380 * sw / sh)
    Layout.alignment: Qt.AlignHCenter
    Layout.preferredHeight: Math.round(width * sh / sw)

    // Demo palettes from the full matugen scheme (dark and light variants); M3 baseline until matugen ran
    function _role(c, role, mode, fb) {
        var r = c && c[role] ? c[role][mode] : null;
        return r ? (typeof r === "string" ? r : (r.color || fb)) : fb;
    }
    function _palette(mode) {
        var c = typeof lastMatugenColors !== "undefined" ? lastMatugenColors : null, d = mode === "dark";
        return {
            bg1: _role(c, d ? "surface_container_lowest" : "surface_bright", mode, d ? "#0F0D13" : "#FEF7FF"),
            bg2: _role(c, d ? "primary_container" : "primary_container", mode, d ? "#4F378B" : "#EADDFF"),
            bar: _role(c, "surface_container", mode, d ? "#211F26" : "#F3EDF7"),
            dot: _role(c, "outline_variant", mode, d ? "#49454F" : "#CAC4D0"),
            dotOn: _role(c, "primary", mode, d ? "#D0BCFF" : "#6750A4"),
            pill: _role(c, "secondary_container", mode, d ? "#4A4458" : "#E8DEF8"),
            pillTxt: _role(c, "on_secondary_container", mode, d ? "#E8DEF8" : "#1D192B"),
            icon: _role(c, "on_surface_variant", mode, d ? "#CAC4D0" : "#49454F"),
            card: _role(c, "surface_container_high", mode, d ? "#2B2930" : "#ECE6F0"),
            art: _role(c, "primary", mode, d ? "#D0BCFF" : "#6750A4"),
            art2: _role(c, "tertiary", mode, d ? "#EFB8C8" : "#7D5260"),
            text1: _role(c, "on_surface", mode, d ? "#E6E0E9" : "#1D1B20"),
            text2: _role(c, "on_surface_variant", mode, d ? "#CAC4D0" : "#49454F"),
            track: _role(c, "outline_variant", mode, d ? "#49454F" : "#CAC4D0"),
            fill: _role(c, "primary", mode, d ? "#D0BCFF" : "#6750A4")
        };
    }
    readonly property var palDark: { lastMatugenColors; return _palette("dark"); }
    readonly property var palLight: { lastMatugenColors; return _palette("light"); }
    onPalDarkChanged: canvas.requestPaint()

    onCfgChanged: restart()
    function restart() { res = WpTrans.resolve(cfg, Math.random, res ? res.pick : ""); t = -0.35; canvas.requestPaint(); }
    function step(dt) {
        t += dt;
        if (t > total + 0.9) { flip = !flip; restart(); return; }
        canvas.requestPaint();
    }

    FrameAnimation {
        running: wtp.active && wtp.playing && wtp.visible
        onTriggered: wtp.step(Math.min(0.05, frameTime))
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        // Demo screen with one palette: background, a bar along the top, a media widget near the bottom-left
        function scene(ctx, P, W, H) {
            var g = ctx.createLinearGradient(0, 0, W, H);
            g.addColorStop(0, P.bg1); g.addColorStop(1, P.bg2);
            ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
            // bar: workspaces left, clock pill centre, status icons right
            var bx = W * 0.02, by = H * 0.025, bw = W * 0.96, bh = Math.max(10, H * 0.075), r = bh / 2;
            ctx.fillStyle = P.bar; ctx.beginPath(); ctx.roundedRect(bx, by, bw, bh, r, r); ctx.fill();
            var d = bh * 0.32, cy = by + bh / 2;
            for (var i = 0; i < 4; i++) {
                var on = i === 1, w = on ? d * 2.6 : d, x = bx + bh * 0.5 + i * d * 1.7 + (i > 1 ? d * 1.6 : 0);
                ctx.fillStyle = on ? P.dotOn : P.dot;
                ctx.beginPath(); ctx.roundedRect(x, cy - d / 2, w, d, d / 2, d / 2); ctx.fill();
            }
            var pw = bw * 0.16, ph = bh * 0.66;
            ctx.fillStyle = P.pill; ctx.beginPath(); ctx.roundedRect(bx + (bw - pw) / 2, cy - ph / 2, pw, ph, ph / 2, ph / 2); ctx.fill();
            ctx.fillStyle = P.pillTxt; ctx.font = "600 " + Math.round(ph * 0.58) + "px sans-serif";
            ctx.textAlign = "center"; ctx.textBaseline = "middle"; ctx.fillText("12:30", bx + bw / 2, cy + ph * 0.03);
            for (var j = 0; j < 3; j++) {
                ctx.fillStyle = P.icon; ctx.beginPath();
                ctx.arc(bx + bw - bh * 0.6 - j * d * 1.9, cy, d * 0.5, 0, 2 * Math.PI); ctx.fill();
            }
            // widget: art, title/artist lines, progress
            var wx = W * 0.04, wh = H * 0.27, wy = H - wh - H * 0.07, ww = W * 0.36, wr = Math.min(wh * 0.22, 14);
            ctx.fillStyle = P.card; ctx.beginPath(); ctx.roundedRect(wx, wy, ww, wh, wr, wr); ctx.fill();
            var a = wh * 0.62, ax = wx + wh * 0.19, ay = wy + (wh - a) / 2 - wh * 0.05;
            var ag = ctx.createLinearGradient(ax, ay, ax + a, ay + a);
            ag.addColorStop(0, P.art); ag.addColorStop(1, P.art2);
            ctx.fillStyle = ag; ctx.beginPath(); ctx.roundedRect(ax, ay, a, a, a * 0.22, a * 0.22); ctx.fill();
            var tx = ax + a + wh * 0.16, tw = wx + ww - tx - wh * 0.18, lh = wh * 0.1;
            ctx.fillStyle = P.text1; ctx.beginPath(); ctx.roundedRect(tx, ay + a * 0.12, tw * 0.85, lh, lh / 2, lh / 2); ctx.fill();
            ctx.fillStyle = P.text2; ctx.beginPath(); ctx.roundedRect(tx, ay + a * 0.12 + lh * 1.9, tw * 0.55, lh * 0.85, lh / 2, lh / 2); ctx.fill();
            var py = ay + a - lh * 0.6, pt = Math.max(2, lh * 0.45);
            ctx.fillStyle = P.track; ctx.beginPath(); ctx.roundedRect(tx, py, tw, pt, pt / 2, pt / 2); ctx.fill();
            ctx.fillStyle = P.fill; ctx.beginPath(); ctx.roundedRect(tx, py, tw * 0.45, pt, pt / 2, pt / 2); ctx.fill();
        }
        onPaint: {
            var ctx = getContext("2d"); ctx.reset();
            var W = width, H = height, k = W / wtp.sw;
            if (W <= 0 || H <= 0) return;
            // dark -> light, and back on the next loop
            var oldP = wtp.flip ? wtp.palLight : wtp.palDark, newP = wtp.flip ? wtp.palDark : wtp.palLight;
            ctx.save();
            ctx.beginPath(); ctx.roundedRect(0, 0, W, H, m3.corner(20), m3.corner(20)); ctx.clip();
            var st = WpTrans.state(wtp.res, wtp.cfg, Math.max(0, wtp.t), wtp.fps, wtp.sw, wtp.sh);
            if (wtp.t < 0) st = { mode: "old" };
            if (st.mode === "outside") {
                scene(ctx, newP, W, H);
                ctx.beginPath(); ctx.arc(st.cx * k, st.cy * k, Math.max(0, st.r * k), 0, 2 * Math.PI); ctx.clip();
                scene(ctx, oldP, W, H);
            } else {
                scene(ctx, oldP, W, H);
                if (st.mode === "new") scene(ctx, newP, W, H);
                else if (st.mode === "alpha") { ctx.globalAlpha = st.a; scene(ctx, newP, W, H); ctx.globalAlpha = 1; }
                else if (st.mode === "inside" || st.mode === "path") {
                    ctx.beginPath();
                    if (st.mode === "inside") ctx.arc(st.cx * k, st.cy * k, Math.max(0, st.r * k), 0, 2 * Math.PI);
                    else {
                        ctx.moveTo(st.pts[0][0] * k, st.pts[0][1] * k);
                        for (var i = 1; i < st.pts.length; i++) ctx.lineTo(st.pts[i][0] * k, st.pts[i][1] * k);
                        ctx.closePath();
                    }
                    ctx.clip();
                    scene(ctx, newP, W, H);
                }
            }
            ctx.restore();
        }
    }

    Rectangle {
        visible: WpTrans.usesPos(globalState.wpTransType)
        width: 18; height: 18; radius: 9
        x: globalState.wpTransPosX * wtp.width - 9; y: globalState.wpTransPosY * wtp.height - 9
        color: "transparent"; border.width: 3; border.color: "#FFFFFF"
        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: pal.primary }
    }
    MouseArea {
        anchors.fill: parent
        enabled: WpTrans.usesPos(globalState.wpTransType)
        cursorShape: enabled ? Qt.CrossCursor : Qt.ArrowCursor
        function snap(v) { var n = Math.round(v * 2) / 2; return Math.abs(v - n) < 0.03 ? n : Math.round(v * 100) / 100; }
        function pick(m, done) {
            setWpTrans("wpTransPosX", snap(Math.max(0, Math.min(1, m.x / width))), false);
            setWpTrans("wpTransPosY", snap(Math.max(0, Math.min(1, m.y / height))), done);
        }
        onPressed: (m) => pick(m, false)
        onPositionChanged: (m) => { if (pressed) pick(m, false); }
        onReleased: (m) => pick(m, true)
    }

    Rectangle {
        x: 10; y: wtp.height * 0.025 + Math.max(10, wtp.height * 0.075) + 8
        height: 26; width: wtpTag.implicitWidth + 20
        radius: 13
        color: Qt.rgba(0, 0, 0, 0.55)
        Text {
            id: wtpTag
            anchors.centerIn: parent
            text: (globalState.wpTransType === "random" || globalState.wpTransType === "any" ? tr("wpt_t_" + globalState.wpTransType) + " · " : "") + tr("wpt_t_" + (globalState.wpTransType === "random" ? wtp.pickedType : wtp.resolvedType))
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
            color: "#FFFFFF"
        }
    }
    Row {
        anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.margins: 10
        spacing: 6
        EIconButton { icon: wtp.playing ? "pause" : "play_arrow"; variant: "tonal"; size: "xs"; onClicked: wtp.playing = !wtp.playing }
        EIconButton { icon: "replay"; variant: "tonal"; size: "xs"; onClicked: { wtp.playing = true; wtp.restart(); } }
    }
}
