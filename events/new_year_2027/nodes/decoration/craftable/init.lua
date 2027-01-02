-- JC New Year 2027: craftable decorations (static nodes, no timers).
local function box(x1, y1, z1, x2, y2, z2) return {x1, y1, z1, x2, y2, z2} end

local function register(name, description, recipe, def)
    local short = name:match("jc_new_year_(.+)$")
    def.description = description
    def.tiles = def.tiles or {"jcny_" .. short .. ".png"}
    def.paramtype = "light"
    def.paramtype2 = def.paramtype2 or "facedir"
    def.sunlight_propagates = true
    def.is_ground_content = false
    def.use_texture_alpha = "clip"
    def.walkable = def.walkable == true
    def.groups = def.groups or {choppy = 2, oddly_breakable_by_hand = 2, deco = 1}
    if def.boxes then
        def.drawtype = "nodebox"
        def.node_box = {type = "fixed", fixed = def.boxes}
        def.boxes = nil
    end
    core.register_node(name, def)
    local count = recipe.count or 1
    recipe.count = nil
    core.register_craft({output = name .. " " .. count, recipe = recipe})
end

-- Flat decorations that hang on a wall, floor or ceiling.
local function flat(name, description, recipe, light)
    register(name, description, recipe, {
        drawtype = "signlike", paramtype2 = "wallmounted", light_source = light,
        selection_box = {type = "wallmounted"},
    })
end

flat("jc_event:jc_new_year_string_lights", "2027 String Lights", {count = 6,
    {"default:glass", "dye:yellow", "default:glass"}}, 11)

flat("jc_event:jc_new_year_bunting", "Party Bunting", {count = 6,
    {"group:stick", "group:stick", "group:stick"}, {"default:paper", "dye:blue", "default:paper"}})

flat("jc_event:jc_new_year_banner", "Happy 2027 Banner", {count = 2,
    {"default:paper", "default:paper", "default:paper"},
    {"default:paper", "dye:violet", "default:paper"}}, 5)

register("jc_event:jc_new_year_party_lantern", "Party Lantern", {count = 4,
    {"default:paper", "default:torch", "default:paper"}}, {
    light_source = 13,
    boxes = {box(-0.02, 0.2, -0.02, 0.02, 0.5, 0.02), box(-0.25, -0.3, -0.25, 0.25, 0.2, 0.25)},
})

register("jc_event:jc_new_year_confetti_carpet", "Confetti Carpet", {count = 8,
    {"default:paper", "default:paper"}, {"dye:pink", "dye:green"}}, {
    boxes = {box(-0.5, -0.5, -0.5, 0.5, -0.45, 0.5)},
})

register("jc_event:jc_new_year_midnight_candle", "Midnight Candle", {count = 4,
    {"farming:string"}, {"default:coal_lump"}}, {
    light_source = 10,
    boxes = {box(-0.1, -0.5, -0.1, 0.1, 0, 0.1), box(-0.03, 0.05, -0.03, 0.03, 0.2, 0.03)},
})

register("jc_event:jc_new_year_toast_table", "Toast Table", {
    {"default:paper", "default:glass", "default:paper"},
    {"group:wood", "group:wood", "group:wood"}, {"group:stick", "", "group:stick"}}, {
    drawtype = "mesh", mesh = "jcny_toast_table.obj", tiles = {"jcny_toast_table_model.png"},
    walkable = true,
    selection_box = {type = "fixed", fixed = box(-0.5, -0.5, -0.5, 0.5, 0.65, 0.5)},
    collision_box = {type = "fixed", fixed = box(-0.45, -0.5, -0.45, 0.45, 0.1, 0.45)},
})

register("jc_event:jc_new_year_gift_pile", "2027 Gift Pile", {
    {"default:paper", "dye:yellow", "default:paper"},
    {"default:paper", "default:paper", "default:paper"}}, {
    drawtype = "mesh", mesh = "jcny_gift_pile.obj", walkable = true,
})

register("jc_event:jc_new_year_star_lamp", "Star Lamp", {count = 2,
    {"", "default:gold_ingot", ""},
    {"default:gold_ingot", "default:torch", "default:gold_ingot"},
    {"", "default:gold_ingot", ""}}, {
    drawtype = "mesh", mesh = "jcny_star_lamp.obj", light_source = 13,
})

register("jc_event:jc_new_year_champagne_tower", "Champagne Tower", {
    {"", "default:glass", ""},
    {"default:glass", "default:glass", "default:glass"},
    {"default:glass", "default:gold_ingot", "default:glass"}}, {
    drawtype = "mesh", mesh = "jcny_champagne_tower.obj", light_source = 6,
    selection_box = {type = "fixed", fixed = box(-0.7, -0.5, -0.7, 0.7, 1.55, 0.7)},
})

register("jc_event:jc_new_year_giant_star", "Giant Star", {
    {"", "default:gold_ingot", ""},
    {"default:gold_ingot", "default:mese_crystal", "default:gold_ingot"},
    {"default:gold_ingot", "default:steel_ingot", "default:gold_ingot"}}, {
    drawtype = "mesh", mesh = "jcny_giant_star.obj", tiles = {"jcny_giant_star.png^[multiply:#FFD040"},
    light_source = 14,
    selection_box = {type = "fixed", fixed = box(-1.5, -0.5, -0.3, 1.5, 2.8, 0.3)},
})

register("jc_event:jc_new_year_hourglass", "Year Hourglass", {
    {"default:gold_ingot", "default:gold_ingot", "default:gold_ingot"},
    {"", "default:glass", ""},
    {"default:gold_ingot", "default:sand", "default:gold_ingot"}}, {
    drawtype = "mesh", mesh = "jcny_hourglass.obj", light_source = 6,
    selection_box = {type = "fixed", fixed = box(-0.8, -0.5, -0.8, 0.8, 2.5, 0.8)},
})
