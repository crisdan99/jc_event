-- Easter: eggs, cards and the gift basket.
local event = jc_event.events["easter_2026"]
local P = event.prefix

local items = {
    {"just_craft_egg", "item Just-Craft Easter  Egg 2026", "just_craft_egg_2026"},
    {"just_craft_egg_2", "item Just-Craft first Easter Egg 2026", "just_craft_egg1_2026"},
    {"just_craft_easter_1", "item Just-Craft first Easter  2026", "sign1"},
    {"just_craft_easter_2", "item Just-Craft first Easter   2026", "sign2"},
    {"just_craft_easter_3", "item Just-Craft first Easter   2026", "sign3"},
}

for _, item in ipairs(items) do
    core.register_craftitem(P .. item[1], {
        description = item[2],
        inventory_image = "jce_easter_2026_" .. item[3] .. ".png",
        wield_scale = {x = 0.8, y = 0.8, z = 0.8},
        stack_max = 1,
    })
    event.alias(item[1])
end

core.register_craftitem(P .. "easter_basket", {
    description = "Easter Basket",
    inventory_image = "jce_easter_2026_easter_basket.png",
    stack_max = 1,
    on_use = function(itemstack, user)
        if not user or not user:is_player() then return end
        for _, name in ipairs({"just_craft_egg", "just_craft_egg_2",
                "just_craft_easter_1", "just_craft_easter_2", "sign1", "sign2"}) do
            event.give(user, P .. name)
        end
        itemstack:take_item()
        return itemstack
    end,
})
event.alias("easter_basket")
