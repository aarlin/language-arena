-- Drawn over the race: the called word, what the last one meant (green if anyone caught it), the clock and the scores
local Constants = require("constants")
local Assets = require("src.assets")
local Text = require("src.text")
local Ui = require("src.ui")

local Hud = {}

local PANEL_WIDTH, PANEL_HEIGHT = 280, 124
local SCORE_WIDTH, SCORE_HEIGHT = 170, 50

local function drawWord(word)
    local x = (Constants.SCREEN_WIDTH - PANEL_WIDTH) / 2
    Ui.panel(x, 10, PANEL_WIDTH, PANEL_HEIGHT)
    Ui.text(word.character, x, 4, PANEL_WIDTH, "large")
    Ui.text(word.pinyin, x, 86, PANEL_WIDTH, "medium", Constants.COLORS.YELLOW)
end

local function drawFeedback(feedback)
    local word, caught = feedback.word, next(feedback.catchers) ~= nil
    local text = ("%s = %s"):format(word.character, word.meaning)
    Ui.panel(Constants.SCREEN_WIDTH / 2 - 220, 142, 440, 42)
    Ui.text(text, Constants.SCREEN_WIDTH / 2 - 220, 144, 440, "medium", caught and Constants.COLORS.GOOD or Constants.COLORS.GRAY)
end

-- Two scores in each top corner
local function drawScore(runner, index)
    local x = index <= 2 and 12 + (index - 1) * (SCORE_WIDTH + 8)
        or Constants.SCREEN_WIDTH - 12 - (5 - index) * (SCORE_WIDTH + 8) + 8
    Ui.panel(x, 10, SCORE_WIDTH, SCORE_HEIGHT)
    Ui.outline(x, 10, SCORE_WIDTH, SCORE_HEIGHT, runner.color)
    love.graphics.setColor(1, 1, 1, 1)
    Ui.sprite(Assets.portraits[runner.character], x + 27, 35, 40)
    love.graphics.setColor(runner.color)
    Text.print(runner.name, x + 54, 21)
    Ui.text(runner.score, x + 100, 16, 70, "medium")
end

function Hud.draw(match)
    for i, runner in ipairs(match.runners) do drawScore(runner, i) end
    Ui.panel(Constants.SCREEN_WIDTH - 82, 68, 70, 38)
    Ui.text(math.ceil(match.timeLeft), Constants.SCREEN_WIDTH - 82, 68, 70, "medium", match.timeLeft < 10 and Constants.COLORS.BAD or nil)

    if match.word then drawWord(match.word) end
    if match.feedback then drawFeedback(match.feedback) end
    if match.phase == "countdown" then
        Ui.text(math.ceil(match.countdown), 0, 210, Constants.SCREEN_WIDTH, "large", Constants.COLORS.YELLOW)
        Ui.panel(240, 330, 800, 76)
        Ui.text("Catch pictures of the word you hear. One runner per lane, so shove!", 240, 340, 800)
        Ui.text("Left/Right: lane   B or Up: jump   Down: roll   L or Y: shove left   R or A: shove right", 240, 368, 800)
    end
end

return Hud
