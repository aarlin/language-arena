-- The winner dances; everyone else lies down
local Constants = require("constants")
local Assets = require("src.assets")
local Sounds = require("src.sounds")
local Ui = require("src.ui")

local Results = {}
Results.__index = Results

local FRAME_TIME, INPUT_DELAY = 0.08, 1  -- The delay stops a late shove from skipping this screen
local COLUMN_WIDTH, FLOOR_Y = 280, 500
local PLACES = { "1st", "2nd", "3rd", "4th" }

function Results.new(app, params)
    return setmetatable({ app = app, race = params.race, standings = params.standings, time = 0 }, Results)
end

function Results:update(dt) self.time = self.time + dt end

function Results:pressed(button, device)
    if self.time < INPUT_DELAY then return end
    Sounds.play("ready")
    if button == "a" or button == "start" then
        self.app.go("race", self.race)
    elseif button == "b" then
        self.app.go("catalog", { index = self.race.catalogIndex, device = device })
    end
end

local function drawEntry(entry, x, time)
    local runner, won = entry.runner, entry.place == 1
    local character = Assets.character(runner.character)
    local frames = character.frames[won and "dance" or "ko"]
    local step = math.floor(time / FRAME_TIME)
    local frame = won and frames[step % #frames + 1] or frames[math.min(step + 1, #frames)]
    local scale = (won and 190 or 140) / frame.width
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(character.image, frame.quad, x + (COLUMN_WIDTH - frame.width * scale) / 2, FLOOR_Y - frame.height * scale, 0, scale, scale)
    Ui.text(PLACES[entry.place] .. "  " .. runner.name, x, FLOOR_Y + 12, COLUMN_WIDTH, "medium", runner.color)
    Ui.text(runner.score .. " points", x, FLOOR_Y + 50, COLUMN_WIDTH, "medium")
end

function Results:draw()
    Ui.menuBackground()
    Ui.text("Results", 0, 60, Constants.SCREEN_WIDTH, "large")
    local left = (Constants.SCREEN_WIDTH - #self.standings * COLUMN_WIDTH) / 2
    for i, entry in ipairs(self.standings) do drawEntry(entry, left + (i - 1) * COLUMN_WIDTH, self.time) end
    Ui.text("A: race again    B: change words", 0, 630, Constants.SCREEN_WIDTH, "medium", Constants.COLORS.YELLOW)
end

return Results
