-- JC New Year 2027: creative decorations. The giant 2027, one node per number.
local NUMBERS = {
    {"jc_event:jc_new_year_digit_2_first", "Giant Number 2 (first)", "digit_2_first"},
    {"jc_event:jc_new_year_digit_0", "Giant Number 0", "digit_0"},
    {"jc_event:jc_new_year_digit_2_second", "Giant Number 2 (second)", "digit_2_second"},
    {"jc_event:jc_new_year_digit_7", "Giant Number 7", "digit_7"},
}
for _, number in ipairs(NUMBERS) do
    core.register_node(number[1], {
        description = number[2],
        drawtype = "mesh", mesh = "jcny_" .. number[3] .. ".obj",
        tiles = {"jcny_" .. number[3] .. ".png^[multiply:#FFD040"},
        paramtype = "light", paramtype2 = "facedir", light_source = 12,
        sunlight_propagates = true, walkable = false, is_ground_content = false,
        use_texture_alpha = "clip",
        selection_box = {type = "fixed", fixed = {-1.5, -0.5, -0.5, 1.5, 4.5, 0.5}},
        groups = {choppy = 2, oddly_breakable_by_hand = 2, deco = 1},
    })
end
