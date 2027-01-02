-- Easter: active flag and claimed baskets.
local event = jc_event.events["easter_2026"]

local ROOT = core.get_worldpath() .. "/jc_event/easter_2026/storage"
local FILE = ROOT .. "/state.dat"
local PREVIOUS_FILE = core.get_worldpath() .. "/jc_event/easter/storage/state.dat"
local OLD_FILE = core.get_worldpath() .. "/festivities.mt"
assert(core.mkdir(ROOT), "could not create storage directory")

local function read(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local content = file:read("*a")
    file:close()
    local data = core.deserialize(content, true)
    if type(data) ~= "table" then
        core.log("error", "[JC Easter] Invalid data file: " .. path)
        core.safe_file_write(path .. ".corrupt", content)
        return nil
    end
    return data
end

-- Older files are only read while there is no new one.
local data = read(FILE) or read(PREVIOUS_FILE) or read(OLD_FILE) or {}

event.state = {
    active = data.easter_active or false,
    claimed = data.easter_claimed or {},
}

function event.save()
    return core.safe_file_write(FILE, core.serialize({
        easter_active = event.state.active,
        easter_claimed = event.state.claimed,
    }))
end

-- Adds an item, dropping it at the player's feet if the inventory is full.
function event.give(player, item)
    local left = player:get_inventory():add_item("main", ItemStack(item))
    if not left:is_empty() then core.add_item(player:get_pos(), left) end
end
