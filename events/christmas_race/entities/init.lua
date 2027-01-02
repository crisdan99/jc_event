-- JUST-CRAFT CHRISTMAS RACE 2026
-- Shared animated NPC registration and behavior.
local event = jc_event.events["christmas_race"]
if not event then return end

event.entities = event.entities or {}
event.entities.registered = event.entities.registered or {}

local function sound_at(self, sound, gain)
    if not sound or not self.object then return end
    local pos = self.object:get_pos()
    if pos then
        core.sound_play(sound, {pos = pos, gain = gain or 0.65,
            max_hear_distance = 20}, true)
    end
end

local function apply_freeze(player, seconds)
    local name = player:get_player_name()
    event.entities.frozen = event.entities.frozen or {}
    local until_time = core.get_gametime() + seconds
    event.entities.frozen[name] = math.max(event.entities.frozen[name] or 0, until_time)
    event.entities.freeze_original = event.entities.freeze_original or {}
    if not event.entities.freeze_original[name] then
        event.entities.freeze_original[name] = player:get_physics_override()
    end
    player:set_physics_override({speed = 0.2, jump = 0.2, sneak = 0.2})
    core.chat_send_player(name, "[Christmas Race] You are frozen for 20 seconds!")
end

local function player_is_frozen(player)
    local frozen = event.entities.frozen or {}
    local until_time = frozen[player:get_player_name()] or 0
    return until_time > core.get_gametime()
end

-- Jump when a one-node step blocks the way and there is room on top of it.
local JUMP_SPEED = 5.5 -- reaches about 1.5 nodes

local function solid(x, y, z)
    local node = core.get_node_or_nil({x = x, y = y, z = z})
    local def = node and core.registered_nodes[node.name]
    return def ~= nil and def.walkable ~= false
end

local function jump_speed(self, pos, dir, moveresult, vy)
    local grounded
    if moveresult then
        grounded = moveresult.touching_ground
    else
        grounded = math.abs(vy) < 0.05
    end
    if not grounded or (dir.x == 0 and dir.z == 0) then return vy end
    local box = (self._cfg and self._cfg.collisionbox) or {0, 0, 0, 0.35}
    local reach = box[4] + 0.35
    local x = math.floor(pos.x + dir.x * reach + 0.5)
    local y = math.floor(pos.y + 1.0)
    local z = math.floor(pos.z + dir.z * reach + 0.5)
    if solid(x, y, z) and not solid(x, y + 1, z) then
        return JUMP_SPEED
    end
    return vy
end

-- Spell: marks where the player stands, lands one second later. Moving dodges it.
local function cast_spell(self, pos, target)
    local spell = self._cfg.spell
    local name = target:get_player_name()
    local aim = target:get_pos()
    local from = {x = pos.x, y = pos.y + 1.4, z = pos.z}
    local speed = {x = aim.x - from.x, y = aim.y + 0.8 - from.y, z = aim.z - from.z}
    if core.add_particlespawner then
        core.add_particlespawner({amount = 45, time = 0.4,
            minpos = from, maxpos = from, minvel = speed, maxvel = speed,
            minexptime = 1, maxexptime = 1, minsize = 2, maxsize = 4,
            texture = spell.texture, glow = 14})
    end
    sound_at(self, self._cfg.attack or self._cfg.voice, 0.9)
    core.after(1.0, function()
        local player = core.get_player_by_name(name)
        if not player or not self.object:get_pos() then return end
        local now = player:get_pos()
        if vector.distance(now, aim) <= 2 then
            player:set_hp(math.max(0, player:get_hp() - spell.damage))
        end
    end)
end

-- Alorn breaks into mini cookies. They give no points and hit softly.
local mini_hit = {}
local function burst(owner, pos, plan)
    core.after(0.1, function()
        local name = event.entities.registered[plan.id]
        if not name then return end
        for i = 1, plan.count do
            local angle = i * 2.399963
            local radius = 1.5 + (i % 5)
            local spot = {x = pos.x + math.cos(angle) * radius, y = pos.y + 0.3,
                z = pos.z + math.sin(angle) * radius}
            -- Added directly: the per-chunk limit would cut the group short.
            local object = core.add_entity(spot, name)
            local lua = object and object:get_luaentity()
            if lua then
                lua._mission_owner = owner
                lua._mini = true
                if object.set_properties then
                    object:set_properties({visual_size = {x = 0.55, y = 0.55},
                        collisionbox = {-0.2, 0, -0.2, 0.2, 0.9, 0.2},
                        selectionbox = {-0.2, 0, -0.2, 0.2, 0.9, 0.2}})
                end
            end
        end
    end)
end

-- Full names written out so they can be found with grep.
local NPC_NAMES = {
    arlo = "jc_event:christmas_npc_arlo",
    duende_bueno = "jc_event:christmas_npc_duende_bueno",
    duende_malvado = "jc_event:christmas_npc_duende_malvado",
    galleta_grande = "jc_event:christmas_npc_galleta_grande",
    galleta_pequena = "jc_event:christmas_npc_galleta_pequena",
    golem_nieve = "jc_event:christmas_npc_golem_nieve",
    guardian_hielo = "jc_event:christmas_npc_guardian_hielo",
    reno = "jc_event:christmas_npc_reno",
    santa = "jc_event:christmas_npc_santa",
    yeti = "jc_event:christmas_npc_yeti",
}
local EGG_NAMES = {
    arlo = "jc_event:christmas_npc_arlo_spawn_egg",
    duende_bueno = "jc_event:christmas_npc_duende_bueno_spawn_egg",
    duende_malvado = "jc_event:christmas_npc_duende_malvado_spawn_egg",
    galleta_grande = "jc_event:christmas_npc_galleta_grande_spawn_egg",
    galleta_pequena = "jc_event:christmas_npc_galleta_pequena_spawn_egg",
    golem_nieve = "jc_event:christmas_npc_golem_nieve_spawn_egg",
    guardian_hielo = "jc_event:christmas_npc_guardian_hielo_spawn_egg",
    reno = "jc_event:christmas_npc_reno_spawn_egg",
    santa = "jc_event:christmas_npc_santa_spawn_egg",
    yeti = "jc_event:christmas_npc_yeti_spawn_egg",
}

function event.entities.build_definition(cfg)
    local entity_name = NPC_NAMES[cfg.id]
    local definition = {
        initial_properties = {
            physical = true,
            collide_with_objects = true,
            collisionbox = cfg.collisionbox or {-0.35, 0, -0.35, 0.35, 1.6, 0.35},
            selectionbox = cfg.collisionbox or {-0.35, 0, -0.35, 0.35, 1.6, 0.35},
            visual = "mesh",
            mesh = cfg.model,
            textures = {cfg.texture},
            visual_size = cfg.visual_size or {x = 1, y = 1},
            hp_max = cfg.hp or 20,
            static_save = false,
            makes_footstep_sound = false,
        },
        _cfg = cfg,
        _voice_timer = 0,
        _attack_timer = 0,
        _poison_contact = 0,
        _poison_timer = 0,
        _poisoned_until = 0,
        _freeze_timer = 0,
        _death_handled = false,
        _spawned_at = 0,
        _wander_timer = 0,
        _wander_duration = 0,
        _wander_direction = {x = 0, z = 0},

        on_activate = function(self, staticdata)
            self._voice_timer = 0
            self._attack_timer = 0
            self._poison_contact = 0
            self._poison_timer = 0
            self._poisoned_until = 0
            self._freeze_timer = 0
            self._death_handled = false
            self._spawned_at = core.get_gametime()
            self._wander_timer = 0
            self._wander_duration = 0
            self._wander_direction = {x = 0, z = 0}
            if cfg.invulnerable then
                self.object:set_armor_groups({immortal = 1})
            else
                self.object:set_armor_groups({fleshy = 100})
            end
            -- The supplied GLB animation track is named "anim" and lasts 8 seconds.
            if self.object.set_acceleration then
                self.object:set_acceleration({x = 0, y = -9.81, z = 0})
            end
            local animated = false
            if self.object.play_animation then
                animated = pcall(self.object.play_animation, self.object, "anim", {
                    min_frame = 0, max_frame = 8, speed = 1.0, loop = true
                })
            end
            -- Older clients/servers use the legacy single-timeline interface.
            if not animated and self.object.set_animation then
                pcall(self.object.set_animation, self.object,
                    {x = 0, y = 8}, 1.0, 0, true)
            end
        end,

        get_staticdata = function(self) return "" end,

        on_rightclick = function(self, clicker)
            if clicker and clicker:is_player() then
                sound_at(self, cfg.voice, 0.8)
                if event.dialogues and event.dialogues.show then
                    event.dialogues.show(clicker, cfg.id)
                end
            end
        end,

        on_punch = function(self, puncher, time_from_last_punch, tool_capabilities, dir, damage)
            if cfg.friendly then
                sound_at(self, cfg.voice, 0.7)
                return
            end
            sound_at(self, cfg.attack or cfg.voice, 0.85)
            -- Fallback death accounting for engines where on_death is not called.
            if puncher and puncher:is_player() then
                local object = self.object
                local where = object:get_pos()
                core.after(0.15, function()
                    if object and (not object:get_pos() or object:get_hp() <= 0)
                    and self._death_handled ~= true then
                        self._death_handled = true
                        if cfg.death_spawn and where then
                            burst(self._mission_owner, where, cfg.death_spawn)
                        end
                        if event.missions and event.missions.on_entity_killed then
                            event.missions.on_entity_killed(cfg.id, puncher,
                                self._mission_id, self._mission_owner)
                        end
                    end
                end)
            end
        end,

        on_death = function(self, killer)
            if self._death_handled then return end
            self._death_handled = true
            local where = self.object:get_pos()
            if cfg.death_spawn and where then
                burst(self._mission_owner, where, cfg.death_spawn)
            end
            if (killer and killer:is_player() or self._mission_owner)
                and event.missions and event.missions.on_entity_killed then
                event.missions.on_entity_killed(cfg.id, killer,
                    self._mission_id, self._mission_owner)
            end
        end,

        on_step = function(self, dtime, moveresult)
            local pos = self.object:get_pos()
            if not pos then return end

            -- NPCs have a strict two-minute lifetime and are removed when no
            -- player remains within the 20-node activity radius.
            if core.get_gametime() - (self._spawned_at or 0) >= (self._mission_id and 600 or 120) then
                self._death_handled = true -- expiry is not a kill
                self.object:remove()
                return
            end
            local nearby_players = core.get_objects_inside_radius(pos, 20)
            local player_nearby = false
            for _, nearby in ipairs(nearby_players) do
                if nearby:is_player() then player_nearby = true; break end
            end
            if not player_nearby then
                self._death_handled = true -- despawn is not a kill
                self.object:remove()
                return
            end

            if cfg.friendly then
                self._voice_timer = self._voice_timer + dtime
                if self._voice_timer >= 42 then
                    self._voice_timer = 0
                    sound_at(self, cfg.voice, 0.35)
                end
                -- Friendly NPCs wander gently instead of standing still while
                -- their walk animation loops.
                self._wander_timer = self._wander_timer + dtime
                if self._wander_timer >= (self._wander_duration > 0 and self._wander_duration or 0.1) then
                    self._wander_timer = 0
                    self._wander_duration = math.random(3, 7)
                    local angle = math.random() * math.pi * 2
                    self._wander_direction = {x = math.cos(angle), z = math.sin(angle)}
                    -- Restart the looping walk track when a new walking leg begins.
                    if self.object.play_animation then
                        pcall(self.object.play_animation, self.object, "anim", {
                            min_frame = 0, max_frame = 8, speed = 1.0, loop = true
                        })
                    elseif self.object.set_animation then
                        pcall(self.object.set_animation, self.object, {x = 0, y = 8}, 1.0, 0, true)
                    end
                end
                local velocity = self.object:get_velocity() or {x = 0, y = 0, z = 0}
                local speed = cfg.wander_speed or 0.9
                self.object:set_velocity({
                    x = self._wander_direction.x * speed,
                    y = jump_speed(self, pos, self._wander_direction, moveresult, velocity.y),
                    z = self._wander_direction.z * speed
                })
                if self._wander_direction.x ~= 0 or self._wander_direction.z ~= 0 then
                    self.object:set_yaw(math.atan2(self._wander_direction.z, self._wander_direction.x) - math.pi / 2)
                end
                return
            end
            self._voice_timer = self._voice_timer + dtime
            if self._voice_timer >= 35 then
                self._voice_timer = 0
                sound_at(self, cfg.voice, 0.35)
            end

            if cfg.poison and self._poisoned_until > core.get_gametime() then
                self._poison_timer = self._poison_timer + dtime
                if self._poison_timer >= 3 then
                    self._poison_timer = 0
                    local nearby = core.get_objects_inside_radius(pos, 2.2)
                    for _, obj in ipairs(nearby) do
                        if obj:is_player() then
                            obj:set_hp(math.max(0, obj:get_hp() - 1), {type="set_hp", cause="poison"})
                        end
                    end
                end
            end

            local target = nil
            local best = cfg.aggro_range or 18
            if self._mission_owner then
                target = core.get_player_by_name(self._mission_owner)
                if target and vector.distance(pos, target:get_pos()) > best then target = nil end
            else
                for _, obj in ipairs(core.get_objects_inside_radius(pos, best)) do
                    if obj:is_player() then
                        local distance = vector.distance(pos, obj:get_pos())
                        if distance < best then best = distance; target = obj end
                    end
                end
            end
            if not target then return end

            local tpos = target:get_pos()
            if not tpos then return end
            if cfg.spell then
                self._spell_timer = (self._spell_timer or 0) + dtime
                if self._spell_timer >= cfg.spell.every
                and vector.distance(pos, tpos) <= 14 then
                    self._spell_timer = 0
                    cast_spell(self, pos, target)
                end
            end
            local delta = {x = tpos.x - pos.x, y = 0, z = tpos.z - pos.z}
            local distance = math.sqrt(delta.x * delta.x + delta.z * delta.z)
            if distance > 0.05 then
                local dir = vector.normalize(delta)
                self.object:set_yaw(math.atan2(dir.z, dir.x) - math.pi / 2)
                if distance > (cfg.attack_range or 1.7) then
                    local velocity = self.object:get_velocity() or {x=0,y=0,z=0}
                    local speed = cfg.speed or 2.4
                    local vy = jump_speed(self, pos, dir, moveresult, velocity.y)
                    self.object:set_velocity({x = dir.x * speed, y = vy, z = dir.z * speed})
                else
                    self.object:set_velocity({x = 0, y = (self.object:get_velocity() or {}).y or 0, z = 0})
                    self._attack_timer = self._attack_timer + dtime
                    if self._attack_timer >= (cfg.attack_interval or 1.8) then
                        self._attack_timer = 0
                        if cfg.poison then
                            self._poison_contact = self._poison_contact + (cfg.attack_interval or 1.8)
                            if self._poison_contact >= 3 then
                                self._poison_contact = 0
                                self._poisoned_until = core.get_gametime() + 9
                                self._poison_timer = 0
                                core.chat_send_player(target:get_player_name(), "[Christmas Race] Poisoned for 9 seconds!")
                            else
                                target:set_hp(math.max(0, target:get_hp() - (cfg.damage or 2)))
                            end
                        elseif cfg.freeze then
                            target:set_hp(math.max(0, target:get_hp() - (cfg.damage or 2)))
                            apply_freeze(target, 20)
                        elseif cfg.cookie_damage then
                            -- Fixed HP reduction bypasses armor: 2 hearts = 4 HP.
                            if not self._mini then
                                target:set_hp(math.max(0, target:get_hp() - 4))
                            else
                                -- All minis together: 1 HP per second at most.
                                local victim = target:get_player_name()
                                if (mini_hit[victim] or -1) < core.get_gametime() then
                                    mini_hit[victim] = core.get_gametime()
                                    target:set_hp(math.max(0, target:get_hp() - 1))
                                end
                            end
                        else
                            target:set_hp(math.max(0, target:get_hp() - (cfg.damage or 2)))
                        end
                        sound_at(self, cfg.attack or cfg.voice, 0.6)
                    end
                end
            end
        end,
    }
    return entity_name, definition
end

-- Register a spawn item for the Creative inventory only. The supplied *_huevo.png
-- textures are used as inventory icons; no crafting recipe is created.
function event.entities.register_spawn_item(id, description, inventory_image)
    local item_name = EGG_NAMES[id]
    if core.registered_items[item_name] then return item_name end
    core.register_craftitem(item_name, {
        description = description .. " Spawn Egg (Creative)",
        inventory_image = inventory_image,
        wield_image = inventory_image,
        stack_max = 99,
        on_place = function(itemstack, placer, pointed_thing)
            if not placer or not placer:is_player() then return itemstack end
            local pname = placer:get_player_name()
            local creative_mode = core.settings:get_bool("creative_mode", false)
            local creative_priv = core.check_player_privs(pname, {creative = true})
            if not creative_mode and not creative_priv then
                core.chat_send_player(pname, "[Christmas Race] Spawn eggs are available only in Creative mode.")
                return itemstack
            end
            if not pointed_thing or pointed_thing.type ~= "node" or not pointed_thing.above then
                return itemstack
            end
            local pos = pointed_thing.above
            local obj = event.entities.spawn(id, pos)
            if obj and not creative_mode then itemstack:take_item() end
            return itemstack
        end,
    })
    return item_name
end

function event.entities.get_name(id) return event.entities.registered[id] end
function event.entities.spawn(id, pos, owner, mission_id)
    local name = event.entities.get_name(id)
    if not name or type(pos) ~= "table" then return nil end

    -- Hard limit: no more than 20 Christmas NPCs in one 16x16 map chunk.
    local chunk_x = math.floor(pos.x / 16)
    local chunk_z = math.floor(pos.z / 16)
    local center = {x = chunk_x * 16 + 8, y = pos.y, z = chunk_z * 16 + 8}
    local count = 0
    for _, object in ipairs(core.get_objects_inside_radius(center, 128)) do
        local lua = object:get_luaentity()
        local object_pos = object:get_pos()
        if lua and object_pos and lua.name and lua.name:find("^jc_event:christmas_npc_")
            and math.floor(object_pos.x / 16) == chunk_x
            and math.floor(object_pos.z / 16) == chunk_z then
            count = count + 1
        end
    end
    if count >= 20 then
        core.log("warning", "[Christmas Race] Chunk NPC limit reached at " .. chunk_x .. ", " .. chunk_z)
        return nil
    end

    if core.load_area then
        core.load_area(pos, pos)
    end
    local obj = core.add_entity(pos, name)
    if obj then
        local lua = obj:get_luaentity()
        if lua then lua._mission_owner = owner; lua._mission_id = mission_id end
    end
    return obj
end

-- Freeze damage is handled centrally, so it persists across the entity's attack frames.
local freeze_tick = {}
core.register_globalstep(function(dtime)
    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local until_time = (event.entities.frozen or {})[name] or 0
        if until_time > core.get_gametime() then
            freeze_tick[name] = (freeze_tick[name] or 0) + dtime
            if freeze_tick[name] >= 3 then
                freeze_tick[name] = 0
                player:set_hp(math.max(0, player:get_hp() - 1), {type="set_hp", cause="ice"})
            end
        else
            freeze_tick[name] = 0
            local original = (event.entities.freeze_original or {})[name]
            if original then
                player:set_physics_override(original)
                event.entities.freeze_original[name] = nil
                event.entities.frozen[name] = nil
            end
        end
    end
end)
