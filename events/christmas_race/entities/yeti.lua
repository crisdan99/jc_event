-- Explicit registration for the yeti NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "yeti",
    model = "jce_npc_yeti.glb",
    texture = "jce_npc_yeti.png",
    voice = "jce_npc_yeti_voz",
    attack = "jce_npc_yeti_ataque",
    hp = 200,
    spell = {texture = "jce_spell_snow.png", damage = 4, every = 6},
    collisionbox = nil,
    speed = 2.0,
    damage = 2,
    freeze = true,
})
core.register_entity(entity_name, definition)
event.entities.registered["yeti"]=entity_name
event.entities.register_spawn_item("yeti", "Yeti", "jce_npc_yeti_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
