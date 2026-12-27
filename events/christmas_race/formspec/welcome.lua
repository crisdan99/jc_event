--[[
    JUST-CRAFT EVENTS
    Christmas Race 2026

    File: formspec/welcome.lua

    What a player sees shortly after joining.
]]

local event = jc_event.events["christmas_race"]

if not event then
    return
end

-- Wait before any popup so other welcome screens can be dealt with.
local JOIN_DELAY = 30
local join_token = {}

core.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    local token = {}
    join_token[name] = token

    core.after(JOIN_DELAY, function()
        -- Ignore timers left over from an earlier session.
        if join_token[name] ~= token then
            return
        end

        local current = core.get_player_by_name(name)
        if not current or event.state.get() == "finished" then
            return
        end

        local consent = event.registration.get_consent(name)
        local shown = false

        if consent == "accepted" then
            shown = event.show_dashboard(current)
        elseif consent == nil and event.registration.open then
            shown = event.registration.show_consent(current)
        end

        if shown then
            core.sound_play("jce_intro_navidad",
                {to_player = name, gain = 0.8, pitch = 1.0}, true)
        end
    end)
end)

core.log("action", "[Christmas Race] Join screen loaded.")
