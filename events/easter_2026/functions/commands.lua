-- Easter: commands and join message.
local event = jc_event.events["easter_2026"]
local state = event.state

core.register_chatcommand("active_easter", {
    params = "<on|off>",
    description = "Activate or deactivate Easter event",
    privs = {server = true},
    func = function(_, param)
        if param ~= "on" and param ~= "off" then
            return false, "Use: /active_easter on or /active_easter off"
        end
        state.active = param == "on"
        if not event.save() then return false, "Could not save the change." end
        return true, "Easter Event " .. (state.active and "Activated" or "Deactivated")
    end,
})

core.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    if not state.active or state.claimed[name] then return end
    core.after(2, function()
        core.chat_send_player(name, "Hello " .. name ..
            "! Welcome back to Just-Craft, Happy Easter! Claim your gift with /easter")
    end)
end)

core.register_chatcommand("easter", {
    description = "Claim Easter gift",
    func = function(name)
        if not state.active then return false, "Easter Event is not active" end
        if state.claimed[name] then
            return false, "You have already claimed your Easter basket!"
        end
        local player = core.get_player_by_name(name)
        if not player then return false, "Player not found" end
        state.claimed[name] = true
        if not event.save() then
            state.claimed[name] = nil
            return false, "Could not save your claim, try again."
        end
        event.give(player, event.prefix .. "easter_basket")
        return true, "You received your Easter basket!"
    end,
})
