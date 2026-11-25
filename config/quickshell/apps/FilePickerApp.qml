import QtQuick
import ".."

// File dialog for other apps (xdg portal FileChooser via portal/qs_portal.py)
FileExplorer {
    gs: globalState
    colors: pal
    inst: -1
    width: 1100
    height: 720
}
