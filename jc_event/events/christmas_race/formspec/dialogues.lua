-- Christmas Race NPC dialogue screens.
local event = jc_event.events["christmas_race"]
if not event then return end

event.dialogues = event.dialogues or {}
local dialogues = {
 santa = {name="Santa Claus", image="jce_dialogo_santa.png", lines={
  "Welcome to Just-Craft, adventurer! Christmas needs your help.",
  "The cookie creatures have escaped from the workshop.",
  "The rebel elves are trying to take control of the North Pole.",
  "Find the brave helpers and complete the six missions.",
  "Earn mission points and exchange them for special Class C items.",
  "I will stay here and guide you. Good luck!"}},
 arlo = {name="Alorn", image="jce_dialogo_arlo.png", lines={
  "You found me. I am Alorn, and the ice answers to my command.",
  "The North Pole will belong to me when the last bell falls silent.",
  "My frost magic can slow even the bravest adventurer.",
  "Come after me if you think you can stop the winter spell.",
  "The guardian of ice is stronger than you expect."}},
 duende_bueno = {name="Friendly Elf", image="jce_dialogo_duende_bueno.png", lines={
  "Hello! I am one of Santa's helpers.",
  "Some elves have joined Alorn and turned against the workshop.",
  "Please protect Santa while we repair the sleigh.",
  "The yetis have been seen near the frozen caves.",
  "Every completed mission brings us closer to saving Christmas."}},
 duende_malvado = {name="Rebel Elf", image="jce_dialogo_duende_malvado.png", lines={
  "Stay away from Santa! The workshop belongs to us now.",
  "Alorn promised us a kingdom beneath the ice.",
  "Our poison will weaken anyone who gets too close.",
  "You cannot stop all of us.",
  "The guardian is waiting beyond the snowfields."}},
 galleta_grande = {name="Giant Evil Cookie", image="jce_dialogo_galleta_grande.png", lines={
  "Crack! The workshop made me too powerful.",
  "The little cookies are running wild behind me.",
  "We were baked to guard Alorn's stolen presents.",
  "You will not reach Santa without a fight.",
  "The smell of gingerbread will lead you to our lair."}},
 galleta_pequena = {name="Evil Cookie", image="jce_dialogo_galleta_pequena.png", lines={
  "Crunch! You are not on the nice list.",
  "Alorn gave us a mission: stop every visitor.",
  "There are more of us hiding in the snow.",
  "We may be small, but we are quick.",
  "You will never reach the Christmas tree!"}},
 golem_nieve = {name="Snow Golem", image="jce_dialogo_golem_nieve.png", lines={
  "I was built to protect the frozen gate.",
  "The cold has changed my orders.",
  "The guardian of ice commands the snowfields.",
  "Only a determined adventurer can pass.",
  "The final storm is gathering."}},
 guardian_hielo = {name="Ice Guardian", image="jce_dialogo_guardian_hielo.png", lines={
  "I am the ancient guardian of the frozen North.",
  "Alorn awakened me with a forbidden winter spell.",
  "My touch can freeze the ground beneath your feet.",
  "Prove your courage before you challenge the final storm.",
  "Christmas will not return until the ice is broken."}},
 reno = {name="Christmas Reindeer", image="jce_dialogo_reno.png", lines={
  "Welcome, traveler! I usually pull Santa's sleigh.",
  "The sleigh is ready, but the route is blocked.",
  "The rebel elves have hidden the guiding bells.",
  "The yetis guard the icy mountain path.",
  "Help Santa and I will lead the way home."}},
 yeti = {name="Yeti", image="jce_dialogo_yeti.png", lines={
  "Grrrr! The mountain belongs to the yetis.",
  "Our icy breath can freeze anyone who comes close.",
  "Alorn promised us an endless winter.",
  "Three of us guard the highest frozen ridge.",
  "Turn back before the storm finds you."}}
}
local active = {}
local FORM = "christmas_race:npc_dialogue"

local function wrap_dialogue(text, limit)
    limit = limit or 29
    local words = {}
    for word in tostring(text):gmatch("%S+") do
        words[#words + 1] = word
    end
    local lines, current = {}, ""
    for _, word in ipairs(words) do
        while #word > limit do
            local piece = word:sub(1, limit - 1) .. "-"
            if current ~= "" then
                lines[#lines + 1] = current
                current = ""
            end
            lines[#lines + 1] = piece
            word = word:sub(limit)
        end
        local candidate = current == "" and word or (current .. " " .. word)
        if #candidate > limit then
            if current ~= "" then lines[#lines + 1] = current end
            current = word
        else
            current = candidate
        end
    end
    if current ~= "" then lines[#lines + 1] = current end
    return table.concat(lines, "\n")
end

local function show_line(player, id, index)
    local data = dialogues[id]
    if not data then return false end
    index = math.max(1, math.min(index, #data.lines))
    active[player:get_player_name()] = {id=id, index=index}

    -- Positions follow the name and text panels painted in the dialogue art.
    local fs = {
        "formspec_version[6]",
        "size[16,10]",
        "position[0.5,0.5]",
        "anchor[0.5,0.5]",
        "no_prepend[]",
        "bgcolor[#00000000;true]",
        "image[0,0;16,10;" .. data.image .. "]",
        "style_type[label;textcolor=#ffffff;font_size=*1.2]",
        "style_type[button;font_size=9]",
        "label[5.4,4.75;" .. core.formspec_escape(data.name) .. "]",
        "style_type[label;font_size=*1.5]"
    }
    local y = 6.65
    for line in wrap_dialogue(data.lines[index], 29):gmatch("[^\n]+") do
        fs[#fs + 1] = "label[1.1," .. y .. ";" .. core.formspec_escape(line) .. "]"
        y = y + 0.55
    end
    fs[#fs + 1] = "style_type[label;font_size=*1]"
    fs[#fs + 1] = "label[13.9,6.65;" .. index .. " / " .. #data.lines .. "]"
    if index > 1 then
        fs[#fs + 1] = "button[5.0,8.35;2.4,0.75;previous;Previous]"
    end
    if index < #data.lines then
        fs[#fs + 1] = "button[8.0,8.35;2.4,0.75;next;Next]"
    end
    fs[#fs + 1] = "button_exit[12.0,8.35;2.0,0.75;close;Close]"
    core.show_formspec(player:get_player_name(), FORM, table.concat(fs))
    return true
end

function event.dialogues.show(player, id)
    return show_line(player, id, 1)
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= FORM then return false end
    local name = player:get_player_name()
    local state = active[name]
    if state and fields.next then
        show_line(player, state.id, state.index + 1)
    elseif state and fields.previous then
        show_line(player, state.id, state.index - 1)
    end
    if fields.quit or fields.close then active[name] = nil end
    return true
end)
