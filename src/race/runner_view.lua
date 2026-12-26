-- Draws the runners, and everything that explains kicking: who can be kicked and with which button, the kick itself,
-- where it landed, who is protected, and when the next one is ready.
local Constants = require("constants")
local Assets = require("src.assets")
local Projection = require("src.race.projection")
local Prompts = require("src.prompts")
local Text = require("src.text")

local RunnerView = {}

local RUNNER_WIDTH, JUMP_HEIGHT = 106, 105
local RUN_FRAMES, JUMP_FRAME, ROLL_FRAME, KICK_FRAME, STRIDE = 8, 9, 10, 11, 0.75
local KICK_LEAN = 0.22
local FLIGHT_HEIGHT, FLIGHT_TURNS = 80, 1  -- A kicked runner is thrown up and spins
local HINT_OFFSET, HINT_DROP, HINT_RADIUS = 33, 26, 16
local STAR_HEIGHT, STAR_WIDTH = 70, 112
local SHIELD_COLOR = { 0.55, 0.85, 1 }

local SHARED_SIZE, TAG_STAGGER, HINT_STAGGER = 0.82, 44, 34  -- Smaller, with tags and hints on two levels, in a shared lane

local laneX = Projection.laneX

function RunnerView.drawShadow(x, y, width, alpha)
    love.graphics.setColor(0, 0, 0, 0.28 * alpha)
    love.graphics.ellipse("fill", x, y, width / 2, width / 7)
end

local function groundY(runner) return Projection.RUNNER_Y - runner.height * Projection.TRAIN_HEIGHT end

-- 0 or 1, so neighbours in a shared lane do not cover each other's labels
local function level(runner) return runner.sharing > 1 and runner.rank % 2 or 0 end

local function flightProgress(runner) return 1 - runner.flight / Constants.KICKED_STUN end

local function runnerFeet(runner)
    local lift = 0
    if runner.flight > 0 then
        lift = math.sin(flightProgress(runner) * math.pi) * FLIGHT_HEIGHT
    elseif runner:isAirborne() then
        lift = math.sin((1 - runner.air / Constants.JUMP_DURATION) * math.pi) * JUMP_HEIGHT
    end
    return laneX(runner.x, 1), groundY(runner), lift
end

local function frameFor(runner, travelled)
    local frames = Assets.runners[runner.character]
    if runner.kicking > 0 then return frames[KICK_FRAME] end
    if runner:isRolling() then return frames[ROLL_FRAME] end
    if runner:isAirborne() then return frames[JUMP_FRAME] end
    return frames[math.floor(travelled / STRIDE + runner.lane * 2) % RUN_FRAMES + 1]
end

local function leanOf(runner, time)
    if runner.kicking > 0 then return -runner.kickSide * KICK_LEAN end
    local lean = (runner.lane + runner.offset - runner.x) * 0.25
    if runner.stun > 0 then lean = lean + math.sin(time * 30) * 0.12 end
    if runner:isRolling() then lean = lean + math.sin(time * 24) * 0.1 end
    return lean
end

function RunnerView.drawRunner(runner, match, time)
    -- Blink while a crash protects them
    if runner.safe > 0 and runner.stun <= 0 and math.floor(time * 12) % 2 == 0 then return end
    local x, ground, lift = runnerFeet(runner)
    RunnerView.drawShadow(x, ground, 96 - lift * 0.35, 1)
    love.graphics.setColor(runner.color)
    love.graphics.setLineWidth(4)
    love.graphics.ellipse("line", x, ground, runner.sharing > 1 and 38 or 50, 14)
    love.graphics.setLineWidth(1)

    -- Every frame has the runner's middle in the same place; the kicking one is just wider, for the leg
    local frame, middle = frameFor(runner, match.travelled), Assets.runners[runner.character][1].width / 2
    local scale = RUNNER_WIDTH / (middle * 2) * (runner.sharing > 1 and SHARED_SIZE or 1)
    local facing = runner.kicking > 0 and runner.kickSide or 1
    love.graphics.setColor(1, 1, 1, 1)
    if runner.flight > 0 then
        local spin = runner.flightSide * flightProgress(runner) * FLIGHT_TURNS * math.pi * 2
        love.graphics.draw(Assets.runnerSheet, frame.quad, x, ground + 6 - lift - frame.height * scale / 2, spin, scale, scale, middle, frame.height / 2)
    else
        love.graphics.draw(Assets.runnerSheet, frame.quad, x, ground + 6 - lift, leanOf(runner, time), scale * facing, scale, middle, frame.height)
    end
end

local function drawStars(x, y, time)
    love.graphics.setColor(Constants.COLORS.YELLOW)
    for i = 0, 2 do
        local angle = time * 7 + i * math.pi * 2 / 3
        love.graphics.circle("fill", x + math.cos(angle) * 36, y + math.sin(angle) * 10, 6)
    end
end

local function drawPopup(popup, x, y)
    local half = 14 + #popup.text * 8
    local top = y - (1 - popup.timer) * 30
    love.graphics.setColor(Constants.COLORS.PANEL)
    love.graphics.rectangle("fill", x - half, top, half * 2, 34, 8, 8)
    love.graphics.setColor(popup.good and Constants.COLORS.GOOD or Constants.COLORS.BAD)
    Text.printCentered(popup.text, x - 100, top - 1, 200, "medium")
end

-- Name, points gained, and a boot with a bar that refills until the next kick
local function drawTag(runner, time)
    local x, ground, lift = runnerFeet(runner)
    local top = ground - lift - (runner:isRolling() and 96 or 146) * (runner.sharing > 1 and SHARED_SIZE or 1) - level(runner) * TAG_STAGGER
    if runner.stun > 0 then drawStars(x, top + 14, time) end
    love.graphics.setColor(Constants.COLORS.PANEL)
    love.graphics.rectangle("fill", x - 44, top - 32, 88, 40, 8, 8)
    love.graphics.setColor(runner.color)
    Text.printCentered(runner.name, x - 44, top - 32, 58)

    local ready = 1 - math.min(1, runner.cooldown / Constants.KICK_COOLDOWN)
    if ready < 1 then love.graphics.setColor(0.7, 0.7, 0.7, 1) end
    love.graphics.rectangle("fill", x - 39, top - 4, math.max(6, 78 * ready), 6, 3, 3)
    local boot = Assets.scenery.boot
    local size = 26 / boot.width
    if ready < 1 then love.graphics.setColor(0.4, 0.4, 0.4, 0.8) else love.graphics.setColor(1, 1, 1, 1) end
    love.graphics.draw(Assets.ui, boot.quad, x + 13, top - 31, 0, size, size)
    if runner.popup then drawPopup(runner.popup, x, top - 66) end
end

-- A bubble around someone who was just kicked and cannot be kicked again yet
local function drawShield(runner)
    if runner.immune <= 0 or runner.stun > 0 then return end
    local x, ground, lift = runnerFeet(runner)
    local alpha = math.min(1, runner.immune * 2)
    love.graphics.setColor(SHIELD_COLOR[1], SHIELD_COLOR[2], SHIELD_COLOR[3], 0.18 * alpha)
    love.graphics.ellipse("fill", x, ground - 66 - lift, 62, 82)
    love.graphics.setColor(SHIELD_COLOR[1], SHIELD_COLOR[2], SHIELD_COLOR[3], 0.9 * alpha)
    love.graphics.setLineWidth(3)
    love.graphics.ellipse("line", x, ground - 66 - lift, 62, 82)
    love.graphics.setLineWidth(1)
end

-- At a player's feet, the button that would kick the rival on that side, pointing at them
local function drawHints(runner, match, time)
    if not runner.device or match.phase ~= "running" or not runner:canKick() then return end
    for side = -1, 1, 2 do
        local target = runner:kickTarget(side, match)
        -- Someone in the same lane can be kicked either way; point only at where they are
        if target and (target.lane ~= runner.lane or (target.x - runner.x) * side >= 0) then
            local button = Prompts.buttons(side < 0 and "kickLeft" or "kickRight", runner.device)[1]
            local nudge = math.abs(math.sin(time * 8)) * 4
            local x, y = laneX(runner.x, 1) + side * (HINT_OFFSET + nudge), groundY(runner) + HINT_DROP + level(runner) * HINT_STAGGER
            love.graphics.setColor(runner.color)
            Prompts.arrow(x + side * (HINT_RADIUS + 9), y, side, 0, 10)
            Prompts.badge(button, x, y, HINT_RADIUS, Prompts.COLORS.kick)
        end
    end
end

local function drawImpact(runner)
    if not runner.impact or runner.kicking <= 0 then return end
    local progress = 1 - runner.kicking / Constants.KICK_DURATION
    local star = Assets.scenery.star
    local scale = STAR_WIDTH / star.width * (0.7 + 0.45 * math.min(1, progress * 4))
    local x, y = laneX(runner.impact, 1), groundY(runner) - STAR_HEIGHT
    love.graphics.setColor(1, 1, 1, math.min(1, (1 - progress) * 3))
    love.graphics.draw(Assets.ui, star.quad, x, y, 0, scale, scale, star.width / 2, star.height / 2)
    love.graphics.setColor(0.65, 0.12, 0.1, math.min(1, (1 - progress) * 3))
    Text.printCentered("POW!", x - 80, y - 20, 160, "medium")
end

-- Above everything on the road
function RunnerView.drawOverlay(match, time)
    for _, runner in ipairs(match.runners) do drawShield(runner) end
    for _, runner in ipairs(match.runners) do drawHints(runner, match, time) end
    for _, runner in ipairs(match.runners) do drawTag(runner, time) end
    for _, runner in ipairs(match.runners) do drawImpact(runner) end
end

return RunnerView
