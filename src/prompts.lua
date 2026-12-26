-- Button hints: which buttons do what, and the colored badges that show them.
-- Colors match the controller drawn by tools/controls_art.py.
local Ui = require("src.ui")

local Prompts = {}

local WHITE = { 1, 1, 1, 1 }
local OUTLINE = { 0.14, 0.1, 0.12, 1 }

Prompts.COLORS = {
    move = { 0.26, 0.6, 0.9 }, jump = { 0.24, 0.65, 0.36 }, roll = { 0.88, 0.54, 0.17 }, kick = { 0.88, 0.3, 0.32 }, other = { 0.49, 0.53, 0.59 }
}

local PAD = { move = { "left", "right" }, jump = { "up", "B", "X" }, roll = { "down" }, kickLeft = { "L", "Y" }, kickRight = { "R", "A" }, pause = { "+" }, hear = { "-" } }
local KEYBOARD = { move = { "left", "right" }, jump = { "up" }, roll = { "down" }, kickLeft = { "Q" }, kickRight = { "E" }, pause = { "Esc" }, hear = { "Tab" } }
local ARROWS = { left = { -1, 0 }, right = { 1, 0 }, up = { 0, -1 }, down = { 0, 1 } }
local SMALL_TEXT_HEIGHT = 27

-- The buttons for an action, on that player's device
function Prompts.buttons(action, device)
    return (device == "keyboard" and KEYBOARD or PAD)[action]
end

-- A triangle pointing along dx, dy
function Prompts.arrow(x, y, dx, dy, size)
    love.graphics.polygon("fill", x + dx * size, y + dy * size,
        x - dx * size * 0.6 + dy * size, y - dy * size * 0.6 + dx * size,
        x - dx * size * 0.6 - dy * size, y - dy * size * 0.6 - dx * size)
end

-- One round button (wider for a key with a long name) centered at x, y
function Prompts.badge(button, x, y, radius, color)
    local half = #button > 1 and not ARROWS[button] and radius * 1.4 or radius
    love.graphics.setColor(OUTLINE)
    love.graphics.rectangle("fill", x - half - 3, y - radius - 3, half * 2 + 6, radius * 2 + 6, radius + 3, radius + 3)
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", x - half, y - radius, half * 2, radius * 2, radius, radius)
    local arrow = ARROWS[button]
    if arrow then
        love.graphics.setColor(WHITE)
        Prompts.arrow(x, y, arrow[1], arrow[2], radius * 0.5)
    else
        Ui.text(button, x - 40, y - SMALL_TEXT_HEIGHT / 2, 80)
    end
end

return Prompts
