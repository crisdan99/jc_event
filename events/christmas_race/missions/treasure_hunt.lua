-- JUST-CRAFT CHRISTMAS RACE 2026 - Christmas Search (treasure hunt).
-- Santa's letter -> card 1 -> chest 1..5 (each holds the next card) -> key
-- -> big box -> the reindeer comes back and Santa pays in gold.
local event = jc_event.events["christmas_race"]
if not event or not event.storage then return end
event.treasure = event.treasure or {}
local T = event.treasure

local DATA_KEY = "treasure_players"
local CHEST, BIGBOX, KEY = "jc_event:treasure_chest", "jc_event:treasure_bigbox", "jc_event:santa_key"
local STORY, CARD, PRIZE = "christmas_race:search_story", "christmas_race:search_card", "christmas_race:search_prize"
local TOTAL, RADIUS, NEAR = 5, 50, 9
local GOLD = "default:gold_ingot"
local LETTER = "Hey, how are you? Thanks for coming so quickly. "
 .. "Everything went wrong! The evil elves took my reindeer and kidnapped him. "
 .. "This is what you must do: I will give you the first card. It holds a clue "
 .. "to find a chest with the next clue. Hurry, time is running out!"
-- Card comparisons: %s is "N meters DIRECTION".
local CLUES = {
 "Like a football player crossing the whole field from one side to the other, run about %s.",
 "Remember the big match? The winger sprinted the pitch. Do the same: about %s.",
 "A goalkeeper's long kick flies far. Follow the ball: about %s.",
 "The striker ran for the last goal and never stopped. Go about %s.",
 "Final whistle! Walk to the fans for your trophy: about %s.",
}
local typing, near_flag, shown = {}, {}, {}

core.register_craftitem(KEY, {description = "Santa's Golden Key", inventory_image = "jce_santa_key.png", stack_max = 1})

local function say(name, text) core.chat_send_player(name, "[Christmas Race] " .. text) end
local function esc(text) return core.formspec_escape(tostring(text)) end
local function load_all()
 local data = event.storage.load(DATA_KEY, {})
 return type(data) == "table" and data or {}
end
local function get(name) return load_all()[name] end
local function put(name, hunt)
 local all = load_all()
 all[name] = hunt
 return event.storage.save(DATA_KEY, all)
end

local function can_play(player)
 if not player or not player:is_player() then return false end
 local name = player:get_player_name()
 if not event.registration.is_registered(name) then say(name, "Join the event first.") return false end
 if not event.state.is_active() or event.state.get_remaining() <= 0 then
  say(name, "Christmas Race is not active.") return false
 end
 return true
end

--------------------------------------------------
-- HIDING PLACES AND CLUES
--------------------------------------------------
local function node_def(x, y, z)
 local node = core.get_node_or_nil({x = x, y = y, z = z})
 if not node then return nil end
 return core.registered_nodes[node.name] or {}, node.name
end
local function free(x, y, z)
 local def = node_def(x, y, z)
 return def ~= nil and def.walkable == false and (def.liquidtype or "none") == "none"
end
local function surface(x, z, base)
 if core.load_area then core.load_area({x = x, y = base - 12, z = z}, {x = x, y = base + 13, z = z}) end
 for y = base + 12, base - 12, -1 do
  local def, node = node_def(x, y - 1, z)
  if def and def.walkable ~= false and free(x, y, z) and free(x, y + 1, z)
  and core.get_item_group(node, "leaves") == 0 then
   return {x = x, y = y, z = z}
  end
 end
end
-- 18-34 meters from the previous spot and never more than RADIUS from the start.
local function hiding_place(origin, from)
 for _ = 1, 80 do
  local angle = math.random() * math.pi * 2
  local far = math.random(18, 34)
  local x = math.floor(from.x + math.cos(angle) * far + 0.5)
  local z = math.floor(from.z + math.sin(angle) * far + 0.5)
  if math.sqrt((x - origin.x)^2 + (z - origin.z)^2) <= RADIUS then
   local pos = surface(x, z, math.floor(from.y + 0.5))
   if pos then return pos end
  end
 end
end
local COMPASS = {"EAST", "NORTH-EAST", "NORTH", "NORTH-WEST", "WEST", "SOUTH-WEST", "SOUTH", "SOUTH-EAST"}
local function direction(dx, dz)
 local turn = math.atan2(dz, dx) / (math.pi / 4)
 return COMPASS[(math.floor(turn + 0.5) % 8) + 1]
end
local function make_clue(step, from, to)
 local dx, dz = to.x - from.x, to.z - from.z
 local meters = math.floor(math.sqrt(dx * dx + dz * dz) + 0.5)
 local text = CLUES[step]:format(meters .. " meters " .. direction(dx, dz))
 if to.y - from.y >= 4 then text = text .. " You will have to climb."
 elseif from.y - to.y >= 4 then text = text .. " It is lower than here." end
 return text
end

--------------------------------------------------
-- CHESTS
--------------------------------------------------
local function remove_shown(name)
 for _, object in pairs(shown[name] or {}) do
  if object:get_pos() then object:remove() end
 end
 shown[name] = nil
end
local function add(name, hunt, kind, pos)
 local lift = kind == BIGBOX and 0.3 or -0.1
 local object = core.add_entity({x = pos.x, y = pos.y + lift, z = pos.z}, kind,
  core.serialize({owner = name, id = hunt.id, step = hunt.step}))
 if object then
  shown[name] = shown[name] or {}
  shown[name][kind] = object
 end
 return object
end
-- Places the current chest (and the big box beside the last one).
local function place(name, hunt)
 remove_shown(name)
 near_flag[name] = nil

 local function add_logged(kind, pos, label)
  local ok = add(name, hunt, kind, pos)
  core.log(ok and "action" or "warning", "[Christmas Race] " .. label .. (ok and " placed for " or " FAILED to place for ") .. name .. " (step " .. hunt.step .. ") at " .. core.pos_to_string(pos))
 end

 if not hunt.key then add_logged(CHEST, hunt.pos, "Chest") end
 if hunt.step == TOTAL then add_logged(BIGBOX, hunt.box, "Big box") end
end

--------------------------------------------------
-- SCREENS
--------------------------------------------------
local function wrap(text, width)
 local lines, line = {}, ""
 for word in text:gmatch("%S+") do
  if #line > 0 and #line + #word + 1 > width then lines[#lines + 1] = line; line = word
  else line = line == "" and word or (line .. " " .. word) end
 end
 lines[#lines + 1] = line
 return lines
end
local function story_form(name, count, finished)
 local fs = {"formspec_version[6]", "size[16,10]", "no_prepend[]", "bgcolor[#000000aa;true]",
  "box[0,0;16,10;#c8102eff]", "box[0.15,0.15;15.7,9.7;#120a0eff]",
  "image[0.6,1.6;4.4,4.5;jce_comic_santa.png]",
  "style_type[label;textcolor=#ffd75e;font_size=*1.3]", "label[0.6,0.9;SANTA CLAUS]",
  "style_type[label;textcolor=#ff3b30;font_size=*1.15]"}
 local left = count
 for i, line in ipairs(wrap(LETTER, 36)) do
  if left <= 0 then break end
  fs[#fs + 1] = "label[5.5," .. (0.9 + i * 0.68) .. ";" .. esc(line:sub(1, left)) .. "]"
  left = left - #line - 1
 end
 fs[#fs + 1] = "style_type[button;textcolor=#ffffff]"
 if finished then
  fs[#fs + 1] = "style[take;bgcolor=#1e8c43]"
  fs[#fs + 1] = "button[5.5,8.4;6.5,1.0;take;GIVE ME THE FIRST CARD]"
 else
  fs[#fs + 1] = "button[12.6,8.6;2.8,0.8;skip;SKIP]"
 end
 core.show_formspec(name, STORY, table.concat(fs))
end
-- Typewriter effect. A new token (or closing the window) stops it.
local function type_letter(name)
 local token = {}
 typing[name] = token
 local count = 0
 local function tick()
  if typing[name] ~= token then return end
  count = count + 3
  local finished = count >= #LETTER
  story_form(name, count, finished)
  if finished then typing[name] = nil else core.after(0.12, tick) end
 end
 tick()
end
local function show_card(name)
 local hunt = get(name)
 if not hunt or hunt.done then return end
 local player = core.get_player_by_name(name)
 local look = player and player.get_look_dir and player:get_look_dir()
 local fs = {"formspec_version[6]", "size[8,10]", "no_prepend[]", "bgcolor[#000000aa;true]",
  "image[0.5,0.2;7,8.2;jce_card_" .. hunt.step .. ".png]",
  "style_type[label;textcolor=#5a1010;font_size=*1.15]",
  "label[2.9,2.0;" .. (hunt.key and "THE KEY" or ("CARD " .. hunt.step .. " OF " .. TOTAL)) .. "]",
  "style_type[label;textcolor=#1b1b1b;font_size=*1]"}
 local text = hunt.key and "You found Santa's golden key! Open the big box next to the last chest."
  or hunt.clue
 for i, line in ipairs(wrap(text, 30)) do
  fs[#fs + 1] = "label[1.25," .. (2.45 + i * 0.52) .. ";" .. esc(line) .. "]"
 end
 fs[#fs + 1] = "label[1.25,6.7;The sun rises in the EAST.]"
 if look then fs[#fs + 1] = "label[1.25,7.25;You are facing " .. direction(look.x, look.z) .. ".]" end
 fs[#fs + 1] = "style_type[button;textcolor=#ffffff]"
 fs[#fs + 1] = "style[go;bgcolor=#1e8c43]"
 fs[#fs + 1] = "button_exit[0.5,8.7;3.4,0.9;go;LET'S GO]"
 fs[#fs + 1] = "button_exit[4.1,8.7;3.4,0.9;lost;RESTORE CHEST]"
 core.show_formspec(name, CARD, table.concat(fs))
end

--------------------------------------------------
-- HUNT
--------------------------------------------------
function T.get_status(name)
 local hunt = get(name)
 if not hunt then return {state = "new", step = 0, total = TOTAL} end
 return {state = hunt.done and "done" or "active", step = hunt.step, total = TOTAL}
end
-- Button of the CHRISTMAS SEARCH card.
function T.open(player)
 if not can_play(player) then return false end
 local name = player:get_player_name()
 local hunt = get(name)
 if not hunt then type_letter(name)
 elseif hunt.done then say(name, "You already rescued the reindeer. Thank you!") return false
 else show_card(name) end
 return true
end
local function start(player)
 local name = player:get_player_name()
 if get(name) then return show_card(name) end
 local origin = vector.round(player:get_pos())
 local pos = hiding_place(origin, origin)
 if not pos then say(name, "Santa cannot hide the chests here. Try in an open area.") return end
 local hunt = {id = os.time() .. "-" .. math.random(1000, 9999), step = 1,
  origin = origin, pos = pos, clue = make_clue(1, origin, pos)}
 if not put(name, hunt) then return end
 place(name, hunt)
 show_card(name)
end
function T.cancel(name)
 local hunt = get(name)
 if not hunt or hunt.done then return end
 put(name, nil)
 remove_shown(name)
 say(name, "Christmas Search cancelled.")
end

local function open_chest(name)
 local hunt = get(name)
 if not hunt or hunt.done or hunt.key then return end
 local player = core.get_player_by_name(name)
 if hunt.step < TOTAL then
  local pos = hiding_place(hunt.origin, hunt.pos)
  if not pos then say(name, "The next chest could not be hidden. Try again.") return end
  hunt.clue = make_clue(hunt.step + 1, hunt.pos, pos)
  hunt.step, hunt.pos = hunt.step + 1, pos
  if hunt.step == TOTAL then
   -- The big box waits next to the final chest.
   hunt.box = {x = pos.x + 2, y = pos.y, z = pos.z}
   for _, o in ipairs({{2, 0}, {-2, 0}, {0, 2}, {0, -2}}) do
    local beside = surface(pos.x + o[1], pos.z + o[2], pos.y)
    if beside and math.abs(beside.y - pos.y) <= 1 then hunt.box = beside break end
   end
  end
  if not put(name, hunt) then return end
  say(name, "You found a chest! A new card was inside.")
 else
  hunt.key = true
  if not put(name, hunt) then return end
  if player then player:get_inventory():add_item("main", ItemStack(KEY)) end
  say(name, "You found Santa's golden key!")
 end
 place(name, hunt)
 show_card(name)
end

local function open_big_box(name)
 local hunt = get(name)
 if not hunt or hunt.done or hunt.step ~= TOTAL then return end
 if not hunt.key then say(name, "The big box is locked. Find the key in the chest beside it.") return end
 local player = core.get_player_by_name(name)
 if not player then return end
 if not core.registered_items[GOLD] then
  say(name, "The gold prize is unavailable. Tell an administrator.")
  core.log("error", "[Christmas Race] Missing prize item: " .. GOLD)
  return
 end
 hunt.done = true
 if not put(name, hunt) then return end   -- saved first: the prize is paid once
 remove_shown(name)
 local inventory = player:get_inventory()
 if inventory.remove_item then inventory:remove_item("main", ItemStack(KEY)) end
 local amount = core.registered_items[GOLD].stack_max or 99
 local left = inventory:add_item("main", ItemStack(GOLD .. " " .. amount))
 if not left:is_empty() then core.add_item(player:get_pos(), left) end
 local at = hunt.box
 event.entities.spawn("reno", {x = at.x, y = at.y, z = at.z}, name)
 event.entities.spawn("santa", {x = at.x + 1, y = at.y, z = at.z + 1}, name)
 say(name, "Santa: You saved my reindeer! Here is a stack of gold.")
 core.show_formspec(name, PRIZE, table.concat({
  "formspec_version[6]", "size[10,7]", "no_prepend[]", "bgcolor[#000000aa;true]",
  "box[0,0;10,7;#ffc93cff]", "box[0.15,0.15;9.7,6.7;#3a0d16ff]",
  "image[0.6,0.8;3.0,3.1;jce_comic_santa.png]",
  "style_type[label;textcolor=#ffd75e;font_size=*1.3]", "label[4.0,1.3;YOU SAVED HIM!]",
  "style_type[label;textcolor=#ffffff;font_size=*1]",
  "label[4.0,2.2;My reindeer is back.]", "label[4.0,2.8;This gold is for you!]",
  "item_image[4.0,3.4;1.4,1.4;" .. GOLD .. "]", "label[5.6,4.1;x " .. amount .. "]",
  "button_exit[2.8,5.5;4.4,1.0;close;MERRY CHRISTMAS]"}))
end

--------------------------------------------------
-- ENTITIES (saved with the map, so nothing respawns by itself)
--------------------------------------------------
local function register_box(entity, size, textures, action)
 local half = size / 2
 core.register_entity(entity, {
  initial_properties = {
   physical = false, pointable = true, static_save = true, glow = 4,
   visual = "cube", visual_size = {x = size, y = size}, textures = textures,
   collisionbox = {-half, -half, -half, half, half, half},
   selectionbox = {-half, -half, -half, half, half, half},
  },
  on_activate = function(self, staticdata)
   self.object:set_armor_groups({immortal = 1})
   local data = staticdata and staticdata ~= "" and core.deserialize(staticdata, true)
   local hunt = data and get(data.owner)
   if not hunt or hunt.done or hunt.id ~= data.id or hunt.step ~= data.step
   or (entity == CHEST and hunt.key) then
    self.object:remove() return
   end
   self._data = data
   shown[data.owner] = shown[data.owner] or {}
   local other = shown[data.owner][entity]
   if other and other ~= self.object and other:get_pos() then other:remove() end
   shown[data.owner][entity] = self.object
  end,
  get_staticdata = function(self) return self._data and core.serialize(self._data) or "" end,
  on_rightclick = function(self, clicker)
   if not self._data or not clicker or not clicker:is_player() then return end
   local name = clicker:get_player_name()
   if name ~= self._data.owner then say(name, "This chest belongs to another player.") return end
   if can_play(clicker) then action(name) end
  end,
  on_punch = function(self, puncher)
   self:on_rightclick(puncher)
   return true
  end,
 })
end
local function faces(prefix)
 return {prefix .. "_top.png", prefix .. "_top.png", prefix .. "_side.png",
  prefix .. "_side.png", prefix .. "_side.png", prefix .. "_front.png"}
end
register_box(CHEST, 0.8, faces("jce_chest"), open_chest)
register_box(BIGBOX, 1.6, faces("jce_bigbox"), open_big_box)

--------------------------------------------------
-- "YOU ARE CLOSE", FORMS, CLEANUP
--------------------------------------------------
local timer = 0
core.register_globalstep(function(dtime)
 timer = timer + dtime
 if timer < 0.5 then return end
 timer = 0
 for _, player in ipairs(core.get_connected_players()) do
  local name = player:get_player_name()
  local object = shown[name] and (shown[name][CHEST] or shown[name][BIGBOX])
  local pos = object and object:get_pos()
  if pos then
   local distance = vector.distance(player:get_pos(), pos)
   if distance <= NEAR and not near_flag[name] then
    near_flag[name] = true
    say(name, "You are close! Look around carefully.")
   elseif distance > NEAR + 4 then
    near_flag[name] = nil
   end
  end
 end
end)

core.register_on_player_receive_fields(function(player, formname, fields)
 if formname ~= STORY and formname ~= CARD and formname ~= PRIZE then return false end
 local name = player:get_player_name()
 if formname == STORY then
  if fields.take and can_play(player) then typing[name] = nil; start(player)
  elseif fields.skip then typing[name] = nil; story_form(name, #LETTER, true)
  elseif fields.quit then typing[name] = nil end
 elseif formname == CARD and fields.lost and can_play(player) then
  local hunt = get(name)
  if hunt and not hunt.done then place(name, hunt); say(name, "The chest is back in its hiding place.") end
 end
 return true
end)
core.register_on_leaveplayer(function(player)
 local name = player:get_player_name()
 typing[name], near_flag[name] = nil, nil
end)
core.log("action", "[Christmas Race] Christmas Search loaded.")
