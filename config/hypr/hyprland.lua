-- Sarods2D config
local appearance_ok, appearance = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/appearance.lua")
if not appearance_ok or type(appearance) ~= "table" then
    appearance = {
        border_size    = 0,
        shadow_enabled = false,
        shadow_range   = 22,
        shadow_intensity = 100,
        kitty_opacity  = 1.0,
        rounding       = 30,
        layout         = "dwindle",
        all_floating   = false,
    }
end

local appearance_rounding = appearance.rounding or 30
local appearance_layout = appearance.layout or "dwindle"
local appearance_all_floating
if appearance.all_floating == nil then
    appearance_all_floating = false
else
    appearance_all_floating = appearance.all_floating
end

local appearance_shadow_intensity = appearance.shadow_intensity or 100

local shadow_alpha = math.floor(appearance_shadow_intensity * 255 / 100)
local shadow_color = string.format("rgba(000000%02x)", shadow_alpha)


local function read_cached_border_color()
    local f = io.open(os.getenv("HOME") .. "/.cache/wal/border-color.txt", "r")
    if not f then return nil end
    local hex = f:read("*l")
    f:close()
    if hex and #hex > 0 then return hex end
    return nil
end
local cached_border_hex = read_cached_border_color()
local active_border_col   = cached_border_hex and ("rgba(" .. cached_border_hex .. "cc)") or "rgba(a6a6a6ee)"
local inactive_border_col = cached_border_hex and ("rgba(" .. cached_border_hex .. "66)") or "rgba(00000000)"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

local monitors_ok, monitors = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/monitors.lua")
if not monitors_ok or type(monitors) ~= "table" then monitors = {} end
for _, m in ipairs(monitors) do
    if type(m) == "table" and type(m.output) == "string" and m.output ~= "" then
        -- Only pass the fields hl.monitor() knows (unknown fields are an error)
        local spec = { output = m.output }
        if m.disabled then
            spec.disabled = true
        else
            spec.mode     = (m.mode == nil or m.mode == "auto") and "preferred" or m.mode
            spec.position = m.position or "auto"
            spec.scale    = m.scale or 1
            spec.vrr      = m.vrr or 0 -- 0 = off, 1 = on, 2 = fullscreen only
            if m.mirror and m.mirror ~= "" then spec.mirror = m.mirror end
        end
        hl.monitor(spec)
    end
end


-- Every app's file dialogs and "show in folder" open the Quickshell file explorer (quickshell/portal/)
hl.env("XDG_DESKTOP_PORTAL_DIR", os.getenv("HOME") .. "/.local/share/xdg-desktop-portal/portals", true)
hl.env("GTK_USE_PORTAL", "1", true)                     -- GTK3 apps (Inkscape, Thunar, Mousepad…)
hl.env("GDK_DEBUG", "portals", true)                    -- GTK4 apps
hl.env("QT_QPA_PLATFORMTHEME", "xdgdesktopportal", true) -- Qt apps (Shotcut, OBS, Kdenlive, Dolphin…)
-- sudo without a terminal asks through the shell's password popup
hl.env("SUDO_ASKPASS", os.getenv("HOME") .. "/.config/quickshell/portal/qs-askpass", true)

hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")

    hl.exec_cmd("systemctl --user stop xdg-desktop-portal xdg-desktop-portal-gtk xdg-desktop-portal-hyprland")
    hl.exec_cmd("sleep 1 && /usr/lib/xdg-desktop-portal-hyprland &")
    hl.exec_cmd("sleep 1.5 && /usr/lib/xdg-desktop-portal-gtk -r &")
    hl.exec_cmd("sleep 2 && ~/.config/quickshell/portal/setup.sh --links; systemctl --user start qs-portal; /usr/lib/xdg-desktop-portal -r &")

    -- No Mesa worker threads (~7 MB per GL context instead of ~16 MB); no huge pages and faster
    -- page release, so the shell's RAM shrinks back when panels close.
    hl.exec_cmd('env MALLOC_CONF="background_thread:true,narenas:2,dirty_decay_ms:1000,muzzy_decay_ms:0,thp:never,metadata_thp:disabled" GALLIUM_THREAD=0 mesa_glthread=false ~/.local/bin/quickshell')
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("python3 ~/.config/hypr/scripts/infinite_desktop_core.py 1.6 > $XDG_RUNTIME_DIR/infinite-desktop.log 2>&1")
    -- Preserve compositor-selected floating state for menus, dialogs and popups.

    -- The shell is the polkit agent (services/PolkitServices.qml), so polkit-gnome is not started
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
end)

hl.layer_rule({ match = { namespace = "quickshell" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ match = { namespace = "quickshell:toasts" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ match = { namespace = "quickshell:desktop-widgets" }, blur = true, ignore_alpha = 0.3, xray = false })
-- Desktop cava stacking inside the bottom layer (lower order = drawn on top; widgets/shadows are 0)
hl.layer_rule({ match = { namespace = "^iridium-desktop-cava$" }, order = 1 })
hl.layer_rule({ match = { namespace = "^iridium-desktop-cava-front$" }, order = -1 })
-- Desktop edit mode (Overlay): editor dialogs/menus above the widgets, dim + preview below them
hl.layer_rule({ match = { namespace = "^quickshell:editor$" }, blur = true, ignore_alpha = 0.3, order = -1 })
hl.layer_rule({ match = { namespace = "^quickshell:editor-top$" }, blur = true, ignore_alpha = 0.3, order = -2 })
hl.layer_rule({ match = { namespace = "^quickshell:edit-backdrop$" }, blur = true, ignore_alpha = 0.3, order = 1 })

hl.window_rule({
    name  = "todas-flotantes",
    match = { class = ".*" },
    float = true,
    enabled = appearance_all_floating,
})

-- Iridium Settings is a normal Quickshell window; keep it floating even when
-- the global all-windows-floating preference is off.
hl.window_rule({
    name  = "iridium-settings-float",
    match = { class = "org.quickshell", title = "Iridum Settings" },
    float = true,
    center = true,
})
hl.window_rule({
    name  = "iridium-quickshell-windows-float",
    match = { class = "org.quickshell" },
    float = true,
    center = true,
})

local function floatIridiumSettings(w)
    if w.class == "org.quickshell" and w.title == "Iridum Settings" then
        hl.dispatch(hl.dsp.window.float({ action = "set", window = "address:" .. w.address }))
    end
end
hl.on("window.open", floatIridiumSettings)
hl.on("window.title", floatIridiumSettings)

hl.window_rule({
    name    = "kitty-transparency",
    match   = { class = "kitty" },
    -- active from appearance.lua, inactive 0.5; override so the global inactive 0.5 doesn't stack
    opacity = tostring(appearance.kitty_opacity or 1.0) .. " override 0.5 override",
})

hl.window_rule({
    name           = "kitty-no-maximize",
    match          = { class = "kitty" },
    suppress_event = "maximize fullscreen",
})


local keyboard_ok, keyboard = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/keyboard.lua")
if not keyboard_ok or type(keyboard) ~= "table" then
    keyboard = {}
end

hl.config({
    input = {
        follow_mouse = 1,
        sensitivity  = 0,
        kb_layout    = keyboard.layout or "us",
        kb_variant   = keyboard.variant or "",
    },
})


hl.config({
    general = {
        gaps_in          = 5,
        gaps_out         = 10,
        border_size      = appearance.border_size,
        col              = {
            active_border   = active_border_col,
            inactive_border = inactive_border_col,
        },
        layout           = appearance_layout,
        resize_on_border = true,
    },

    animations = {
        enabled = true,
    },   
})

hl.curve("elasticSmoth", { type = "spring", mass = 1, stiffness = 140, dampening = 16 })

hl.animation({ leaf = "windowsMove", enabled = true, speed = 6,  spring = "elasticSmoth" })
hl.animation({ leaf = "windows",     enabled = true, speed = 6,  spring = "elasticSmoth", style = "popin 85%" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 8,  spring = "elasticSmoth", style = "slide" })


hl.config({
    input = {
        touchpad = { natural_scroll = true },
    },
    decoration = {
        rounding         = appearance_rounding,
        active_opacity   = 1.0,
        inactive_opacity = 0.5,

        shadow = {
            enabled      = appearance.shadow_enabled,
            range        = appearance.shadow_range,
            render_power = 4,
            color        = shadow_color,
        },

        blur = {
            enabled           = true,
            size              = 8,
            passes            = 4,
            new_optimizations = true,
            ignore_opacity    = true,
            xray              = true,
            noise             = 0.0117,
            contrast          = 1.0,
            brightness        = 1.0,
        },
    },
})


local mainMod = "SUPER"

-- Brain Shell era binds restored
-- Win+Tab cycles focus through windows on the current workspace (Windows-style)
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/focus_next_window.py next")) -- @kb:next_window
hl.bind("SUPER + SHIFT + TAB", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/focus_next_window.py prev")) -- @kb:prev_window
hl.bind("SUPER + CTRL + TAB", hl.dsp.exec_cmd("~/.config/hypr/scripts/focus_next_monitor.sh")) -- @kb:focus_next_monitor
hl.bind("SUPER + V", hl.dsp.exec_cmd("qs -p ~/.config/quickshell ipc call clipboard toggle")) -- @kb:clipboard
hl.bind("SUPER + C", hl.dsp.exec_cmd("qs -p ~/.config/quickshell ipc call clipboard toggle")) -- @kb:clipboard_alt

-- XF86 media / brightness keys (Brain Shell era)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+")) -- @kb:vol_up
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")) -- @kb:vol_down
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")) -- @kb:vol_mute
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("swayosd-client --brightness lower")) -- @kb:brightness_down
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("swayosd-client --brightness raise")) -- @kb:brightness_up
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next")) -- @kb:media_next
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause")) -- @kb:media_pause
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause")) -- @kb:media_play
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous")) -- @kb:media_prev

hl.bind("SUPER + W", hl.dsp.global("quickshell:toggleWallpaperPicker")) -- @kb:wallpaper_picker

-- Workspaces
hl.bind("SUPER + Z", hl.dsp.focus({ workspace = "-1" })) -- @kb:ws_prev
hl.bind("SUPER + X", hl.dsp.focus({ workspace = "+1" })) -- @kb:ws_next
hl.bind("SUPER + SHIFT + Z", hl.dsp.window.move({ workspace = "-1" })) -- @kb:ws_prev_move
hl.bind("SUPER + SHIFT + X", hl.dsp.window.move({ workspace = "+1" })) -- @kb:ws_next_move
-- Keep Brain_Shell's special-workspace chords; Iridium's layout toggle is on Alt+S.
hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("")) -- @kb:special_workspace
hl.bind("SUPER + SHIFT + S", hl.dsp.window.move({ workspace = "special" })) -- @kb:move_to_special_workspace
hl.bind("SUPER + ALT + S", hl.dsp.global("quickshell:toggleLayoutMode")) -- @kb:layout_toggle

hl.bind("SUPER + 1", hl.dsp.focus({ workspace = 1 })) -- @kb:ws_focus_1
hl.bind("SUPER + 2", hl.dsp.focus({ workspace = 2 })) -- @kb:ws_focus_2
hl.bind("SUPER + 3", hl.dsp.focus({ workspace = 3 })) -- @kb:ws_focus_3
hl.bind("SUPER + 4", hl.dsp.focus({ workspace = 4 })) -- @kb:ws_focus_4
hl.bind("SUPER + 5", hl.dsp.focus({ workspace = 5 })) -- @kb:ws_focus_5

hl.bind("SUPER + SHIFT + 1", hl.dsp.window.move({ workspace = 1, follow = false })) -- @kb:ws_move_1
hl.bind("SUPER + SHIFT + 2", hl.dsp.window.move({ workspace = 2, follow = false })) -- @kb:ws_move_2
hl.bind("SUPER + SHIFT + 3", hl.dsp.window.move({ workspace = 3, follow = false })) -- @kb:ws_move_3
hl.bind("SUPER + SHIFT + 4", hl.dsp.window.move({ workspace = 4, follow = false })) -- @kb:ws_move_4
hl.bind("SUPER + SHIFT + 5", hl.dsp.window.move({ workspace = 5, follow = false })) -- @kb:ws_move_5

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("SUPER + SHIFT + mouse:272", hl.dsp.window.drag(), { mouse = true })

hl.bind("SUPER + Return", hl.dsp.exec_cmd("kitty")) -- @kb:launch_terminal
hl.bind("SUPER + SHIFT + Return", hl.dsp.exec_cmd("kitty", { float = true, size = "700 400", center = true })) -- @kb:launch_floating_terminal
hl.bind("SUPER + Q", hl.dsp.window.close()) -- @kb:close_window
hl.bind("SUPER + F", hl.dsp.exec_cmd("firefox")) -- @kb:browser
hl.bind("SUPER + B", hl.dsp.exec_cmd('xdg-open "https://"')) -- @kb:open_web
hl.bind("ALT + P", hl.dsp.exec_cmd("qs -p ~/.config/quickshell ipc call capture toggle")) -- @kb:capture
hl.bind("Print", hl.dsp.exec_cmd("qs -p ~/.config/quickshell ipc call capture toggle")) -- @kb:capture_print
hl.bind("SUPER + Print", hl.dsp.exec_cmd("qs -p ~/.config/quickshell ipc call capture toggle")) -- @kb:screenshot

hl.bind("SUPER + SHIFT + SPACE", hl.dsp.window.float({ action = "toggle" })) -- @kb:float_toggle
hl.bind("SUPER + G", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/floating_tile_toggle.py")) -- @kb:float_tile_toggle

-- Win + arrows switch workspace; window navigation stays on H/L
hl.bind("SUPER + left", hl.dsp.focus({ workspace = "-1" })) -- @kb:ws_prev_arrow
hl.bind("SUPER + right", hl.dsp.focus({ workspace = "+1" })) -- @kb:ws_next_arrow
hl.bind("SUPER + H", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/navigate_windows.py left")) -- @kb:nav_left
hl.bind("SUPER + L", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/navigate_windows.py right")) -- @kb:nav_right
hl.bind("SUPER + K", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/navigate_windows.py up")) -- @kb:nav_up
hl.bind("SUPER + J", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/navigate_windows.py down")) -- @kb:nav_down

hl.bind("SUPER + ALT + left",  hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/move_window_tiled.py left"), { repeating = true }) -- @kb:move_tiled_left
hl.bind("SUPER + ALT + right", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/move_window_tiled.py right"), {repeating = true}) -- @kb:move_tiled_right
hl.bind("SUPER + ALT + up",    hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/move_window_tiled.py up"), {repeating = true}) -- @kb:move_tiled_up
hl.bind("SUPER + ALT + down",  hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/move_window_tiled.py down"), {repeating = true}) -- @kb:move_tiled_down

hl.bind("SUPER + SHIFT + H", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/move_window.py left"), { repeating = true }) -- @kb:move_window_left
hl.bind("SUPER + SHIFT + L", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/move_window.py right"), { repeating = true }) -- @kb:move_window_right
hl.bind("SUPER + SHIFT + K", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/move_window.py up"), { repeating = true }) -- @kb:move_window_up
hl.bind("SUPER + SHIFT + J", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/move_window.py down"), { repeating = true }) -- @kb:move_window_down

hl.bind("SUPER + CTRL + H", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/resize_window.py left"), { repeating = true }) -- @kb:resize_window_left
hl.bind("SUPER + CTRL + L", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/resize_window.py right"), { repeating = true }) -- @kb:resize_window_right
hl.bind("SUPER + CTRL + K", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/resize_window.py up"), { repeating = true }) -- @kb:resize_window_up
hl.bind("SUPER + CTRL + J", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/resize_window.py down"), { repeating = true }) -- @kb:resize_window_down

hl.bind("SUPER + SPACE", hl.dsp.global("quickshell:toggleControlCenter")) -- @kb:control_center
hl.bind("SUPER + D", hl.dsp.exec_cmd("qs -p ~/.config/quickshell ipc call appsearch toggle")) -- @kb:app_search

-- Super + A, then ←/→: previous/next wallpaper, with its profile
hl.bind("SUPER + A", hl.dsp.submap("perfiles"), { description = "Modo wallpapers" })

hl.define_submap("perfiles", "reset", function()
    hl.bind("left",          hl.dsp.global("quickshell:wallpaperPrev"))
    hl.bind("right",         hl.dsp.global("quickshell:wallpaperNext"))
    hl.bind("SUPER + left",  hl.dsp.global("quickshell:wallpaperPrev"))
    hl.bind("SUPER + right", hl.dsp.global("quickshell:wallpaperNext"))
    hl.bind("escape",        hl.dsp.submap("reset"))
    hl.bind("SUPER + A",     hl.dsp.submap("reset"))
    hl.bind("catchall",      hl.dsp.submap("reset"))
end)

hl.bind("SUPER + SHIFT + G", hl.dsp.global("quickshell:toggleGamingPanel")) -- @kb:gaming_panel
hl.bind("SUPER + grave", hl.dsp.global("quickshell:toggleWindowSwitcher")) -- @kb:window_switcher
hl.bind("SUPER + E",   hl.dsp.global("quickshell:toggleFileExplorer"))   -- @kb:file_explorer
hl.bind("SUPER + T",   hl.dsp.global("quickshell:toggleTextEditor"))     -- @kb:text_editor
hl.bind("SUPER + M",   hl.dsp.global("quickshell:toggleMusicPlayer"))    -- @kb:music_player

hl.config({
    render = {
        cm_auto_hdr = 0,
    },
})

-- Return monitor canvas zoom to its baseline.
hl.bind("SUPER + CTRL + 0", hl.dsp.exec_cmd("python3 ~/.config/hypr/scripts/zoom_canvas.py reset")) -- @kb:zoom_reset
