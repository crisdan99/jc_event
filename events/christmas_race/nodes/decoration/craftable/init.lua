
--[[
    JUST-CRAFT EVENTS
    CHRISTMAS RACE 2026

    File: nodes/decoration/craftable/init.lua

    CRAFTABLE DECORATIONS

    Assets:
    models/
    textures/
]]

local event = jc_event.events["christmas_race"]

if not event then
    core.log("error", "[Christmas Race] Event not found.")
    return
end



--------------------------------------------------
-- GIFT AND STOCKING INTERACTIONS
--------------------------------------------------

local STOCKING_FORM = "christmas_race:stocking_deposit"
local stocking_sessions = {}

local function get_position_text(pos)
    return string.format("%d, %d, %d",
        math.floor(pos.x), math.floor(pos.y), math.floor(pos.z))
end

local function notify_stocking_owner(owner, pos)
    local location = get_position_text(pos)
    local owner_player = core.get_player_by_name(owner)

    if owner_player then
        core.chat_send_player(owner,
            "[Christmas Race] Someone left a gift in your Christmas Stocking.")
        return
    end

    local pending = event.storage.load("stocking_notifications", {})
    if type(pending) ~= "table" then
        pending = {}
    end
    pending[owner] = pending[owner] or {}
    table.insert(pending[owner], location)
    event.storage.save("stocking_notifications", pending)
end

core.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    core.after(2, function()
        local current = core.get_player_by_name(name)
        if not current then
            return
        end

        local pending = event.storage.load("stocking_notifications", {})
        if type(pending) ~= "table" or type(pending[name]) ~= "table"
        or #pending[name] == 0 then
            return
        end

        for _ = 1, #pending[name] do
            core.chat_send_player(name,
                "[Christmas Race] A gift is waiting in your Christmas Stocking.")
        end

        pending[name] = nil
        event.storage.save("stocking_notifications", pending)
    end)
end)

local function gift_formspec(pos, meta, recipient_view)
    local formspec = {
        "formspec_version[6]",
        "size[16,10]",
        "position[0.5,0.5]",
        "anchor[0.5,0.5]",
        "no_prepend[]",
        "bgcolor[#00000000;true]",
        "image[0,0;16,10;jce_pantalla_principal.png]",
        "style_type[button;font_size=9]",
        "box[1,1.65;14,7.45;#ffffffdd]",
        "style_type[label;textcolor=#ffffff;font_size=10]",
        "label[6.6,0.98;CHRISTMAS GIFT]",
        "style_type[label;textcolor=#263238;font_size=9]",
        "label[1.5,1.95;Gift contents]",
        "list[nodemeta:" .. math.floor(pos.x) .. "," .. math.floor(pos.y)
            .. "," .. math.floor(pos.z) .. ";gift;1.5,2.3;5,1;]",
        "label[1.5,3.65;YOUR COMPLETE INVENTORY]",
        "list[current_player;main;1.5,3.95;8,4;]",
        "listring[nodemeta:" .. math.floor(pos.x) .. "," .. math.floor(pos.y)
            .. "," .. math.floor(pos.z) .. ";gift]",
        "listring[current_player;main]"
    }

    local sealed = meta:get_string("sealed") == "true"

    if sealed then
        formspec[#formspec + 1] =
            "label[8.0,2.55;Sealed for: "
            .. core.formspec_escape(meta:get_string("recipient")) .. "]"
        formspec[#formspec + 1] =
            "label[8.0,3.05;Only the selected player can open this gift.]"
    else
        formspec[#formspec + 1] =
            "label[8.0,2.1;Recipient player name]"
            .. "field[8.0,2.4;3.2,0.7;recipient;;"
            .. core.formspec_escape(meta:get_string("recipient")) .. "]"
        formspec[#formspec + 1] =
            "button[11.45,2.4;2.2,0.7;seal_gift;Seal Gift]"
        formspec[#formspec + 1] =
            "label[8.0,3.4;Add items, enter a name, then seal.]"
    end

    formspec[#formspec + 1] =
        "button_exit[12.6,8.15;2.0,0.7;close;Close]"

    return table.concat(formspec)
end

local function gift_callbacks()
    return {
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            meta:get_inventory():set_size("gift", 5)
            meta:set_string("sealed", "false")
            meta:set_string("recipient", "")
        end,

        on_rightclick = function(pos, node, clicker)
            local name = clicker:get_player_name()
            local meta = core.get_meta(pos)
            if meta:get_inventory():get_size("gift") == 0 then
                meta:get_inventory():set_size("gift", 5)
                meta:set_string("sealed", "false")
                meta:set_string("recipient", "")
            end
            local sealed = meta:get_string("sealed") == "true"
            local recipient = meta:get_string("recipient")

            if sealed and recipient ~= name then
                core.chat_send_player(name,
                    "[Christmas Race] This gift is sealed for " .. recipient .. ".")
                return
            end

            local formname = "christmas_race:gift:"
                .. get_position_text(pos):gsub("%s+", "")
            core.show_formspec(name, formname,
                gift_formspec(pos, meta, sealed))
        end,

        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            local meta = core.get_meta(pos)
            if listname ~= "gift" or meta:get_string("sealed") == "true" then
                return 0
            end
            return stack:get_count()
        end,

        allow_metadata_inventory_take = function(pos, listname, index, stack, player)
            local meta = core.get_meta(pos)
            if listname ~= "gift" then
                return 0
            end
            if meta:get_string("sealed") ~= "true"
            or meta:get_string("recipient") == player:get_player_name() then
                return stack:get_count()
            end
            return 0
        end,

        allow_metadata_inventory_move = function(pos, from_list, from_index,
            to_list, to_index, count, player)
            local meta = core.get_meta(pos)
            if meta:get_string("sealed") == "true" then
                return 0
            end
            if from_list == "gift" and to_list == "gift" then
                return count
            end
            return 0
        end,

        can_dig = function(pos, player)
            local inv = core.get_meta(pos):get_inventory()
            return inv:is_empty("gift")
        end
    }
end

local function stocking_owner_formspec(pos)
    return table.concat({
        "formspec_version[6]",
        "size[16,10]",
        "position[0.5,0.5]",
        "anchor[0.5,0.5]",
        "no_prepend[]",
        "bgcolor[#00000000;true]",
        "image[0,0;16,10;jce_pantalla_principal.png]",
        "style_type[button;font_size=9]",
        "box[1,1.65;14,7.45;#ffffffdd]",
        "style_type[label;textcolor=#ffffff;font_size=10]",
        "label[5.8,0.98;YOUR CHRISTMAS STOCKING]",
        "style_type[label;textcolor=#263238;font_size=9]",
        "label[1.5,1.95;Stored gifts]",
        "list[nodemeta:" .. math.floor(pos.x) .. "," .. math.floor(pos.y)
            .. "," .. math.floor(pos.z) .. ";stocking;1.5,2.3;5,1;]",
        "label[1.5,3.65;YOUR COMPLETE INVENTORY]",
        "list[current_player;main;1.5,3.95;8,4;]",
        "listring[nodemeta:" .. math.floor(pos.x) .. "," .. math.floor(pos.y)
            .. "," .. math.floor(pos.z) .. ";stocking]",
        "listring[current_player;main]",
        "button_exit[12.6,8.15;2.0,0.7;close;Close]"
    })
end

local function open_stocking_deposit(pos, player)
    local player_name = player:get_player_name()
    local key = player_name
    local session = stocking_sessions[key]

    if not session or session.pos.x ~= pos.x
    or session.pos.y ~= pos.y or session.pos.z ~= pos.z then
        local safe_player = player_name:gsub("[^%w_]", "_")
        local invname = string.format("jce_stocking_%d_%d_%d_%s",
            math.floor(pos.x), math.floor(pos.y), math.floor(pos.z), safe_player)

        local detached = core.get_inventory({
            type = "detached",
            name = invname
        })

        if not detached then
            detached = core.create_detached_inventory(invname, {
                allow_put = function(inv, listname, index, stack, who)
                    if who and who:get_player_name() == player_name
                    and listname == "main" then
                        return stack:get_count()
                    end
                    return 0
                end,
                allow_take = function() return 0 end,
                allow_move = function() return 0 end
            }, player_name)
            detached:set_size("main", 5)
        end

        session = {
            invname = invname,
            pos = {x = pos.x, y = pos.y, z = pos.z}
        }
        stocking_sessions[key] = session
    end

    local formspec = table.concat({
        "formspec_version[6]",
        "size[16,10]",
        "position[0.5,0.5]",
        "anchor[0.5,0.5]",
        "no_prepend[]",
        "bgcolor[#00000000;true]",
        "image[0,0;16,10;jce_pantalla_principal.png]",
        "style_type[button;font_size=9]",
        "box[1,1.65;14,7.45;#ffffffdd]",
        "style_type[label;textcolor=#ffffff;font_size=10]",
        "label[5.2,0.98;LEAVE A GIFT IN THIS STOCKING]",
        "style_type[label;textcolor=#263238;font_size=9]",
        "label[1.5,1.95;Place up to five stacks in the gift area.]",
        "list[detached:" .. session.invname .. ";main;1.5,2.3;5,1;]",
        "button[8.0,2.4;3.0,0.8;send_stocking_gift;Leave Gift]",
        "label[1.5,3.65;YOUR COMPLETE INVENTORY]",
        "list[current_player;main;1.5,3.95;8,4;]",
        "button_exit[12.6,8.15;2.0,0.7;close;Close]"
    })

    core.show_formspec(player_name, STOCKING_FORM, formspec)
end

local function stocking_callbacks()
    return {
        on_construct = function(pos)
            core.get_meta(pos):get_inventory():set_size("stocking", 5)
            core.get_meta(pos):set_string("owner", "")
        end,

        after_place_node = function(pos, placer)
            if placer and placer:is_player() then
                core.get_meta(pos):set_string(
                    "owner",
                    placer:get_player_name()
                )
            end
        end,

        on_rightclick = function(pos, node, clicker)
            local name = clicker:get_player_name()
            local meta = core.get_meta(pos)
            if meta:get_inventory():get_size("stocking") == 0 then
                meta:get_inventory():set_size("stocking", 5)
            end
            local owner = meta:get_string("owner")

            if owner == "" then
                owner = name
                meta:set_string("owner", owner)
            end

            if owner == name then
                core.show_formspec(name, "christmas_race:stocking_owner",
                    stocking_owner_formspec(pos))
            else
                open_stocking_deposit(pos, clicker)
            end
        end,

        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            local owner = core.get_meta(pos):get_string("owner")
            if listname == "stocking" and player:get_player_name() == owner then
                return stack:get_count()
            end
            return 0
        end,

        allow_metadata_inventory_take = function(pos, listname, index, stack, player)
            local owner = core.get_meta(pos):get_string("owner")
            if listname == "stocking" and player:get_player_name() == owner then
                return stack:get_count()
            end
            return 0
        end,

        allow_metadata_inventory_move = function(pos, from_list, from_index,
            to_list, to_index, count, player)
            local owner = core.get_meta(pos):get_string("owner")
            if player:get_player_name() == owner
            and from_list == "stocking" and to_list == "stocking" then
                return count
            end
            return 0
        end,

        can_dig = function(pos, player)
            local owner = core.get_meta(pos):get_string("owner")
            local inv = core.get_meta(pos):get_inventory()
            return player:get_player_name() == owner
                and inv:is_empty("stocking")
        end
    }
end

--------------------------------------------------
-- GLOBAL GIFT AND STOCKING FORMSPEC HANDLERS
--------------------------------------------------

core.register_on_player_receive_fields(function(player, formname, fields)
    local x, y, z = formname:match(
        "^christmas_race:gift:(%-?%d+),(%-?%d+),(%-?%d+)$"
    )

    if not x then
        return false
    end

    if fields.quit or fields.close then
        return true
    end

    if not fields.seal_gift then
        return true
    end

    local pos = {x = tonumber(x), y = tonumber(y), z = tonumber(z)}
    local node = core.get_node_or_nil(pos)
    if not node or not node.name:find("^jc_event:christmas_gift_") then
        return true
    end

    local meta = core.get_meta(pos)
    if meta:get_string("sealed") == "true" then
        return true
    end

    local name = player:get_player_name()
    local recipient = (fields.recipient or ""):match("^%s*(.-)%s*$")
    if recipient == "" then
        core.chat_send_player(name,
            "[Christmas Race] Enter a recipient player name first.")
        return true
    end

    local inv = meta:get_inventory()
    local has_items = false
    for index = 1, 5 do
        if not inv:get_stack("gift", index):is_empty() then
            has_items = true
            break
        end
    end

    if not has_items then
        core.chat_send_player(name,
            "[Christmas Race] Add at least one item before sealing the gift.")
        return true
    end

    meta:set_string("recipient", recipient)
    meta:set_string("sealed", "true")
    core.chat_send_player(name,
        "[Christmas Race] Gift sealed for " .. recipient .. ".")

    if core.get_player_by_name(recipient) then
        core.chat_send_player(recipient,
            "[Christmas Race] A Christmas gift has been prepared for you.")
    end

    if core.close_formspec then
        core.close_formspec(name, formname)
    end
    return true
end)

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= STOCKING_FORM then
        return false
    end

    if fields.quit or fields.close then
        return true
    end

    if not fields.send_stocking_gift then
        return true
    end

    local name = player:get_player_name()
    local session = stocking_sessions[name]
    if not session then
        return true
    end

    local pos = session.pos
    local node = core.get_node_or_nil(pos)
    if not node or node.name ~= "jc_event:christmas_stocking" then
        return true
    end

    local detached = core.get_inventory({
        type = "detached",
        name = session.invname
    })
    if not detached then
        return true
    end

    local meta = core.get_meta(pos)
    local owner = meta:get_string("owner")
    if owner == "" or owner == name then
        return true
    end

    local target_inv = meta:get_inventory()
    local moved = 0

    for index = 1, 5 do
        local stack = detached:get_stack("main", index)
        if not stack:is_empty() then
            local leftover = target_inv:add_item("stocking", stack)
            moved = moved + stack:get_count() - leftover:get_count()
            detached:set_stack("main", index, leftover)
        end
    end

    if moved > 0 then
        notify_stocking_owner(owner, pos)
        core.chat_send_player(name,
            "[Christmas Race] Your gift was delivered to the stocking owner.")
    else
        core.chat_send_player(name,
            "[Christmas Race] No items could be delivered. The stocking may be full.")
    end

    open_stocking_deposit(pos, player)
    return true
end)

--------------------------------------------------
-- DECORATION REGISTRATION
--------------------------------------------------

local registered = 0

local function register_decoration(data)

    local model = data.model
    local texture = data.texture
    local inventory = data.inventory or data.texture

    -- Register every declared decoration even when its assets are not
    -- available yet. Missing models/textures can be added later without
    -- removing the node from the registry.

    local item_name = data.id

    local plaque = data.plaque == true
    local node_def = {
        description = data.description,
        drawtype = "mesh",
        tiles = {texture},
        inventory_image = inventory,
        wield_image = inventory,
        paramtype = "light",
        paramtype2 = "facedir",
        sunlight_propagates = true,
        is_ground_content = false,
        walkable = false,
        pointable = true,
        diggable = true,
        buildable_to = false,
        light_source = data.light_source or 0,
        -- Plaques (wreath, stocking): thin tile against the wall behind.
        selection_box = plaque and {type = "fixed",
            fixed = {-0.5, -0.5, 0.1875, 0.5, 0.5, 0.5}} or {
            type = "fixed",
            fixed = data.selection_box or {
                -0.5, -0.5, -0.5,
                 0.5,  0.5,  0.5
            }
        },
        groups = {
            choppy = 2,
            oddly_breakable_by_hand = 2,
            flammable = 1,
            deco = 1
        },
        drop = data.drop or item_name,
        stack_max = 99,
        on_construct = data.on_construct,
        after_place_node = data.after_place_node,
        on_rightclick = data.on_rightclick,
        allow_metadata_inventory_put = data.allow_metadata_inventory_put,
        allow_metadata_inventory_take = data.allow_metadata_inventory_take,
        allow_metadata_inventory_move = data.allow_metadata_inventory_move,
        can_dig = data.can_dig,
        use_texture_alpha = data.use_texture_alpha
    }
    node_def.mesh = model
    core.register_node(item_name, node_def)

    if data.recipe then
        core.register_craft({
            output = item_name,
            recipe = data.recipe
        })
    else
        core.log("warning",
            "[Christmas Race] Missing recipe for " .. item_name)
    end

    registered = registered + 1
end

--------------------------------------------------
-- SECTION 1: CHRISTMAS TREES
--------------------------------------------------

local trees = {
    {
        id = "jc_event:christmas_tree_classic",
        description = "Classic Christmas Tree",
        asset = "jce_tree_01",
        recipe = {
            {"group:leaves", "group:wood", "group:leaves"},
            {"", "group:wood", ""},
            {"", "group:stick", ""}
        }
    },
    {
        id = "jc_event:christmas_tree_snowy",
        description = "Snowy Christmas Tree",
        asset = "jce_tree_02",
        recipe = {
            {"default:snow", "group:wood", "default:snow"},
            {"", "group:wood", ""},
            {"", "group:stick", ""}
        }
    },
    {
        id = "jc_event:christmas_tree_golden",
        description = "Golden Christmas Tree",
        asset = "jce_tree_03",
        drop = "default:tree 12",
        recipe = {
            {"default:gold_ingot", "group:wood", "default:gold_ingot"},
            {"", "default:gold_ingot", ""},
            {"", "group:stick", ""}
        }
    },
    {
        id = "jc_event:christmas_tree_red",
        description = "Red Christmas Tree",
        asset = "jce_tree_04",
        recipe = {
            {"dye:red", "group:wood", "dye:red"},
            {"", "group:wood", ""},
            {"", "group:stick", ""}
        }
    },
    {
        id = "jc_event:christmas_tree_blue",
        description = "Blue Christmas Tree",
        asset = "jce_tree_05",
        recipe = {
            {"default:diamond", "group:wood", "default:diamond"},
            {"", "group:wood", ""},
            {"", "group:stick", ""}
        }
    },
    {
        id = "jc_event:christmas_tree_magical",
        description = "Magical Christmas Tree",
        asset = "jce_tree_06",
        recipe = {
            {"flowers:geranium", "group:wood", "flowers:geranium"},
            {"", "group:wood", ""},
            {"", "group:stick", ""}
        }
    }
}

for _, tree in ipairs(trees) do
    register_decoration({
        id = tree.id,
        description = tree.description,
        model = tree.asset .. ".obj",
        texture = tree.asset .. ".png",
        inventory = tree.asset .. "_inv.png",
        light_source = 10,
        drop = tree.drop or "default:tree 8",

        selection_box = {
            -0.5, -0.5, -0.5,
             0.5,  1.5,  0.5
        },

        recipe = tree.recipe
    })
end

--------------------------------------------------
-- SECTION 2: COLORFUL CHRISTMAS GIFTS
--------------------------------------------------

local gift_colors = {
    red = "dye:red",
    green = "dye:green",
    blue = "dye:blue",
    yellow = "dye:yellow",
    purple = "dye:violet",
    white = "dye:white",
    black = "dye:black",
    orange = "dye:orange",
    pink = "dye:pink",
    gold = "dye:yellow",
    silver = "dye:grey"
}

local GIFTS = {
    red = "jc_event:christmas_gift_red",
    green = "jc_event:christmas_gift_green",
    blue = "jc_event:christmas_gift_blue",
    yellow = "jc_event:christmas_gift_yellow",
    purple = "jc_event:christmas_gift_purple",
    white = "jc_event:christmas_gift_white",
    black = "jc_event:christmas_gift_black",
    orange = "jc_event:christmas_gift_orange",
    pink = "jc_event:christmas_gift_pink",
    gold = "jc_event:christmas_gift_gold",
    silver = "jc_event:christmas_gift_silver",
}

for color, dye_item in pairs(gift_colors) do

    register_decoration({
        id = GIFTS[color],

        description = color:sub(1, 1):upper()
            .. color:sub(2) .. " Christmas Gift",

        model = "jce_gift.obj",
        texture = "jce_gift_" .. color .. ".png",
        inventory = "jce_gift_" .. color .. "_inv.png",

        on_construct = gift_callbacks().on_construct,
        on_rightclick = gift_callbacks().on_rightclick,
        allow_metadata_inventory_put = gift_callbacks().allow_metadata_inventory_put,
        allow_metadata_inventory_take = gift_callbacks().allow_metadata_inventory_take,
        allow_metadata_inventory_move = gift_callbacks().allow_metadata_inventory_move,
        can_dig = gift_callbacks().can_dig,

        recipe = {
            {"group:paper", dye_item, "group:paper"},
            {dye_item, "group:paper", dye_item},
            {"group:paper", dye_item, "group:paper"}
        }
    })
end

--------------------------------------------------
-- SECTION 3: DECORATIVE REINDEER
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_reindeer",
    description = "Decorative Reindeer",
    model = "jce_reindeer.obj",
    texture = "jce_reindeer.png",
    inventory = "jce_reindeer_inv.png",

    selection_box = {
        -0.5, -0.5, -0.75,
         0.5,  1.0,  0.75
    },

    recipe = {
        {"group:stick", "", "group:stick"},
        {"", "group:wood", ""},
        {"group:stick", "", "group:stick"}
    }
})

--------------------------------------------------
-- SECTION 4: CHRISTMAS BELLS
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_bells",
    description = "Christmas Bells",
    model = "jce_bells.obj",
    texture = "jce_bells.png",
    inventory = "jce_bells_inv.png",

    recipe = {
        {"", "group:metal", ""},
        {"group:metal", "group:stick", "group:metal"},
        {"", "group:metal", ""}
    }
})

--------------------------------------------------
-- SECTION 5: CANDY CANES
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_candy_cane",
    description = "Christmas Candy Cane",
    model = "jce_candy_cane.obj",
    texture = "jce_candy_cane.png",
    inventory = "jce_candy_cane_inv.png",

    recipe = {
        {"", "group:stick", ""},
        {"group:wool", "group:stick", "group:wool"},
        {"", "group:stick", ""}
    }
})

--------------------------------------------------
-- SECTION 6: SNOWFLAKES
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_snowflake",
    description = "Snowflake Decoration",
    model = "jce_snowflake.obj",
    texture = "jce_snowflake.png",
    inventory = "jce_snowflake_inv.png",

    recipe = {
        {"", "default:snow", ""},
        {"default:snow", "default:snowblock", "default:snow"},
        {"", "default:snow", ""}
    }
})

--------------------------------------------------
-- SECTION 7: SNOWMEN
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_snowman",
    description = "Snowman Decoration",
    model = "jce_snowman.obj",
    texture = "jce_snowman.png",
    inventory = "jce_snowman_inv.png",

    selection_box = {
        -0.5, -0.5, -0.5,
         0.5,  1.5,  0.5
    },

    recipe = {
        {"", "default:snowblock", ""},
        {"default:snowblock", "default:coal_lump", "default:snowblock"},
        {"", "default:snowblock", ""}
    }
})

--------------------------------------------------
-- SECTION 8: CHRISTMAS WREATHS
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_wreath",
    description = "Christmas Wreath",
    model = "jce_wreath_wall.obj",
    texture = "jce_wreath.png",
    inventory = "jce_wreath_inv.png",
    plaque = true,

    recipe = {
        {"group:leaves", "group:leaves", "group:leaves"},
        {"group:leaves", "", "group:leaves"},
        {"group:leaves", "group:leaves", "group:leaves"}
    }
})

--------------------------------------------------
-- SECTION 9: CHRISTMAS STOCKINGS
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_stocking",
    description = "Christmas Stocking",
    model = "jce_stocking_wall.obj",
    texture = "jce_stocking.png",
    inventory = "jce_stocking_inv.png",
    plaque = true,

    on_construct = stocking_callbacks().on_construct,
    after_place_node = stocking_callbacks().after_place_node,
    on_rightclick = stocking_callbacks().on_rightclick,
    allow_metadata_inventory_put = stocking_callbacks().allow_metadata_inventory_put,
    allow_metadata_inventory_take = stocking_callbacks().allow_metadata_inventory_take,
    allow_metadata_inventory_move = stocking_callbacks().allow_metadata_inventory_move,
    can_dig = stocking_callbacks().can_dig,

    recipe = {
        {"group:wool", "", "group:wool"},
        {"group:wool", "group:stick", "group:wool"},
        {"group:wool", "group:wool", "group:wool"}
    }
})

--------------------------------------------------
-- SECTION 10: SNOW GLOBES
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_snow_globe",
    description = "Snow Globe",
    model = "jce_snow_globe.obj",
    texture = "jce_snow_globe.png",
    inventory = "jce_snow_globe_inv.png",
    use_texture_alpha = "clip",

    recipe = {
        {"group:glass", "group:glass", "group:glass"},
        {"group:glass", "default:snow", "group:glass"},
        {"", "group:wood", ""}
    }
})

--------------------------------------------------
-- SECTION 11: CHRISTMAS CANDLES
--------------------------------------------------

register_decoration({
    id = "jc_event:christmas_candle",
    description = "Christmas Candle",
    model = "jce_candle.obj",
    texture = "jce_candle.png",
    inventory = "jce_candle_inv.png",
    light_source = 8,

    recipe = {
        {"", "group:wool", ""},
        {"", "group:stick", ""},
        {"", "group:wood", ""}
    }
})

--------------------------------------------------
-- FINALIZATION
--------------------------------------------------

core.log("action",
    "[Christmas Race] Craftable decorations registered: "
    .. registered)
