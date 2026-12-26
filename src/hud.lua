-- Everything drawn over the arena: the word to hunt for, the last catch, the timer and the scores
local Constants = require("constants")
local Round = require("src.round")
local Text = require("src.text")

local Hud = {}

local PANEL_WIDTH, PANEL_HEIGHT, PANEL_Y = 260, 128, 10
local SCORE_X, SCORE_Y, SCORE_WIDTH, SCORE_ROW = 10, 36, 210, 26

local function panel(x, y, width, height)
    love.graphics.setColor(Constants.COLORS.PANEL)
    love.graphics.rectangle("fill", x, y, width, height, 12, 12)
end

local function drawWord()
    local x = (Constants.SCREEN_WIDTH - PANEL_WIDTH) / 2
    panel(x, PANEL_Y, PANEL_WIDTH, PANEL_HEIGHT)
    love.graphics.setColor(Constants.COLORS.WHITE)
    Text.printCentered(Round.word.character, x, PANEL_Y - 4, PANEL_WIDTH, "large")
    love.graphics.setColor(Constants.COLORS.YELLOW)
    Text.printCentered(Round.word.pinyin, x, PANEL_Y + 67, PANEL_WIDTH, "medium")
    love.graphics.setColor(Constants.COLORS.WHITE)
    Text.printCentered("Y: hear it again", x, PANEL_Y + 103, PANEL_WIDTH)

    local feedback = Round.feedback
    if feedback then
        panel(x - 60, PANEL_Y + PANEL_HEIGHT + 6, PANEL_WIDTH + 120, 38)
        love.graphics.setColor(feedback.correct and Constants.COLORS.LIGHT_GREEN or Constants.COLORS.PINK)
        Text.printCentered(feedback.text, x - 60, PANEL_Y + PANEL_HEIGHT + 7, PANEL_WIDTH + 120, "medium")
    end
end

function Hud.draw(playerEntities, gameTimer)
    drawWord()

    panel(Constants.SCREEN_WIDTH - 110, 10, 100, 30)
    love.graphics.setColor(Constants.COLORS.WHITE)
    Text.printCentered("Time: " .. math.floor(gameTimer), Constants.SCREEN_WIDTH - 110, 15, 100)

    panel(SCORE_X, SCORE_Y, SCORE_WIDTH, #playerEntities * SCORE_ROW + 8)
    love.graphics.setColor(Constants.COLORS.WHITE)
    for i, entity in ipairs(playerEntities) do
        local player, y = entity.player, SCORE_Y + 6 + (i - 1) * SCORE_ROW
        Text.print(player.name .. " (" .. player.characterType .. ")", SCORE_X + 10, y)
        Text.print(player.score, SCORE_X + SCORE_WIDTH - 40, y)
    end
end

return Hud
