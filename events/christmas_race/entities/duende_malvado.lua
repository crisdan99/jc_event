-- Explicit registration for the duende_malvado NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "duende_malvado",
    model = "jce_npc_duende_malvado.glb",
    texture = "jce_npc_duende_malvado.png",
    voice = "jce_npc_duende_malvado_voz",
    attack = "jce_npc_duende_malvado_ataque",
    hp = 20,
    collisionbox = nil,
    speed = 2.5,
    damage = 2,
    poison = true,
})
core.register_entity(entity_name, definition)
event.entities.registered["duende_malvado"]=entity_name
event.entities.register_spawn_item("duende_malvado", "Rebel Elf", "jce_npc_duende_malvado_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
