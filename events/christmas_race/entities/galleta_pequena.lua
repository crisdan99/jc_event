-- Explicit registration for the galleta_pequena NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "galleta_pequena",
    model = "jce_npc_galleta_pequena.glb",
    texture = "jce_npc_galleta_pequena.png",
    voice = "jce_npc_galleta_pequena_voz",
    attack = "jce_npc_galleta_pequena_ataque",
    hp = 12,
    collisionbox = nil,
    speed = 2.8,
    cookie_damage = true,
})
core.register_entity(entity_name, definition)
event.entities.registered["galleta_pequena"]=entity_name
event.entities.register_spawn_item("galleta_pequena", "Small Evil Cookie", "jce_npc_galleta_pequena_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
