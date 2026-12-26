-- Choose which words to race for
local catalogs = require("src.data.catalogs")
local Constants = require("constants")
local Assets = require("src.assets")
local Sounds = require("src.sounds")
local Ui = require("src.ui")

local Catalog = {}
Catalog.__index = Catalog

local CARD_WIDTH, CARD_HEIGHT, CARD_GAP, CARD_Y = 300, 340, 34, 180
local PICTURE_SIZE, PICTURES_PER_ROW, PICTURES = 76, 3, 6

function Catalog.new(app, params)
    return setmetatable({ app = app, device = params.device, index = params.index or 1 }, Catalog)
end

function Catalog:update() end

function Catalog:pressed(button, device)
    if button == "dpleft" or button == "dpright" then
        self.index = (self.index - 1 + (button == "dpleft" and -1 or 1)) % #catalogs + 1
        Sounds.play("move")
    elseif button == "a" then
        Sounds.play("ready")
        self.app.go("join", { catalogIndex = self.index, device = device })
    elseif button == "b" then
        self.app.go("title")
    end
end

local function drawCard(catalog, x, selected)
    Ui.panel(x, CARD_Y, CARD_WIDTH, CARD_HEIGHT, selected and Constants.COLORS.CARD_SELECTED or Constants.COLORS.CARD)
    Ui.outline(x, CARD_Y, CARD_WIDTH, CARD_HEIGHT, selected and Constants.COLORS.YELLOW or Constants.COLORS.GRAY)
    Ui.text(catalog.title, x, CARD_Y + 12, CARD_WIDTH, "medium")
    Ui.text(catalog.name, x, CARD_Y + 48, CARD_WIDTH, "medium")

    local cell = (CARD_WIDTH - 20) / PICTURES_PER_ROW
    love.graphics.setColor(1, 1, 1, 1)
    for i = 1, PICTURES do
        local column, row = (i - 1) % PICTURES_PER_ROW, math.floor((i - 1) / PICTURES_PER_ROW)
        Ui.sprite(Assets.objects[catalog.words[i].id], x + 10 + (column + 0.5) * cell, CARD_Y + 142 + row * cell, PICTURE_SIZE)
    end
    Ui.text(#catalog.words .. " words", x, CARD_Y + CARD_HEIGHT - 38, CARD_WIDTH)
end

function Catalog:draw()
    Ui.menuBackground()
    Ui.text("Choose your words", 0, 90, Constants.SCREEN_WIDTH, "medium")
    local width = #catalogs * CARD_WIDTH + (#catalogs - 1) * CARD_GAP
    for i, catalog in ipairs(catalogs) do
        drawCard(catalog, (Constants.SCREEN_WIDTH - width) / 2 + (i - 1) * (CARD_WIDTH + CARD_GAP), i == self.index)
    end
    Ui.text("Left/Right: choose    A: confirm    B: back", 0, 560, Constants.SCREEN_WIDTH)
end

return Catalog
