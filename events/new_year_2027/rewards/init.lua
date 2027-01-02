-- JC New Year 2027: reward system. Rewards are delivered once per player.
local event = jc_event.events["new_year_2027"]

event.rewards = {registered = {}}
local claimed = event.storage.load("rewards", {})

-- event.rewards.register("id", {"modname:item 2", ...})
function event.rewards.register(id, items)
    event.rewards.registered[id] = items
end

function event.rewards.give(player, id)
    local items = event.rewards.registered[id]
    local name = player:get_player_name()
    if not items or (claimed[name] and claimed[name][id]) then return false end
    for _, item in ipairs(items) do
        if not core.registered_items[ItemStack(item):get_name()] then return false end
    end
    claimed[name] = claimed[name] or {}
    claimed[name][id] = os.time()
    if not event.storage.save("rewards", claimed) then
        claimed[name][id] = nil
        return false
    end
    for _, item in ipairs(items) do
        local left = player:get_inventory():add_item("main", ItemStack(item))
        if not left:is_empty() then core.add_item(player:get_pos(), left) end
    end
    return true
end
