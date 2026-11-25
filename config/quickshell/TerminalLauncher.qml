import QtQuick
import Quickshell

QtObject {
    id: terminalLauncher

    function open() {
        Quickshell.execDetached(["env", "-u", "GALLIUM_THREAD", "-u", "mesa_glthread", "-u", "MALLOC_CONF", "kitty"]);
    }
}
