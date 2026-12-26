-- Every texture the game draws. Images are loaded once here, never while drawing: opening and decoding a PNG
-- inside love.draw costs whole frames on Switch.
local atlas = require("src.data.atlas")

local Assets = { objects = {}, portraits = {}, scenery = {}, runners = {}, glyphs = {} }
local characters = {}

local function newQuad(rect, sheet)
    return love.graphics.newQuad(rect[1], rect[2], rect[3], rect[4], sheet.width, sheet.height)
end

local function toSprite(rect, sheet)
    return { quad = newQuad(rect, sheet), width = rect[3], height = rect[4] }
end

-- Load everything except the results screen's character sheets, which are loaded before each race
function Assets.load()
    local ui = atlas.ui
    Assets.ui = love.graphics.newImage("assets/packed/ui.png")
    Assets.background = love.graphics.newImage("assets/packed/forest.png")
    Assets.glyphPad = ui.glyphPad

    for name, rect in pairs(ui.objects) do
        Assets.objects[name] = toSprite(rect, ui)
    end
    for name, rect in pairs(ui.portraits) do
        Assets.portraits[name] = toSprite(rect, ui)
    end
    for name, rect in pairs(ui.scenery) do
        Assets.scenery[name] = toSprite(rect, ui)
    end
    Assets.runnerSheet = love.graphics.newImage("assets/packed/runners.png")
    for name, rects in pairs(atlas.runners.frames) do
        Assets.runners[name] = {}
        for i, rect in ipairs(rects) do
            Assets.runners[name][i] = toSprite(rect, atlas.runners)
        end
    end
    for size, glyphs in pairs(ui.glyphs) do
        Assets.glyphs[size] = {}
        for char, rect in pairs(glyphs) do
            Assets.glyphs[size][char] = { quad = newQuad(rect, ui), advance = rect[5] }
        end
    end
end

-- Returns { image, frames = { dance = { sprite, ... }, ... } }, or nil for an unknown character
function Assets.character(id)
    if characters[id] then return characters[id] end

    local sheet = atlas.characters[id]
    if not sheet then return nil end

    local frames = {}
    for state, rects in pairs(sheet.frames) do
        frames[state] = {}
        for i, rect in ipairs(rects) do
            frames[state][i] = toSprite(rect, sheet)
        end
    end

    characters[id] = { image = love.graphics.newImage("assets/packed/" .. id .. ".png"), frames = frames }
    return characters[id]
end

return Assets
