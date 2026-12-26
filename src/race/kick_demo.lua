-- Small looping scenes that teach kicking. They run the real rules and the real drawing, so they cannot go out of date.
local Constants = require("constants")
local Assets = require("src.assets")
local Match = require("src.race.match")
local Projection = require("src.race.projection")
local RunnerView = require("src.race.runner_view")

local KickDemo = {}
KickDemo.__index = KickDemo

local LOOP, DODGE_AT, KICK_AT = 4.6, 0.95, 1.2
local FIRST_LANE, LANES = 3, 3  -- The middle of the road, where lane 4 is straight ahead
local START_SCORE = 20
local LANE_COLORS = { { 0.5, 0.44, 0.38 }, { 0.46, 0.4, 0.35 } }
local LANE_TOP, LANE_BOTTOM = 40, 46  -- Above and below the runners' feet

-- options: train (parked beside the rival), dodge (the rival jumps)
function KickDemo.new(options, device)
    local self = setmetatable({ options = options, device = device }, KickDemo)
    self:restart()
    return self
end

function KickDemo:restart()
    local function entrant(name, character, index)
        return { name = name, character = character, device = "demo", color = Constants.PLAYER_COLORS[index] }
    end
    local match = Match.new({}, { entrant("You", "raccoon", 1), entrant("Rival", "pig", 2) }, function() end)
    for i, runner in ipairs(match.runners) do
        runner.lane, runner.x, runner.score = FIRST_LANE + i - 1, FIRST_LANE + i - 1, START_SCORE
    end
    match.runners[1].device, match.runners[2].device = self.device or "pad", nil  -- only "You" sees button hints
    match.phase = "running"
    if self.options.train then
        match.objects[1] = { kind = "train", lane = FIRST_LANE + 2, distance = -1, length = 12, livery = 1 }
    end
    self.match, self.time, self.dodged, self.kicked = match, 0, false, false
end

function KickDemo:update(dt)
    self.time = self.time + dt
    if self.time >= LOOP then return self:restart() end
    local match = self.match
    match.travelled = match.travelled + match.speed * dt
    match:arrange()
    for _, runner in ipairs(match.runners) do runner:update(dt) end
    if self.options.dodge and not self.dodged and self.time >= DODGE_AT then
        self.dodged = true
        match:jump(match.runners[2])
    end
    if not self.kicked and self.time >= KICK_AT then
        self.kicked = true
        match:kick(match.runners[1], 1)
    end
end

-- Draw with the runners' feet at y, centered on x
function KickDemo:draw(x, y, scale)
    love.graphics.push()
    love.graphics.translate(x - Projection.CENTER_X * scale, y - Projection.RUNNER_Y * scale)
    love.graphics.scale(scale, scale)
    local feet = Projection.RUNNER_Y
    for i = 0, LANES - 1 do
        love.graphics.setColor(LANE_COLORS[i % 2 + 1])
        love.graphics.rectangle("fill", Projection.laneX(FIRST_LANE + i - 0.5, 1), feet - LANE_TOP, Projection.LANE_WIDTH, LANE_TOP + LANE_BOTTOM)
    end
    if self.options.train then
        local sprite = Assets.scenery.train1
        local size = Projection.LANE_WIDTH * 0.92 / sprite.width
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(Assets.ui, sprite.quad, Projection.laneX(FIRST_LANE + 2, 1), feet + 10, 0, size, size, sprite.width / 2, sprite.height)
    end
    for _, runner in ipairs(self.match.runners) do RunnerView.drawRunner(runner, self.match, self.time) end
    RunnerView.drawOverlay(self.match, self.time)
    love.graphics.pop()
end

return KickDemo
