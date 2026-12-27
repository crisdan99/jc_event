-- Explicit registration for the reno NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "reno",
    model = "jce_npc_reno.glb",
    texture = "jce_npc_reno.png",
    voice = "jce_npc_reno_voz",
    attack = "jce_npc_reno_ataque",
    hp = 20,
    collisionbox = nil,
    friendly = true,
})
core.register_entity(entity_name, definition)
event.entities.registered["reno"]=entity_name
event.entities.register_spawn_item("reno", "Christmas Reindeer", "jce_npc_reno_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
