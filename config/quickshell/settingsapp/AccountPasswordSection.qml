import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Settings > Account: change your own password (passwd backend), one field at a time
ESection {
    id: aps
    title: tr("acc_password")
    subtitle: tr("acc_password_d")
    icon: "lock"

    property int step: 0                     // 0 current, 1 new, 2 confirm
    property bool submitted: false
    readonly property var res: accountServices.pwResult
    readonly property bool mismatch: step >= 2 && pwConfirm.text !== "" && pwNew.text !== pwConfirm.text
        && pwConfirm.text.length >= pwNew.text.length

    function advance(from) {
        if (from === 2) { submit(); return; }
        step = Math.max(step, from + 1);
        (from === 0 ? pwNew : pwConfirm).focusIn();
    }
    function submit() {
        if (pwCur.text === "" || pwNew.text === "" || pwNew.text !== pwConfirm.text || accountServices.pwBusy) return;
        submitted = true;
        accountServices.changePassword(pwCur.text, pwNew.text);
    }
    function reset(toStep) {
        if (toStep <= 0) pwCur.clear();
        pwNew.clear(); pwConfirm.clear();
        step = toStep;
        (toStep <= 0 ? pwCur : pwNew).focusIn();
    }
    Connections {
        target: accountServices
        function onPwResultChanged() {
            var r = accountServices.pwResult;
            if (!r || !aps.submitted) return;
            if (r.ok) aps.reset(0);
            else if (r.error === "auth") aps.reset(0);
            else if (r.error === "weak") aps.reset(1);
        }
    }

    AccountPwStep {
        shown: true
        AccountPwField {
            id: pwCur
            width: parent.width
            icon: "lock_open"
            placeholder: tr("acc_pw_current")
            error: aps.submitted && !!aps.res && !aps.res.ok && aps.res.error === "auth" && text === ""
            onAccepted: aps.advance(0)
        }
    }
    AccountPwStep {
        shown: aps.step >= 1
        AccountPwField {
            id: pwNew
            width: parent.width
            placeholder: tr("acc_pw_new")
            error: aps.submitted && !!aps.res && !aps.res.ok && aps.res.error === "weak" && text === ""
            onAccepted: aps.advance(1)
        }
    }
    AccountPwStep {
        shown: aps.step >= 2
        AccountPwField {
            id: pwConfirm
            width: parent.width
            icon: "done_all"
            placeholder: tr("acc_pw_confirm")
            error: aps.mismatch
            nextIcon: "check"
            busy: accountServices.pwBusy
            onAccepted: aps.advance(2)
        }
    }

    EText {
        Layout.fillWidth: true
        role: "bodyMedium"; wrapMode: Text.WordWrap
        readonly property bool bad: aps.mismatch || (aps.submitted && !!aps.res && !aps.res.ok)
        color: bad ? m3.error : (aps.submitted && aps.res && aps.res.ok ? m3.primary : m3.inkSurfaceVariant)
        text: aps.mismatch ? tr("acc_pw_mismatch")
            : accountServices.pwBusy ? tr("acc_pw_checking")
            : aps.submitted && aps.res && !aps.res.ok
                ? (aps.res.error === "auth" ? tr("acc_pw_err_auth")
                  : aps.res.error === "weak" ? tr("acc_pw_err_weak") + (aps.res.msg ? " (" + aps.res.msg + ")" : "")
                  : tr("acc_failed") + (aps.res.msg ? ": " + aps.res.msg : ""))
            : aps.submitted && aps.res && aps.res.ok && aps.step === 0 && pwCur.text === "" ? tr("acc_pw_done")
            : [tr("acc_pw_step_cur"), tr("acc_pw_hint"), tr("acc_pw_step_confirm")][aps.step]
    }
}
