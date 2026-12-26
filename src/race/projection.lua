-- Turns a lane and a distance down the road into a place and size on screen
local Constants = require("constants")

local Projection = {
    CENTER_X = Constants.SCREEN_WIDTH / 2, HORIZON = 262, RUNNER_Y = 622,
    NEAR = -6,  -- Nothing closer to the camera than this is drawn
    LANE_WIDTH = 142, TRAIN_HEIGHT = 140
}

local DEPTH = 0.1  -- How quickly things shrink with distance
local FADE_START, FADE_LENGTH = 58, 22

-- 1 beside the runners, towards 0 at the horizon
function Projection.scaleAt(distance)
    return 1 / (1 + math.max(distance, Projection.NEAR) * DEPTH)
end

function Projection.screenY(scale)
    return Projection.HORIZON + (Projection.RUNNER_Y - Projection.HORIZON) * scale
end

function Projection.laneX(lane, scale)
    return Projection.CENTER_X + (lane - (Constants.LANES + 1) / 2) * Projection.LANE_WIDTH * scale
end

function Projection.fade(distance)
    return math.max(0, math.min(1, (FADE_START - distance) / FADE_LENGTH + 1))
end

return Projection
