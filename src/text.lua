-- Text drawn from glyphs baked into the UI texture.
-- love.graphics.print is off limits: LOVE Potion 3.0.2 uploads font textures from a buffer smaller than the GPU
-- reads, which can kill the graphics queue (error 2359-0001). It also has no Chinese glyphs in its default font.
-- Sizes: "small" (default) and "medium" hold ASCII, pinyin and every catalog word; "large" holds ASCII and the words.
local Assets = require("src.assets")

local Text = {}

local UTF8_CHAR = "[%z\1-\127\194-\244][\128-\191]*"
local MAX_CACHED = 256  -- Debug text changes constantly, so the cache must not grow forever
local cache, cached = { small = {}, medium = {}, large = {} }, 0

-- Work out where each glyph goes; most strings are the same every frame, so remember the result
local function layout(text, size)
    local found = cache[size][text]
    if found then return found end

    local glyphs = Assets.glyphs[size]
    local result, pen = { quads = {}, offsets = {} }, 0
    for char in text:gmatch(UTF8_CHAR) do
        local glyph = glyphs[char] or glyphs["?"]
        if glyph and char ~= " " then
            result.quads[#result.quads + 1] = glyph.quad
            result.offsets[#result.offsets + 1] = math.floor(pen + 0.5) - Assets.glyphPad
        end
        pen = pen + (glyph and glyph.advance or 0)
    end
    result.width = pen

    if cached >= MAX_CACHED then
        cache, cached = { small = {}, medium = {}, large = {} }, 0
    end
    cache[size][text], cached = result, cached + 1
    return result
end

-- Draw text in the current color with its top left corner at x, y
function Text.print(text, x, y, size)
    local line = layout(tostring(text), size or "small")
    local left, top = math.floor(x + 0.5), math.floor(y + 0.5)
    for i, quad in ipairs(line.quads) do
        love.graphics.draw(Assets.ui, quad, left + line.offsets[i], top)
    end
end

-- Draw text centered between x and x + limit
function Text.printCentered(text, x, y, limit, size)
    Text.print(text, x + (limit - layout(tostring(text), size or "small").width) / 2, y, size)
end

return Text
