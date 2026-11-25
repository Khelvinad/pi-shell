.pragma library
// Login greeter (../greeter). Keys are gr_*; restart/shutdown/greet_* are shared with the shell.
var strings = {
    gr_password:     { en:"Password", es:"Contraseña", zh:"密码", hi:"पासवर्ड", pt:"Senha", fr:"Mot de passe", de:"Passwort", ja:"パスワード", ru:"Пароль" },
    gr_type_pw:      { en:"Type your password…", es:"Escribe tu contraseña…", zh:"输入你的密码…", hi:"अपना पासवर्ड लिखें…", pt:"Digite sua senha…", fr:"Saisissez votre mot de passe…", de:"Passwort eingeben…", ja:"パスワードを入力…", ru:"Введите пароль…" },
    gr_verifying:    { en:"Verifying…", es:"Verificando…", zh:"正在验证…", hi:"सत्यापित हो रहा है…", pt:"Verificando…", fr:"Vérification…", de:"Wird geprüft…", ja:"確認中…", ru:"Проверка…" },
    gr_incorrect:    { en:"Incorrect password", es:"Contraseña incorrecta", zh:"密码错误", hi:"गलत पासवर्ड", pt:"Senha incorreta", fr:"Mot de passe incorrect", de:"Falsches Passwort", ja:"パスワードが違います", ru:"Неверный пароль" },
    gr_starting:     { en:"Starting session…", es:"Iniciando sesión…", zh:"正在启动会话…", hi:"सत्र शुरू हो रहा है…", pt:"Iniciando sessão…", fr:"Ouverture de la session…", de:"Sitzung wird gestartet…", ja:"セッションを開始中…", ru:"Запуск сеанса…" },
    gr_failed:       { en:"Couldn't start the session", es:"No se pudo iniciar la sesión", zh:"无法启动会话", hi:"सत्र शुरू नहीं हो सका", pt:"Não foi possível iniciar a sessão", fr:"Impossible d'ouvrir la session", de:"Sitzung konnte nicht gestartet werden", ja:"セッションを開始できません", ru:"Не удалось запустить сеанс" },
    gr_caps:         { en:"Caps Lock is on", es:"Bloq Mayús activado", zh:"大写锁定已开启", hi:"कैप्स लॉक चालू है", pt:"Caps Lock ativado", fr:"Verr. Maj activé", de:"Feststelltaste aktiv", ja:"Caps Lock がオンです", ru:"Включён Caps Lock" },
    gr_users:        { en:"Users", es:"Usuarios", zh:"用户", hi:"उपयोगकर्ता", pt:"Usuários", fr:"Utilisateurs", de:"Benutzer", ja:"ユーザー", ru:"Пользователи" },
    gr_switch_user:  { en:"Switch user", es:"Cambiar de usuario", zh:"切换用户", hi:"उपयोगकर्ता बदलें", pt:"Trocar de usuário", fr:"Changer d'utilisateur", de:"Benutzer wechseln", ja:"ユーザーを切り替え", ru:"Сменить пользователя" },
    gr_suspend:      { en:"Suspend", es:"Suspender", zh:"睡眠", hi:"सस्पेंड", pt:"Suspender", fr:"Veille", de:"Bereitschaft", ja:"スリープ", ru:"Сон" },
    gr_session:      { en:"Session", es:"Sesión", zh:"会话", hi:"सत्र", pt:"Sessão", fr:"Session", de:"Sitzung", ja:"セッション", ru:"Сеанс" },
    gr_sessions:     { en:"Sessions", es:"Sesiones", zh:"会话", hi:"सत्र", pt:"Sessões", fr:"Sessions", de:"Sitzungen", ja:"セッション", ru:"Сеансы" },
    gr_no_shell:     { en:"IridiumShell won't start in this session", es:"IridiumShell no se iniciará en esta sesión", zh:"此会话不会启动 IridiumShell", hi:"इस सत्र में IridiumShell शुरू नहीं होगा", pt:"O IridiumShell não vai iniciar nesta sessão", fr:"IridiumShell ne démarrera pas dans cette session", de:"IridiumShell startet in dieser Sitzung nicht", ja:"このセッションでは IridiumShell は起動しません", ru:"IridiumShell не запустится в этом сеансе" },
};
