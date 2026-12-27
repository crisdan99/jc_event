-- JUST-CRAFT CHRISTMAS RACE 2026 - image based player screens.
local event = jc_event.events["christmas_race"]
if not event then return end
local MAIN="christmas_race:dashboard"
local DAILY="christmas_race:daily_rewards"
local SPECIAL="christmas_race:special_rewards"
local function esc(v) return core.formspec_escape(tostring(v or "")) end

local function player_info(name)
 local registered=event.registration and event.registration.is_registered(name)
 local rewards=event.rewards and event.rewards.get_status(name) or {daily_claimed=false}
 local missions=event.missions and event.missions.get_status(name) or {points=0,missions={}}
 local day=event.state and event.state.get_day_index() or 0
 local remaining=event.state and event.state.get_remaining() or 0
 local progress=0; local position="N/A"
 if registered and event.registration.get_players then
  for index,data in ipairs(event.registration.get_players()) do
   if data.name==name then progress=tonumber(data.progress) or 0; position=index; break end
  end
 end
 local event_status=event.state and event.state.get() or "unknown"
 return registered,rewards,missions,day,remaining,progress,position,event_status
end

function event.build_main_formspec(player)
 local name=player:get_player_name(); local registered,rewards,missions,day,remaining,progress,position,event_status=player_info(name)
 local day_label=day>0 and ("DAY "..day.." / 3") or "EVENT NOT STARTED"
 local fs={"formspec_version[6]","size[16,10]","no_prepend[]","bgcolor[#00000000;true]",
  "image[0,0;16,10;jce_pantalla_principal.png]",
  "style_type[label;textcolor=#ffffff;font_size=10]",
  "label[5.6,0.98;JUST-CRAFT CHRISTMAS RACE 2026]",
  "style_type[label;textcolor=#202020;font_size=10]","style_type[button;textcolor=#ffffff;font_size=10]",
  "label[1.2,2.25;PLAYER: "..esc(name).."]",
  "label[1.2,2.85;STATUS: "..(registered and "REGISTERED" or "NOT REGISTERED").."]",
  "label[1.2,3.45;"..day_label.."]",
  "label[1.2,4.05;MISSION POINTS: "..missions.points.."]",
  "label[1.2,4.65;DAILY REWARD: "..(rewards.daily_claimed and "CLAIMED" or "AVAILABLE").."]",
  "label[1.2,5.25;EVENT TIME LEFT: "..math.floor(remaining/3600).."h "..math.floor((remaining%3600)/60).."m]",
  "label[1.2,5.85;ENDS: "..event.state.format_end().."]",
  "label[1.2,6.45;EVENT STATUS: "..esc(event_status).."]",
  "label[8.3,2.25;HOW TO PLAY]",
  "label[8.3,2.85;1. Press JOIN EVENT.]",
  "label[8.3,3.45;2. Log in each event day.]",
  "label[8.3,4.05;3. Gifts arrive when you join.]",
  "label[8.3,4.65;   Or press DAILY REWARDS.]",
  "label[8.3,5.25;4. Missions: "..(event.missions.ENABLED and "earn points to shop." or "coming soon.").."]",
  "label[8.3,5.85;Commands: /jcr_help]",
  "button[1.0,7.95;3.0,1.1;open_daily;DAILY REWARDS]",
  "button[4.3,7.95;3.0,1.1;open_special;"..(event.missions.ENABLED and "MISSIONS & SHOP" or "MISSIONS (SOON)").."]",
  "button[7.6,7.95;2.8,1.1;register_event;JOIN EVENT]",
  "button[10.7,7.95;3.0,1.1;refresh_home;REFRESH]"}
 fs[#fs+1]="button_exit[13.9,9.15;1.5,0.55;close;CLOSE]"
 return table.concat(fs)
end

function event.show_dashboard(player)
 if not player or not player:is_player() then return false end
 local name=player:get_player_name()
 local consent=event.registration and event.registration.get_consent(name)
 if event.state and event.state.is_active() and consent==nil then event.registration.show_consent(player); return false end
 if consent=="rejected" then return false end
 core.show_formspec(name,MAIN,event.build_main_formspec(player))
 return true
end

local CLASS_C={
 {name="Candy Pickaxe",item="jc_event:candy_pickaxe",image="jce_candy_pickaxe.png",cost=3000},
 {name="Glacial Oath Sword",item="jc_event:jc_glacial_oath",image="jce_glacial_oath.png",cost=4000},
 {name="Arctic Veil Potion",item="jc_event:arctic_veil_potion",image="jce_arctic_veil_potion.png",cost=400},
 {name="Frost Burst Ball",item="jc_event:frost_burst_ball",image="jce_frost_burst_ball.png",cost=2000},
}
event.class_c_shop=CLASS_C

function event.show_daily_rewards(player)
 if not player or not player:is_player() then return false end
 local name=player:get_player_name()
 local consent=event.registration.get_consent(name)
 if event.state.is_active() and consent==nil then event.registration.show_consent(player); return false end
 if consent=="rejected" then return false end
 local status=event.rewards.get_status(name)
 local fs={"formspec_version[6]","size[16,10]","no_prepend[]","bgcolor[#00000000;true]",
  "image[0,0;16,10;jce_pantalla_diarias.png]",
  "style_type[label;textcolor=#ffffff;font_size=10]",
  "label[6.9,0.98;DAILY REWARDS]",
  "style_type[label;textcolor=#102a3a;font_size=10]","style_type[button;textcolor=#ffffff;font_size=10]",
  "label[1.2,2.3;TODAY'S REWARDS - DAY "..math.max(1,event.state.get_day_index()).."]",
  "item_image[1.6,2.8;1.6,1.6;"..status.items[1].item.."]",
  "label[1.2,4.65;1 x "..esc(status.items[1].name).."]",
  "item_image[6.0,2.8;1.6,1.6;"..status.items[2].item.."]",
  "label[5.6,4.65;1 x "..esc(status.items[2].name).."]",
  "label[10.2,3.25;ONE OF EACH, ONCE A DAY]",
  "label[1.2,5.3;Sent when you join.]",
  "label[10.2,3.85;STATUS: "..(status.daily_claimed and "CLAIMED" or "AVAILABLE").."]",
  "label[1.2,6.05;THREE-DAY EVENT PROGRESS]",
  "button[1.0,7.95;3.0,1.1;back_home;BACK HOME]"}
 local current_day=event.state.get_day_index()
 for day=1,3 do
  local x=1.2+(day-1)*4.6
  local fill=(current_day>=day) and "#237B45" or "#B7C8D0"
  fs[#fs+1]="box["..x..",6.45;4.4,0.42;"..fill.."]"
  fs[#fs+1]="label["..(x+1.8)..",6.66;DAY "..day.."]"
 end
 if not status.daily_claimed then fs[#fs+1]="button[5.0,5.1;4.0,0.85;claim_daily;CLAIM REWARD]" end
 core.show_formspec(name,DAILY,table.concat(fs)); return true
end

local function show_not_enough(player)
 local name=player:get_player_name()
 core.show_formspec(name,"christmas_race:not_enough_points",table.concat({
  "formspec_version[6]","size[5,2.5]","bgcolor[#171717;true]",
  "label[0.8,0.65;Not enough points!]",
  "button_exit[1.5,1.45;2,0.7;ok;OK]"}))
end

function event.show_special_rewards(player)
 if not player or not player:is_player() then return false end
 local name=player:get_player_name()
 local consent=event.registration.get_consent(name)
 if event.state.is_active() and consent==nil then event.registration.show_consent(player); return false end
 if consent=="rejected" then return false end
 if not event.missions.ENABLED then return event.show_missions(player) end
 local state=event.missions.get_status(name)
 local defs=event.missions.get_definitions()
 local fs={"formspec_version[6]","size[16,10]","no_prepend[]","bgcolor[#00000000;true]",
  "image[0,0;16,10;jce_pantalla_especial.png]",
  "style_type[label;textcolor=#ffffff;font_size=10]",
  "label[5.5,0.98;SPECIAL REWARDS & MISSIONS]",
  "style_type[label;textcolor=#202020;font_size=10]","style_type[button;textcolor=#ffffff;font_size=10]",
  "label[1.0,2.05;MISSION POINTS: "..state.points.."]",
  "label[1.0,2.48;MISSIONS]"}
 local enabled=event.missions.ENABLED
 if not enabled then fs[#fs+1]="label[1.0,3.1;Coming Soon]" end
 for id=1,(enabled and 6 or 0) do
  local def=defs[id]; local rec=state.missions[tostring(id)] or {completed=false,times=0}
  local y=2.85+(id-1)*0.72
  local is_active=state.active and state.active.id==id
  local progress=is_active and (state.active.progress.."/"..def.target.." IN PROGRESS") or (rec.completed and ("COMPLETED x"..(rec.times or 1)) or "NOT STARTED")
  local earned=tonumber(rec.points_earned) or 0
  fs[#fs+1]="label[1.0,"..y..";"..id..". "..esc(def.title).."]"
  fs[#fs+1]="label[1.0,"..(y+0.27)..";"..esc(progress).." | POINTS EARNED: "..earned.."]"
  fs[#fs+1]="button[7.3,"..(y-0.12)..";1.8,0.52;mission_"..id..";"..(is_active and "ACTIVE" or "START").."]"
 end
 fs[#fs+1]="label[9.4,2.48;CLASS C REWARD SHOP]"
 for i,item in ipairs(CLASS_C) do
  local col=(i-1)%2; local row=math.floor((i-1)/2); local x=9.2+col*3.0; local y=2.95+row*2.05
  fs[#fs+1]="image_button["..x..","..y..";1.0,1.0;"..item.image..";buy_"..i..";]"
  fs[#fs+1]="label["..(x+1.05)..","..(y+0.15)..";"..esc(item.name).."]"
  fs[#fs+1]="label["..(x+1.05)..","..(y+0.62)..";"..item.cost.." points]"
 end
 fs[#fs+1]="button[1.0,7.95;3.0,1.1;back_home;BACK HOME]"
 if enabled then fs[#fs+1]="button[4.3,7.95;3.0,1.1;cancel_mission;CANCEL MISSION]" end
 core.show_formspec(name,SPECIAL,table.concat(fs)); return true
end

local COMING_SOON="christmas_race:missions_coming_soon"
function event.show_missions(player)
 if not event.missions.ENABLED then
  core.show_formspec(player:get_player_name(),COMING_SOON,table.concat({
   "formspec_version[6]","size[7,3.4]","bgcolor[#171717;true]",
   "label[0.8,0.8;Missions are coming soon.]",
   "label[0.8,1.4;The points shop opens with them.]",
   "button[2.2,2.3;2.6,0.75;ok;OK]"}))
  return true
 end
 return event.show_special_rewards(player)
end

local function deliver(player,item)
 local stack=ItemStack(item); if stack:is_empty() then return false end
 local inv=player:get_inventory(); local leftover=inv:add_item("main",stack)
 if not leftover:is_empty() then core.add_item(player:get_pos(),leftover) end
 return true
end

local function handle_special(player,fields)
 local name=player:get_player_name()
 for i,item in ipairs(CLASS_C) do
  if fields["buy_"..i] then
   local state=event.missions.get_status(name)
   if state.points < item.cost then show_not_enough(player); return true end
   local stack=ItemStack(item.item)
   if stack:is_empty() then core.chat_send_player(name,"[Christmas Race] This item is unavailable."); event.show_special_rewards(player); return true end
   local all=event.storage.load("mission_players",{}); local d=all[name]
   if not d then return true end
   local old=d.points; d.points=old-item.cost
   local ok=event.storage.save("mission_players",all)
   if not ok then d.points=old; core.chat_send_player(name,"[Christmas Race] Purchase could not be saved."); return true end
   deliver(player,item.item); event.show_special_rewards(player); return true
  end
 end
 for id=1,6 do
  if fields["mission_"..id] then
   local started = event.missions.start(player,id)
   if not started then event.show_special_rewards(player) end
   return true
  end
 end
 if fields.cancel_mission then event.missions.cancel(player); event.show_special_rewards(player); return true end
 return false
end

local function route_fields(player,formname,fields)
 local name=player:get_player_name()
 if (formname==MAIN or formname==DAILY or formname==SPECIAL)
 and event.state and event.state.is_active() then
  local consent=event.registration.get_consent(name)
  if consent==nil then event.registration.show_consent(player); return true end
  if consent=="rejected" then return true end
 end
 if formname==MAIN then
  if fields.open_daily then event.show_daily_rewards(player)
  elseif fields.open_special then event.show_missions(player)
  elseif fields.register_event then
   if event.registration.get_consent(name)==nil then event.registration.show_consent(player)
   elseif not event.registration.is_registered(name) then
    local ok,msg=event.registration.register(name); core.chat_send_player(name,"[Christmas Race] "..msg); event.show_dashboard(player)
   else event.show_dashboard(player) end
  elseif fields.refresh_home then event.show_dashboard(player) end
  return true
 elseif formname==DAILY then
  if fields.claim_daily then local ok,msg=event.rewards.claim_daily(player); core.chat_send_player(name,"[Christmas Race] "..msg); event.show_daily_rewards(player)
  elseif fields.back_home or fields.quit then event.show_dashboard(player) end
  return true
 elseif formname==SPECIAL then
  if fields.back_home or fields.quit then event.show_dashboard(player); return true end
  handle_special(player,fields); return true
 elseif formname==COMING_SOON then
  if fields.ok or fields.quit then event.show_dashboard(player) end
  return true
 elseif formname=="christmas_race:not_enough_points" then
  if fields.quit or fields.ok then event.show_special_rewards(player) end
  return true
 end
 return false
end
core.register_on_player_receive_fields(route_fields)

-- The dashboard is opened only through its event commands or event buttons.
-- The player inventory formspec is intentionally left untouched.

-- Existing commands are retained and routed to the image screens.
core.register_chatcommand("jcr_dashboard",{description="Open the Christmas Race dashboard.",func=function(name)
 local p=core.get_player_by_name(name); if not p then return false,"Player not found." end
 event.show_dashboard(p); return true,"Dashboard opened."
end})
core.register_chatcommand("jcr_special",{description="Open Christmas missions and rewards.",func=function(name)
 local p=core.get_player_by_name(name); if not p then return false,"Player not found." end
 event.show_special_rewards(p); return true,"Special rewards opened."
end})
core.register_chatcommand("jcr_daily",{description="Open Christmas daily rewards.",func=function(name)
 local p=core.get_player_by_name(name); if not p then return false,"Player not found." end
 event.show_daily_rewards(p); return true,"Daily rewards opened."
end})
core.log("action","[Christmas Race] Image-based dashboard, daily rewards and mission shop loaded.")
