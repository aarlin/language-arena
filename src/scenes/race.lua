-- Plays one match: turns buttons into moves, and match events into sound
local catalogs = require("src.data.catalogs")
local Constants = require("constants")
local Assets = require("src.assets")
local Hud = require("src.race.hud")
local Match = require("src.race.match")
local Sounds = require("src.sounds")
local Ui = require("src.ui")
local View = require("src.race.view")
local Voice = require("src.voice")

local Race = {}
Race.__index = Race

local FINISH_PAUSE = 2
local ACTIONS = {
    dpleft = { "move", -1 }, dpright = { "move", 1 },
    leftshoulder = { "kick", -1 }, y = { "kick", -1 }, rightshoulder = { "kick", 1 }, a = { "kick", 1 },
    dpdown = { "roll" }, dpup = { "jump" }, b = { "jump" }, x = { "jump" }
}

function Race.new(app, params)
    local words = catalogs[params.catalogIndex].words
    Voice.load(words)
    for _, entrant in ipairs(params.entrants) do Assets.character(entrant.character) end

    local function onEvent(name, detail)
        if name == "word" then Voice.say(detail) else Sounds.play(name) end
    end
    return setmetatable({
        app = app, params = params, time = 0, finished = 0, paused = false,
        match = Match.new(words, params.entrants, onEvent)
    }, Race)
end

function Race:suspend()
    if self.match.phase ~= "finished" then self.paused = true end
end

function Race:update(dt)
    if self.paused then return end
    self.time = self.time + dt
    self.match:update(dt)
    if self.match.phase == "finished" then
        self.finished = self.finished + dt
        if self.finished >= FINISH_PAUSE then
            self.app.go("results", { race = self.params, standings = self.match:standings() })
        end
    end
end

function Race:pressed(button, device)
    if button == "start" then
        self.paused = not self.paused and self.match.phase ~= "finished"
    elseif self.paused then
        if button == "b" then self.app.go("catalog", { index = self.params.catalogIndex, device = device }) end
        if button == "a" then self.paused = false end
        if button == "x" then self.app.go("controls", { back = self, device = device }) end
    elseif button == "back" then
        if self.match.word then Voice.say(self.match.word) end
    else
        local runner, action = self.match:runnerFor(device), ACTIONS[button]
        if runner and action then self.match[action[1]](self.match, runner, action[2]) end
    end
end

function Race:draw()
    View.draw(self.match, self.time)
    Hud.draw(self.match)
    if self.match.phase == "finished" then
        Ui.text("Finish!", 0, 220, Constants.SCREEN_WIDTH, "large", Constants.COLORS.YELLOW)
    end
    if self.paused then
        Ui.panel(390, 230, 500, 234, Constants.COLORS.MENU)
        Ui.text("Paused", 390, 235, 500, "large")
        Ui.text("A: resume    B: leave the race", 390, 350, 500, "medium")
        Ui.text("X: how to play", 390, 396, 500, "medium", Constants.COLORS.YELLOW)
    end
end

return Race
