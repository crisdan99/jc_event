-- JUST-CRAFT CHRISTMAS RACE 2026 - story missions.
-- Uses the existing rewards screen; only this file draws the mission screens.
-- Flow: rewards screen -> comic -> mission box -> FACE button -> fight -> points.
-- Mission NPCs only appear after the player presses FACE on their own box.
local event = jc_event.events["christmas_race"]
if not event or not event.storage then return end

event.missions = event.missions or {}
local M = event.missions
M.ENABLED = true

local DATA_KEY = "mission_players"
local BOX = "jc_event:mission_box"
local STORY_FORM = "christmas_race:mission_story"
local BOX_FORM = "christmas_race:mission_box"
local DONE_FORM = "christmas_race:mission_complete"
local WAVE_SIZE = 4          -- most mission enemies alive at once
local REPEAT_KILL = 10       -- points per enemy when replaying a mission
local REPEAT_BONUS = 30

-- Comic panel lines: 24 characters at most.
local DEFINITIONS = {
 {title="The Frozen Snowmen", spawns={{id="golem_nieve",count=2}}, kill=50, bonus=300,
  enemy="SNOW GOLEMS", villain="golem_nieve",
  story={"Adventurer, help me!","A dark spell woke my","snowmen last night."},
  threat={"BRRR! The frozen gate","is ours now. No one","gets to the workshop!"},
  hint="Two Snow Golems guard the gate. Hit them and keep moving: they are slow but strong."},
 {title="Cookie Uprising", spawns={{id="galleta_pequena",count=6},{id="galleta_grande",count=2}}, kill=30, bonus=360,
  enemy="EVIL COOKIES", villain="galleta_grande",
  story={"The gate is free! But","the oven exploded and","the cookies escaped."},
  threat={"CRUNCH! We were baked","to steal presents.","You cannot eat us all!"},
  hint="Six small cookies and two giant ones. Their bites ignore armor, so bring food."},
 {title="The Rebel Elves", spawns={{id="duende_malvado",count=6}}, kill=50, bonus=500,
  enemy="REBEL ELVES", villain="duende_malvado",
  story={"Some of my elves took","the sleigh bells and","ran into the snow."},
  threat={"Hehe! Alorn promised","us a kingdom of ice.","Taste our poison!"},
  hint="Six Rebel Elves. Their poison builds up if you stay close: strike and step back."},
 {title="Yeti Mountain", spawns={{id="yeti",count=3}}, kill=150, bonus=550,
  enemy="YETIS", villain="yeti",
  story={"The bells led us to","the mountain. The yetis","are blocking the path."},
  threat={"GRRRR! Our mountain!","Our winter! Turn back","or freeze forever!"},
  hint="Three Yetis. Their hits freeze you, so do not let them surround you."},
 {title="The Frozen Gate", spawns={{id="golem_nieve",count=2},{id="guardian_hielo",count=2}}, kill=150, bonus=800,
  enemy="ICE GUARDIANS", villain="guardian_hielo",
  story={"Alorn's palace is near.","Ancient guardians keep","its doors closed."},
  threat={"I am the ancient ice.","None shall pass while","my master sleeps."},
  hint="Two Ice Guardians and two Snow Golems. Use your best weapon and armor."},
 {title="Alorn's Last Storm", spawns={{id="arlo",count=1},{id="guardian_hielo",count=1},{id="yeti",count=1}}, kill=300, bonus=1400,
  enemy="ALORN", villain="arlo",
  story={"This is the last night.","Defeat Alorn and save","Christmas, hero!"},
  threat={"So you found me. The","last bell will fall","silent forever!"},
  hint="Alorn, one Ice Guardian and one Yeti. Come fully healed. Christmas depends on you."},
}
local NAMES = {golem_nieve="Snow Golem", galleta_pequena="Small Cookie", galleta_grande="Giant Cookie",
 duende_malvado="Rebel Elf", yeti="Yeti", guardian_hielo="Ice Guardian", arlo="Alorn"}
for _, def in ipairs(DEFINITIONS) do
 def.target, def.objective = 0, {}
 for _, group in ipairs(def.spawns) do
  def.target = def.target + group.count
  def.objective[group.id] = true
 end
end
M.definitions = DEFINITIONS
function M.get_definitions() return DEFINITIONS end

-- Runtime only (never saved): boxes, fighting players, spawned enemies.
local boxes, fighting, mobs, pending = {}, {}, {}, {}

--------------------------------------------------
-- DATA
--------------------------------------------------
local function load_all()
 local data = event.storage.load(DATA_KEY, {})
 return type(data) == "table" and data or {}
end
local function save_all(data) return event.storage.save(DATA_KEY, data) end
local function ensure(all, name)
 local d = all[name] or {points = 0, missions = {}}
 all[name] = d
 d.missions = d.missions or {}
 d.points = math.max(0, tonumber(d.points) or 0)
 -- A mission saved by the old system has another shape: points and records stay.
 if d.active and d.active.v ~= 2 then d.active = nil end
 -- A finished mission stays closed until all of them are finished (a round).
 local done = 0
 for id = 1, #DEFINITIONS do
  local record = d.missions[tostring(id)]
  if record then
   if record.done == nil then record.done = record.completed == true end
   if record.done then done = done + 1 end
  end
 end
 if done == #DEFINITIONS then
  for id = 1, #DEFINITIONS do d.missions[tostring(id)].done = false end
 end
 return d
end
function M.get_status(name)
 local d = ensure(load_all(), name)
 return {points = d.points, active = d.active, missions = d.missions}
end
function M.is_done(status, id)
 local record = status.missions[tostring(id)]
 return record ~= nil and record.done == true
end
function M.is_unlocked(status, id)
 if M.is_done(status, id) then return false end
 return id == 1 or M.is_done(status, id - 1)
end
-- Points a full run of this mission gives the player now.
function M.get_reward(status, id)
 local def, record = DEFINITIONS[id], status.missions[tostring(id)]
 if record and record.completed then return REPEAT_KILL * def.target + REPEAT_BONUS end
 return def.kill * def.target + def.bonus
end
local function say(name, text) core.chat_send_player(name, "[Christmas Race] " .. text) end
local function esc(text) return core.formspec_escape(tostring(text)) end

local function can_play(player)
 if not M.ENABLED or not player or not player:is_player() then return false end
 local name = player:get_player_name()
 if not event.registration.is_registered(name) then
  say(name, "Join the event before starting missions.") return false
 end
 if not event.state.is_active() or event.state.get_remaining() <= 0 then
  say(name, "Christmas Race is not active.") return false
 end
 return true
end

--------------------------------------------------
-- POSITIONS
--------------------------------------------------
local function is_walkable(x, y, z)
 local node = core.get_node_or_nil({x = x, y = y, z = z})
 if not node then return nil end
 local def = core.registered_nodes[node.name]
 return not def or def.walkable ~= false
end
-- Spot near (x,z) at the player's own height: floor below, two free nodes.
local function ground_at(origin, x, z)
 x, z = math.floor(x + 0.5), math.floor(z + 0.5)
 local base = math.floor(origin.y + 0.5)
 if is_walkable(x, base - 1, z) == true and is_walkable(x, base, z) == false
 and is_walkable(x, base + 1, z) == false then
  return {x = x, y = origin.y, z = z}
 end
end
local function near(origin, radius, angle)
 for r = radius, 2, -1 do
  for turn = 0, 7 do
   local a = angle + turn * math.pi / 4
   local pos = ground_at(origin, origin.x + math.cos(a) * r, origin.z + math.sin(a) * r)
   if pos then return pos end
  end
 end
 return {x = origin.x, y = origin.y, z = origin.z}
end
local function box_position(player)
 local look = player.get_look_dir and player:get_look_dir()
 local angle = look and math.atan2(look.z, look.x) or 0
 local pos = near(player:get_pos(), 6, angle)
 pos.y = pos.y + 0.45
 return pos
end
local function coords(pos)
 return string.format("X %d   Y %d   Z %d", math.floor(pos.x + 0.5),
  math.floor(pos.y + 0.5), math.floor(pos.z + 0.5))
end

--------------------------------------------------
-- MISSION BOX
--------------------------------------------------
local function box_alive(name)
 return boxes[name] ~= nil and boxes[name]:get_pos() ~= nil
end
local function remove_box(name)
 if box_alive(name) then boxes[name]:remove() end
 boxes[name] = nil
end
local function place_box(name, pos)
 remove_box(name)
 local object = core.add_entity(pos, BOX)
 if not object then return false end
 local lua = object:get_luaentity()
 if lua then lua._owner = name end
 boxes[name] = object
 return true
end

--------------------------------------------------
-- ENEMIES
--------------------------------------------------
local function remove_mobs(name)
 for _, mob in ipairs(mobs[name] or {}) do
  if mob.object:get_pos() then
   local lua = mob.object:get_luaentity()
   if lua then lua._death_handled = true end
   mob.object:remove()
  end
 end
 mobs[name], fighting[name] = nil, nil
end
-- Spawns what is still missing, never more than WAVE_SIZE alive at once.
local function spawn_wave(name)
 local player = core.get_player_by_name(name)
 local d = ensure(load_all(), name)
 local active = d.active
 if not player or not active or not fighting[name] then return 0 end
 local def = DEFINITIONS[active.id]
 local alive, living = {}, {}
 for _, mob in ipairs(mobs[name] or {}) do
  if mob.object:get_pos() and (mob.object:get_hp() or 0) > 0 then
   living[#living + 1] = mob
   alive[mob.id] = (alive[mob.id] or 0) + 1
  end
 end
 mobs[name] = living
 local added = 0
 for _, group in ipairs(def.spawns) do
  local missing = group.count - (active.kill_counts[group.id] or 0) - (alive[group.id] or 0)
  for _ = 1, missing do
   if #living >= WAVE_SIZE then break end
   local pos = near(player:get_pos(), 7, #living * 2.4)
   local object = event.entities.spawn(group.id, pos, name, active.id)
   if not object then break end
   living[#living + 1] = {object = object, id = group.id}
   added = added + 1
  end
 end
 return added
end

--------------------------------------------------
-- COMIC AND BOX SCREENS
--------------------------------------------------
local function panel(fs, x, image, speaker, lines)
 fs[#fs + 1] = "box[" .. x .. ",1.5;4.8,6.6;#111111ff]"
 fs[#fs + 1] = "box[" .. (x + 0.1) .. ",1.6;4.6,6.4;#f7f1e1ff]"
 fs[#fs + 1] = "image[" .. (x + 0.9) .. ",1.8;3.0,3.1;" .. image .. "]"
 fs[#fs + 1] = "label[" .. (x + 0.3) .. ",5.3;" .. esc(speaker) .. "]"
 for i, line in ipairs(lines) do
  fs[#fs + 1] = "label[" .. (x + 0.3) .. "," .. (5.65 + i * 0.5) .. ";" .. esc(line) .. "]"
 end
end
local function show_story(name, id, pos, accept)
 local def = DEFINITIONS[id]
 local fs = {"formspec_version[6]", "size[16,10]", "no_prepend[]", "bgcolor[#000000aa;true]",
  "box[0,0;16,10;#14233fff]",
  "style_type[label;textcolor=#ffd75e;font_size=*1.2]",
  "label[0.6,0.75;" .. esc("MISSION " .. id .. ": " .. def.title:upper()) .. "]",
  "style_type[label;textcolor=#1b1b1b;font_size=*1]"}
 panel(fs, 0.6, "jce_comic_santa.png", "SANTA:", def.story)
 panel(fs, 5.6, "jce_comic_" .. def.villain .. ".png", def.enemy .. ":", def.threat)
 panel(fs, 10.6, "jce_mission_box_side.png", "THE MAGIC BOX:",
  {accept and "It will appear at:" or "It is waiting at:", coords(pos), "Go and open it!"})
 fs[#fs + 1] = "style_type[button;textcolor=#ffffff;font_size=*1.1]"
 if accept then
  fs[#fs + 1] = "style[accept;bgcolor=#1e8c43]"
  fs[#fs + 1] = "button_exit[9.2,8.5;4.6,1.0;accept;ACCEPT MISSION]"
  fs[#fs + 1] = "button[2.2,8.5;4.6,1.0;back;BACK]"
 else
  fs[#fs + 1] = "button_exit[5.7,8.5;4.6,1.0;ok;OK]"
 end
 core.show_formspec(name, STORY_FORM, table.concat(fs))
end

local function show_box(name)
 local active = ensure(load_all(), name).active
 if not active then return end
 local def = DEFINITIONS[active.id]
 local fs = {"formspec_version[6]", "size[12,9]", "no_prepend[]", "bgcolor[#000000aa;true]",
  "box[0,0;12,9;#2a1650ff]", "box[0.2,0.2;11.6,8.6;#14233fff]",
  "image[0.6,0.6;2.0,2.0;jce_mission_box_side.png]",
  "style_type[label;textcolor=#ffd75e;font_size=*1.2]",
  "label[3.0,1.1;" .. esc(def.title:upper()) .. "]",
  "style_type[label;textcolor=#ffffff;font_size=*1]",
  "label[3.0,1.8;" .. esc("Defeated: " .. active.kills .. " / " .. def.target) .. "]",
  "image[0.6,3.0;2.6,2.7;jce_comic_" .. def.villain .. ".png]",
  "textarea[3.5,3.0;7.9,2.0;;;" .. esc(def.hint) .. "]",
  "label[0.6,6.65;Enemies gone? Press the red button again.]"}
 local y = 5.25
 for _, group in ipairs(def.spawns) do
  local done = active.kill_counts[group.id] or 0
  fs[#fs + 1] = "label[3.6," .. y .. ";" .. esc(NAMES[group.id] .. ": " .. done .. " / " .. group.count) .. "]"
  y = y + 0.45
 end
 fs[#fs + 1] = "style[fight;bgcolor=#b4232c;textcolor=#ffffff]"
 fs[#fs + 1] = "button_exit[2.2,7.2;7.6,1.2;fight;" .. esc("FACE THE " .. def.enemy) .. "]"
 core.show_formspec(name, BOX_FORM, table.concat(fs))
end

--------------------------------------------------
-- ACTIONS
--------------------------------------------------
-- Called by the START / ACTIVE buttons of the rewards screen.
-- START tells the story (nothing is created until ACCEPT).
-- ACTIVE brings the mission box back next to the player.
function M.start(player, id)
 id = tonumber(id)
 if not can_play(player) or not DEFINITIONS[id] then return false end
 local name = player:get_player_name()
 local status = M.get_status(name)
 if status.active then
  if status.active.id == id then return M.call_box(player) end
  say(name, "Finish or cancel your active mission first.") return false
 end
 if M.is_done(status, id) then say(name, "Already completed. Finish the other missions to play it again.") return false end
 if not M.is_unlocked(status, id) then say(name, "Complete mission " .. (id - 1) .. " first.") return false end
 pending[name] = {id = id, pos = box_position(player)}
 show_story(name, id, pending[name].pos, true)
 return true
end
local function accept_mission(player, id, pos)
 if not can_play(player) or not DEFINITIONS[id] then return false end
 local name = player:get_player_name()
 local all = load_all()
 local d = ensure(all, name)
 if d.active or not M.is_unlocked(d, id) then return false end
 pos = pos or box_position(player)
 if not place_box(name, pos) then say(name, "The box could not appear here.") return false end
 d.active = {v = 2, id = id, kills = 0, progress = 0, kill_counts = {}}
 if not save_all(all) then remove_box(name) return false end
 say(name, "Mission accepted. Find your magic box and open it.")
 return true
end
-- Brings the box back next to the player.
function M.call_box(player)
 if not can_play(player) then return false end
 local name = player:get_player_name()
 local active = M.get_status(name).active
 if not active then return false end
 remove_mobs(name)
 local pos = box_position(player)
 if not place_box(name, pos) then return false end
 show_story(name, active.id, pos, false)
 return true
end
function M.fight(player)
 if not can_play(player) then return false end
 local name = player:get_player_name()
 local active = M.get_status(name).active
 if not active or not box_alive(name) then return false end
 if vector and vector.distance and vector.distance(player:get_pos(), boxes[name]:get_pos()) > 8 then
  say(name, "Get closer to your magic box.") return false
 end
 fighting[name] = true
 spawn_wave(name)
 return true
end
function M.cancel(player)
 if not M.ENABLED or not player or not player:is_player() then return end
 local name = player:get_player_name()
 local all = load_all()
 local d = ensure(all, name)
 if not d.active then return end
 remove_box(name) remove_mobs(name)
 d.active = nil
 save_all(all)
 say(name, "Mission cancelled. Your points are safe.")
end

function M.on_entity_killed(npc_id, killer, mission_id, owner)
 if not M.ENABLED or not mission_id or not owner or owner == "" then return end
 local all = load_all()
 local d = ensure(all, owner)
 local active = d.active
 if not active or tonumber(mission_id) ~= active.id then return end
 local def = DEFINITIONS[active.id]
 if not def.objective[npc_id] then return end
 local need = 0
 for _, group in ipairs(def.spawns) do
  if group.id == npc_id then need = group.count end
 end
 if (active.kill_counts[npc_id] or 0) >= need then return end

 local key = tostring(active.id)
 local record = d.missions[key] or {completed = false, times = 0}
 local points = record.completed and REPEAT_KILL or def.kill
 active.kill_counts[npc_id] = (active.kill_counts[npc_id] or 0) + 1
 active.kills = active.kills + 1
 active.progress = active.kills
 d.points = d.points + points
 record.points_earned = (tonumber(record.points_earned) or 0) + points
 d.missions[key] = record

 if active.kills < def.target then
  save_all(all)
  say(owner, def.title .. ": " .. active.kills .. "/" .. def.target .. "  +" .. points .. " points")
  if fighting[owner] then core.after(2, function() spawn_wave(owner) end) end
  return
 end

 local bonus = record.completed and REPEAT_BONUS or def.bonus
 d.points = d.points + bonus
 record.points_earned = record.points_earned + bonus
 record.completed, record.done, record.times = true, true, (record.times or 0) + 1
 local id = active.id
 d.active = nil
 if not save_all(all) then core.log("error", "[Christmas Race] Could not save mission for " .. owner) end
 remove_box(owner) remove_mobs(owner)
 say(owner, "Mission complete: " .. def.title .. "! +" .. bonus .. " bonus points.")
 core.show_formspec(owner, DONE_FORM, table.concat({
  "formspec_version[6]", "size[10,7]", "no_prepend[]", "bgcolor[#000000aa;true]",
  "box[0,0;10,7;#ffc93cff]", "box[0.15,0.15;9.7,6.7;#14233fff]",
  "image[0.7,0.8;2.4,2.5;jce_comic_santa.png]",
  "style_type[label;textcolor=#ffd75e;font_size=*1.3]",
  "label[3.6,1.2;MISSION COMPLETE!]",
  "style_type[label;textcolor=#ffffff;font_size=*1]",
  "label[3.6,2.0;" .. esc(def.title) .. "]",
  "label[3.6,2.7;" .. esc("Completion bonus: +" .. bonus) .. "]",
  "label[0.7,4.0;" .. esc("Your points: " .. d.points) .. "]",
  "label[0.7,4.6;" .. esc(id < #DEFINITIONS and "A new mission is unlocked." or "All done! A new round opens.") .. "]",
  "button[0.7,5.4;4.1,1.0;shop;REWARDS SHOP]",
  "button_exit[5.2,5.4;4.1,1.0;close;CLOSE]"}))
end

--------------------------------------------------
-- BOX ENTITY, FORMS, CLEANUP
--------------------------------------------------
local function open_box(self, clicker)
 if not clicker or not clicker:is_player() then return end
 local name = clicker:get_player_name()
 if name ~= self._owner then say(name, "This magic box belongs to another player.") return end
 show_box(name)
end
core.register_entity(BOX, {
 initial_properties = {
  physical = false, pointable = true, static_save = false,
  collisionbox = {-0.45, -0.45, -0.45, 0.45, 0.45, 0.45},
  selectionbox = {-0.45, -0.45, -0.45, 0.45, 0.45, 0.45},
  visual = "cube", visual_size = {x = 0.9, y = 0.9}, glow = 14, automatic_rotate = 0.6,
  textures = {"jce_mission_box_top.png", "jce_mission_box_bottom.png",
   "jce_mission_box_side.png", "jce_mission_box_side.png",
   "jce_mission_box_side.png", "jce_mission_box_side.png"},
 },
 on_activate = function(self) self.object:set_armor_groups({immortal = 1}) end,
 on_rightclick = open_box,
 on_punch = function(self, puncher) open_box(self, puncher) return true end,
})

core.register_on_player_receive_fields(function(player, formname, fields)
 if formname ~= STORY_FORM and formname ~= BOX_FORM and formname ~= DONE_FORM then return false end
 local name = player:get_player_name()
 if formname == STORY_FORM then
  local offer = pending[name]
  if fields.accept and offer then
   pending[name] = nil
   accept_mission(player, offer.id, offer.pos)
  elseif fields.back then
   pending[name] = nil
   event.show_special_rewards(player)
  end
 elseif formname == BOX_FORM then
  if fields.fight then M.fight(player) end
 elseif fields.shop then
  event.show_special_rewards(player)
 end
 return true
end)

core.register_on_leaveplayer(function(player)
 local name = player:get_player_name()
 remove_box(name) remove_mobs(name)
 pending[name] = nil
end)

core.register_chatcommand("jcr_missions", {description = "Open Christmas Race missions.", func = function(name)
 local player = core.get_player_by_name(name)
 if not player then return false, "Player not found." end
 if event.show_missions then event.show_missions(player) end
 return true, "Opening Christmas missions."
end})
core.log("action", "[Christmas Race] Six story missions loaded.")
