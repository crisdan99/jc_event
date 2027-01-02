-- JC New Year 2027: effects. One particle spawner or entity per effect (no lag).
local event = jc_event.events["new_year_2027"]
local fx = {}
event.effects = fx

local HEX = {"#FF4050", "#FF9030", "#FFD040", "#40E070", "#50E8FF", "#4070FF", "#E050F0"}
local function color() return HEX[math.random(#HEX)] end

function fx.sound(name, pos, gain, distance)
    core.sound_play(name, {pos = pos, gain = gain or 0.8, max_hear_distance = distance or 32}, true)
end

function fx.burst(pos, amount, speed)
    speed = speed or 9
    for _ = 1, 2 do
        core.add_particlespawner({
            amount = math.floor((amount or 120) / 2), time = 0.1, minpos = pos, maxpos = pos,
            minvel = {x = -speed, y = -speed, z = -speed}, maxvel = {x = speed, y = speed, z = speed},
            minacc = {x = 0, y = -4, z = 0}, maxacc = {x = 0, y = -4, z = 0},
            minexptime = 0.8, maxexptime = 1.6, minsize = 2, maxsize = 4,
            texture = "jcny_spark_white.png^[multiply:" .. color(), glow = 14,
        })
    end
end

-- Upward spray: confetti, toasts.
function fx.spray(pos, amount)
    for _ = 1, 3 do
        core.add_particlespawner({
            amount = math.ceil((amount or 30) / 3), time = 0.3, minpos = pos, maxpos = pos,
            minvel = {x = -2, y = 2, z = -2}, maxvel = {x = 2, y = 6, z = 2},
            minacc = {x = 0, y = -5, z = 0}, maxacc = {x = 0, y = -5, z = 0},
            minexptime = 0.7, maxexptime = 1.5, minsize = 1, maxsize = 2.5,
            texture = "jcny_confetti_piece.png^[multiply:" .. color(), glow = 8,
        })
    end
end

-- Words in the sky: a single glowing sprite.
local WORD = "jc_event:jc_new_year_word_entity"
core.register_entity(WORD, {
    initial_properties = {
        visual = "upright_sprite", textures = {"jcny_word_2027.png", "jcny_word_2027.png"},
        physical = false, pointable = false, static_save = false, glow = 14,
    },
    _age = 0,
    on_step = function(self, dtime)
        self._age = self._age + dtime
        if self._age > 4 then self.object:remove() end
    end,
})

local function show_word(pos, word, yaw)
    local object = core.add_entity(pos, WORD)
    if not object then return end
    local texture = "jcny_word_" .. word .. ".png"
    local width = word == "2027" and 14 or 30
    object:set_properties({textures = {texture, texture},
        visual_size = {x = width, y = width / (word == "2027" and 3 or 6)}})
    object:set_yaw(yaw)
end

local ROCKET = "jc_event:jc_new_year_rocket_entity"
core.register_entity(ROCKET, {
    initial_properties = {
        physical = false, pointable = false, static_save = false,
        visual = "sprite", visual_size = {x = 0.4, y = 0.4},
        textures = {"jcny_spark_gold.png"}, glow = 14,
    },
    _age = 0,
    on_activate = function(self, staticdata)
        local data = core.deserialize(staticdata) or {}
        self._word, self._yaw = data.word, data.yaw
        self._fuse = self._word and 1.8 or 1.0 + math.random() * 0.8
        self.object:set_velocity({x = 0, y = self._word and 16 or 14, z = 0})
        local pos = self.object:get_pos()
        if pos then fx.sound("jcny_launch", pos, 0.5, 40) end
    end,
    on_step = function(self, dtime)
        self._age = self._age + dtime
        if self._age < self._fuse then return end
        local pos = self.object:get_pos()
        if not pos then return end
        if self._word then show_word(pos, self._word, self._yaw or 0) else fx.burst(pos) end
        fx.sound("jcny_explosion", pos, 1.0, 90)
        self.object:remove()
    end,
})

-- word: nil (random burst), "justcraft" or "2027"
function fx.launch_rocket(pos, word, yaw)
    return core.add_entity(pos, ROCKET, core.serialize({word = word, yaw = yaw}))
end
