import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "AccountNames.js" as Names

// Settings > Account > Users: form for a new account (photo, names, password, admin, shell copy)
Rectangle {
    id: acc
    signal closed()
    property bool userEdited: false
    property bool tried: false
    property bool mine: false                 // the running/finished creation came from this form
    readonly property string uname: userEdited ? nameField.text : Names.slug(realField.text)
    readonly property string nameErr: Names.problem(uname, accountServices.nameTaken(uname))
    readonly property bool pwMismatch: pwConfirm.text !== "" && pwConfirm.text.length >= pwNew.text.length && pwNew.text !== pwConfirm.text
    readonly property bool valid: nameErr === "" && pwNew.text !== "" && pwNew.text === pwConfirm.text && !/[:,]/.test(realField.text)
    readonly property var res: mine ? accountServices.createResult : null
    readonly property bool running: mine && accountServices.createBusy
    readonly property bool done: !!res && res.ok

    function submit() {
        tried = true;
        if (!valid || accountServices.createBusy) return;
        mine = true;
        accountServices.createUser({ name: uname, real: realField.text.trim(), password: pwNew.text,
            admin: adminSw.checked, inject: shellChoice.inject, avatar: avatarServices.stagedPath });
    }
    function close() {
        if (running) return;
        if (avatarServices.stagedPath !== "") avatarServices.clearStaged();
        closed();
    }
    Connections {
        target: accountServices
        function onCreateResultChanged() { if (acc.res && acc.res.ok) { pwNew.clear(); pwConfirm.clear(); } }
    }

    Layout.fillWidth: true
    implicitHeight: accCol.implicitHeight + 40
    radius: m3.corner(24)
    color: m3.glassy(m3.surfaceContainer, 0.7)
    border.width: 1; border.color: m3.outlineVariant

    ColumnLayout {
        id: accCol
        x: 20; y: 20; width: parent.width - 40
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            EText { role: "titleLarge"; emph: true; text: tr("acc_new_title"); Layout.fillWidth: true }
            EIconButton { icon: "close"; visible: !acc.running; onClicked: acc.close() }
        }

        AccountCreateProgress {
            visible: acc.running || acc.done
            inject: shellChoice.inject
            name: acc.uname
            onFinished: acc.close()
        }

        ColumnLayout {
            visible: !acc.running && !acc.done
            Layout.fillWidth: true
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                spacing: 20
                AccountNewAvatar { name: realField.text !== "" ? realField.text : acc.uname }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    AccountTextField { id: realField; icon: "badge"; placeholder: tr("acc_new_real"); onAccepted: nameField.focusIn() }
                    AccountTextField {
                        id: nameField
                        icon: "alternate_email"; prefix: "@"
                        error: acc.tried && acc.nameErr !== ""
                        input.validator: RegularExpressionValidator { regularExpression: /[a-z0-9_-]{0,32}/ }
                        onTextChanged: if (input.activeFocus) acc.userEdited = text !== ""
                        onAccepted: pwNew.focusIn()
                        Binding on text { when: !acc.userEdited; value: acc.uname; restoreMode: Binding.RestoreNone }
                    }
                    EText {
                        Layout.fillWidth: true; role: "bodySmall"; wrapMode: Text.WordWrap
                        color: acc.uname !== "" && acc.nameErr !== "" ? m3.error : m3.inkSurfaceVariant
                        text: acc.uname !== "" && acc.nameErr !== "" ? tr(acc.nameErr) : tr("acc_new_name_hint")
                    }
                }
            }
            AccountPwField { id: pwNew; placeholder: tr("acc_new_pw"); showNext: false; error: acc.tried && text === ""; onAccepted: pwConfirm.focusIn() }
            AccountPwField { id: pwConfirm; icon: "done_all"; placeholder: tr("acc_pw_confirm"); showNext: false; error: acc.pwMismatch; onAccepted: acc.submit() }

            ESettingRow {
                Layout.topMargin: 4
                icon: "shield_person"
                label: tr("acc_new_admin")
                desc: tr("acc_new_admin_d")
                ESwitch { id: adminSw; onToggled: (v) => checked = v }
            }

            AccountShellChoice { id: shellChoice; Layout.topMargin: 4 }

            EText {
                readonly property var r: acc.res
                visible: text !== ""
                Layout.fillWidth: true; role: "bodyMedium"; wrapMode: Text.WordWrap; color: m3.error
                text: acc.pwMismatch ? tr("acc_pw_mismatch")
                    : r && !r.ok ? (r.error === "cancelled" ? tr("acc_err_cancelled") : r.error === "denied" ? tr("acc_err_denied")
                        : r.error === "exists" ? tr("acc_new_err_taken") : tr("acc_new_failed").arg(r.error))
                    : ""
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Item { Layout.fillWidth: true }
                EButton { size: "s"; variant: "text"; text: tr("acc_cancel"); onClicked: acc.close() }
                EButton {
                    size: "m"; icon: "person_add"
                    text: shellChoice.inject ? tr("acc_new_create_inject") : tr("acc_new_create")
                    enabled: !accountServices.createBusy && !avatarServices.busy
                    opacity: acc.valid ? 1 : 0.6
                    onClicked: acc.submit()
                }
            }
        }
    }
}
