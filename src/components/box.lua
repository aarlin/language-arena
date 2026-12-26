-- Box component
local Concord = require("lib.concord.init")
local Constants = require("constants")

local Box = Concord.component("box", function(c, speed, word)
    c.speed = speed or Constants.BOX_MIN_SPEED
    c.collected = false
    c.word = word  -- The catalog word this box shows, nil for poop
    c.isPoop = word == nil  -- Poop knocks players back
    c.sprite = word and word.id or "stinky"
end)

return Box 