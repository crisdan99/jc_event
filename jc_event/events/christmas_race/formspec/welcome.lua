
--[[
    JUST-CRAFT EVENTS
    Christmas Race 2026

    File: formspec/welcome.lua
]]

local event = jc_event.events["christmas_race"]

if not event then
    return
end

local IMAGE_NAME = event.welcome_texture
    or "jc_event_christmas_welcome.png"
local FORMNAME = "christmas_race:welcome"

--------------------------------------------------
-- SERVER DATE AND TIME (UTC)
--------------------------------------------------

local function get_server_date()
    return os.date("!%d/%m/%Y")
end

local function get_server_time()
    return os.date("!%H:%M")
end

--------------------------------------------------
-- SHOW WELCOME
--------------------------------------------------

function event.show_welcome(player)
    if not player or not player:is_player() then
        return false
    end

    local name = player:get_player_name()
    if event.registration then
        local consent = event.registration.get_consent(name)
        if consent == "rejected" then
            return false
        end
        if event.state and event.state.is_active() and consent == nil then
            event.registration.show_consent(player)
            return false
        end
    end

    local formspec = {
        "formspec_version[4]",
        "size[16,10]",
        "position[0.5,0.5]",
        "anchor[0.5,0.5]",
        "no_prepend[]",
        "bgcolor[#00000000;true]",
        "style_type[label;textcolor=#ffffff;font_size=10]",

        "image[0,0;16,10;" .. IMAGE_NAME .. "]",

        "label[3.02,8.95;"
            .. core.formspec_escape(name) .. "]",

        "label[7.18,9.00;"
            .. get_server_date() .. "]",

        "label[11.21,9.00;"
            .. get_server_time() .. "]"
    }

    core.show_formspec(
        name,
        FORMNAME,
        table.concat(formspec)
    )

    -- Preserve the Christmas introduction music when the welcome screen opens.
    core.sound_play("jce_intro_navidad", {
        to_player = name,
        gain = 0.8,
        pitch = 1.0
    }, false)

    return true
end

--------------------------------------------------
-- CLOSE WELCOME
-- The dashboard follows the welcome screen after the player accepts the event.
--------------------------------------------------

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= FORMNAME then
        return false
    end

    -- The accepted player sees the Christmas dashboard only after closing welcome.
    if fields.quit or fields.close then
        local player_name = player:get_player_name()
        core.after(0.1, function()
            local current = core.get_player_by_name(player_name)
            if current and event.registration
            and event.registration.get_consent(current:get_player_name()) == "accepted"
            and event.show_dashboard then
                event.show_dashboard(current)
            end
        end)
    end
    return true
end)

--------------------------------------------------
-- PLAYER JOIN
--------------------------------------------------

core.register_on_joinplayer(function(player)
    local name = player:get_player_name()

    core.after(7, function()
        local current = core.get_player_by_name(name)

        if current then
            local consent = event.registration
                and event.registration.get_consent(name)

            if consent == nil and event.state and event.state.is_active() then
                event.registration.show_consent(current)
            elseif consent ~= "rejected" then
                event.show_welcome(current)
            end
        end
    end)
end)

core.log("action",
    "[Christmas Race] Welcome system loaded.")
