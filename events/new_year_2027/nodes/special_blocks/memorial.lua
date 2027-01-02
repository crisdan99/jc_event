-- JC New Year 2027: memorial blocks. Step on one to activate it.
local event = jc_event.events["new_year_2027"]

local REARM_DELAY = 5

-- Independent configuration for each memorial.
local MEMORIALS = {
    ["jc_event:jc_new_year"] = {
        description = "Memorial JC New Year",
        texture = "jcny_memorial.png",
        duration = 8, physics = "jump", multiplier = 1.4, heal = true,
        message = "Memorial JC New Year: health restored and party jump for 8 seconds.",
    },
    ["jc_event:jc_new_year_2027"] = {
        description = "Memorial JC New Year 2027",
        texture = "jcny_memorial_2027.png",
        duration = 10, physics = "speed", multiplier = 1.5, fireworks = 3,
        message = "Memorial 2027: fireworks and speed for 10 seconds!",
    },
}

for name, cfg in pairs(MEMORIALS) do
    core.register_node(name, {
        description = cfg.description,
        tiles = {cfg.texture},
        paramtype = "light", light_source = 10,
        is_ground_content = false,
        groups = {cracky = 2, oddly_breakable_by_hand = 2},
    })
end

local used = {}
local boosts = {} -- player name -> physics key -> {original, token}

local function boost(player, cfg)
    local name = player:get_player_name()
    boosts[name] = boosts[name] or {}
    local state = boosts[name][cfg.physics]
        or {original = player:get_physics_override()[cfg.physics] or 1, token = 0}
    boosts[name][cfg.physics] = state
    state.token = state.token + 1
    local token = state.token
    player:set_physics_override({[cfg.physics] = state.original * cfg.multiplier})
    core.after(cfg.duration, function()
        local current = core.get_player_by_name(name)
        if current and boosts[name] and boosts[name][cfg.physics] == state
                and state.token == token then
            current:set_physics_override({[cfg.physics] = state.original})
            boosts[name][cfg.physics] = nil
        end
    end)
end

local function activate(player, cfg)
    local name = player:get_player_name()
    local pos = player:get_pos()
    if cfg.heal then player:set_hp(player:get_properties().hp_max or 20) end
    boost(player, cfg)
    for _ = 1, cfg.fireworks or 0 do
        event.effects.launch_rocket({x = pos.x + math.random(-2, 2), y = pos.y + 2,
            z = pos.z + math.random(-2, 2)})
    end
    event.effects.spray({x = pos.x, y = pos.y + 1, z = pos.z}, 40)
    core.chat_send_player(name, "[JC New Year] " .. cfg.message)
end

local elapsed = 0
core.register_globalstep(function(step)
    elapsed = elapsed + step
    if elapsed < 0.25 then return end
    local dtime = elapsed
    elapsed = 0
    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local pos = player:get_pos()
        local box = player:get_properties().collisionbox
        local block = core.get_node({x = math.floor(pos.x + 0.5),
            y = math.floor(pos.y + box[2] - 0.05 + 0.5), z = math.floor(pos.z + 0.5)}).name
        local seen = used[name] or {}
        used[name] = seen
        for other, away in pairs(seen) do
            if other ~= block then
                away = away + dtime
                seen[other] = away < REARM_DELAY and away or nil
            end
        end
        if MEMORIALS[block] then
            if not seen[block] then activate(player, MEMORIALS[block]) end
            seen[block] = 0
        end
    end
end)

core.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    used[name], boosts[name] = nil, nil
end)
