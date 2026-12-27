
--[[
    JUST-CRAFT EVENTS
    Christmas Race 2026

    File: functions/admin.lua
]]

local event = jc_event.events["christmas_race"]

if not event then
    core.log("error", "[Christmas Race] Event not found.")
    return
end

local function execute_action(name, action)
    local success, message = action()

    core.chat_send_player(
        name,
        "[Christmas Race] "
        .. (success and message or "Error: " .. tostring(message))
    )
end

--------------------------------------------------
-- OPEN REGISTRATION
--------------------------------------------------

core.register_chatcommand("jcr_open", {
    description = "Open Christmas Race registrations.",
    privs = {server = true},

    func = function(name)
        execute_action(name, function()
            return event.state.open_registration()
        end)
        return true
    end
})

--------------------------------------------------
-- CLOSE REGISTRATION
--------------------------------------------------

core.register_chatcommand("jcr_close", {
    description = "Close Christmas Race registrations.",
    privs = {server = true},

    func = function(name)
        execute_action(name, function()
            return event.state.close_registration()
        end)
        return true
    end
})

--------------------------------------------------
-- START EVENT
--------------------------------------------------

core.register_chatcommand("jcr_start", {
    description = "Start the Christmas Race event and open registrations.",
    privs = {server = true},

    func = function(name)
        execute_action(name, function()
            return event.state.start()
        end)
        return true
    end
})

--------------------------------------------------
-- PAUSE
--------------------------------------------------

core.register_chatcommand("jcr_pause", {
    description = "Pause Christmas Race.",
    privs = {server = true},

    func = function(name)
        execute_action(name, function()
            return event.state.pause()
        end)
        return true
    end
})

--------------------------------------------------
-- RESUME
--------------------------------------------------

core.register_chatcommand("jcr_resume", {
    description = "Resume Christmas Race.",
    privs = {server = true},

    func = function(name)
        execute_action(name, function()
            return event.state.resume()
        end)
        return true
    end
})

--------------------------------------------------
-- FINISH
--------------------------------------------------

core.register_chatcommand("jcr_finish", {
    description = "Finish Christmas Race immediately.",
    privs = {server = true},

    func = function(name)
        execute_action(name, function()
            return event.state.finish("administrator")
        end)
        return true
    end
})

--------------------------------------------------
-- STATUS
--------------------------------------------------

local ADMIN_STATUS_FORM = "christmas_race:admin_status"
local ADMIN_PLAYERS_FORM = "christmas_race:admin_players"

-- Same Christmas panel as the player screens (no full-screen blue fill).
local function admin_form(title, columns, cells)
    return table.concat({
        "formspec_version[6]",
        "size[16,10]",
        "no_prepend[]",
        "bgcolor[#00000000;true]",
        "image[0,0;16,10;jce_pantalla_principal.png]",
        "style_type[label;textcolor=#ffffff;font_size=10]",
        "style_type[button;textcolor=#ffffff;font_size=10]",
        "label[5.6,0.98;" .. title .. "]",
        "tableoptions[color=#202020;background=#FFFFFF00;highlight=#CFE3D6;highlight_text=#202020;border=false]",
        "tablecolumns[" .. columns .. "]",
        "table[1.2,2.2;13.6,5.2;admin_table;" .. table.concat(cells, ",") .. ";1]",
        "button_exit[7.0,8.2;2.0,0.8;close;Close]"
    })
end

local function show_admin_status(name)
    local player = core.get_player_by_name(name)
    if not player then
        return false
    end

    local players = event.registration.get_players()
    local start_time = event.state.get_start_time()
    local end_time = event.state.get_end_time()
    local rows = {
        "Property,Value",
        "Event," .. core.formspec_escape(event.name),
        "Edition," .. core.formspec_escape(event.edition),
        "State," .. core.formspec_escape(event.state.get()),
        "Participants," .. tostring(#players),
        "Registrations," .. (event.registration.open and "Open" or "Closed"),
        "Start (server time)," .. (start_time > 0 and os.date("%d/%m/%Y %H:%M:%S", start_time) or "Not started"),
        "End (server time)," .. (end_time > 0 and os.date("%d/%m/%Y %H:%M:%S", end_time) or "Not scheduled"),
        "Current day," .. tostring(event.state.get_day_index()) .. " / 3",
        "Day remaining seconds," .. tostring(event.state.get_day_remaining()),
        "Event remaining seconds," .. tostring(event.state.get_remaining())
    }

    core.show_formspec(name, ADMIN_STATUS_FORM,
        admin_form("CHRISTMAS RACE - STATISTICS", "text;text", rows))
    return true
end

local function show_admin_players(name)
    local player = core.get_player_by_name(name)
    if not player then
        return false
    end

    local players = event.registration.get_players()
    local cells = {"#", "Player", "Status", "Progress", "Online"}
    for index, data in ipairs(players) do
        cells[#cells + 1] = tostring(index)
        cells[#cells + 1] = core.formspec_escape(data.name or "Unknown")
        cells[#cells + 1] = core.formspec_escape(tostring(data.status or "Registered"))
        cells[#cells + 1] = tostring(data.progress or 0)
        cells[#cells + 1] = core.get_player_by_name(data.name or "") and "Yes" or "No"
    end

    core.show_formspec(name, ADMIN_PLAYERS_FORM, admin_form(
        "PARTICIPANTS (" .. tostring(#players) .. ")",
        "text,width=4;text,width=16;text,width=12;text,width=8;text", cells))
    return true
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname == ADMIN_STATUS_FORM or formname == ADMIN_PLAYERS_FORM then
        return true
    end
    return false
end)

core.register_chatcommand("jcr_status", {
    description = "Open Christmas Race statistics.",
    privs = {server = true},
    func = function(name)
        if not show_admin_status(name) then
            return false, "This command must be used by an online player."
        end
        return true
    end
})

--------------------------------------------------
-- PLAYERS
--------------------------------------------------

core.register_chatcommand("jcr_players", {
    description = "Open the Christmas Race participant table.",
    privs = {server = true},
    func = function(name)
        if not show_admin_players(name) then
            return false, "This command must be used by an online player."
        end
        return true
    end
})

--------------------------------------------------
-- RESET
--------------------------------------------------

core.register_chatcommand("jcr_reset", {
    description = "Reset Christmas Race event state.",
    privs = {server = true},

    func = function(name)
        execute_action(name, function()
            return event.state.reset()
        end)
        return true
    end
})

core.log("action",
    "[Christmas Race] Administration commands loaded.")
