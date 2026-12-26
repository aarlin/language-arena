-- One runner: their lane, jumping, rolling, riding on train roofs, being stunned, and kicking their neighbours.
-- Runners can share a lane, so nobody ever blocks a move; kicking is how to get rid of company.
-- The track argument is the match: it lists the runners and knows which lanes have a train alongside.
local Constants = require("constants")

local Runner = {}
Runner.__index = Runner

local IMPACT_OFFSET = 0.6  -- Lanes from the kicker to where the leg ends
local POPUP_TIME = 1

function Runner.new(entrant, lane)
    return setmetatable({
        name = entrant.name, character = entrant.character, device = entrant.device, color = entrant.color,
        lane = lane, x = lane,  -- x slides towards the lane, plus offset
        offset = 0, rank = 0, sharing = 1,  -- where to stand when sharing the lane, and with how many (see Match:arrange)
        roof = nil, height = 0,  -- the train being run on, and how far up its side we look
        score = 0, air = 0, roll = 0, stun = 0, safe = 0, immune = 0, cooldown = 0, popup = nil,
        kicking = 0, kickSide = 1, impact = nil,  -- the leg being out, which way, and the place it hit
        flight = 0, flightSide = 1  -- being thrown by a kick
    }, Runner)
end

local function approach(value, goal, step)
    if math.abs(goal - value) <= step then return goal end
    return value + (goal > value and step or -step)
end

function Runner:update(dt)
    for _, timer in ipairs({ "air", "roll", "stun", "safe", "immune", "cooldown", "kicking", "flight" }) do
        self[timer] = math.max(0, self[timer] - dt)
    end
    self.x = approach(self.x, self.lane + self.offset, Constants.LANE_CHANGE_SPEED * dt)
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
    self:say((points > 0 and "+" or "") .. points, points > 0)
end

-- Show a word or two above the runner
function Runner:say(text, good)
    self.popup = { text = text, good = good, timer = POPUP_TIME }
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

-- Step into the next lane, whoever is in it. Returns false, with a visible bump, if a train is there.
function Runner:move(direction, track)
    local lane = self.lane + direction
    if not self:canAct() or not isRoad(lane) then return false end
    if not self:canEnter(lane, track) then
        bump(self, direction)
        return false
    end
    self:enter(lane, track)
    return true
end

function Runner:canKick()
    return self:canAct() and not self:isAirborne() and self.cooldown <= 0
end

-- The runner a kick to that side would hit: first anyone sharing the lane, then whoever is in the next lane.
-- If there is only someone it cannot hit, returns nil and that runner.
function Runner:kickTarget(direction, track)
    local missed
    for lane = self.lane, self.lane + direction, direction do
        for _, other in ipairs(track.runners) do
            if other ~= self and other.lane == lane then
                if other.immune <= 0 and not other:isAirborne() and self:canEnter(lane, track) then return other end
                missed = missed or other
            end
        end
    end
    return nil, missed
end

-- Knock a rival one lane over in that direction; the kicker stays put. At the edge of the road they stay where they are,
-- and if a train is in the way they hit it. Jumping dodges a kick.
-- Returns "hit" and the target, "crash" and the target, "miss" and whoever it missed, or nil if not ready.
function Runner:kick(direction, track)
    if not self:canKick() then return nil end

    local target, missed = self:kickTarget(direction, track)
    self.kicking, self.kickSide, self.impact, self.roll = Constants.KICK_DURATION, direction, nil, 0
    if not target then
        self.cooldown = Constants.WHIFF_COOLDOWN
        return "miss", missed
    end

    local beyond = target.lane + direction
    local hitsTrain = isRoad(beyond) and not target:canEnter(beyond, track)
    if isRoad(beyond) and not hitsTrain then target:enter(beyond, track) end
    self.cooldown, self.impact = Constants.KICK_COOLDOWN, self.x + direction * IMPACT_OFFSET
    target.stun, target.immune, target.roll, target.kicking = Constants.KICKED_STUN, Constants.KICK_IMMUNITY, 0, 0
    target.flight, target.flightSide = Constants.KICKED_STUN, direction
    return hitsTrain and "crash" or "hit", target
end

return Runner
