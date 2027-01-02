
-- ============================================
-- JUST-CRAFT CHRISTMAS RACE 2026
-- MEMORIAL BLOCKS
-- ============================================


local SPEED_DURATION = 5
local PROTECTION_DURATION = 5
local SPEED_MULTIPLIER = 1.5
-- Seconds a player must stay off a block before it can activate again.
-- Jumping or standing still on it never repeats the notice.
local REARM_DELAY = 5

local active_players = {}
local protected_players = {}

-- ============================================
-- BLOCK REGISTRATION
-- ============================================

local function register_memorial_block(name, description, texture)
    core.register_node(name, {
        description = description,
        tiles = {texture},

        drawtype = "normal",
        paramtype = "light",

        groups = {
            cracky = 2,
            oddly_breakable_by_hand = 2,
        },

        is_ground_content = false,
        walkable = true,
        pointable = true,
        diggable = true,

        -- drop = "",
    })
end

-- ============================================
-- MEMORIAL BLOCK
-- ============================================

register_memorial_block(
    "jc_event:christmas_justcraft_memorial",
    "Just-Craft Memorial Block",
    "jce_justcraft_memorial.png"
)

-- ============================================
-- SANTA PROTECTION BLOCK
-- ============================================

register_memorial_block(
    "jc_event:christmas_santa_protection",
    "Santa Protection Block",
    "jce_santa_protection.png"
)

-- ============================================
-- PLAYER EFFECTS
-- ============================================

local function activate_memorial(player)
    local properties = player:get_properties()
    local max_hp = properties and properties.hp_max or 20

    -- Restore player health
    player:set_hp(max_hp)
    core.chat_send_player(player:get_player_name(),
        "[Christmas Race] Just-Craft Memorial: health fully restored and speed boost for "
        .. SPEED_DURATION .. " seconds!")

    -- Apply temporary movement speed
    local physics = player:get_physics_override()
    local original_speed = physics.speed or 1

    player:set_physics_override({
        speed = original_speed * SPEED_MULTIPLIER
    })

    core.after(SPEED_DURATION, function()
        if not player or not player:is_player() then
            return
        end

        player:set_physics_override({
            speed = original_speed
        })
    end)
end

local function activate_santa(player)
    local name = player:get_player_name()

    -- Enable temporary protection
    protected_players[name] =
        core.get_gametime() + PROTECTION_DURATION

    -- No sound, only a chat notice.
    core.chat_send_player(name,
        "[Christmas Race] Santa Protection: you are safe from player attacks for "
        .. PROTECTION_DURATION .. " seconds!")
end

-- ============================================
-- PLAYER PROTECTION
-- ============================================

core.register_on_punchplayer(function(
    player,
    hitter,
    time_from_last_punch,
    tool_capabilities,
    dir,
    damage
)
    if not player or not player:is_player() then
        return
    end

    if not hitter or not hitter:is_player() then
        return
    end

    local name = player:get_player_name()
    local expiration = protected_players[name]

    if expiration and core.get_gametime() < expiration then
        return true
    end

    return false
end)

-- ============================================
-- BLOCK DETECTION
-- ============================================

local function get_block_below(player)
    local pos = player:get_pos()

    if not pos then
        return nil
    end

    local properties = player:get_properties()
    local half_height = properties and
        properties.collisionbox and
        math.abs(properties.collisionbox[2]) or 1

    local check_pos = {
        x = math.floor(pos.x + 0.5),
        y = math.floor(pos.y - half_height - 0.05),
        z = math.floor(pos.z + 0.5),
    }

    return core.get_node(check_pos).name
end

core.register_globalstep(function(dtime)
    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local block = get_block_below(player)

        local memorial = "jc_event:christmas_justcraft_memorial"
        local santa = "jc_event:christmas_santa_protection"

        -- For each block already used: how long the player has been off it.
        local used = active_players[name] or {}
        active_players[name] = used

        for used_block, time_off in pairs(used) do
            if used_block ~= block then
                time_off = time_off + dtime
                used[used_block] = time_off < REARM_DELAY and time_off or nil
            end
        end

        if block == memorial or block == santa then
            if not used[block] then
                if block == memorial then
                    activate_memorial(player)
                else
                    activate_santa(player)
                end
            end
            used[block] = 0
        end
    end
end)

-- ============================================
-- CLEANUP
-- ============================================

core.register_on_leaveplayer(function(player)
    local name = player:get_player_name()

    active_players[name] = nil
    protected_players[name] = nil
end)

core.log(
    "action",
    "[JC Event] Memorial blocks registered: 2"
)
