-- JUST-CRAFT CHRISTMAS RACE 2026 - six persistent missions.
local event = jc_event.events["christmas_race"]
if not event or not event.storage then return end

event.missions = event.missions or {}
local DATA_KEY = "mission_players"
-- Missions are under review. Set to true only after testing them in game.
-- While false: no mission starts, no mission NPC spawns, saved data is kept.
event.missions.ENABLED = false
local SHOW_COORDINATES = false
local DEFINITIONS = {
 [1]={title="Evil Cookies", description="Defeat 20 evil cookies.", target=20, spawns={{id="galleta_pequena",count=16},{id="galleta_grande",count=4}}, points_per_kill=12, objective={galleta_pequena=true,galleta_grande=true}},
 [2]={title="The Rebel Elves", description="Defeat 8 rebel elves.", target=8, spawns={{id="duende_malvado",count=8}}, points_per_kill=10, objective={duende_malvado=true}},
 [3]={title="The Yeti Hunt", description="Defeat 3 yetis.", target=3, spawns={{id="yeti",count=3}}, points_per_kill=15, objective={yeti=true}},
 [4]={title="Alorn", description="Track down and defeat Alorn.", target=1, spawns={{id="arlo",count=1}}, points_per_kill=100, objective={arlo=true}},
 [5]={title="The Frozen Gate", description="Defeat the snow golems and the ice guardian.", target=3, spawns={{id="golem_nieve",count=2},{id="guardian_hielo",count=1}}, points_per_kill=25, objective={golem_nieve=true,guardian_hielo=true}},
 [6]={title="The Last Christmas Storm", description="Defeat the final ice guardian, two yetis and two rebel elves.", target=5, spawns={{id="guardian_hielo",count=1},{id="yeti",count=2},{id="duende_malvado",count=2}}, points_per_kill=40, objective={guardian_hielo=true,yeti=true,duende_malvado=true}},
}
event.missions.definitions = DEFINITIONS
local function load_all()
 local data=event.storage.load(DATA_KEY,{})
 return type(data)=="table" and data or {}
end
local function save_all(data) return event.storage.save(DATA_KEY,data) end
local function ensure(data,name)
 data[name]=data[name] or {points=0, active=nil, missions={}}
 data[name].missions=data[name].missions or {}
 data[name].points=math.max(0,tonumber(data[name].points) or 0)
 return data[name]
end
function event.missions.get_status(name)
 local all=load_all(); local d=ensure(all,name)
 return {points=d.points,active=d.active,missions=d.missions}
end
local function add_points(name,amount,reason)
 local all=load_all(); local d=ensure(all,name)
 d.points=d.points+math.max(0,math.floor(amount or 0))
 local ok=save_all(all)
 if ok then
  local p=core.get_player_by_name(name)
  if p then core.chat_send_player(name,"[Christmas Race] +"..amount.." mission points: "..reason..". Total: "..d.points..".") end
 end
 return ok
end
local COORD_FORM = "christmas_race:mission_coordinates"
local function entity_label(entity_id)
 return ({santa="Santa Claus", arlo="Alorn", galleta_grande="Large Evil Cookie", galleta_pequena="Small Evil Cookie", reno="Christmas Reindeer", duende_malvado="Rebel Elf", duende_bueno="Friendly Elf", golem_nieve="Snow Golem", guardian_hielo="Ice Guardian", yeti="Yeti"})[entity_id] or entity_id
end
local function show_coordinate_table(player, mission_title, rows)
 local cells = {"Character", "Coordinates", "Role"}
 for _, row in ipairs(rows) do
  cells[#cells + 1] = core.formspec_escape(row.name)
  cells[#cells + 1] = core.formspec_escape(string.format("X: %d  Y: %d  Z: %d", row.pos.x, row.pos.y, row.pos.z))
  cells[#cells + 1] = core.formspec_escape(row.role)
 end
 if #rows == 0 then
  cells[#cells + 1] = "No NPCs spawned"
  cells[#cells + 1] = "Try another area"
  cells[#cells + 1] = "Spawn limit"
 end
 core.show_formspec(player:get_player_name(), COORD_FORM, table.concat({
  "formspec_version[6]", "size[12,8]", "no_prepend[]",
  "bgcolor[#101820;true;#101820]",
  "style_type[label;textcolor=#ffffff;font_size=10]",
  "style_type[button;textcolor=#ffffff;font_size=10]",
  "label[0.6,0.45;MISSION LOCATIONS]",
  "label[0.6,0.9;" .. core.formspec_escape(mission_title) .. "]",
  "tablecolumns[text;text;text]",
  "tableoptions[background=#182b3a;highlight=#36566d;border=false]",
  "table[0.6,1.45;10.8,5.4;mission_locations;" .. table.concat(cells, ",") .. ";1]",
  "button_exit[8.9,7.05;2.2,0.65;close;CLOSE]"
 }))
end
local function is_walkable(x,y,z)
 local node=core.get_node_or_nil({x=x,y=y,z=z})
 if not node then return nil end
 local def=core.registered_nodes[node.name]
 return not def or def.walkable ~= false
end
-- First spot near (x,z) with solid ground and two free nodes above it.
-- Falls back to the player's own position, never to a buried or far one.
local function ground_position(origin, x, z)
 x,z=math.floor(x+0.5),math.floor(z+0.5)
 local base=math.floor(origin.y+0.5)
 for y=base+3,base-4,-1 do
  if is_walkable(x,y-1,z)==true and is_walkable(x,y,z)==false and is_walkable(x,y+1,z)==false then
   return {x=x,y=y-0.5,z=z}
  end
 end
 return {x=origin.x,y=origin.y,z=origin.z}
end
local function mission_spawn_position(origin, index, mission_id)
 local angle=index*2.399963+mission_id*0.71
 local radius=5+((index+mission_id)%5)
 return ground_position(origin,origin.x+math.cos(angle)*radius,origin.z+math.sin(angle)*radius)
end
local spawn_remaining

function event.missions.start(player, mission_id)
 if not player or not player:is_player() then return false end
 if not event.missions.ENABLED then return false end
 local name=player:get_player_name(); local def=DEFINITIONS[tonumber(mission_id)]
 if not def then return false end
 if not event.registration.is_registered(name) then
  core.chat_send_player(name,"[Christmas Race] Accept event registration before starting missions."); return false
 end
 local all=load_all(); local d=ensure(all,name)
 if d.active then
  -- Pressing the active mission again is the explicit request to respawn it.
  if d.active.id==tonumber(mission_id) then spawn_remaining(player,d); save_all(all); return true end
  core.chat_send_player(name,"[Christmas Race] Finish your active mission first."); return false
 end
 local old=d.missions[tostring(mission_id)] or {completed=false,times=0}
 d.missions[tostring(mission_id)] = old
 d.active={id=tonumber(mission_id),progress=0,spawned=0,kills=0,kill_counts={}}
 local ok=save_all(all); if not ok then d.active=nil; return false end
 local pos=player:get_pos(); local count=0; local rows={}
 local function spawn_one(id, spawn, role)
  local obj=event.entities.spawn(id,spawn,name,tonumber(mission_id))
  if obj then
   if role == "Target" then d.active.spawned=d.active.spawned+1 end
   rows[#rows+1]={name=entity_label(id),pos=spawn,role=role or "Target"}
   return true
  end
  return false
 end
 if tonumber(mission_id)==1 then
  local santa_pos=ground_position(pos,pos.x+4,pos.z+3)
  spawn_one("santa",santa_pos,"Friendly")
  local friend_ids={"duende_bueno","reno"}
  for index,id in ipairs(friend_ids) do
   local friend_pos=ground_position(pos,pos.x+4+index*2,pos.z+3)
   spawn_one(id,friend_pos,"Friendly")
  end
 end
 for _,group in ipairs(def.spawns) do
  for i=1,group.count do
   count=count+1
   local spawn=mission_spawn_position(pos,count,tonumber(mission_id))
   spawn_one(group.id,spawn,"Target")
  end
 end
 save_all(all)
 core.chat_send_player(name,"[Christmas Race] Mission started: "..def.title..".")
 if SHOW_COORDINATES then show_coordinate_table(player,def.title,rows) end
 return true
end

function event.missions.on_entity_killed(npc_id,killer,mission_id,owner)
 if not event.missions.ENABLED then return end
 -- Only NPCs spawned by a mission count (spawn eggs have no owner or id).
 if not mission_id or not owner or owner=="" then return end
 local name=owner
 local all=load_all(); local d=ensure(all,name)
 local active=d.active
 if not active or (mission_id and tonumber(mission_id) ~= tonumber(active.id)) then return end
 local def=DEFINITIONS[active.id]
 if not def or not def.objective[npc_id] then return end
 local mission_key=tostring(active.id)
 local record=d.missions[mission_key] or {completed=false,times=0,points_earned=0}
 record.points_earned=tonumber(record.points_earned) or 0
 active.kills=(active.kills or 0)+1
 active.kill_counts=active.kill_counts or {}
 active.kill_counts[npc_id]=(active.kill_counts[npc_id] or 0)+1
 active.progress=active.kills
 local kill_points=def.points_per_kill or 0
 d.points=d.points+kill_points
 record.points_earned=record.points_earned+kill_points
 local done=active.progress>=def.target
 if done then
  local completion=record.completed and 30 or 300
  d.points=d.points+completion
  record.points_earned=record.points_earned+completion
  record.completed=true; record.times=(record.times or 0)+1; record.last_completed=os.time()
  d.missions[mission_key]=record; d.active=nil
  core.chat_send_player(name,"[Christmas Race] Mission complete: "..def.title.."! Completion bonus: "..completion.." points.")
 else
  d.missions[mission_key]=record
  core.chat_send_player(name,"[Christmas Race] "..def.title..": "..active.progress.."/"..def.target.." | +"..kill_points.." points")
 end
 local ok=save_all(all)
 if not ok then core.log("error","[Christmas Race] Could not save mission progress for "..name) end
end
local function remove_player_mission_entities(name, center)
 if not center then return end
 for _,obj in ipairs(core.get_objects_inside_radius(center, 100)) do
  local lua=obj:get_luaentity()
  if lua and lua._mission_owner==name and lua._mission_id then obj:remove() end
 end
end

spawn_remaining = function(player, d)
 local active=d.active; if not active then return end
 local def=DEFINITIONS[active.id]; if not def then d.active=nil; return end
 local pos=player:get_pos(); local count=0; local rows={}
 active.kill_counts=active.kill_counts or {}
 local function spawn_one(id, spawn, role)
  local obj=event.entities.spawn(id,spawn,player:get_player_name(),active.id)
  if obj then rows[#rows+1]={name=entity_label(id),pos=spawn,role=role or "Target"}; return true end
  return false
 end
 if active.id==1 then
  local present={santa=false,duende_bueno=false,reno=false}
  for _,obj in ipairs(core.get_objects_inside_radius(pos,20)) do
   local lua=obj:get_luaentity()
   if lua and lua._mission_owner==player:get_player_name() then
    for id in pairs(present) do if lua.name=="jc_event:christmas_npc_"..id then present[id]=true end end
   end
  end
  local helper_positions={
   santa=ground_position(pos,pos.x+4,pos.z+3),
   duende_bueno=ground_position(pos,pos.x+6,pos.z+3),
   reno=ground_position(pos,pos.x+8,pos.z+3)
  }
  for _,id in ipairs({"santa","duende_bueno","reno"}) do
   if not present[id] then spawn_one(id,helper_positions[id],"Friendly") end
  end
 end
 local existing_targets = {}
 for _,obj in ipairs(core.get_objects_inside_radius(pos, 20)) do
  local lua=obj:get_luaentity()
  if lua and lua._mission_owner==player:get_player_name() and tonumber(lua._mission_id)==tonumber(active.id) then
   for _,group in ipairs(def.spawns) do
    if lua.name=="jc_event:christmas_npc_"..group.id then
     existing_targets[group.id]=(existing_targets[group.id] or 0)+1
    end
   end
  end
 end
 for _,group in ipairs(def.spawns) do
  local remaining=math.max(0,group.count-(active.kill_counts[group.id] or 0)-(existing_targets[group.id] or 0))
  for i=1,remaining do
   count=count+1
   local spawn=mission_spawn_position(pos,count,active.id)
   spawn_one(group.id,spawn,"Target")
  end
 end
 if SHOW_COORDINATES then show_coordinate_table(player,def.title,rows) end
end

core.register_on_player_receive_fields(function(player, formname, fields)
 if formname ~= COORD_FORM then return false end
 return true
end)

function event.missions.cancel(player)
 if not player or not player:is_player() then return end
 if not event.missions.ENABLED then return end
 local name=player:get_player_name(); local all=load_all(); local d=ensure(all,name)
 remove_player_mission_entities(name,player:get_pos())
 d.active=nil; save_all(all)
 core.chat_send_player(name,"[Christmas Race] Mission cancelled.")
end
function event.missions.get_definitions() return DEFINITIONS end
core.register_on_leaveplayer(function(player)
 local name=player:get_player_name(); local all=load_all(); local d=ensure(all,name)
 remove_player_mission_entities(name,player:get_pos())
 save_all(all)
end)
core.register_chatcommand("jcr_missions",{description="Open Christmas Race missions.",func=function(name)
 local p=core.get_player_by_name(name); if not p then return false,"Player not found." end
 if event.show_missions then event.show_missions(p) end
 return true,"Opening Christmas missions."
end})
core.log("action","[Christmas Race] Six mission definitions loaded.")
