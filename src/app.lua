-- Scene switching, screen scaling, and one input path for controllers and keyboard.
-- Scenes receive scene:pressed(button, device), where button is a gamepad button name.
local Constants = require("constants")
local Assets = require("src.assets")
local Sounds = require("src.sounds")
local Text = require("src.text")

local App = { scene = nil }

local MAX_FRAME_TIME = 0.1  -- Longest step to simulate after a loading hitch
-- Up and down need a firmer push, so changing lane never jumps or rolls by accident
local STICK_PRESS, STICK_RELEASE = { leftx = 0.6, lefty = 0.8 }, 0.35
local KEYS = {
    left = "dpleft", right = "dpright", up = "dpup", down = "dpdown", space = "dpup",
    ["return"] = "a", backspace = "b", escape = "start", q = "leftshoulder", e = "rightshoulder", x = "x", y = "y", tab = "back"
}
local stickHeld = {}

function App.go(name, params)
    App.scene = require("src.scenes." .. name).new(App, params or {})
end

function App.press(button, device)
    App.scene:pressed(button, device)
end

function App.load()
    Assets.load()
    Sounds.load()
    App.go("title")
end

function love.update(dt)
    App.scene:update(math.min(dt, MAX_FRAME_TIME))
end

-- Fit the game to the real screen: 720p handheld, 1080p docked, or any window size on PC
function love.draw()
    local width, height = love.graphics.getDimensions()
    local scale = math.min(width / Constants.SCREEN_WIDTH, height / Constants.SCREEN_HEIGHT)
    local left, top = (width - Constants.SCREEN_WIDTH * scale) / 2, (height - Constants.SCREEN_HEIGHT * scale) / 2
    love.graphics.push()
    love.graphics.translate(left, top)
    love.graphics.scale(scale, scale)
    App.scene:draw()
    if Constants.SHOW_FPS then
        love.graphics.setColor(Constants.COLORS.WHITE)
        Text.print("FPS " .. love.timer.getFPS(), 12, 690)
    end
    love.graphics.pop()

    -- Cover whatever was drawn outside the picture
    love.graphics.setColor(0, 0, 0, 1)
    if left > 0.5 then
        love.graphics.rectangle("fill", 0, 0, left, height)
        love.graphics.rectangle("fill", width - left, 0, left, height)
    elseif top > 0.5 then
        love.graphics.rectangle("fill", 0, 0, width, top)
        love.graphics.rectangle("fill", 0, height - top, width, top)
    end
end

function love.gamepadpressed(joystick, button)
    App.press(button, joystick:getID())
end

-- A flick of the left stick counts as one d-pad press; it must recentre before it counts again
function love.gamepadaxis(joystick, axis, value)
    if not STICK_PRESS[axis] then return end
    local key = joystick:getID() .. axis
    if math.abs(value) < STICK_RELEASE then
        stickHeld[key] = nil
    elseif math.abs(value) > STICK_PRESS[axis] and not stickHeld[key] then
        stickHeld[key] = true
        local button = axis == "leftx" and (value < 0 and "dpleft" or "dpright") or (value < 0 and "dpup" or "dpdown")
        App.press(button, joystick:getID())
    end
end

function love.keypressed(key, _, isRepeat)
    if KEYS[key] and not isRepeat then App.press(KEYS[key], "keyboard") end
end

local function suspend()
    if App.scene and App.scene.suspend then App.scene:suspend() end
end

function love.focus(focused)
    if not focused then suspend() end
end

function love.joystickremoved() suspend() end

return App
