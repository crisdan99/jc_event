-- JC New Year 2027: mission system with persistent progress. Missions pending.
local event = jc_event.events["new_year_2027"]

event.missions = {registered = {}}
local progress = event.storage.load("missions", {})

-- mission = {title = "...", goal = 5, reward = "reward_id"}
function event.missions.register(id, mission)
    event.missions.registered[id] = mission
end

function event.missions.get_progress(name, id)
    return progress[name] and progress[name][id] or 0
end

function event.missions.advance(name, id, amount)
    local mission = event.missions.registered[id]
    if not mission or not event.registration.is_registered(name) then return false end
    local before = event.missions.get_progress(name, id)
    if before >= mission.goal then return false end
    progress[name] = progress[name] or {}
    progress[name][id] = math.min(mission.goal, before + (amount or 1))
    if not event.storage.save("missions", progress) then
        progress[name][id] = before
        return false
    end
    if progress[name][id] >= mission.goal and mission.reward then
        local player = core.get_player_by_name(name)
        if player then event.rewards.give(player, mission.reward) end
    end
    return true
end
