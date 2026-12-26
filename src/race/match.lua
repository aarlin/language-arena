-- The rules of a race: calls words, moves the road, and decides what happens when something reaches the runners.
-- Knows nothing about drawing or sound; it reports what happens through onEvent(name, detail).
local Constants = require("constants")
local Course = require("src.race.course")
local Cpu = require("src.race.cpu")
local Runner = require("src.race.runner")

local Match = {}
Match.__index = Match

local BEHIND = -7  -- Things this far behind the runners are off screen
local SHARED_WIDTH = { [2] = 0.46, [3] = 0.66, [4] = 0.8 }  -- Lanes between the outer two runners sharing one
local START_LANES = { [1] = { 4 }, [2] = { 3, 5 }, [3] = { 2, 4, 6 }, [4] = { 1, 3, 5, 7 } }
local KICK_EVENTS = { hit = "kick", crash = "crash", miss = "whiff" }

-- entrants: list of { name, character, color, device }; a missing device means a computer rival
function Match.new(words, entrants, onEvent, random)
    local self = setmetatable({
        words = words, onEvent = onEvent, random = random or love.math.random,
        phase = "countdown", countdown = Constants.COUNTDOWN, timeLeft = Constants.RACE_DURATION,
        speed = Constants.START_SPEED, travelled = 0,
        objects = {}, runners = {}, cpus = {}, word = nil, catchers = {}, feedback = nil
    }, Match)
    for i, entrant in ipairs(entrants) do
        local runner = Runner.new(entrant, START_LANES[#entrants][i])
        self.runners[i] = runner
        if not entrant.device then self.cpus[#self.cpus + 1] = Cpu.new(runner, self.random) end
    end
    return self
end

function Match:runnerFor(device)
    for _, runner in ipairs(self.runners) do
        if runner.device == device then return runner end
    end
end

-- Runners sharing a lane stand side by side, in the order they came from
function Match:arrange()
    for i, runner in ipairs(self.runners) do
        local rank, sharing = 0, 1
        for j, other in ipairs(self.runners) do
            if j ~= i and other.lane == runner.lane then
                sharing = sharing + 1
                if other.x < runner.x or (other.x == runner.x and j < i) then rank = rank + 1 end
            end
        end
        runner.rank, runner.sharing = rank, sharing
        runner.offset = sharing == 1 and 0 or (rank / (sharing - 1) - 0.5) * SHARED_WIDTH[sharing]
    end
end

-- The train beside the runners in that lane, or one that will be within the given distance
function Match:trainAt(lane, ahead)
    for _, object in ipairs(self.objects) do
        if object.kind == "train" and object.lane == lane and object.distance <= (ahead or 0) and object.distance + object.length > 0 then
            return object
        end
    end
end

function Match:move(runner, direction)
    if self.phase == "finished" then return false end
    local moved = runner:move(direction, self)
    if moved and runner.device then self.onEvent("move") end
    return moved
end

function Match:jump(runner)
    if self.phase == "running" and runner:jump() then self.onEvent("jump") end
end

function Match:roll(runner)
    if self.phase == "running" and runner:startRoll() then self.onEvent("roll") end
end

function Match:kick(runner, direction)
    if self.phase ~= "running" then return end
    local result, target = runner:kick(direction, self)
    if result == "hit" or result == "crash" then
        self:steal(runner, target, result == "crash")
    elseif target and target:isAirborne() then
        target:say("Dodged!", true)
    end
    if result then self.onEvent(KICK_EVENTS[result]) end
end

-- A landed kick takes points, on top of what a crash costs
function Match:steal(runner, target, crashed)
    local stolen = math.min(Constants.KICK_STEAL, target.score)
    if stolen > 0 then runner:addScore(stolen) end
    if crashed then self:hurt(target, stolen) elseif stolen > 0 then target:addScore(-stolen) end
end

function Match:hurt(runner, alsoLost)
    runner:addScore(-Constants.CRASH_PENALTY - (alsoLost or 0))
    runner.stun, runner.safe = Constants.CRASH_STUN, Constants.CRASH_SAFETY
    runner.air, runner.roll = 0, 0
end

function Match:callWord()
    self.word = Course.pickWord(self.words, self.word and { [self.word] = true } or {}, self.random)
    self.catchers = {}
    for _, object in ipairs(Course.stretch(self.words, self.word, self.speed, self.random)) do
        self.objects[#self.objects + 1] = object
    end
    table.sort(self.objects, function(a, b) return a.distance > b.distance end)  -- far to near, for drawing
    self.onEvent("word", self.word)
end

function Match:endWord()
    self.feedback = { word = self.word, catchers = self.catchers, timer = Constants.FEEDBACK_DURATION }
    if self.timeLeft > 0 then
        self:callWord()
    else
        self.phase, self.word = "finished", nil
        self.onEvent("finish")
    end
end

function Match:catch(runner, picture)
    if runner:isAirborne() or (picture.roof or false) ~= (runner.roof ~= nil) then return end
    picture.gone = true  -- once everyone in the lane has had it
    local correct = picture.word == picture.answer
    runner:addScore(correct and Constants.CORRECT_SCORE or -Constants.WRONG_PENALTY)
    if correct then self.catchers[runner] = true end
    self.onEvent(correct and "correct" or "wrong")
end

-- Knock a runner out of a train's way, into the nearest lane that is really open
function Match:knockAside(runner)
    for gap = 1, Constants.LANES do
        for _, side in ipairs({ -1, 1 }) do
            local lane = runner.lane + gap * side
            if lane >= 1 and lane <= Constants.LANES and not self:trainAt(lane, 2) then
                runner:enter(lane, self)
                return
            end
        end
    end
end

function Match:meetTrain(runner, train)
    if train.ramp then
        runner.roof = train
        return
    end
    if runner.safe <= 0 then
        self:hurt(runner)
        self.onEvent("crash")
    end
    self:knockAside(runner)
end

-- Something has reached the runners; everyone in its lane meets it, so sharing a lane means sharing its pictures
function Match:arrive(object)
    object.arrived = true
    if object.kind == "marker" then return self:endWord() end

    local lane = object.lane
    for _, runner in ipairs(self.runners) do
        if runner.lane == lane then self:meet(runner, object) end
    end
end

function Match:meet(runner, object)
    if object.kind == "picture" then return self:catch(runner, object) end
    if object.kind == "train" then return self:meetTrain(runner, object) end

    local cleared
    if object.kind == "high" then cleared = runner:isRolling() else cleared = runner:isAirborne() end
    if cleared or runner.safe > 0 then return end
    self:hurt(runner)
    self.onEvent("crash")
end

function Match:updateObjects(dt)
    local kept, arrived = {}, {}
    for _, object in ipairs(self.objects) do
        local closing = object.closing or 0
        object.distance = object.distance - (self.speed + closing) * dt
        if closing > 0 and not object.warned and object.distance / (self.speed + closing) < Constants.HORN_TIME then
            object.warned = true
            self.onEvent("horn")
        end
        if object.distance <= 0 and not object.arrived then arrived[#arrived + 1] = object end
        if object.distance + (object.length or 0) > BEHIND and not object.gone then kept[#kept + 1] = object end
    end
    self.objects = kept
    for _, runner in ipairs(self.runners) do
        if runner.roof and runner.roof.distance + runner.roof.length <= 0 then runner.roof = nil end
    end
    for i = #arrived, 1, -1 do self:arrive(arrived[i]) end  -- nearest first
end

function Match:updateCountdown(dt)
    local before = math.ceil(self.countdown)
    self.countdown = self.countdown - dt
    if self.countdown <= 0 then
        self.phase = "running"
        self.onEvent("go")
        self:callWord()
    elseif math.ceil(self.countdown) ~= before then
        self.onEvent("count")
    end
end

function Match:update(dt)
    self:arrange()
    for _, runner in ipairs(self.runners) do runner:update(dt) end
    self.travelled = self.travelled + self.speed * dt

    if self.feedback then
        self.feedback.timer = self.feedback.timer - dt
        if self.feedback.timer <= 0 then self.feedback = nil end
    end

    if self.phase == "countdown" then
        self:updateCountdown(dt)
    elseif self.phase == "running" then
        self.timeLeft = math.max(0, self.timeLeft - dt)
        local progress = 1 - self.timeLeft / Constants.RACE_DURATION
        self.speed = Constants.START_SPEED + (Constants.TOP_SPEED - Constants.START_SPEED) * progress
        for _, cpu in ipairs(self.cpus) do cpu:update(dt, self) end
        self:updateObjects(dt)
    end
end

-- Runners from first to last; equal scores share a place
function Match:standings()
    local order = {}
    for i, runner in ipairs(self.runners) do order[i] = { runner = runner, index = i } end
    table.sort(order, function(a, b)
        if a.runner.score ~= b.runner.score then return a.runner.score > b.runner.score end
        return a.index < b.index
    end)
    for i, entry in ipairs(order) do
        local previous = order[i - 1]
        entry.place = previous and previous.runner.score == entry.runner.score and previous.place or i
    end
    return order
end

return Match
