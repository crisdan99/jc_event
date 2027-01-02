-- Easter: giant egg, signs and posters.
local event = jc_event.events["easter_2026"]
local P = event.prefix

local egg_box = {type = "fixed", fixed = {-0.3, -0.5, -0.3, 0.3, 0.5, 0.3}}
core.register_node(P .. "just_craft_egg_node_mesh", {
    description = "Just-Craft Easter Egg giant  2026",
    tiles = {"jce_easter_2026_egg_model.png"},
    inventory_image = "jce_easter_2026_just_craft_egg1_2026.png",
    drawtype = "mesh",
    mesh = "jce_easter_2026_egg.obj",
    paramtype = "light",
    sunlight_propagates = true,
    groups = {cracky = 1},
    selection_box = egg_box,
    collision_box = egg_box,
})
event.alias("just_craft_egg_node_mesh")

for name, texture in pairs({sign1 = "sign1", sign2 = "sign2",
        sign3 = "sign3", sign4 = "easter_basket"}) do
    local image = "jce_easter_2026_" .. texture .. ".png"
    core.register_node(P .. name, {
        description = "Easter " .. name,
        drawtype = "signlike",
        tiles = {image},
        inventory_image = image,
        wield_image = image,
        paramtype = "light",
        paramtype2 = "wallmounted",
        sunlight_propagates = true,
        walkable = false,
        is_ground_content = false,
        selection_box = {type = "wallmounted"},
        groups = {cracky = 1, oddly_breakable_by_hand = 1},
    })
    event.alias(name)
end

local poster_box = {type = "fixed", fixed = {-2.25, -0.5, 0.44, 2.25, 2.5, 0.5}}
for name, texture in pairs({easterposter11 = "sign1", easterposter2 = "sign2", easterposter3 = "sign3"}) do
    local image = "jce_easter_2026_" .. texture .. ".png"
    core.register_node(P .. name, {
        description = "Easter " .. name:sub(7),
        tiles = {image},
        use_texture_alpha = "clip",
        inventory_image = image,
        drawtype = "mesh",
        mesh = "jce_easter_2026_poster.obj",
        paramtype = "light",
        paramtype2 = "facedir",
        sunlight_propagates = true,
        walkable = false,
        groups = {cracky = 2},
        selection_box = poster_box,
        after_place_node = function(pos, placer, _, pointed_thing)
            local dir = vector.subtract(pointed_thing.under, pointed_thing.above)
            -- Floor or ceiling: face the player instead.
            if (dir.x == 0 and dir.z == 0) and placer then
                dir = placer:get_look_dir()
                dir.y = 0
            end
            local node = core.get_node(pos)
            node.param2 = core.dir_to_facedir(dir)
            core.swap_node(pos, node)
        end,
    })
    event.alias(name)
end