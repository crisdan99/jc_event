-- JC New Year 2027: registration and persistent consent.
-- Files: participants.dat, registration_consent.dat and players/<name>.dat
local event = jc_event.events["new_year_2027"]
local storage = event.storage

event.registration = {}
local reg = event.registration

local players = storage.load("participants", {})
local consent = storage.load("registration_consent", {})

-- Migration from the previous version (single registration.dat).
local old, found = storage.load("registration", nil)
if found then
    for name, value in pairs(old.consent or {}) do consent[name] = consent[name] or value end
    for name, value in pairs(old.players or {}) do
        players[name] = players[name] or value
        storage.save_player(name, players[name])
    end
    if storage.save("participants", players) and storage.save("registration_consent", consent) then
        os.remove(core.get_worldpath() .. "/jc_event/new_year_2027/storage/registration.dat")
    end
end

local function save()
    return storage.save("participants", players) and storage.save("registration_consent", consent)
end

reg.open = true -- managed by event_state.lua

function reg.get_consent(name) return consent[name] end
function reg.is_registered(name) return players[name] ~= nil end

function reg.count()
    local n = 0
    for _ in pairs(players) do n = n + 1 end
    return n
end

function reg.accept(name)
    if type(name) ~= "string" or name == "" then return false, "Invalid name." end
    if players[name] then return false, "You are already registered." end
    if not reg.open then return false, "Registration is closed." end
    local previous = consent[name]
    consent[name] = "accepted"
    players[name] = {name = name, registered_at = os.time(), status = "registered",
        progress = 0}
    if not (storage.save_player(name, players[name]) and save()) then
        consent[name], players[name] = previous, nil
        storage.delete_player(name)
        return false, "Could not save the registration."
    end
    return true, "Registration completed!"
end

function reg.reject(name)
    if players[name] then return false, "You are already registered." end
    local previous = consent[name]
    consent[name] = "rejected"
    if not save() then
        consent[name] = previous
        return false, "Could not save your choice."
    end
    return true, "You did not register. We will not ask again."
end

function reg.reset(name)
    consent[name], players[name] = nil, nil
    storage.delete_player(name)
    return save()
end
