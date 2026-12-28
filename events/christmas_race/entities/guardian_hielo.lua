-- Explicit registration for the guardian_hielo NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "guardian_hielo",
    model = "jce_npc_guardian_hielo.glb",
    texture = "jce_npc_guardian_hielo.png",
    voice = "jce_npc_guardian_hielo_voz",
    attack = "jce_npc_guardian_hielo_ataque",
    hp = 200,
    spell = {texture = "jce_spell_ice.png", damage = 5, every = 7},
    collisionbox = nil,
    speed = 2.0,
    damage = 3,
    freeze = true,
})
core.register_entity(entity_name, definition)
event.entities.registered["guardian_hielo"]=entity_name
event.entities.register_spawn_item("guardian_hielo", "Ice Guardian", "jce_npc_guardian_hielo_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
