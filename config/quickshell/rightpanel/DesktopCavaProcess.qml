import QtQuick
import Quickshell.Io
import ".."
import "../rightpanel"
import "../ui"

Process {
    id: desktopCavaProcess
    running: globalState.lockScreenActive ? globalState.lockCavaEnabled
    : (globalState.desktopCavaEnabled && !globalState.wpFullscreenActive)
    command: ["bash", "-c",
    "CONF=\"$HOME/.cache/qs-desktop-cava.conf\"; " +
    "NAME=$(cat \"$HOME/.cache/qs-eq-hw-sink-name\" 2>/dev/null); " +
    "if [ -n \"$NAME\" ]; then SRC=\"${NAME}.monitor\"; else SRC=\"auto\"; fi; " +
    "cat > \"$CONF\" << EOF\n" +
    "[general]\n" +
    "bars = 48\n" +
    "framerate = 30\n" +
    "autosens = 1\n" +
    "sensitivity = 100\n" +
    "[input]\n" +
    "method = pulse\n" +
    "source = $SRC\n" +
    "[output]\n" +
    "method = raw\n" +
    "raw_target = /dev/stdout\n" +
    "data_format = ascii\n" +
    "ascii_max_range = 100\n" +
    "bar_delimiter = 59\n" +
    "frame_delimiter = 10\n" +
    "channels = stereo\n" +
    "EOF\n" +
    "command -v cava >/dev/null 2>&1 && exec cava -p \"$CONF\""]
    stdout: SplitParser {
        onRead: (line) => {
            var parts = line.split(";");
            var n = parts.length;
            if (n > 0 && parts[n - 1].length === 0) n--;
            if (n < 2) return;
            var out = new Array(n);
            for (var i = 0; i < n; i++) {
                var raw = parseInt(parts[i], 10);
                out[i] = isNaN(raw) ? 0 : Math.max(0, Math.min(1, raw / 100));
            }
            globalState.desktopCavaBars = out;

            if (!cavaTimer.running) return;
            var half = Math.floor(n / 2);
            var N = globalState.cavaBars.length;
            if (half < 1 || N < 1) return;
            var mono = new Array(N);
            for (var k = 0; k < N; k++) {
                var pos = N > 1 ? k * (half - 1) / (N - 1) : 0;
                var j0 = Math.floor(pos), j1 = Math.min(half - 1, j0 + 1), f = pos - j0;
                var r = out[half + j0] * (1 - f) + out[half + j1] * f;
                var l = out[half - 1 - j0] * (1 - f) + out[half - 1 - j1] * f;
                var target = (l + r) * 0.5;
                var prev = globalState.cavaBars[k] || 0;
                var lerp = target > prev ? 0.65 : 0.35;
                mono[k] = prev + (target - prev) * lerp;
            }
            globalState.cavaBars = mono;
            mediaPanel.cavaLastRealTs = Date.now();
            mediaPanel.repaintCava();
        }
    }
}
