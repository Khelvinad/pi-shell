import QtQuick
import Quickshell
import Quickshell.Io

// Infinite desktop canvas, magnet and parallax settings
CalendarServices {

    function setCanvasInvertPan(on) {
      on = !!on;
      if (globalState.canvasInvertPan !== on) {
        globalState.canvasInvertPan = on;
        savePrefs();
      }
      syncCanvasInvertFile();
    }

    function syncCanvasInvertFile() {
      Quickshell.execDetached(["bash", "-c",
        "printf '%s' \"$1\" > $XDG_RUNTIME_DIR/infinite-desktop-state", "_",
        globalState.canvasInvertPan ? "inverse" : "normal"]);
      syncCanvasInertiaFile();
      syncCanvasZoomFile();
      syncMagnetFile();
    }

    function syncCanvasZoomFile() {
      Quickshell.execDetached(["bash", "-c",
        "printf '%s' \"$1\" > $XDG_RUNTIME_DIR/infinite-desktop-zoom", "_",
        globalState.canvasZoom ? "on" : "off"]);
    }

    // Experimental Super+wheel zoom; turning it off also resets the scale to 1
    function setCanvasZoom(on) {
      on = !!on;
      if (globalState.canvasZoom === on) return;
      globalState.canvasZoom = on;
      savePrefs();
      syncCanvasZoomFile();
      if (!on)
        Quickshell.execDetached(["bash", "-c", "python3 \"$HOME/.config/hypr/scripts/zoom_canvas.py\" reset"]);
    }

    function syncCanvasInertiaFile() {
      var cfg = JSON.stringify({
        enabled: globalState.canvasInertia,
        friction: Math.round(4.0 / Math.max(0.3, globalState.canvasInertiaTime) * 1000) / 1000,
        maxDist: globalState.canvasInertiaMaxDist
      });
      Quickshell.execDetached(["bash", "-c",
        "printf '%s' \"$1\" > $XDG_RUNTIME_DIR/infinite-desktop-inertia.tmp && mv -f $XDG_RUNTIME_DIR/infinite-desktop-inertia.tmp $XDG_RUNTIME_DIR/infinite-desktop-inertia",
        "_", cfg]);
    }

    function setCanvasInertia(on) {
      on = !!on;
      if (globalState.canvasInertia === on) return;
      globalState.canvasInertia = on;
      savePrefs();
      syncCanvasInertiaFile();
    }

    function setCanvasInertiaValue(prop, v) {
      if (prop === "canvasInertiaTime") v = Math.max(0.3, Math.min(2.0, v));
      else if (prop === "canvasInertiaMaxDist") v = Math.max(0.2, Math.min(1.0, v));
      else return;
      v = Math.round(v * 100) / 100;
      if (globalState[prop] !== v) globalState[prop] = v;
    }

    readonly property var magnetLimits: ({
      magnetGap:       [0, 30],
      magnetSnapDist:  [4, 40],
      magnetBreakAway: [5, 80],
      magnetBreakInto: [20, 150]
    })

    function syncMagnetFile() {
      var cfg = JSON.stringify({
        preview:   globalState.alloySnapPreview,
        zoneDrop:  globalState.alloyZoneDrop,
        enabled:   globalState.magnetEnabled,
        move:      globalState.magnetMove,
        resize:    globalState.magnetResize,
        resnap:    globalState.magnetResnap,
        align:     globalState.magnetAlign,
        noAnim:    globalState.magnetNoAnim,
        gap:       globalState.magnetGap,
        snap:      globalState.magnetSnapDist,
        breakAway: globalState.magnetBreakAway,
        breakInto: globalState.magnetBreakInto
      });
      Quickshell.execDetached(["bash", "-c",
        "printf '%s' \"$1\" > $XDG_RUNTIME_DIR/infinite-desktop-magnet.tmp && mv -f $XDG_RUNTIME_DIR/infinite-desktop-magnet.tmp $XDG_RUNTIME_DIR/infinite-desktop-magnet",
        "_", cfg]);
    }

    // Apply all values together and sync once; never change keybindings.
    function applyAlloyMagnetPreset(name) {
        var presets = {
            subtle: [10, 8, 18, 45],
            balanced: [7, 16, 22, 70],
            firm: [7, 26, 40, 120]
        };
        if (!Object.prototype.hasOwnProperty.call(presets, name)) return;
        var v = presets[name];
        globalState.magnetGap = v[0];
        globalState.magnetSnapDist = v[1];
        globalState.magnetBreakAway = v[2];
        globalState.magnetBreakInto = v[3];
        savePrefs();
        syncMagnetFile();
    }

    function setMagnetBool(prop, on) {
      if (["magnetEnabled", "magnetMove", "magnetResize", "magnetResnap", "magnetAlign", "magnetNoAnim"].indexOf(prop) < 0) return;
      on = !!on;
      if (globalState[prop] === on) return;
      globalState[prop] = on;
      savePrefs();
      syncMagnetFile();
    }

    function setMagnetValue(prop, v) {
      var lim = magnetLimits[prop];
      if (!lim) return;
      v = Math.round(Math.max(lim[0], Math.min(lim[1], v)));
      if (globalState[prop] !== v) globalState[prop] = v;
    }

    function setParallaxWidgets(on) {
      if (globalState.parallaxWidgets === !!on) return;
      globalState.parallaxWidgets = !!on;
      savePrefs();
    }

    function setParallaxEnabled(on) {
      if (globalState.parallaxEnabled === !!on) return;
      globalState.parallaxEnabled = !!on;
      savePrefs();
    }

    function setParallaxValue(prop, v) {
      if (prop === "parallaxZoom") v = Math.max(1.1, Math.min(1.5, v));
      else if (prop === "parallaxStrength") v = Math.max(0.05, Math.min(0.4, v));
      else if (prop === "parallaxWidgetStrength") v = Math.max(0.2, Math.min(0.9, v));
      else return;
      v = Math.round(v * 100) / 100;
      if (globalState[prop] !== v) globalState[prop] = v;
    }

    Connections {
        target: globalState
        function onDesktopEditModeChanged() { if (!globalState.desktopEditMode) finishWallpaperProfileEdit(); }
    }
}
