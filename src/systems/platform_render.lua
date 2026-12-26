-- Draws the background and the platforms. Runs before Rendering so players stand in front of them.
local Concord = require("lib.concord.init")
local Constants = require("constants")
local Assets = require("src.assets")

local PlatformRender = Concord.system({
    pool = {"platform", "position", "dimensions"}
})

-- The art hangs below the platform's solid area; only its width follows the entity
local function drawFloating(sprite, x, y, width)
    love.graphics.draw(Assets.ui, sprite.quad, x, y, 0, width / sprite.width, 1)
end

local function drawGround(sprite, x, y, width)
    for offset = 0, width - 1, sprite.width do
        love.graphics.draw(Assets.ui, sprite.quad, x + offset, y)
    end
end

function PlatformRender:draw()
    love.graphics.setColor(1, 1, 1, 1)
    local background = Assets.background
    love.graphics.draw(background, 0, 0, 0,
        Constants.SCREEN_WIDTH / background:getWidth(), Constants.SCREEN_HEIGHT / background:getHeight())

    for _, entity in ipairs(self.pool) do
        local position, width = entity.position, entity.dimensions.width
        if width >= Constants.SCREEN_WIDTH then
            drawGround(Assets.platforms.ground, position.x, position.y, width)
        else
            local sprite = entity.platform.isBouncy and Assets.platforms.bouncy or Assets.platforms.floating
            drawFloating(sprite, position.x, position.y, width)
        end
    end
end

return PlatformRender
