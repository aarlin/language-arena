-- Rendering System
local Concord = require("lib.concord.init")
local Constants = require("constants")
local config = require("config")
local Assets = require("src.assets")
local Text = require("src.text")

-- Define the rendering system with all the component pools it needs
local Rendering = Concord.system({
    players = {"player", "position", "dimensions", "animation"},
    boxes = {"box", "position", "dimensions"},
    controllers = {"controller", "player"}
})

-- Update animation frames
function Rendering:update(dt)
    for _, entity in ipairs(self.players) do
        local player = entity.player
        local animation = entity.animation
        
        if player.characterType and player.characterType ~= "" then
            -- Update animation timer
            animation.animationTimer = animation.animationTimer + dt
            
            -- Update frame when timer exceeds animation speed
            if animation.animationTimer >= animation.animationSpeed then
                animation.animationTimer = 0
                animation.currentFrame = animation.currentFrame + 1
                
                -- Loop back to first frame if we've reached the end
                local maxFrames = animation.maxFrames[animation.currentAnimation] or 1
                if animation.currentFrame > maxFrames then
                    animation.currentFrame = 1
                end
            end
        end
    end
end

-- Draw a character's current animation frame, scaled to the player's width with its feet at the bottom of the hitbox.
-- Returns the top edge of what was drawn.
function Rendering:drawCharacter(player, position, dimensions, animation)
    local character = Assets.character(player.characterType)
    local frames = character and character.frames[animation.currentAnimation]
    if not frames then
        love.graphics.rectangle("fill", position.x, position.y, dimensions.width, dimensions.height)
        return position.y
    end
    
    -- The frame counter can briefly be past the end just after switching to a shorter animation
    local frame = frames[animation.currentFrame] or frames[1]
    local scale = dimensions.width / frame.width
    local top = position.y + dimensions.height - frame.height * scale
    if player.facingRight then
        love.graphics.draw(character.image, frame.quad, position.x, top, 0, scale, scale)
    else
        love.graphics.draw(character.image, frame.quad, position.x + dimensions.width, top, 0, -scale, scale)
    end
    return top
end

function Rendering:draw()
    -- Draw players
    for _, entity in ipairs(self.players) do
        local player = entity.player
        local position = entity.position
        local dimensions = entity.dimensions
        local animation = entity.animation
        
        -- Draw player as animal character
        local top = position.y
        love.graphics.setColor(1, 1, 1, 1)
        if player.characterType and player.characterType ~= "" then
            top = self:drawCharacter(player, position, dimensions, animation)
        else
            -- Fallback to rectangle if no character type
            love.graphics.rectangle("fill", position.x, position.y, dimensions.width, dimensions.height)
        end
        
        -- Draw player name
        love.graphics.setColor(Constants.COLORS.WHITE)
        Text.printCentered(player.name, position.x, top - 20, dimensions.width)
        
        -- Draw invulnerability indicator (flashing outline)
        if player.isInvulnerable and player.isFlashing then
            love.graphics.setColor(Constants.COLORS.BLUE)
            love.graphics.rectangle("line", position.x - 2, position.y - 2, 
                dimensions.width + 4, dimensions.height + 4)
        end
        
        -- Draw kick indicator
        if player.isKicking then
            love.graphics.setColor(Constants.COLORS.ORANGE)
            local kickX, kickWidth
            if player.facingRight then
                kickX = position.x + dimensions.width + Constants.KICK_HITBOX_OFFSET_X
                kickWidth = Constants.KICK_HITBOX_WIDTH
            else
                kickX = position.x - Constants.KICK_HITBOX_OFFSET_X - Constants.KICK_HITBOX_WIDTH
                kickWidth = Constants.KICK_HITBOX_WIDTH
            end
            local kickY = position.y + dimensions.height/2 - Constants.KICK_HITBOX_OFFSET_Y
            love.graphics.rectangle("fill", kickX, kickY, kickWidth, Constants.KICK_HITBOX_HEIGHT)
        end
    end
    
    -- Draw boxes
    for _, entity in ipairs(self.boxes) do
        local box = entity.box
        local position = entity.position
        local dimensions = entity.dimensions
        
        -- Draw the picture, or a colored rectangle if this box has none
        local sprite = box.sprite and Assets.objects[box.sprite]
        if sprite then
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(Assets.ui, sprite.quad, position.x, position.y, 0,
                dimensions.width / sprite.width, dimensions.height / sprite.height)
        else
            love.graphics.setColor(box.isPoop and Constants.COLORS.BROWN or Constants.COLORS.YELLOW)
            love.graphics.rectangle("fill", position.x, position.y, dimensions.width, dimensions.height)
        end
    end
    
    -- Draw debug info if enabled
    if config.debug.enabled then
        love.graphics.setColor(Constants.COLORS.WHITE)
        
        if config.debug.showFPS then
            Text.print("FPS: " .. love.timer.getFPS(), 10, 10)
        end
        
        if config.debug.showPlayerInfo then
            Text.print("Players: " .. #self.players, 10, 30)
            Text.print("Boxes: " .. #self.boxes, 10, 50)
        end
        
        -- Add joystick movement debug info
        if config.debug.showJoystickMovement then
            local debugY = 100
            for i, entity in ipairs(self.controllers) do
                local controller = entity.controller
                local player = entity.player
                
                if not controller.isBot and controller.joystick then
                    -- Get joystick values
                    local leftX = controller.joystick:getAxis(1)  -- Left stick X
                    local leftY = controller.joystick:getAxis(2)  -- Left stick Y
                    local rightX = controller.joystick:getAxis(3)  -- Right stick X
                    local rightY = controller.joystick:getAxis(4)  -- Right stick Y

                    
                    -- Print player name and joystick values
                    Text.print(string.format("Player %d: %s", i, player.name), 10, debugY)
                    Text.print(string.format("Left: (%.2f, %.2f)", leftX, leftY), 10, debugY + 20)
                    Text.print(string.format("Right: (%.2f, %.2f)", rightX, rightY), 10, debugY + 40)
                    
                    -- Draw visual representation of joystick movement
                    local stickSize = 50
                    local centerX = 200
                    local centerY = debugY + 30
                    
                    -- Draw left stick
                    love.graphics.setColor(Constants.COLORS.WHITE)
                    love.graphics.circle("line", centerX, centerY, stickSize/2)
                    love.graphics.setColor(Constants.COLORS.BLUE)
                    love.graphics.circle("fill", centerX + leftX * stickSize/2, centerY + leftY * stickSize/2, 5)
                    
                    -- Draw right stick
                    love.graphics.setColor(Constants.COLORS.WHITE)
                    love.graphics.circle("line", centerX + 100, centerY, stickSize/2)
                    love.graphics.setColor(Constants.COLORS.RED)
                    love.graphics.circle("fill", centerX + 100 + rightX * stickSize/2, centerY + rightY * stickSize/2, 5)
                    
                    debugY = debugY + 80
                end
            end
        end
    end
end

return Rendering 