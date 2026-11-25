import QtQuick
import Quickshell.Io
import ".."
import "../rightpanel"
import "../ui"

Process {
    id: cavaAudioProcess
    running: cavaTimer.running && !desktopCavaProcess.running
    command: ["bash", "-c",
    "CONF=\"$HOME/.cache/qs-media-cava.conf\"; " +
    "NAME=$(cat \"$HOME/.cache/qs-eq-hw-sink-name\" 2>/dev/null); " +
    "if [ -n \"$NAME\" ]; then SRC=\"${NAME}.monitor\"; else SRC=\"auto\"; fi; " +
    "cat > \"$CONF\" << EOF\n" +
    "[general]\n" +
    "bars = 18\n" +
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
    "channels = mono\n" +
    "EOF\n" +
    "command -v cava >/dev/null 2>&1 && exec cava -p \"$CONF\""]
    stdout: SplitParser {
        onRead: (line) => {
            var parts = line.split(";").filter(function(p) { return p.length > 0; });
            if (parts.length < 2) return;
            var N = globalState.cavaBars.length;
            var newCurrent = [];
            for (var i = 0; i < N; i++) {
                var raw = parseInt(parts[i], 10);
                var target = isNaN(raw) ? 0 : Math.max(0, Math.min(1, raw / 100));
                var prev = globalState.cavaBars[i] || 0;
                var lerp = target > prev ? 0.65 : 0.35;
                newCurrent.push(prev + (target - prev) * lerp);
            }
            globalState.cavaBars = newCurrent;
            mediaPanel.cavaLastRealTs = Date.now();
            mediaPanel.repaintCava();
        }
    }
}
