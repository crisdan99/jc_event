-- Explicit registration for the golem_nieve NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "golem_nieve",
    model = "jce_npc_golem_nieve.glb",
    texture = "jce_npc_golem_nieve.png",
    voice = "jce_npc_golem_nieve_voz",
    attack = "jce_npc_golem_nieve_ataque",
    hp = 35,
    collisionbox = nil,
    speed = 1.8,
    damage = 3,
})
core.register_entity(entity_name, definition)
event.entities.registered["golem_nieve"]=entity_name
event.entities.register_spawn_item("golem_nieve", "Snow Golem", "jce_npc_golem_nieve_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
