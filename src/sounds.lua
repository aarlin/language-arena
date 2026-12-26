-- Short sound effects, made by tools/build_sounds.py.
local Sounds = {}

-- Several copies of a sound let it overlap itself. Each is loaded from disk because LOVE Potion 3.0.2 crashes
-- when a static source is cloned.
local VOICES = { shove = 3, whiff = 2, crash = 3, wrong = 3, jump = 4, roll = 4, move = 4, horn = 2, correct = 2 }
local NAMES = { "correct", "wrong", "shove", "whiff", "crash", "jump", "roll", "horn", "move", "ready", "count", "go", "finish" }
local VOLUME = 0.5  -- Quieter than the spoken words
local pools = {}

function Sounds.load()
    for _, name in ipairs(NAMES) do
        local pool = { next = 1 }
        for i = 1, VOICES[name] or 1 do
            pool[i] = love.audio.newSource("assets/sounds/" .. name .. ".wav", "static")
            pool[i]:setVolume(VOLUME)
        end
        pools[name] = pool
    end
end

function Sounds.play(name)
    local pool = pools[name]
    local source = pool[pool.next]
    pool.next = pool.next % #pool + 1
    source:stop()
    source:play()
end

return Sounds
