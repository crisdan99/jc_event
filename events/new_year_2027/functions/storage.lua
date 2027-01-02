-- JC New Year 2027: persistent file storage, same layout as Christmas Race
-- (one .dat file per key and one file per player), in the world directory.
local event = jc_event.events["new_year_2027"]

local ROOT = core.get_worldpath() .. "/jc_event/new_year_2027/storage"
local PLAYER_DIR = ROOT .. "/players"
assert(core.mkdir(ROOT) and core.mkdir(PLAYER_DIR), "could not create storage directories")

event.storage = {}

local function path_for(key)
    if type(key) ~= "string" or not key:match("^[%w_-]+$") then return nil end
    return ROOT .. "/" .. key .. ".dat"
end

local function player_path(name)
    if type(name) ~= "string" or name == "" then return nil end
    return PLAYER_DIR .. "/" .. name:gsub(".", function(c)
        return string.format("%02x", c:byte())
    end) .. ".dat"
end

local function write(path, data)
    if not path then return false, "Invalid storage key." end
    if not core.safe_file_write(path, core.serialize(data)) then
        return false, "File write failed."
    end
    return true
end

local function read(path, default_value)
    local file = path and io.open(path, "rb")
    if not file then return default_value, false end
    local content = file:read("*a")
    file:close()
    local data = core.deserialize(content, true)
    if data == nil then
        core.log("error", "[JC New Year] Invalid data file: " .. path)
        core.safe_file_write(path .. ".corrupt", content)
        return default_value, false
    end
    return data, true
end

function event.storage.save(key, data) return write(path_for(key), data) end
function event.storage.load(key, default_value) return read(path_for(key), default_value) end
function event.storage.save_player(name, data) return write(player_path(name), data) end
function event.storage.load_player(name) return read(player_path(name), nil) end
function event.storage.delete_player(name)
    local path = player_path(name)
    if path then os.remove(path) end
    return true
end
