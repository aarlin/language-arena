-- One runner: their lane, jumping, rolling, riding on train roofs, being stunned, and shoving their neighbours.
-- Only one runner fits in a lane, so taking an occupied lane means shoving whoever is there.
-- The track argument is the match: it lists the runners and knows which lanes have a train alongside.
local Constants = require("constants")

local Runner = {}
Runner.__index = Runner

function Runner.new(entrant, lane)
    return setmetatable({
        name = entrant.name, character = entrant.character, device = entrant.device, color = entrant.color,
        lane = lane, x = lane,  -- x slides towards lane
        roof = nil, height = 0,  -- the train being run on, and how far up its side we look
        score = 0, air = 0, roll = 0, stun = 0, safe = 0, immune = 0, cooldown = 0, popup = nil
    }, Runner)
end

local function approach(value, goal, step)
    if math.abs(goal - value) <= step then return goal end
    return value + (goal > value and step or -step)
end

function Runner:update(dt)
    for _, timer in ipairs({ "air", "roll", "stun", "safe", "immune", "cooldown" }) do
        self[timer] = math.max(0, self[timer] - dt)
    end
    self.x = approach(self.x, self.lane, Constants.LANE_CHANGE_SPEED * dt)
    self.height = approach(self.height, self.roof and 1 or 0, Constants.CLIMB_SPEED * dt)

    if self.popup then
        self.popup.timer = self.popup.timer - dt
        if self.popup.timer <= 0 then self.popup = nil end
    end
end

function Runner:isAirborne() return self.air > 0 end
function Runner:isRolling() return self.roll > 0 end
function Runner:canAct() return self.stun <= 0 end

function Runner:addScore(points)
    self.score = math.max(0, self.score + points)
    self.popup = { text = (points > 0 and "+" or "") .. points, good = points > 0, timer = 1 }
end

function Runner:jump()
    if not self:canAct() or self:isAirborne() then return false end
    self.air, self.roll = Constants.JUMP_DURATION, 0
    return true
end

-- Rolling in mid-air drops straight back down
function Runner:startRoll()
    if not self:canAct() or self:isRolling() then return false end
    self.air, self.roll = 0, Constants.ROLL_DURATION
    return true
end

local function isRoad(lane) return lane >= 1 and lane <= Constants.LANES end

-- A lane beside a train is closed from the ground, but roofs connect to each other
function Runner:canEnter(lane, track)
    return isRoad(lane) and (self.roof ~= nil or not track:trainAt(lane))
end

function Runner:enter(lane, track)
    self.lane, self.roof = lane, track:trainAt(lane)
end

local function bump(runner, direction)
    runner.x = runner.lane + direction * 0.25
end

-- Step into a free lane. Returns false, with a visible bump, if someone or something is there.
function Runner:move(direction, track)
    local lane = self.lane + direction
    if not self:canAct() or not isRoad(lane) then return false end
    if track:runnerIn(lane) or not self:canEnter(lane, track) then
        bump(self, direction)
        return false
    end
    self:enter(lane, track)
    return true
end

-- Knock the neighbour on that side one lane further and take their place. If someone is behind them, they end up in
-- the shover's old lane; if a train is, they hit it. Jumping dodges a shove.
-- Returns "hit" and the target, "crash" and the target, "miss", or nil if not ready.
function Runner:shove(direction, track)
    if not self:canAct() or self:isAirborne() or self.cooldown > 0 then return nil end

    local target = track:runnerIn(self.lane + direction)
    if not target or target.immune > 0 or target:isAirborne() or not self:canEnter(target.lane, track) then
        self.cooldown = Constants.WHIFF_COOLDOWN
        bump(self, direction)
        return "miss"
    end

    local from, taken, beyond = self.lane, target.lane, target.lane + direction
    local hitsTrain = isRoad(beyond) and not target:canEnter(beyond, track)
    local hasRoom = isRoad(beyond) and not hitsTrain and not track:runnerIn(beyond)
    target:enter(hasRoom and beyond or from, track)
    self:enter(taken, track)
    self.cooldown = Constants.SHOVE_COOLDOWN
    target.stun, target.immune, target.roll = Constants.SHOVED_STUN, Constants.SHOVE_IMMUNITY, 0
    return hitsTrain and "crash" or "hit", target
end

return Runner
