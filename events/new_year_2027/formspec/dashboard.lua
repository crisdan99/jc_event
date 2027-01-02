-- JC New Year 2027: status screen and help, like the Christmas dashboard.
local event = jc_event.events["new_year_2027"]
local reg, state, config = event.registration, event.state, event.config

function event.show_dashboard(name)
    local function line(y, text)
        return "label[2," .. y .. ";" .. core.formspec_escape(text) .. "]"
    end
    core.show_formspec(name, "jc_new_year:dashboard",
        "formspec_version[4]size[16,10]no_prepend[]bgcolor[#00000000;false]"
        .. "background[0,0;16,10;jcny_welcome_info.png]style_type[label;textcolor=#1B1B3A]"
        .. "style_type[image_button;textcolor=#FFFFFF;font=bold;border=false]"
        .. line(1.4, "JC NEW YEAR 2027")
        .. line(2.6, "Player: " .. name)
        .. line(3.3, "Registered: " .. (reg.is_registered(name) and "yes" or "no"))
        .. line(4.0, "Event: " .. state.get())
        .. line(4.7, "Ends: " .. config.get_end_text())
        .. line(5.4, "Server time: " .. config.clock_text())
        .. line(6.1, config.countdown_text())
        .. line(6.8, "Registered players: " .. reg.count())
        .. "image_button_exit[6,8;4,1;jcny_btn.png;close;CLOSE]")
end

core.register_chatcommand("jcny_dashboard", {
    description = "JC New Year 2027 status.",
    func = function(name) event.show_dashboard(name) return true end,
})

core.register_chatcommand("jcny_help", {
    description = "JC New Year 2027 commands.",
    func = function(name)
        local text = "/jcny_dashboard, /jcny_register, /jcny_info, /jcny_time"
        if core.check_player_privs(name, {server = true}) then
            text = text .. ". Admin: /jcny_start, /jcny_finish, /jcny_pause, /jcny_resume, /jcny_open,"
                .. " /jcny_close, /jcny_status, /jcny_players, /jcny_reset, /jcny_target, /jcny_end, /jcny_timezone"
        end
        return true, text
    end,
})
