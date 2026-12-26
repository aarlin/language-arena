-- How to play: what every button does, and how kicking works. Opened from the title, the join screen or a paused race,
-- and returns to exactly where it was opened (params.back is that scene).
local Constants = require("constants")
local Assets = require("src.assets")
local KickDemo = require("src.race.kick_demo")
local Prompts = require("src.prompts")
local Sounds = require("src.sounds")
local Text = require("src.text")
local Ui = require("src.ui")

local Controls = {}
Controls.__index = Controls

local PAD_X, PAD_Y, PAD_WIDTH = 420, 54, 440
local ROW_WIDTH, ROW_HEIGHT, LEFT_X, RIGHT_X = 320, 66, 24, 936
local BADGE_RADIUS, BADGE_STEP = 16, 42

-- target is the button on the picture the line points at, in the picture's own 480-wide units
local ROWS = {
    { side = "left", y = 66, action = "kickLeft", kind = "kick", title = "Kick left", note = "Knocks a rival over a lane", target = { 90, 24 } },
    { side = "left", y = 150, action = "move", kind = "move", title = "Change lane", note = "Or flick the left stick", target = { 100, 110 } },
    { side = "left", y = 234, action = "roll", kind = "roll", title = "Roll", note = "Under hanging signs", target = { 175, 205 } },
    { side = "right", y = 66, action = "kickRight", kind = "kick", title = "Kick right", note = "Ready when the boot lights up", target = { 390, 24 } },
    { side = "right", y = 150, action = "jump", kind = "jump", title = "Jump", note = "Over barriers, poop and kicks", target = { 364, 142 } }
}
local MORE_Y = 234

local DEMO_WIDTH, DEMO_GAP, DEMO_Y, DEMO_HEIGHT, DEMO_SCALE, DEMO_FEET = 400, 16, 346, 334, 0.68, 236
local DEMOS = {
    { title = "Kick a rival", note = ("They fly a lane over. You take %d points."):format(Constants.KICK_STEAL), options = {} },
    { title = "Kick them into a train", note = ("They crash and lose %d more points."):format(Constants.CRASH_PENALTY), options = { train = true } },
    { title = "Jump to dodge", note = "Kicks miss you in the air or in a bubble.", options = { dodge = true } }
}

function Controls.new(app, params)
    local self = setmetatable({ app = app, back = params.back, device = params.device, demos = {} }, Controls)
    for i, demo in ipairs(DEMOS) do self.demos[i] = KickDemo.new(demo.options, params.device) end
    return self
end

function Controls:update(dt)
    for _, demo in ipairs(self.demos) do demo:update(dt) end
end

function Controls:pressed(button)
    if button == "a" or button == "b" or button == "x" or button == "start" then
        Sounds.play("ready")
        self.app.scene = self.back
    end
end

local function drawBadges(buttons, right, y, color)
    for i, button in ipairs(buttons) do
        Prompts.badge(button, right - (#buttons - i) * BADGE_STEP - BADGE_RADIUS, y, BADGE_RADIUS, color)
    end
end

local function drawRow(row, device)
    local x, color = row.side == "left" and LEFT_X or RIGHT_X, Prompts.COLORS[row.kind]
    Ui.panel(x, row.y, ROW_WIDTH, ROW_HEIGHT, Constants.COLORS.CARD)
    Ui.outline(x, row.y, ROW_WIDTH, ROW_HEIGHT, color)
    love.graphics.setColor(Constants.COLORS.WHITE)
    Text.print(row.title, x + 16, row.y, "medium")
    love.graphics.setColor(0.75, 0.79, 0.84, 1)
    Text.print(row.note, x + 16, row.y + 36)
    drawBadges(Prompts.buttons(row.action, device), x + ROW_WIDTH - 14, row.y + 22, color)
end

local function drawPointer(row)
    local scale = PAD_WIDTH / 480
    local x, y = PAD_X + row.target[1] * scale, PAD_Y + row.target[2] * scale
    love.graphics.setColor(Prompts.COLORS[row.kind])
    love.graphics.setLineWidth(4)
    love.graphics.line(row.side == "left" and LEFT_X + ROW_WIDTH or RIGHT_X, y, x, y)
    love.graphics.setLineWidth(1)
    love.graphics.circle("fill", x, y, 6)
end

local function drawMore(device)
    Ui.panel(RIGHT_X, MORE_Y, ROW_WIDTH, ROW_HEIGHT, Constants.COLORS.CARD)
    Ui.outline(RIGHT_X, MORE_Y, ROW_WIDTH, ROW_HEIGHT, Prompts.COLORS.other)
    for i, item in ipairs({ { "pause", "Pause" }, { "hear", "Hear the word" } }) do
        local x = RIGHT_X + (i == 1 and 36 or 148)
        Prompts.badge(Prompts.buttons(item[1], device)[1], x, MORE_Y + ROW_HEIGHT / 2, BADGE_RADIUS, Prompts.COLORS.other)
        love.graphics.setColor(Constants.COLORS.WHITE)
        Text.print(item[2], x + 28, MORE_Y + 20)
    end
end

local function drawDemo(info, demo, x)
    Ui.panel(x, DEMO_Y, DEMO_WIDTH, DEMO_HEIGHT, Constants.COLORS.CARD)
    demo:draw(x + DEMO_WIDTH / 2, DEMO_Y + DEMO_FEET, DEMO_SCALE)
    Ui.outline(x, DEMO_Y, DEMO_WIDTH, DEMO_HEIGHT, Prompts.COLORS.kick)
    Ui.text(info.title, x, DEMO_Y + 268, DEMO_WIDTH, "medium", Constants.COLORS.YELLOW)
    Ui.text(info.note, x, DEMO_Y + 303, DEMO_WIDTH)
end

function Controls:draw()
    Ui.menuBackground()
    Ui.text("How to play", 0, 8, Constants.SCREEN_WIDTH, "medium")
    local pad = Assets.scenery.controller
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(Assets.ui, pad.quad, PAD_X, PAD_Y, 0, PAD_WIDTH / pad.width, PAD_WIDTH / pad.width)
    for _, row in ipairs(ROWS) do
        if self.device ~= "keyboard" then drawPointer(row) end
        drawRow(row, self.device)
    end
    drawMore(self.device)
    local left = (Constants.SCREEN_WIDTH - #DEMOS * DEMO_WIDTH - (#DEMOS - 1) * DEMO_GAP) / 2
    for i, info in ipairs(DEMOS) do drawDemo(info, self.demos[i], left + (i - 1) * (DEMO_WIDTH + DEMO_GAP)) end
    Ui.text("B: back", 0, 684, Constants.SCREEN_WIDTH, "small", Constants.COLORS.YELLOW)
end

return Controls
