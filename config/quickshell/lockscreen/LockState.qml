import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui/PwShapes.js" as PwShapes

QtObject {
    id: lockState
    property var   passwordChars: []
    property bool  checking:      false
    property bool  failed:        false

    property var _shapeBag: ({ bag: [], last: -1 })

    function _drawShapeIdx(n) { return PwShapes.draw(_shapeBag); }

    function addChar(ch) {
        if (checking) return;
        failed = false;
        var arr = passwordChars.slice(); arr.push(ch); passwordChars = arr;
        var n = lockPwArea.pwShapesArea.shapeDefs.length;
        var r = _drawShapeIdx(n);
        pwShapeModel.append({ shapeIdx: r });
    }

    function backspace() {
        if (checking) return;
        failed = false;
        if (passwordChars.length === 0) return;
        passwordChars = passwordChars.slice(0, -1);
        if (pwShapeModel.count > 0) pwShapeModel.remove(pwShapeModel.count - 1);
    }

    function submit() {
        if (checking || passwordChars.length === 0) return;
        checking = true;
        _authGen++;
        var pw = passwordChars.join("");
        if (pamAuthProcess.running) pamAuthProcess.running = false;
        if (suAuthProcess.running)  suAuthProcess.running  = false;
        pamAuthProcess.gen     = _authGen;
        pamAuthProcess.attempt = pw;
        pamAuthProcess.running = true;
    }

    property int _authGen: 0

    function authSuccess() {
        checking = false; failed = true; _triedSu = false;
        failed = false;
        passwordChars = [];
        pwShapeModel.clear();
        globalState.lockScreenActive = false;
    }

    property bool _triedSu: false

    function authFail() {
        checking = false; failed = true;
        if (!_triedSu) {
            _triedSu = true;
            var pw = passwordChars.join("");
            if (suAuthProcess.running) suAuthProcess.running = false;
            suAuthProcess.gen     = _authGen;
            suAuthProcess.attempt = pw;
            suAuthProcess.running = true;
        }
        passwordChars = [];
        pwShapeModel.clear();
        lockPwArea.shakeSeq.restart();
        failResetTimer.restart();
    }

    function authFailFinal() {
        checking = false; failed = true; _triedSu = false;
        passwordChars = [];
        pwShapeModel.clear();
        lockPwArea.shakeSeq.restart();
        failResetTimer.restart();
    }
}
