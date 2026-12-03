-- Random close animation for HyprWindowShade.
--
-- The plugin has no "pick a random shader" API. This helper picks one when a
-- window opens, then adds a concrete shader_close tag; the plugin uses that tag
-- when the window later closes.
--
-- Requirements:
--   1. HyprWindowShade is loaded.
--   2. A default close rule exists and its tag looks like
--        shader_close_default:<shader_dir>/exit_random.glsl@<seconds>
--      (HyprWindowShade-GUI writes this when the all-windows close slot uses
--      exit_random.glsl). The @seconds value is reused, so changing the
--      duration in the GUI affects newly opened windows.
--
-- Install: paste this file's contents at the end of hyprland.lua, after the
-- HyprWindowShade-GUI managed block (the GUI overwrites everything between its
-- two marker lines).
--
-- Behaviour:
--   * Windows with a class-specific shader_close tag are left alone.
--   * The same effect is never chosen twice in a row.
--   * If the default close shader is not exit_random.glsl, the helper does
--     nothing.

local hws_random_close_dir = (os.getenv("HOME") or "") .. "/.config/hypr/shaders"
local hws_random_close_pool = {
    "exit_oldtv", "exit_glitch", "exit_burn", "exit_black_hole",
    "exit_melt", "exit_vacuum", "exit_dust", "exit_pixel_dissolve",
    "exit_shatter", "exit_confetti", "exit_sticker_peel", "exit_ascii",
}
local hws_random_close_last = nil
math.randomseed(os.time())

hl.on("window.open", function(win)
    local tags = win.tags
    if type(tags) == "string" then tags = { tags } end
    if type(tags) ~= "table" then return end

    local default_path, duration
    for _, t in ipairs(tags) do
        if t:match("^shader_close:") then
            return -- a class-specific close rule already owns this window
        end
        local path, dur = t:match("^shader_close_default:(.-)@([%d%.]+)")
        if path then default_path, duration = path, dur end
    end
    if not default_path or not default_path:match("/exit_random%.glsl$") then
        return -- the default close shader is not the random one
    end

    local pick
    repeat
        pick = hws_random_close_pool[math.random(#hws_random_close_pool)]
    until pick ~= hws_random_close_last
    hws_random_close_last = pick

    local suffix = duration and ("@" .. duration) or ""
    hl.dispatch(hl.dsp.window.tag({
        window = "address:" .. win.address,
        tag = "+shader_close:" .. hws_random_close_dir .. "/" .. pick .. ".glsl" .. suffix,
    }))
end)
