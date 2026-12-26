-- Import required modules
local ECS = require("src.ecs")
local CharacterSelect = require("src.worlds.character_select")
local logger = require("logger")
local Constants = require("constants")
local config = require("config")
local PlayerMovement = require("src.systems.player_movement")  -- Import the PlayerMovement system
local Players = require("src.components.players")  -- Import the Players module
local Assets = require("src.assets")
local Text = require("src.text")
local Round = require("src.round")
local Hud = require("src.hud")
local CatalogSelect = require("src.worlds.catalog_select")

local MAX_FRAME_TIME = 0.1  -- Longest step to simulate, so a loading hitch cannot throw players through platforms

-- Game states
local GAME_STATES = {
    TITLE = "title",
    CATALOG_SELECT = "catalog_select",
    CHARACTER_SELECT = "character_select",
    PLAYING = "playing",
    GAME_OVER = "game_over"
}

-- Global variables
local gameState = GAME_STATES.TITLE
local ecs = nil
local characterSelect = nil
local catalogSelect = CatalogSelect.new()
local controllers = {}
local gameTimer = 0
local spawnTimer = 0
local playerEntities = {}  -- Store references to player entities

-- Begin a fresh round with the chosen word catalog
local function startRound()
    ecs:clearBoxes()
    for _, entity in ipairs(playerEntities) do
        entity.player.score = 0
    end
    gameTimer, spawnTimer = 0, 0
    Round.start(catalogSelect:getSelected())
    gameState = GAME_STATES.PLAYING
end

-- Drop a new box: usually a word, sometimes a poop (20% chance)
local function spawnBox()
    local x = love.math.random(Constants.BOX_SPAWN_MIN_X, Constants.BOX_SPAWN_MAX_X)
    local speed = love.math.random(Constants.BOX_MIN_SPEED, Constants.BOX_MAX_SPEED)
    local isPoop = love.math.random() < 0.2
    ecs:createBox(x, Constants.BOX_SPAWN_Y, speed, not isPoop and Round.pickFallingWord() or nil)
end

-- Create a player for every connected controller. Runs when the menus reach character select rather than at
-- startup, so controllers can be connected on the title screen.
local function setupPlayers()
    if #playerEntities > 0 then return end
    
    -- Set up controllers
    for i, joystick in ipairs(love.joystick.getJoysticks()) do
        -- Skip the built-in joycon controller on Nintendo Switch
        if joystick:isGamepad() then
            table.insert(controllers, joystick)
            logger:info("Controller %d connected: %s", i, joystick:getName())
        end
    end
    
    -- Create players based on connected controllers
    for i, joystick in ipairs(controllers) do
        local controls = {
            controller = i,
            left = "leftx",  -- Use proper gamepad axis name
            jump = "a",      -- A button on Switch
            down = "b",      -- B button on Switch (now used for running)
            kick = "leftshoulder",     -- X button on Switch
            start = "start", -- Plus button on Switch
            back = "back"    -- Minus button on Switch
        }
        
        -- Create player entity
        local color = {love.math.random(), love.math.random(), love.math.random()}
        local entity = ecs:createPlayer(100 + (i-1) * 200, Constants.GROUND_Y - Constants.PLAYER_HEIGHT, color, controls, joystick, false)
        entity.player.name = "Player " .. i
        table.insert(playerEntities, entity)  -- Store the entity reference
        
        -- Add to character select
        characterSelect:addPlayer({
            name = "Player " .. i,
            controller = joystick,
            controls = controls,
            entity = entity  -- Store the entity reference in the character select player
        })
        
        logger:info("Added player: Player %d", i)
    end
    
    -- If no controllers are connected, create a keyboard player
    if #controllers == 0 then
        logger:info("No controllers connected, creating keyboard player")
        
        -- Create keyboard player entity
        local color = {love.math.random(), love.math.random(), love.math.random()}
        local entity = ecs:createPlayer(100, Constants.GROUND_Y - Constants.PLAYER_HEIGHT, color, {}, nil, false)
        table.insert(playerEntities, entity)  -- Store the entity reference
        
        -- Add to character select
        characterSelect:addPlayer({
            name = "Keyboard Player",
            controller = nil,
            controls = {},
            entity = entity  -- Store the entity reference in the character select player
        })
    end
end

-- Initialize the game
function love.load(args)
    -- PC only: "lovec . --dev" plays by itself and checks performance (dev/ is not shipped)
    if args and args[1] == "--dev" then
        require("dev.selftest")()
    end
    
    -- Set up logging
    logger:init(config.logging)
    logger:info("Game starting...")
    
    Assets.load()
    
    -- Initialize ECS
    ecs = ECS:init()
    
    -- Initialize character select
    characterSelect = CharacterSelect.new()
end

-- Update the game
function love.update(dt)
    dt = math.min(dt, MAX_FRAME_TIME)
    
    if gameState == GAME_STATES.TITLE then
        -- Title screen logic
    elseif gameState == GAME_STATES.CHARACTER_SELECT then
        -- Character select logic
        characterSelect:update(dt)
        
        -- Check if character selection is complete
        if characterSelect:isComplete() then
            -- Get selected characters
            local selectedCharacters = characterSelect:getSelectedCharacters()
            
            -- Apply selected characters to players
            for selectPlayer, characterType in pairs(selectedCharacters) do
                if selectPlayer.entity then  -- Check if we have the entity reference
                    local player = selectPlayer.entity.player
                    player.characterType = characterType
                    Assets.character(characterType)  -- Load now rather than on the first frame of play
                    logger:info("Player %s assigned character: %s", player.name, characterType)
                end
            end
            
            -- Set game state to playing
            startRound()
            logger:info("Starting game")
        end
    elseif gameState == GAME_STATES.PLAYING then
        -- Update game timer
        gameTimer = gameTimer + dt
        
        -- Update spawn timer
        spawnTimer = spawnTimer + dt
        if spawnTimer >= Constants.SPAWN_INTERVAL then
            spawnBox()
            spawnTimer = 0
        end
        
        Round.update(dt)
        
        -- Update ECS
        ecs:update(dt)
    elseif gameState == GAME_STATES.GAME_OVER then
        -- Game over logic
    end
end

-- Draw the current screen in game coordinates
local function drawScreen()
    if gameState == GAME_STATES.TITLE then
        -- Title screen drawing
        love.graphics.setColor(Constants.COLORS.WHITE)
        Text.printCentered("Language Arena", 0, Constants.SCREEN_HEIGHT / 2 - 50, Constants.SCREEN_WIDTH, "medium")
        Text.printCentered("Press A to play, or Start to quit", 0, Constants.SCREEN_HEIGHT / 2, Constants.SCREEN_WIDTH)
    elseif gameState == GAME_STATES.CATALOG_SELECT then
        catalogSelect:draw()
    elseif gameState == GAME_STATES.CHARACTER_SELECT then
        -- Character select drawing
        characterSelect:draw()
    elseif gameState == GAME_STATES.PLAYING then
        -- Draw ECS
        ecs:draw()
        
        Hud.draw(playerEntities, gameTimer)
    elseif gameState == GAME_STATES.GAME_OVER then
        -- Game over drawing
        love.graphics.setColor(Constants.COLORS.WHITE)
        Text.print("Game Over", Constants.SCREEN_WIDTH / 2 - 100, Constants.SCREEN_HEIGHT / 2 - 50)
        Text.print("Press Start to return to title", Constants.SCREEN_WIDTH / 2 - 150, Constants.SCREEN_HEIGHT / 2)
    end
end

-- Fit the game to the real screen: 720p handheld, 1080p docked, or any window size on PC
function love.draw()
    local width, height = love.graphics.getDimensions()
    local scale = math.min(width / Constants.SCREEN_WIDTH, height / Constants.SCREEN_HEIGHT)
    love.graphics.push()
    love.graphics.translate((width - Constants.SCREEN_WIDTH * scale) / 2, (height - Constants.SCREEN_HEIGHT * scale) / 2)
    love.graphics.scale(scale, scale)
    drawScreen()
    love.graphics.pop()
end

-- Handle key presses
function love.keypressed(key)
    if gameState == GAME_STATES.TITLE then
        if key == "escape" then
            love.event.quit()
        end
    elseif gameState == GAME_STATES.PLAYING then
        if key == "escape" then
            gameState = GAME_STATES.TITLE
        end
    elseif gameState == GAME_STATES.GAME_OVER then
        if key == "escape" then
            gameState = GAME_STATES.TITLE
        end
    end
end

-- Handle gamepad button presses
function love.gamepadpressed(joystick, button)
    if gameState == GAME_STATES.TITLE then
        if button == "a" then
            gameState = GAME_STATES.CATALOG_SELECT
        elseif button == "start" then
            love.event.quit()
        end
    elseif gameState == GAME_STATES.CATALOG_SELECT then
        if button == "dpleft" then
            catalogSelect:move(-1)
        elseif button == "dpright" then
            catalogSelect:move(1)
        elseif button == "a" then
            setupPlayers()
            gameState = GAME_STATES.CHARACTER_SELECT
        elseif button == "b" then
            gameState = GAME_STATES.TITLE
        end
    elseif gameState == GAME_STATES.CHARACTER_SELECT then
        -- Character select already handles button presses in its update method
        -- No need to call a separate method
    elseif gameState == GAME_STATES.PLAYING then
        if button == "y" then
            Round.repeatWord()
        end
        
        -- Find the player with this controller and pass the button press
        local playerMovementSystem = ecs.world:getSystem(PlayerMovement)
        if playerMovementSystem and playerMovementSystem.pool then
            for _, entity in ipairs(playerMovementSystem.pool) do
                if entity.controller and entity.controller.joystick == joystick then
                    -- Handle button press
                    if button == "start" then
                        gameState = GAME_STATES.TITLE
                    end
                    break
                end
            end
        end
    elseif gameState == GAME_STATES.GAME_OVER then
        if button == "start" then
            gameState = GAME_STATES.TITLE
        end
    end
end

-- Handle gamepad button releases
function love.gamepadreleased(joystick, button)
    -- Handle button releases if needed
end

function love.quit()
    logger:info("Game shutting down")
    if ecs then
        ecs:cleanup()
    end
    logger:close()  -- Close the log file
end 