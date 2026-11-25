import QtQuick
import Quickshell.Io

Process {
    id: fsCavaProc
    required property var mp
    running: false
    command: ["bash", "-c",
        "CONF=\"$HOME/.cache/qs-music-cava.conf\"; " +
        "NAME=$(cat \"$HOME/.cache/qs-eq-hw-sink-name\" 2>/dev/null); " +
        "if [ -n \"$NAME\" ]; then SRC=\"${NAME}.monitor\"; else SRC=\"auto\"; fi; " +
        "cat > \"$CONF\" << EOF\n" +
        "[general]\n" +
        "bars = 32\n" +
        "framerate = " + mp.fsCavaFps + "\n" +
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
        "mono_option = average\n" +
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
            mp.fsCava = out;
            mp.fsCavaLastTs = Date.now();
        }
    }
    onExited: (code, status) => {
        mp.fsCava = [];
        if (mp.fsCavaWanted) mp.fsCavaRetry.restart();
    }
}
