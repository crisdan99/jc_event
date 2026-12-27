-- Explicit registration for the duende_bueno NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "duende_bueno",
    model = "jce_npc_duende_bueno.glb",
    texture = "jce_npc_duende_bueno.png",
    voice = "jce_npc_duende_bueno_voz",
    attack = "jce_npc_duende_bueno_ataque",
    hp = 20,
    collisionbox = nil,
    friendly = true,
})
core.register_entity(entity_name, definition)
event.entities.registered["duende_bueno"]=entity_name
event.entities.register_spawn_item("duende_bueno", "Friendly Elf", "jce_npc_duende_bueno_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
