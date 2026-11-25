-- Throwaway compositor for the IridiumShell greeter (greetd runs it as user "greeter").
-- Monitors + keyboard layout come from the last user's session export, so the password is
-- typed with their layout. It exits as soon as the greeter (quickshell) quits.
local base = os.getenv("IRIDIUM_GREETER_DATA") or "/var/lib/iridium-greeter"
local app  = os.getenv("IRIDIUM_GREETER_APP") or "/usr/share/iridium-greeter"

local function read_line(p)
    local f = io.open(p, "r")
    if not f then return nil end
    local l = f:read("*l")
    f:close()
    return l
end
local user = read_line(base .. "/last-user") or ""
if not user:match("^[%w._-]+$") then user = "" end
local udir = base .. "/users/" .. user

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
local monitors_ok, monitors = pcall(dofile, udir .. "/monitors.lua")
if user ~= "" and monitors_ok and type(monitors) == "table" then
    for _, m in ipairs(monitors) do
        if type(m) == "table" and type(m.output) == "string" and m.output ~= "" then
            local spec = { output = m.output }
            if m.disabled then
                spec.disabled = true
            else
                spec.mode     = (m.mode == nil or m.mode == "auto") and "preferred" or m.mode
                spec.position = m.position or "auto"
                spec.scale    = m.scale or 1
                spec.vrr      = m.vrr or 0
                if m.mirror and m.mirror ~= "" then spec.mirror = m.mirror end
            end
            hl.monitor(spec)
        end
    end
end

local kb_ok, kb = pcall(dofile, udir .. "/keyboard.lua")
if user == "" or not kb_ok or type(kb) ~= "table" then kb = {} end

hl.config({
    input = {
        kb_layout  = kb.layout or "us",
        kb_variant = kb.variant or "",
        numlock_by_default = true,
    },
    general = { border_size = 0, gaps_in = 0, gaps_out = 0 },
    decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } },
    animations = { enabled = false },
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

hl.on("hyprland.start", function()
    -- same allocator/Mesa env the shell uses (smaller per-window cost); exit when it's done
    hl.exec_cmd('env MALLOC_CONF="background_thread:true,narenas:2,dirty_decay_ms:1000,muzzy_decay_ms:0,thp:never,metadata_thp:disabled" '
        .. 'GALLIUM_THREAD=0 mesa_glthread=false QT_FORCE_STDERR_LOGGING=1 '
        .. 'quickshell -p "' .. app .. '"; hyprctl dispatch "hl.dsp.exit()"')
end)
