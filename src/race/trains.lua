-- Draws trains as boxes: the roof, the side that faces the middle of the road, the front, and a ramp if there is one
local Constants = require("constants")
local Assets = require("src.assets")
local Projection = require("src.race.projection")

local Trains = {}

local HALF_WIDTH, HEIGHT = 65, Projection.TRAIN_HEIGHT
local WINDOW_TOP, WINDOW_BOTTOM, WINDOW_LENGTH, WINDOW_GAP = 0.84, 0.5, 2.2, 1.2
local PLANKS = 4
-- side, roof: in step with TRAIN_COLORS in tools/build_assets.py
local LIVERIES = {
    { side = { 0.66, 0.2, 0.14 }, roof = { 0.93, 0.47, 0.37 } },
    { side = { 0.14, 0.37, 0.58 }, roof = { 0.42, 0.68, 0.88 } },
    { side = { 0.15, 0.47, 0.35 }, roof = { 0.42, 0.78, 0.6 } }
}
local WINDOW, PLANK = { 0.17, 0.22, 0.28 }, { { 0.8, 0.58, 0.34 }, { 0.7, 0.49, 0.28 } }
local scaleAt, screenY, laneX = Projection.scaleAt, Projection.screenY, Projection.laneX

local function setColor(color, alpha) love.graphics.setColor(color[1], color[2], color[3], alpha) end

-- A sheet lying across the lane, from one distance and height to another
local function sheet(lane, halfWidth, from, fromHeight, to, toHeight)
    local near, far = scaleAt(from), scaleAt(to)
    local nearX, farX = laneX(lane, near), laneX(lane, far)
    local nearY, farY = screenY(near) - fromHeight * near, screenY(far) - toHeight * far
    love.graphics.polygon("fill", nearX - halfWidth * near, nearY, nearX + halfWidth * near, nearY,
        farX + halfWidth * far, farY, farX - halfWidth * far, farY)
end

-- A panel on the side of the train, between two distances and two heights
local function sidePanel(lane, side, from, to, bottom, top)
    local near, far = scaleAt(from), scaleAt(to)
    local nearX, farX = laneX(lane, near) + side * HALF_WIDTH * near, laneX(lane, far) + side * HALF_WIDTH * far
    love.graphics.polygon("fill", nearX, screenY(near) - bottom * near, nearX, screenY(near) - top * near,
        farX, screenY(far) - top * far, farX, screenY(far) - bottom * far)
end

local function drawSide(train, from, to, livery, alpha)
    local middle = (Constants.LANES + 1) / 2
    if train.lane == middle then return end  -- both sides are hidden
    local side = train.lane < middle and 1 or -1
    setColor(livery.side, alpha)
    sidePanel(train.lane, side, from, to, 0, HEIGHT)
    setColor(WINDOW, alpha)
    local start = train.distance + (train.ramp and Constants.RAMP_LENGTH or 0) + WINDOW_GAP / 2
    while start + WINDOW_LENGTH < to do
        if start > Projection.NEAR then
            sidePanel(train.lane, side, start, start + WINDOW_LENGTH, HEIGHT * WINDOW_BOTTOM, HEIGHT * WINDOW_TOP)
        end
        start = start + WINDOW_LENGTH + WINDOW_GAP
    end
end

local function drawFront(train, distance, alpha)
    local scale, sprite = scaleAt(distance), Assets.scenery["train" .. train.livery]
    local width = HALF_WIDTH * 2 * scale
    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.draw(Assets.ui, sprite.quad, laneX(train.lane, scale) - width / 2, screenY(scale) - HEIGHT * scale, 0,
        width / sprite.width, HEIGHT * scale / sprite.height)
end

local function drawRamp(train, alpha)
    local step = Constants.RAMP_LENGTH / PLANKS
    for i = PLANKS - 1, 0, -1 do
        local from, to = train.distance + i * step, train.distance + (i + 1) * step
        if from > Projection.NEAR then
            setColor(PLANK[i % 2 + 1], alpha)
            sheet(train.lane, HALF_WIDTH - 6, from, HEIGHT * i / PLANKS, to, HEIGHT * (i + 1) / PLANKS)
        end
    end
end

function Trains.draw(train)
    local alpha = Projection.fade(train.distance)
    local front = train.distance + (train.ramp and Constants.RAMP_LENGTH or 0)
    local from, to = math.max(front, Projection.NEAR), train.distance + train.length
    if alpha <= 0 or to <= Projection.NEAR then return end

    local livery = LIVERIES[train.livery]
    drawSide(train, from, to, livery, alpha)
    setColor(livery.roof, alpha)
    sheet(train.lane, HALF_WIDTH, from, HEIGHT, to, HEIGHT)
    setColor(livery.side, alpha * 0.5)
    sheet(train.lane, HALF_WIDTH * 0.45, from, HEIGHT, to, HEIGHT)
    if front > Projection.NEAR then drawFront(train, front, alpha) end
    if train.ramp then drawRamp(train, alpha) end
end

return Trains
