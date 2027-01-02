--[[
    JUST-CRAFT EVENTS
    Event: JC New Year 2027
    Main event loader.
]]
local modpath = core.get_modpath("jc_event")
if not modpath then return end

jc_event.events = jc_event.events or {}

-- The main loader looks the event up by folder name ("new_year_2027").
local event = {
    id = "jc_new_year",
    theme_id = "jc_new_year_2027",
    name = "JC New Year 2027",
    edition = "New Year 2027",
    description = "Celebrate the arrival of 2027 on Just-Craft.",
    prefix = "jc_event:jc_new_year_",
    initialized = false,
}
event.path = modpath .. "/events/new_year_2027"
jc_event.events["new_year_2027"] = event

-- Dependency order matters.
local FILES = {
    "functions/storage.lua",
    "functions/config.lua",
    "functions/registration.lua",
    "functions/event_state.lua",
    "functions/effects.lua",
    "nodes/decoration/craftable/init.lua",
    "nodes/decoration/creative/init.lua",
    "nodes/special_blocks/launchers.lua",
    "nodes/special_blocks/memorial.lua",
    "items/init.lua",
    "entities/init.lua",
    "missions/init.lua",
    "rewards/init.lua",
    "formspec/welcome.lua",
    "formspec/dashboard.lua",
    "functions/admin.lua",
}
for _, file in ipairs(FILES) do
    local ok, err = pcall(dofile, event.path .. "/" .. file)
    if not ok then
        core.log("error", "[JC New Year] Failed loading " .. file .. ": " .. tostring(err))
        return
    end
end

event.initialized = true
core.log("action", "[JC New Year] Event initialized successfully.")
