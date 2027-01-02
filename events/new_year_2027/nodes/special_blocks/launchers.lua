-- JC New Year 2027: firework launcher and confetti cannon.
-- Right click to configure. A node timer runs only while it is on or scheduled.
local event = jc_event.events["new_year_2027"]
local fx, config = event.effects, event.config
local FORM = "jc_new_year:launcher"
local SHAPES = {"Random", "Just-Craft", "2027", "Just-Craft and 2027"}
local sessions = {}

local function allowed(pos, name)
    return not core.is_protected(pos, name)
        or core.check_player_privs(name, {server = true})
end

local function day_seconds()
    local h, m, s = config.get_time()
    return h * 3600 + m * 60 + s
end

-- "00:00, 12:00" -> list of seconds of the day, or nil if invalid.
local function parse_times(text)
    local list = {}
    for part in tostring(text):gmatch("[^,; ]+") do
        local h, m, s = part:match("^(%d%d?):(%d%d):?(%d*)$")
        h, m, s = tonumber(h), tonumber(m), tonumber(s) or 0
        if not h or h > 23 or m > 59 or s > 59 then return nil end
        list[#list + 1] = h * 3600 + m * 60 + s
    end
    return list
end

local function update(pos)
    local meta = core.get_meta(pos)
    local timer = core.get_node_timer(pos)
    local busy = meta:get_int("on") == 1 or os.time() < meta:get_int("until")
    if busy or meta:get_string("times") ~= "" then
        if not timer:is_started() then timer:start(1) end
    else
        timer:stop()
    end
    meta:set_string("infotext", busy and "On" or (meta:get_string("times") ~= ""
        and ("Scheduled: " .. meta:get_string("times")) or "Off (right click)"))
end

local function fire(pos, meta, kind, tick)
    local top = {x = pos.x, y = pos.y + 1, z = pos.z}
    if kind == "confetti" then
        if tick % 2 == 0 then
            fx.spray(top, 60)
            fx.sound("jcny_confetti", top, 0.6, 24)
        end
        return
    end
    local shape = math.max(1, meta:get_int("shape"))
    if shape == 1 then
        if tick % 2 == 0 then fx.launch_rocket(top) end
    elseif tick % 7 == 0 then
        local word = shape == 2 and "justcraft" or shape == 3 and "2027"
            or (tick % 14 == 0 and "justcraft" or "2027")
        local dir = core.facedir_to_dir(core.get_node(pos).param2 % 4)
        fx.launch_rocket(top, word, core.dir_to_yaw(dir))
    end
end

local function on_timer(pos, kind)
    local meta = core.get_meta(pos)
    local now, last = day_seconds(), meta:get_int("last")
    local passed = (now - last) % 86400
    if passed > 0 and passed <= 10 then
        for _, t in ipairs(parse_times(meta:get_string("times")) or {}) do
            local since = (now - t) % 86400
            if since < passed then meta:set_int("until", os.time() + meta:get_int("duration")) end
        end
    end
    meta:set_int("last", now)
    if meta:get_int("on") == 1 or os.time() < meta:get_int("until") then
        local tick = meta:get_int("tick")
        fire(pos, meta, kind, tick)
        meta:set_int("tick", (tick + 1) % 840)
    end
    update(pos)
    return core.get_node_timer(pos):is_started()
end

local function show_form(player, pos)
    local name = player:get_player_name()
    local meta = core.get_meta(pos)
    sessions[name] = vector.new(pos)
    local fireworks = core.get_node(pos).name == "jc_event:jc_new_year_firework_launcher"
    local duration = meta:get_int("duration")
    local fs = "formspec_version[4]size[10,6.6]no_prepend[]bgcolor[#00000000;false]"
        .. "background[0,0;10,6.6;jcny_form_launcher.png]style_type[label;textcolor=#1B1B3A]"
        .. "style_type[image_button;textcolor=#FFFFFF;font=bold;border=false]"
        .. "label[0.9,0.8;" .. (fireworks and "FIREWORK LAUNCHER" or "CONFETTI CANNON") .. "]"
        .. "label[0.9,1.7;Schedule (HH:MM, comma separated)]field[0.9,1.95;8.2,0.7;times;;"
        .. core.formspec_escape(meta:get_string("times")) .. "]"
        .. "label[0.9,3.05;Server time: " .. config.clock_text() .. "]"
        .. "label[0.9,3.75;Duration (s)]field[3,3.4;1.8,0.7;duration;;" .. (duration > 0 and duration or 60) .. "]"
    if fireworks then
        fs = fs .. "dropdown[5.2,3.4;3.9,0.7;shape;" .. table.concat(SHAPES, ",") .. ";"
            .. math.max(1, meta:get_int("shape")) .. ";true]"
    end
    fs = fs .. "image_button[0.9,4.9;2.6,0.9;jcny_btn.png;save;SAVE]"
        .. "image_button[3.7,4.9;2.6,0.9;jcny_btn_yes.png;start;TURN ON]"
        .. "image_button[6.5,4.9;2.6,0.9;jcny_btn_no.png;stop;TURN OFF]"
        .. "field_close_on_enter[times;false]field_close_on_enter[duration;false]"
    core.show_formspec(name, FORM, fs)
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= FORM then return false end
    local name = player:get_player_name()
    local pos = sessions[name]
    if not pos or not (fields.save or fields.start or fields.stop or fields.key_enter) then return true end
    local node = core.get_node(pos).name
    if node ~= "jc_event:jc_new_year_firework_launcher" and node ~= "jc_event:jc_new_year_confetti_cannon" then
        return true
    end
    if not allowed(pos, name) or vector.distance(player:get_pos(), pos) > 20 then return true end
    local times = fields.times or ""
    if not parse_times(times) then
        core.chat_send_player(name, "[JC New Year] Invalid time. Example: 00:00, 12:00")
        return true
    end
    local meta = core.get_meta(pos)
    meta:set_string("times", times)
    meta:set_int("duration", math.max(1, math.min(600, tonumber(fields.duration) or 60)))
    meta:set_int("shape", tonumber(fields.shape) or 1)
    meta:set_int("last", day_seconds())
    if fields.start then meta:set_int("on", 1) end
    if fields.stop then
        meta:set_int("on", 0)
        meta:set_int("until", 0)
    end
    update(pos)
    core.chat_send_player(name, "[JC New Year] Saved.")
    return true
end)

local function register(name, description, short, kind, recipe)
    core.register_node(name, {
        description = description,
        drawtype = "mesh", mesh = "jcny_" .. short .. ".obj", tiles = {"jcny_" .. short .. ".png"},
        paramtype = "light", paramtype2 = "facedir", sunlight_propagates = true,
        walkable = false, is_ground_content = false, use_texture_alpha = "clip",
        selection_box = {type = "fixed", fixed = {-0.45, -0.5, -0.45, 0.45, 0.55, 0.45}},
        groups = {choppy = 2, oddly_breakable_by_hand = 2},
        on_construct = function(pos)
            core.get_meta(pos):set_int("duration", 60)
            update(pos)
        end,
        on_rightclick = function(pos, _, clicker)
            if allowed(pos, clicker:get_player_name()) then show_form(clicker, pos) end
        end,
        on_timer = function(pos) return on_timer(pos, kind) end,
    })
    core.register_craft({output = name, recipe = recipe})
end

register("jc_event:jc_new_year_firework_launcher", "Firework Launcher", "firework_launcher", "fireworks", {
    {"default:paper", "default:coal_lump", "default:paper"},
    {"default:steel_ingot", "default:torch", "default:steel_ingot"},
    {"group:wood", "group:wood", "group:wood"}})

register("jc_event:jc_new_year_confetti_cannon", "Confetti Cannon", "confetti_cannon", "confetti", {
    {"default:paper", "default:paper", "default:paper"},
    {"default:steel_ingot", "dye:red", "default:steel_ingot"},
    {"", "default:steel_ingot", ""}})

-- Blocks placed with the previous version keep working.
for _, short in ipairs({"digit_0", "digit_2_first", "digit_2_second", "digit_7", "giant_star",
        "string_lights", "bunting", "banner", "party_lantern", "star_lamp",
        "firework_launcher", "confetti_cannon"}) do
    core.register_alias("jc_event:jc_new_year_" .. short .. "_on", "jc_event:jc_new_year_" .. short)
    core.register_alias("jc_event:jc_new_year_" .. short .. "_fx", "jc_event:jc_new_year_" .. short)
end
