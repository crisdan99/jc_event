-- JC New Year 2027: graphic welcome (question screen and information screen).
-- Replace jcny_welcome_register.png / jcny_welcome_info.png with the final art (16:10).
local event = jc_event.events["new_year_2027"]
local reg = event.registration

local ASK = "jc_new_year:register"
local INFO = "jc_new_year:info"

local DELAY = tonumber(core.settings:get("jc_new_year.welcome_delay")) or 45

local function text(y, h, size, content)
    return "hypertext[1,"  .. y .. ";14," .. h .. ";t" .. math.floor(y * 100)
        .. ";" .. core.formspec_escape("<global halign=center valign=middle color=#1B1B3A size="
        .. size .. ">" .. content) .. "]"
end

local function screen(background)
    return "formspec_version[4]size[16,10]no_prepend[]bgcolor[#00000000;false]"
        .. "background[0,0;16,10;" .. background .. "]"
        .. "style_type[image_button;textcolor=#FFFFFF;font=bold;border=false]"
end

local function button(x, y, w, name, image, label)
    return "image_button[" .. x .. "," .. y .. ";" .. w .. ",1.2;" .. image .. ";"
        .. name .. ";" .. label .. "]"
end

function event.show_register(name)
    core.show_formspec(name, ASK, screen("jcny_welcome_register.png")
        .. text(1.0, 1.2, 34, "<b>JC NEW YEAR 2027</b>")
        .. text(3.4, 2.4, 24, "Do you want to register for the\nJC New Year 2027 event?")
        .. button(3.0, 7.4, 4, "yes", "jcny_btn_yes.png", "YES")
        .. button(9.0, 7.4, 4, "no", "jcny_btn_no.png", "NO"))
end

function event.show_info(name)
    core.show_formspec(name, INFO, screen("jcny_welcome_info.png")
        .. text(0.7, 1.2, 30, "<b>Welcome, " .. name:gsub("[<\\]", "") .. "!</b>")
        .. text(2.0, 0.8, 19, "You are now officially part of JC New Year 2027.")
        .. text(3.0, 4.9, 16, "Let us celebrate the arrival of 2027 on Just-Craft.\n\n"
            .. "Launch fireworks and build the giant 2027.\n"
            .. "Step on the memorials to receive their effects.\n"
            .. "Toast with the cup and decorate with the New Year collection.\n\n"
            .. "Commands: /jcny_dashboard and /jcny_help")
        .. button(6.0, 8.2, 4, "close", "jcny_btn_yes.png", "LET'S CELEBRATE!"))
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname == INFO then
        if fields.close then core.close_formspec(player:get_player_name(), INFO) end
        return true
    end
    if formname ~= ASK then return false end
    local name = player:get_player_name()
    if reg.get_consent(name) then return true end -- already answered
    if fields.yes then
        local ok, message = reg.accept(name)
        core.chat_send_player(name, "[JC New Year] " .. message)
        if ok then event.show_info(name) end
    elseif fields.no then
        local ok, message = reg.reject(name)
        core.chat_send_player(name, "[JC New Year] " .. message)
        if ok then core.close_formspec(name, ASK) end
    end
    -- Closing with ESC decides nothing: ask again only on the next login.
    return true
end)

-- Do not cover the Christmas question while it is still unanswered.
local function christmas_pending(name)
    local other = jc_event.events["christmas_race"]
    return other and other.initialized and other.registration.open
        and other.state.get() ~= "finished"
        and other.registration.get_consent(name) == nil
end

local tokens = {}

local function schedule(name, token, delay, tries)
    core.after(delay, function()
        if tokens[name] ~= token or reg.get_consent(name) or not reg.open
                or event.state.get() == "finished"
                or not core.get_player_by_name(name) then
            return
        end
        if christmas_pending(name) and tries > 0 then
            return schedule(name, token, 15, tries - 1)
        end
        event.show_register(name)
    end)
end

core.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    tokens[name] = {}
    schedule(name, tokens[name], DELAY, 20)
end)

core.register_on_leaveplayer(function(player)
    tokens[player:get_player_name()] = nil
end)
