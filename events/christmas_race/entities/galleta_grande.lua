-- Explicit registration for the galleta_grande NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "galleta_grande",
    model = "jce_npc_galleta_grande.glb",
    texture = "jce_npc_galleta_grande.png",
    voice = "jce_npc_galleta_grande_voz",
    attack = "jce_npc_galleta_grande_ataque",
    hp = 24,
    collisionbox = nil,
    speed = 2.0,
    cookie_damage = true,
})
core.register_entity(entity_name, definition)
event.entities.registered["galleta_grande"]=entity_name
event.entities.register_spawn_item("galleta_grande", "Large Evil Cookie", "jce_npc_galleta_grande_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
