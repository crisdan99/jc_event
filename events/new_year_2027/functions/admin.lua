-- JC New Year 2027: player and admin commands.
local event = jc_event.events["new_year_2027"]
local reg = event.registration

core.register_chatcommand("jcny_register", {
    description = "Register for JC New Year 2027.",
    func = function(name)
        if reg.is_registered(name) then return false, "You are already registered." end
        local ok, message = reg.accept(name)
        if ok then event.show_info(name) end
        return ok, message
    end,
})

core.register_chatcommand("jcny_info", {
    description = "JC New Year 2027 information.",
    func = function(name)
        if reg.is_registered(name) then
            event.show_info(name)
        elseif reg.get_consent(name) == "rejected" then
            return true, "If you changed your mind use /jcny_register."
        else
            event.show_register(name)
        end
        return true
    end,
})

core.register_chatcommand("jcny_time", {
    description = "Countdown to 2027.",
    func = function()
        local h, m, s = event.config.get_time()
        return true, string.format("%02d:%02d:%02d (UTC%+g). %s", h, m, s,
            event.config.get_offset(), event.config.countdown_text())
    end,
})

core.register_chatcommand("jcny_target", {
    params = "<YYYY-MM-DD HH:MM:SS>",
    description = "Change the countdown target.",
    privs = {server = true},
    func = function(_, param)
        local ok, message = event.config.set_target(param)
        return ok, ok and "Target date saved." or message
    end,
})

core.register_chatcommand("jcny_timezone", {
    params = "<hours from UTC | local>",
    description = "Change the time zone.",
    privs = {server = true},
    func = function(_, param)
        local ok, message = event.config.set_offset(param)
        return ok, ok and "Time zone saved." or message
    end,
})

core.register_chatcommand("jcny_reset", {
    params = "<player>",
    description = "Reset a player's registration choice.",
    privs = {server = true},
    func = function(_, param)
        if param == "" then return false, "Give a player name." end
        return reg.reset(param), "Choice reset: " .. param
    end,
})

core.register_chatcommand("jcny_players", {
    description = "Number of registered players.",
    privs = {server = true},
    func = function() return true, "Registered: " .. reg.count() end,
})

core.register_chatcommand("jcny_end", {
    params = "<YYYY-MM-DD HH:MM:SS>",
    description = "Change when the event ends.",
    privs = {server = true},
    func = function(_, param)
        local ok, message = event.config.set_end(param)
        return ok, ok and "End date saved." or message
    end,
})
