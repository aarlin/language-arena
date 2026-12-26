-- Word catalog selection screen
local catalogs = require("src.data.catalogs")
local Constants = require("constants")
local Assets = require("src.assets")
local Text = require("src.text")

local CatalogSelect = {}
CatalogSelect.__index = CatalogSelect

local CARD_WIDTH, CARD_HEIGHT, CARD_GAP, CARD_Y = 260, 300, 30, 200
local PICTURE_SIZE, PICTURES_PER_ROW, PICTURES = 64, 3, 6

function CatalogSelect.new()
    return setmetatable({ index = 1 }, CatalogSelect)
end

function CatalogSelect:move(step)
    self.index = (self.index - 1 + step) % #catalogs + 1
end

function CatalogSelect:getSelected()
    return catalogs[self.index]
end

local function drawCard(catalog, x, selected)
    love.graphics.setColor(selected and Constants.COLORS.CARD_SELECTED or Constants.COLORS.CARD)
    love.graphics.rectangle("fill", x, CARD_Y, CARD_WIDTH, CARD_HEIGHT, 16, 16)
    love.graphics.setColor(selected and Constants.COLORS.YELLOW or Constants.COLORS.GRAY)
    love.graphics.rectangle("line", x, CARD_Y, CARD_WIDTH, CARD_HEIGHT, 16, 16)

    love.graphics.setColor(Constants.COLORS.WHITE)
    Text.printCentered(catalog.title, x, CARD_Y + 14, CARD_WIDTH, "medium")
    Text.printCentered(catalog.name, x, CARD_Y + 50, CARD_WIDTH, "medium")

    local cell = (CARD_WIDTH - 20) / PICTURES_PER_ROW
    for i = 1, PICTURES do
        local sprite = Assets.objects[catalog.words[i].id]
        local column, row = (i - 1) % PICTURES_PER_ROW, math.floor((i - 1) / PICTURES_PER_ROW)
        love.graphics.draw(Assets.ui, sprite.quad, x + 10 + column * cell + (cell - PICTURE_SIZE) / 2,
            CARD_Y + 100 + row * cell, 0, PICTURE_SIZE / sprite.width, PICTURE_SIZE / sprite.height)
    end
    Text.printCentered(#catalog.words .. " words", x, CARD_Y + CARD_HEIGHT - 32, CARD_WIDTH)
end

function CatalogSelect:draw()
    love.graphics.setColor(Constants.COLORS.WHITE)
    Text.printCentered("Choose your words", 0, 120, Constants.SCREEN_WIDTH, "medium")

    local width = #catalogs * CARD_WIDTH + (#catalogs - 1) * CARD_GAP
    for i, catalog in ipairs(catalogs) do
        drawCard(catalog, (Constants.SCREEN_WIDTH - width) / 2 + (i - 1) * (CARD_WIDTH + CARD_GAP), i == self.index)
    end

    love.graphics.setColor(Constants.COLORS.WHITE)
    Text.printCentered("D-pad: choose    A: confirm    B: back", 0, CARD_Y + CARD_HEIGHT + 40, Constants.SCREEN_WIDTH)
end

return CatalogSelect
