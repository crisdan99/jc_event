-- JUST-CRAFT CHRISTMAS RACE 2026
-- Daily participant reward system.
local event = jc_event.events["christmas_race"]
if not event or not event.storage or not event.state then
    core.log("error", "[Christmas Race] Daily rewards dependencies missing.")
    return
end

event.rewards = event.rewards or {}
-- Two different items per event day, one of each.
local DAILY_REWARDS = {
    [1] = {
        {name = "Just-Craft Memorial Block", item = "jc_event:christmas_justcraft_memorial"},
        {name = "Candy Cane", item = "jc_event:candy_cane"},
    },
    [2] = {
        {name = "Gingerbread Cookie", item = "jc_event:gingerbread_cookie"},
        {name = "Roasted Reindeer", item = "jc_event:roasted_reindeer"},
    },
    [3] = {
        {name = "Santa Protection Block", item = "jc_event:christmas_santa_protection"},
        {name = "Santa's Greeting Card", item = "jc_event:santa_card"},
    },
}
local function todays_rewards()
    return DAILY_REWARDS[math.max(1, event.state.get_day_index())]
end
-- One claim per event day; the key changes every day at 20:00.
local function current_key()
    return tostring(event.state.get_deadline()) .. ":"
        .. tostring(event.state.get_day_index())
end
local function load_players()
    local data = event.storage.load("rewards_players", {})
    return type(data) == "table" and data or {}
end
local function save_players(data)
    return event.storage.save("rewards_players", data)
end
local function get_data(all, name)
    all[name] = all[name] or {daily_claimed = false}
    return all[name]
end
function event.rewards.is_active()
    return event.state.is_active() and event.state.get_remaining() > 0
end
function event.rewards.get_status(name)
    local all = load_players()
    local data = get_data(all, name)
    return {
        active = event.rewards.is_active(),
        daily_claimed = data.claimed_key == current_key(),
        items = todays_rewards(),
    }
end
local function give_items(player)
    local rewards = todays_rewards()
    -- Check both first, so a player never gets only half of a day.
    for _, reward in ipairs(rewards) do
        if not core.registered_items[reward.item] then
            core.log("error", "[Christmas Race] Missing daily reward item: " .. reward.item)
            return false
        end
    end
    local inventory = player:get_inventory()
    local names = {}
    for _, reward in ipairs(rewards) do
        local leftover = inventory:add_item("main", ItemStack(reward.item))
        if not leftover:is_empty() then core.add_item(player:get_pos(), leftover) end
        names[#names + 1] = "1 x " .. reward.name
    end
    return true, table.concat(names, " + ")
end
function event.rewards.claim_daily(player)
    if not player or not player:is_player() then return false, "Invalid player." end
    if not event.rewards.is_active() then return false, "Christmas Race is not active." end
    local name = player:get_player_name()
    if not event.registration.is_registered(name) then
        return false, "You must accept event registration to receive rewards."
    end
    local all = load_players()
    local data = get_data(all, name)
    local key = current_key()
    if data.claimed_key == key then return false, "You have already claimed today's reward." end
    local previous = data.claimed_key
    data.claimed_key = key
    local ok, message = save_players(all)
    if not ok then
        data.claimed_key = previous
        return false, "Daily reward could not be saved: " .. tostring(message)
    end
    local given, list = give_items(player)
    if not given then
        data.claimed_key = previous
        save_players(all)
        return false, "Daily reward item could not be delivered."
    end
    core.chat_send_player(name, "[Christmas Race] Daily reward received: " .. list)
    return true, "Daily reward claimed."
end

-- Keep the existing automatic daily delivery for registered participants.
core.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    core.after(3, function()
        local current = core.get_player_by_name(name)
        if current and event.rewards.is_active()
        and event.registration.is_registered(name) then
            local status = event.rewards.get_status(name)
            if not status.daily_claimed then event.rewards.claim_daily(current) end
        end
    end)
end)

core.log("action", "[Christmas Race] Daily reward system loaded.")
