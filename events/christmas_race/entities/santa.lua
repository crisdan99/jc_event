-- Explicit registration for the santa NPC.
local event = jc_event.events["christmas_race"]
if not event or not event.entities then return end
local entity_name, definition = event.entities.build_definition({
    id = "santa",
    model = "jce_npc_santa.glb",
    texture = "jce_npc_santa.png",
    voice = "jce_npc_santa_voz",
    attack = nil,
    hp = 100,
    collisionbox = nil,
    friendly = true,
    invulnerable = true,
})
core.register_entity(entity_name, definition)
event.entities.registered["santa"]=entity_name
event.entities.register_spawn_item("santa", "Santa Claus", "jce_npc_santa_huevo.png")
core.log("action", "[Christmas Race] Entity registered: "..entity_name)
