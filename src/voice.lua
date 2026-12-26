-- Speaks words aloud from recordings made by tools/build_voice.ps1.
local logger = require("logger")

local Voice = {}
local sources, current = {}, nil

-- Load the recordings for these words and free the previous set (the Switch audio pool is only 16 MB).
-- Sources are never cloned: LOVE Potion 3.0.2 crashes when a static source is copied.
function Voice.load(words)
    for _, source in pairs(sources) do
        source:stop()
        source:release()
    end
    sources, current = {}, nil

    for _, word in ipairs(words) do
        local ok, source = pcall(love.audio.newSource, "assets/voice/" .. word.id .. ".wav", "static")
        if ok then
            sources[word.id] = source
        else
            logger:error("No recording for %s: %s", word.id, tostring(source))
        end
    end
end

function Voice.say(word)
    if current then current:stop() end
    current = sources[word.id]
    if current then current:play() end
end

return Voice
