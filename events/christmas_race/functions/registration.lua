
--[[
    JUST-CRAFT EVENTS
    Christmas Race 2026

    File: registration.lua

    Registration management.
    Includes player registration commands.
]]

local event = jc_event.events["christmas_race"]

if not event then
    core.log("error", "[Christmas Race] Event not found.")
    return
end

if not event.storage then
    core.log("error", "[Christmas Race] Storage unavailable.")
    return
end

--------------------------------------------------
-- INITIALIZE REGISTRATION
--------------------------------------------------

event.registration = event.registration or {}

local saved_players = event.storage.load(
    "participants",
    {}
)

if type(saved_players) ~= "table" then
    saved_players = {}
end

event.registration.players = saved_players
event.registration.open =
    event.registration.open or false

local saved_consent = event.storage.load("registration_consent", {})
if type(saved_consent) ~= "table" then
    saved_consent = {}
end
event.registration.consent = saved_consent

-- Existing participants have already agreed to participate in the event.
for player_name in pairs(event.registration.players) do
    if event.registration.consent[player_name] == nil then
        event.registration.consent[player_name] = "accepted"
    end
end

--------------------------------------------------
-- SAVE PARTICIPANTS
--------------------------------------------------

local function save_players()

    -- Save individual player files.
    for name, data in pairs(event.registration.players) do

        local success, message =
            event.storage.save_player(name, data)

        if not success then
            core.log("error",
                "[Christmas Race] Player save failed: "
                .. name .. " | " .. tostring(message))

            return false, message
        end
    end

    -- Save the complete participant index.
    local success, message = event.storage.save(
        "participants",
        event.registration.players
    )

    if not success then
        return false, message
    end

    return true
end

--------------------------------------------------
-- REGISTRATION CHECK
--------------------------------------------------

function event.registration.is_registered(player_name)

    return event.registration.players[player_name] ~= nil
end

--------------------------------------------------
-- REGISTER PLAYER
--------------------------------------------------

function event.registration.register(player_name, consent_form)

    if type(player_name) ~= "string"
    or player_name == "" then
        return false, "Invalid player name."
    end

    if event.registration.consent[player_name] == "rejected" then
        return false, "You declined participation in this event."
    end

    if consent_form ~= true
    and event.registration.consent[player_name] ~= "accepted" then
        return false, "Accept the event registration form first."
    end

    if not event.registration.open and consent_form ~= true then
        return false, "Registrations are closed."
    end

    if event.registration.is_registered(player_name) then
        return false, "You are already registered."
    end

    local player_data = {
        name = player_name,
        registered_at = os.time(),
        status = "registered",
        progress = 0,
        position = nil
    }

    event.registration.players[player_name] = player_data

    local success, message = save_players()

    if not success then
        event.registration.players[player_name] = nil

        event.storage.delete_player(player_name)

        return false, "Registration could not be saved."
    end

    return true, "Registration completed successfully."
end

--------------------------------------------------
-- UNREGISTER PLAYER
--------------------------------------------------

function event.registration.unregister(player_name)

    local previous =
        event.registration.players[player_name]

    if not previous then
        return false, "Player is not registered."
    end

    event.registration.players[player_name] = nil

    local success, message = event.storage.save(
        "participants",
        event.registration.players
    )

    if not success then
        event.registration.players[player_name] = previous
        return false, message
    end

    if not event.storage.delete_player(player_name) then
        core.log("warning",
            "[Christmas Race] Could not delete player file: "
            .. player_name)
    end

    return true, "Registration cancelled successfully."
end

--------------------------------------------------
-- EVENT PARTICIPATION CONSENT
--------------------------------------------------

local CONSENT_FORM = "christmas_race:registration_consent"

local function save_consent()
    return event.storage.save(
        "registration_consent",
        event.registration.consent
    )
end

function event.registration.get_consent(player_name)
    return event.registration.consent[player_name]
end

function event.registration.show_consent(player)
    if not player or not player:is_player() then
        return false
    end

    local name = player:get_player_name()
    local status = event.registration.get_consent(name)

    if not event.state or not event.state.is_active() then
        return false
    end

    if status == "accepted" or status == "rejected" then
        return false
    end

    core.show_formspec(name, CONSENT_FORM, table.concat({
        "formspec_version[6]",
        "size[16,10]",
        "position[0.5,0.5]",
        "anchor[0.5,0.5]",
        "no_prepend[]",
        "bgcolor[#00000000;true]",
        "image[0,0;16,10;jce_pantalla_principal.png]",
        "style_type[label;textcolor=#263238;font_size=10]",
        "style_type[button;font_size=9]",
        "box[1.2,2.0;13.6,4.5;#ffffffaa]",
        "label[5.1,2.6;JUST-CRAFT - CHRISTMAS RACE]",
        "label[2.0,3.25;Welcome to the Christmas Race event.]",
        "label[2.0,4.0;Choose whether you want to participate.]",
        "label[2.0,4.75;Your progress and rewards will be saved.]",
        "label[2.0,5.5;You must choose Accept or Reject to continue.]",
        "button[3.0,7.65;4.2,0.9;consent_accept;Accept]",
        "button[8.8,7.65;4.2,0.9;consent_reject;Reject]"
    }))

    return true
end

function event.registration.accept(player_name)
    local previous = event.registration.consent[player_name]
    event.registration.consent[player_name] = "accepted"

    local registered, message =
        event.registration.register(player_name, true)

    if not registered and not event.registration.is_registered(player_name) then
        event.registration.consent[player_name] = previous
        return false, message
    end

    local saved, save_message = save_consent()
    if not saved then
        event.registration.consent[player_name] = previous
        return false, save_message
    end

    local player = core.get_player_by_name(player_name)
    if player and event.rewards and event.rewards.claim_daily then
        event.rewards.claim_daily(player)
    end

    return true, "You are registered for Christmas Race."
end

function event.registration.reject(player_name)
    local previous = event.registration.consent[player_name]
    event.registration.consent[player_name] = "rejected"

    local saved, message = save_consent()
    if not saved then
        event.registration.consent[player_name] = previous
        return false, message
    end

    return true, "You declined participation. Event forms will no longer be shown."
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= CONSENT_FORM then
        return false
    end

    local name = player:get_player_name()

    if fields.consent_accept then
        local success, message = event.registration.accept(name)
        core.chat_send_player(name,
            "[Christmas Race] " .. tostring(message))
        if success and core.close_formspec then
            core.close_formspec(name, CONSENT_FORM)
        end
        if success then
            core.after(0.2, function()
                local current = core.get_player_by_name(name)
                if current and event.show_welcome then
                    event.show_welcome(current)
                end
            end)
        end
        return true
    end

    if fields.consent_reject then
        local success, message = event.registration.reject(name)
        core.chat_send_player(name,
            "[Christmas Race] " .. tostring(message))
        if success and core.close_formspec then
            core.close_formspec(name, CONSENT_FORM)
        end
        return true
    end

    if fields.quit then
        core.after(0.2, function()
            local current = core.get_player_by_name(name)
            if current and event.registration.get_consent(name) == nil
            and event.state and event.state.is_active() then
                event.registration.show_consent(current)
            end
        end)
    end

    return true
end)

--------------------------------------------------
-- GET PARTICIPANTS
--------------------------------------------------

function event.registration.get_players()

    local players = {}

    for _, data in pairs(event.registration.players) do
        players[#players + 1] = data
    end

    table.sort(players, function(a, b)
        return (a.registered_at or 0)
            < (b.registered_at or 0)
    end)

    return players
end

--------------------------------------------------
-- COUNT PARTICIPANTS
--------------------------------------------------

function event.registration.count()

    local count = 0

    for _ in pairs(event.registration.players) do
        count = count + 1
    end

    return count
end

--------------------------------------------------
-- OPEN REGISTRATION
--------------------------------------------------

function event.registration.open_registration()

    event.registration.open = true

    return true
end

--------------------------------------------------
-- CLOSE REGISTRATION
--------------------------------------------------

function event.registration.close_registration()

    event.registration.open = false

    return true
end

--------------------------------------------------
-- PLAYER REGISTRATION COMMAND
--------------------------------------------------

core.register_chatcommand("jcr_register", {
    description = "Register for Christmas Race.",

    privs = {},

    func = function(name)

        local success, message =
            event.registration.register(name)

        if success then
            return true, "[Christmas Race] " .. message
        end

        return false, "[Christmas Race] " .. message
    end
})

--------------------------------------------------
-- PLAYER UNREGISTER COMMAND
--------------------------------------------------

core.register_chatcommand("jcr_unregister", {
    description = "Cancel your Christmas Race registration.",

    privs = {},

    func = function(name)

        local success, message =
            event.registration.unregister(name)

        if success then
            return true, "[Christmas Race] " .. message
        end

        return false, "[Christmas Race] " .. message
    end
})

--------------------------------------------------
-- INITIAL SAVE
--------------------------------------------------

if not event.storage.exists("participants") then
    save_players()
else
    -- Ensure old participants receive individual files.
    save_players()
end

save_consent()

--------------------------------------------------
-- FINALIZATION
--------------------------------------------------

core.log("action",
    "[Christmas Race] Registration loaded. Participants: "
    .. event.registration.count())
