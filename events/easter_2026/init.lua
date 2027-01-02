--[[
    JUST-CRAFT EVENTS
    Event: Easter (merged from the "festivities" mod)
]]
local modpath = core.get_modpath("jc_event")
if not modpath then return end

-- Both mods register /easter and /active_easter, so only one may run.
if core.get_modpath("festivities") then
    core.log("error", "[JC Easter] Disable the old 'festivities' mod to load this event.")
    return
end

jc_event.events = jc_event.events or {}

local event = {
    id = "easter_2026",
    name = "Easter",
    edition = "Easter 2026",
    description = "Easter gifts and decorations on Just-Craft.",
    prefix = "jc_event:jc_easter_2026_",
    initialized = false,
}
event.path = modpath .. "/events/easter_2026"
jc_event.events["easter_2026"] = event

-- Registers an object under the new name and keeps the old one working.
function event.alias(old_name)
    -- From the festivities mod, and from the first merged version.
    core.register_alias("festivities:" .. old_name, event.prefix .. old_name)
    core.register_alias("jc_event:jc_easter_" .. old_name, event.prefix .. old_name)
end

for _, file in ipairs({
    "functions/storage.lua",
    "items/init.lua",
    "nodes/init.lua",
    "functions/commands.lua",
}) do
    local ok, err = pcall(dofile, event.path .. "/" .. file)
    if not ok then
        core.log("error", "[JC Easter] Failed loading " .. file .. ": " .. tostring(err))
        return
    end
end

event.initialized = true
core.log("action", "[JC Easter] Event initialized successfully.")
