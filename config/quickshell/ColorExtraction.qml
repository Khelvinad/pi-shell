import QtQuick
import Quickshell.Io

// Matugen color extraction: reads and watches colors.json
Item {
    id: colorExtraction

    signal colorsLoaded(var colors)

    function reload() { walColorProcess.running = true }

    Process {
        id: walColorProcess
        command: ["bash", "-c",
          "f=\"$HOME/.config/matugen/colors.json\"; [ -f \"$f\" ] || exit 1; cat \"$f\""
        ]
        running: true
        stdout: StdioCollector {
          onStreamFinished: {
            var raw = this.text.trim();
            if (!raw) return;
            try {
              var data = JSON.parse(raw);
              var colors = data.colors;
              if (!colors) return;
              colorExtraction.colorsLoaded(colors);
            } catch(e) {
              console.warn("matugen: error parseando colors.json ->", e);
            }
          }
        }
    }

    Process {
        id: walWatchProcess
        command: ["bash", "-c",
          "d=\"$HOME/.config/matugen\"; mkdir -p \"$d\"; " +
          "exec setpriv --pdeathsig TERM inotifywait -m -q -e close_write,moved_to,create \"$d\" 2>/dev/null"
        ]
        running: true
        stdout: SplitParser {
          onRead: (line) => {
            {
              walColorProcess.running = true;
              walColorReloadDelayTimer.restart();
            }
          }
        }
        onRunningChanged: {
          if (!running) walWatchRestartTimer.start();
        }
    }
    Timer {
        id: walWatchRestartTimer
        interval: 3000; repeat: false
        onTriggered: walWatchProcess.running = true
    }
    Timer {
        id: walColorReloadDelayTimer
        interval: 450; repeat: false
        onTriggered: walColorProcess.running = true
    }
}
