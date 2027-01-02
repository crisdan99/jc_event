-- JC New Year 2027: inventory items.
local event = jc_event.events["new_year_2027"]
local fx = event.effects

local cooldowns, wishes = {}, {}

local function ready(user, key, seconds)
    local id = user:get_player_name() .. ":" .. key
    local now = core.get_gametime()
    if (cooldowns[id] or 0) > now then return false end
    cooldowns[id] = now + seconds
    return true
end

local function front(user, distance)
    local pos, dir = user:get_pos(), user:get_look_dir()
    return {x = pos.x + dir.x * distance, y = pos.y + 1.4 + dir.y * distance,
        z = pos.z + dir.z * distance}
end

local function say(user, text)
    core.chat_send_player(user:get_player_name(), "[JC New Year] " .. text)
end

local function item(name, description, def)
    local id = name:match("jc_new_year_(.+)$")
    def.description = description
    def.inventory_image = def.inventory_image or ("jcny_" .. id .. ".png")
    core.register_craftitem(name, def)
end

-- Exclusive cup: toast with everyone nearby. It is never consumed.
item("jc_event:jc_new_year_cup", "JC New Year 2027 Special Cup", {
    stack_max = 1,
    on_use = function(itemstack, user)
        if not user or not ready(user, "cup", 20) then return itemstack end
        local pos = user:get_pos()
        user:set_hp(user:get_hp() + 4)
        fx.spray(front(user, 0.8), 30)
        for _, other in ipairs(core.get_connected_players()) do
            if vector.distance(pos, other:get_pos()) <= 15 then
                core.chat_send_player(other:get_player_name(),
                    "[JC New Year] " .. user:get_player_name() .. " raises a glass: cheers to 2027!")
            end
        end
        return itemstack
    end,
})

item("jc_event:jc_new_year_firework_rocket", "Party Rocket", {
    stack_max = 99,
    on_use = function(itemstack, user)
        if user then
            fx.launch_rocket(front(user, 1.5))
            itemstack:take_item()
        end
        return itemstack
    end,
})

item("jc_event:jc_new_year_confetti_popper", "Confetti Popper", {
    stack_max = 99,
    on_use = function(itemstack, user)
        if user then
            fx.spray(front(user, 1.5), 90)
            itemstack:take_item()
        end
        return itemstack
    end,
})

item("jc_event:jc_new_year_sparkler", "Midnight Sparkler", {
    stack_max = 16,
    on_use = function(itemstack, user)
        if not user or not ready(user, "sparkler", 15) then return itemstack end
        local name = user:get_player_name()
        local function step(left)
            local player = core.get_player_by_name(name)
            if not player or left <= 0 then return end
            fx.spray(front(player, 1.0), 6)
            core.after(0.3, step, left - 1)
        end
        step(50)
        itemstack:take_item()
        return itemstack
    end,
})

-- Twelve lucky grapes: the twelfth restores all health.
item("jc_event:jc_new_year_lucky_grapes", "Lucky Grapes", {
    stack_max = 12,
    on_use = function(itemstack, user, pointed)
        if not user then return itemstack end
        local name = user:get_player_name()
        wishes[name] = (wishes[name] or 0) % 12 + 1
        say(user, "Grape " .. wishes[name] .. " of 12: make a wish.")
        if wishes[name] == 12 then
            user:set_hp(user:get_properties().hp_max or 20)
            fx.spray(front(user, 1), 60)
            say(user, "Twelve wishes for 2027!")
        end
        return core.do_item_eat(1, nil, itemstack, user, pointed)
    end,
})

item("jc_event:jc_new_year_sweet_bread", "New Year Sweet Bread", {stack_max = 32, on_use = core.item_eat(6)})

item("jc_event:jc_new_year_pocket_watch", "2027 Pocket Watch", {
    stack_max = 1,
    on_use = function(itemstack, user)
        if user then
            local h, m, s = event.config.get_time()
            say(user, string.format("Time %02d:%02d:%02d. %s", h, m, s,
                event.config.countdown_text()))
        end
        return itemstack
    end,
})

item("jc_event:jc_new_year_party_horn", "Party Horn", {
    stack_max = 1,
    on_use = function(itemstack, user)
        if user and ready(user, "horn", 3) then
            fx.spray(front(user, 1.2), 25)
            core.sound_play("jcny_party_horn",
                {pos = user:get_pos(), max_hear_distance = 24}, true)
        end
        return itemstack
    end,
})

local SURPRISES = {"jc_event:jc_new_year_firework_rocket", "jc_event:jc_new_year_confetti_popper", "jc_event:jc_new_year_sparkler", "jc_event:jc_new_year_lucky_grapes",
    "jc_event:jc_new_year_sweet_bread"}

item("jc_event:jc_new_year_surprise_box", "2027 Surprise Box", {
    stack_max = 16,
    on_use = function(itemstack, user)
        if not user then return itemstack end
        local prize = ItemStack(SURPRISES[math.random(#SURPRISES)] .. " 2")
        itemstack:take_item()
        local left = user:get_inventory():add_item("main", prize)
        if not left:is_empty() then core.add_item(user:get_pos(), left) end
        fx.spray(front(user, 1), 40)
        say(user, "The box had: " .. prize:get_definition().description .. " x2")
        return itemstack
    end,
})

-- Light sword, class C: the item is only the hilt, the blade is made of particles.
local SWORD = "jc_event:jc_new_year_light_sword"
core.register_tool(SWORD, {
    description = "Light Sword (Class C)",
    inventory_image = "jcny_light_sword.png",
    wield_image = "jcny_light_sword_hilt.png",
    stack_max = 1,
    light_source = 10,
    tool_capabilities = {
        full_punch_interval = 0.8,
        max_drop_level = 1,
        groupcaps = {snappy = {times = {[1] = 2.0, [2] = 1.0, [3] = 0.35}, uses = 30, maxlevel = 2}},
        damage_groups = {fleshy = 8},
    },
})

-- The blade is made of particle spawners attached to the player: they are sent
-- once when the sword is drawn, and follow the player without any lag.
local blades = {}

local function sheathe(name)
    for _, id in ipairs(blades[name] or {}) do core.delete_particlespawner(id) end
    blades[name] = nil
end

local function draw(player)
    local name = player:get_player_name()
    local ids = {}
    for i = 0, 29 do
        -- From the hand, up and slightly forward.
        local at = {x = 0.47 - i * 0.005, y = 1.13 + i * 0.024, z = 0.66 + i * 0.01}
        ids[#ids + 1] = core.add_particlespawner({
            amount = 20, time = 0, attached = player,
            minpos = at, maxpos = at,
            minexptime = 0.15, maxexptime = 0.15,
            minsize = i == 29 and 0.3 or 0.5, maxsize = i == 29 and 0.3 or 0.5,
            texture = "jcny_spark_blade.png", glow = 14,
        })
    end
    blades[name] = ids
end

local blade_timer = 0
core.register_globalstep(function(dtime)
    blade_timer = blade_timer + dtime
    if blade_timer < 0.3 then return end
    blade_timer = 0
    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local holding = player:get_wielded_item():get_name() == SWORD
        if holding and not blades[name] then draw(player)
        elseif not holding and blades[name] then sheathe(name) end
    end
end)

core.register_on_punchplayer(function(player, hitter)
    if hitter and hitter:is_player() and hitter:get_wielded_item():get_name() == SWORD then
        local pos = player:get_pos()
        fx.burst({x = pos.x, y = pos.y + 1, z = pos.z}, 30, 3)
    end
end)

core.register_on_leaveplayer(function(player)
    wishes[player:get_player_name()] = nil
    sheathe(player:get_player_name())
end)

-- Recipes
local function recipe(output, grid) core.register_craft({output = output, recipe = grid}) end

recipe("jc_event:jc_new_year_confetti_popper 4", {
    {"dye:red", "dye:yellow", "dye:blue"},
    {"", "default:paper", ""},
    {"", "default:paper", ""}})
recipe("jc_event:jc_new_year_firework_rocket 4", {
    {"", "default:paper", ""},
    {"default:paper", "default:coal_lump", "default:paper"},
    {"", "group:stick", ""}})
recipe("jc_event:jc_new_year_sparkler 4", {
    {"default:coal_lump"}, {"default:steel_ingot"}, {"group:stick"}})
recipe("jc_event:jc_new_year_cup", {
    {"default:gold_ingot", "", "default:gold_ingot"},
    {"", "default:gold_ingot", ""},
    {"", "default:gold_ingot", ""}})
recipe("jc_event:jc_new_year_sweet_bread 2", {
    {"farming:flour", "farming:flour", "farming:flour"}, {"", "default:apple", ""}})
recipe("jc_event:jc_new_year_light_sword", {
    {"default:diamond"}, {"default:mese_crystal"}, {"default:steel_ingot"}})
