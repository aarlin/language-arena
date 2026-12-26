-- Small drawing helpers shared by the screens
local Constants = require("constants")
local Assets = require("src.assets")
local Text = require("src.text")

local Ui = {}

function Ui.panel(x, y, width, height, color)
    love.graphics.setColor(color or Constants.COLORS.PANEL)
    love.graphics.rectangle("fill", x, y, width, height, 14, 14)
end

function Ui.outline(x, y, width, height, color)
    love.graphics.setColor(color)
    love.graphics.rectangle("line", x, y, width, height, 14, 14)
end

function Ui.text(text, x, y, width, size, color)
    love.graphics.setColor(color or Constants.COLORS.WHITE)
    Text.printCentered(text, x, y, width, size)
end

-- The forest behind the menus, darkened so text stays readable
function Ui.menuBackground()
    love.graphics.setColor(0.45, 0.5, 0.55, 1)
    love.graphics.draw(Assets.background, 0, 0)
end

-- Draw a sprite from the UI texture with its center at x, y
function Ui.sprite(sprite, x, y, size)
    love.graphics.draw(Assets.ui, sprite.quad, x - size / 2, y - size / 2, 0, size / sprite.width, size / sprite.height)
end

return Ui
