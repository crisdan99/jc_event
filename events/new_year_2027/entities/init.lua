-- JC New Year 2027: entity system. Final entities are still to be defined.
local event = jc_event.events["new_year_2027"]

event.entities = {registered = {}}

-- Usage later: event.entities.register("id", definition)
function event.entities.register(id, definition)
    local name = "jc_event:jc_new_year_npc_" .. id
    core.register_entity(name, definition)
    event.entities.registered[id] = name
    return name
end
