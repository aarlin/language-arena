local Constants = require("constants")
local Ui = require("src.ui")

local Title = {}
Title.__index = Title

function Title.new(app) return setmetatable({ app = app }, Title) end
function Title:update() end

function Title:pressed(button, device)
    if button == "a" then
        self.app.go("catalog", { device = device })
    elseif button == "x" then
        self.app.go("controls", { back = self, device = device })
    elseif button == "start" then
        love.event.quit()
    end
end

function Title:draw()
    Ui.menuBackground()
    Ui.text("Language Arena", 0, 210, Constants.SCREEN_WIDTH, "large")
    Ui.text("Hear the word. Take the lane. Kick your friends.", 0, 310, Constants.SCREEN_WIDTH, "medium")
    Ui.text("A: play        X: how to play        +: quit", 0, 420, Constants.SCREEN_WIDTH, "medium", Constants.COLORS.YELLOW)
end

return Title
