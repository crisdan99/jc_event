-- Explicit registration for the arlo NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "arlo",
    model = "jce_npc_arlo.glb",
    texture = "jce_npc_arlo.png",
    voice = "jce_npc_arlo_voz",
    attack = "jce_npc_arlo_ataque",
    hp = 42,
    collisionbox = nil,
    speed = 2.7,
    damage = 3,
    freeze = true,
    death_spawn = {id = "galleta_pequena", count = 25},
})
core.register_entity(entity_name, definition)
event.entities.registered["arlo"]=entity_name
event.entities.register_spawn_item("arlo", "Alorn", "jce_npc_arlo_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
