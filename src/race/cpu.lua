-- A computer rival. It hears the word like everyone else, takes a moment, and sometimes gets things wrong.
local Constants = require("constants")

local Cpu = {}
Cpu.__index = Cpu

local ACCURACY = 0.7
local REACTION_MIN, REACTION_SPREAD = 0.5, 1
local STEP_MIN, STEP_SPREAD = 0.2, 0.25
local KICK_CHANCE, KICK_THINK = 0.12, 0.5  -- How often it takes a chance to kick, and seconds between chances
local DODGE_LEAD, DODGE_SKILL = 0.3, 0.88  -- Seconds before a barrier to act, and how often it manages to
local TRAIN_LEAD = 1.5  -- Seconds before a train to start leaving its lane

function Cpu.new(runner, random)
    return setmetatable({ runner = runner, random = random, wait = 0, kickWait = 0, rowMark = nil, goal = nil, judged = nil }, Cpu)
end

local function arrival(object, match)
    return object.distance / (match.speed + (object.closing or 0))
end

local function trainComing(match, lane)
    for _, object in ipairs(match.objects) do
        if object.kind == "train" and not object.ramp and object.lane == lane and object.distance > 0
            and arrival(object, match) < TRAIN_LEAD then return true end
    end
    return false
end

-- The pictures in the nearest row still ahead
local function nextPictures(match)
    local pictures, nearest = {}, math.huge
    for _, object in ipairs(match.objects) do
        if object.kind == "picture" and not object.roof and object.distance > 0 then
            if object.distance < nearest - 0.01 then pictures, nearest = {}, object.distance end
            if object.distance < nearest + 0.01 then pictures[#pictures + 1] = object end
        end
    end
    return pictures
end

function Cpu:chooseGoal(match)
    local pictures = nextPictures(match)
    if #pictures == 0 or pictures[1] == self.rowMark then return end
    self.rowMark = pictures[1]
    self.wait = REACTION_MIN + self.random() * REACTION_SPREAD

    local sure, best = self.random() < ACCURACY, nil
    for _, picture in ipairs(pictures) do
        local gap = math.abs(picture.lane - self.runner.lane)
        if picture.word == picture.answer and (not best or gap < math.abs(best - self.runner.lane)) then best = picture.lane end
    end
    self.goal = sure and best or pictures[self.random(#pictures)].lane
end

-- Jump or roll at the last moment
function Cpu:dodge(match)
    for _, object in ipairs(match.objects) do
        if object.lane == self.runner.lane and object ~= self.judged and object.distance > 0 and arrival(object, match) < DODGE_LEAD then
            self.judged = object
            if self.random() > DODGE_SKILL then return end
            local unwanted = object.kind == "picture" and not object.roof and object.lane ~= self.goal
            if object.kind == "high" then
                match:roll(self.runner)
            elseif unwanted or object.kind == "low" or object.kind == "log" or object.kind == "poop" then
                match:jump(self.runner)
            end
        end
    end
end

function Cpu:flee(match)
    if not trainComing(match, self.runner.lane) then return false end
    for gap = 1, Constants.LANES do
        for _, side in ipairs({ -1, 1 }) do
            local lane = self.runner.lane + gap * side
            if lane >= 1 and lane <= Constants.LANES and not trainComing(match, lane) then
                self:step(match, side)
                return true
            end
        end
    end
    return false
end

function Cpu:step(match, direction)
    self.wait = STEP_MIN + self.random() * STEP_SPREAD
    match:move(self.runner, direction)
end

-- Now and then, kick someone within reach
function Cpu:fight(dt, match)
    self.kickWait = self.kickWait - dt
    if self.kickWait > 0 or not self.runner:canKick() then return end
    self.kickWait = KICK_THINK
    local side = self.random() < 0.5 and -1 or 1
    if not self.runner:kickTarget(side, match) then side = -side end
    if self.runner:kickTarget(side, match) and self.random() < KICK_CHANCE then match:kick(self.runner, side) end
end

function Cpu:update(dt, match)
    self:chooseGoal(match)
    self:dodge(match)
    self:fight(dt, match)
    self.wait = self.wait - dt
    if self.wait > 0 or self:flee(match) or not self.goal or self.runner.lane == self.goal then return end

    local direction = self.goal > self.runner.lane and 1 or -1
    if not trainComing(match, self.runner.lane + direction) then self:step(match, direction) end
end

return Cpu
