-- JC New Year 2027: event start, end and state, saved in event_state.dat.
-- States: pending, registration, ready, running, paused, finished (like Christmas Race).
local event = jc_event.events["new_year_2027"]
local reg, config = event.registration, event.config

local state = event.storage.load("event_state", nil)
if not state then
    -- A new installation starts running, so tonight works without commands.
    state = {current = "running", registration_open = true, start_time = os.time(),
        finished_at = 0}
end
event.state = {}
reg.open = state.registration_open == true

local function save()
    state.registration_open = reg.open
    return event.storage.save("event_state", state)
end

local function announce(text) core.chat_send_all("[JC New Year] " .. text) end

function event.state.get() return state.current end
function event.state.get_start_time() return state.start_time end
function event.state.get_end_time() return config.get_end() end
function event.state.is_active()
    return state.current == "running" or state.current == "paused"
end

local function change(new, open, text)
    state.current, reg.open = new, open
    if not save() then return false, "Could not save the state." end
    return true, text
end

function event.state.open_registration()
    if state.current == "finished" then return false, "The event has ended. Use /jcny_start." end
    return change(state.current == "pending" and "registration" or state.current, true,
        "Registration opened.")
end

function event.state.close_registration()
    return change(state.current == "registration" and "ready" or state.current, false,
        "Registration closed.")
end

function event.state.start()
    if state.current == "running" then return false, "The event is already running." end
    if os.time() >= config.get_end() then
        return false, "The end date has passed. Change it with /jcny_end."
    end
    state.start_time, state.finished_at = os.time(), 0
    local ok, message = change("running", true, "Event started.")
    if ok then announce("The event has started!") end
    return ok, message
end

function event.state.pause()
    if state.current ~= "running" then return false, "The event is not running." end
    return change("paused", reg.open, "Event paused.")
end

function event.state.resume()
    if state.current ~= "paused" then return false, "The event is not paused." end
    return change("running", reg.open, "Event resumed.")
end

function event.state.finish()
    if state.current == "finished" then return false, "The event has already ended." end
    state.finished_at = os.time()
    local ok, message = change("finished", false, "Event finished.")
    if ok then announce("The event is over. Thanks for joining!") end
    return ok, message
end

local timer = 0
core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < 1 then return end
    timer = 0
    if state.current ~= "finished" and os.time() >= config.get_end() then event.state.finish() end
end)

save()

local function command(name, description, action)
    core.register_chatcommand("jcny_" .. name, {
        description = description, privs = {server = true},
        func = function() return action() end,
    })
end
command("start", "Start JC New Year.", event.state.start)
command("open", "Open registration.", event.state.open_registration)
command("close", "Close registration.", event.state.close_registration)
command("pause", "Pause the event.", event.state.pause)
command("resume", "Resume the event.", event.state.resume)
command("finish", "Finish the event.", event.state.finish)
command("status", "Event status.", function()
    return true, ("State: %s. Registration: %s. Players: %d. Ends: %s. Server time: %s"):format(
        state.current, reg.open and "open" or "closed", reg.count(),
        config.get_end_text(), config.clock_text())
end)
