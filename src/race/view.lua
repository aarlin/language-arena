-- Draws a match from behind the runners. Everything on the road is projected towards one vanishing point.
local Constants = require("constants")
local Assets = require("src.assets")

local Projection = require("src.race.projection")
local RunnerView = require("src.race.runner_view")
local Trains = require("src.race.trains")

local View = {}

local CENTER_X, HORIZON, NEAR = Projection.CENTER_X, Projection.HORIZON, Projection.NEAR
local LANE_WIDTH, ROAD_MARGIN = Projection.LANE_WIDTH, 22
local FAR, BAND, TIE_LENGTH, TIE_DETAIL = 90, 5, 1.6, 14
local GRASS = { { 0.45, 0.67, 0.29 }, { 0.41, 0.62, 0.26 } }
local GRAVEL = { { 0.63, 0.57, 0.5 }, { 0.6, 0.54, 0.47 } }
local GRAVEL_EDGE, TIE, RAIL = { 0.42, 0.36, 0.31 }, { 0.44, 0.31, 0.23 }, { 0.83, 0.85, 0.88 }
local TIE_HALF, RAIL_OFFSET, RAIL_HALF = 56, 40, 3
local WIDTHS = { low = 128, high = 136, log = 130, poop = 92, picture = 98 }
local SCENERY_SPACING, SCENERY_COUNT = 7, 12
local WARNING_DISTANCE = 7

local scaleAt, screenY, laneX, fade = Projection.scaleAt, Projection.screenY, Projection.laneX, Projection.fade

-- Outer lanes first: the camera looks down the middle, so inner lanes are always in front of outer ones
local LANE_ORDER = {}
for lane = 1, Constants.LANES do LANE_ORDER[lane] = lane end
table.sort(LANE_ORDER, function(a, b)
    local middle = (Constants.LANES + 1) / 2
    local gapA, gapB = math.abs(a - middle), math.abs(b - middle)
    if gapA ~= gapB then return gapA > gapB end
    return a < b
end)

local function strip(left, right, near, far)
    local nearY, farY = screenY(near), screenY(far)
    love.graphics.polygon("fill", CENTER_X + left * near, nearY, CENTER_X + right * near, nearY,
        CENTER_X + right * far, farY, CENTER_X + left * far, farY)
end

local function laneOffset(lane) return (lane - (Constants.LANES + 1) / 2) * LANE_WIDTH end

local function drawBand(from, to, shade)
    local near, far = scaleAt(from), scaleAt(to)
    local half = Constants.LANES * LANE_WIDTH / 2 + ROAD_MARGIN
    love.graphics.setColor(GRASS[shade])
    love.graphics.rectangle("fill", 0, screenY(far), Constants.SCREEN_WIDTH, screenY(near) - screenY(far) + 1)
    love.graphics.setColor(GRAVEL_EDGE)
    strip(-half - 10, half + 10, near, far)
    love.graphics.setColor(GRAVEL[shade])
    strip(-half, half, near, far)
end

-- One sleeper per lane in each band, then two rails per lane over the full length
local function drawTracks(start)
    love.graphics.setColor(TIE)
    for i = math.floor(FAR / 2 / BAND), -1, -1 do
        for half = 0, 1 do
            local from = start + (i + half / 2) * BAND
            if from > NEAR then
                local near, far = scaleAt(from), scaleAt(from + TIE_LENGTH / 2)
                if from > TIE_DETAIL then  -- too far to see the gaps, so one shape does
                    strip(laneOffset(1) - TIE_HALF, laneOffset(Constants.LANES) + TIE_HALF, near, far)
                else
                    for lane = 1, Constants.LANES do
                        strip(laneOffset(lane) - TIE_HALF, laneOffset(lane) + TIE_HALF, near, far)
                    end
                end
            end
        end
    end
    love.graphics.setColor(RAIL)
    local near, far = scaleAt(NEAR), scaleAt(FAR)
    for lane = 1, Constants.LANES do
        for side = -1, 1, 2 do
            local x = laneOffset(lane) + side * RAIL_OFFSET
            strip(x - RAIL_HALF, x + RAIL_HALF, near, far)
        end
    end
end

local function drawRoad(travelled)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(Assets.background, 0, HORIZON - 520)
    local index = math.floor(travelled / BAND)
    local start = -(travelled % BAND)
    for i = math.floor(FAR / BAND), -1, -1 do
        local from, to = math.max(start + i * BAND, NEAR), start + (i + 1) * BAND
        if to > NEAR then drawBand(from, to, (index + i) % 2 + 1) end
    end
    drawTracks(start)
end

local function drawStanding(sprite, x, y, width)
    local scale = width / sprite.width
    love.graphics.draw(Assets.ui, sprite.quad, x - width / 2, y - sprite.height * scale, 0, scale, scale)
end

local function drawScenery(travelled)
    local offset = travelled % SCENERY_SPACING
    local index = math.floor(travelled / SCENERY_SPACING)
    for i = SCENERY_COUNT, 0, -1 do
        local distance = i * SCENERY_SPACING - offset
        if distance > NEAR then
            local scale, seed = scaleAt(distance), index + i
            love.graphics.setColor(1, 1, 1, fade(distance))
            for side = -1, 1, 2 do
                local isTree = (seed + (side == 1 and 1 or 0)) % 3 ~= 0
                local spread = 660 + (seed * 37 % 5) * 45
                local sprite = isTree and Assets.scenery.tree or Assets.scenery.bush
                drawStanding(sprite, CENTER_X + side * spread * scale, screenY(scale) + 4 * scale, (isTree and 230 or 190) * scale)
            end
        end
    end
end

local function drawObject(object, time)
    if object.kind == "train" then return Trains.draw(object) end
    if object.kind == "marker" or object.distance <= NEAR then return end

    local scale, alpha = scaleAt(object.distance), fade(object.distance)
    local x, y = laneX(object.lane, scale), screenY(scale)
    if object.roof then y = y - Projection.TRAIN_HEIGHT * scale end
    local sprite, lift = Assets.scenery[object.kind], 0
    if object.kind == "picture" then
        sprite = Assets.objects[object.word.id]
        lift = (12 + math.sin(time * 4 + object.lane) * 5) * scale
    elseif object.kind == "poop" then
        sprite = Assets.objects.stinky
    end
    RunnerView.drawShadow(x, y, 90 * scale, alpha)
    love.graphics.setColor(1, 1, 1, alpha)
    drawStanding(sprite, x, y - lift, WIDTHS[object.kind] * scale)
end

local function drawLane(lane, match, time)
    for _, object in ipairs(match.objects) do  -- kept far to near
        if object.lane == lane and not object.roof and object.distance + (object.length or 0) > 0 then drawObject(object, time) end
    end
    for _, object in ipairs(match.objects) do
        if object.lane == lane and object.roof and object.distance > 0 then drawObject(object, time) end
    end
    for _, runner in ipairs(match.runners) do
        if math.floor(runner.x + 0.5) == lane then RunnerView.drawRunner(runner, match, time) end
    end
    for _, object in ipairs(match.objects) do
        if object.lane == lane and object.distance + (object.length or 0) <= 0 then drawObject(object, time) end
    end
end

-- A flashing sign in the lane an oncoming train is about to use
local function drawWarnings(match, time)
    if math.floor(time * 6) % 2 == 0 then return end
    local scale = scaleAt(WARNING_DISTANCE)
    love.graphics.setColor(1, 1, 1, 1)
    for _, object in ipairs(match.objects) do
        if object.warned and object.distance > WARNING_DISTANCE then
            drawStanding(Assets.scenery.warning, laneX(object.lane, scale), screenY(scale), 76)
        end
    end
end

function View.draw(match, time)
    drawRoad(match.travelled)
    drawScenery(match.travelled)
    for _, lane in ipairs(LANE_ORDER) do drawLane(lane, match, time) end
    drawWarnings(match, time)
    RunnerView.drawOverlay(match, time)
end

return View
