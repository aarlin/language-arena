-- Players join with their own controller, pick a character and get ready. Computer rivals fill the empty places.
local Constants = require("constants")
local Assets = require("src.assets")
local Sounds = require("src.sounds")
local Ui = require("src.ui")

local Join = {}
Join.__index = Join

local SLOT_WIDTH, SLOT_HEIGHT, SLOT_GAP, SLOT_Y = 260, 350, 20, 160
local CONFIRM = { a = true, leftshoulder = true, rightshoulder = true }  -- a lone sideways Joy-Con may lack A

function Join.new(app, params)
    local self = setmetatable({ app = app, catalogIndex = params.catalogIndex, slots = {}, rivals = true }, Join)
    if params.device then self:join(params.device) end
    return self
end

function Join:update() end

function Join:slotFor(device)
    for i, slot in ipairs(self.slots) do
        if slot.device == device then return slot, i end
    end
end

function Join:isTaken(character)
    for _, slot in ipairs(self.slots) do
        if slot.character == character then return true end
    end
    return false
end

-- The next character in that direction which nobody else has
function Join:nextFree(index, step)
    local count = #Constants.CHARACTERS
    for offset = 1, count do
        local candidate = (index - 1 + offset * step) % count + 1
        if not self:isTaken(candidate) then return candidate end
    end
    return index
end

function Join:join(device)
    if #self.slots >= Constants.MAX_RUNNERS then return end
    self.slots[#self.slots + 1] = { device = device, character = self:nextFree(0, 1), ready = false }
    Sounds.play("ready")
end

function Join:allReady()
    for _, slot in ipairs(self.slots) do
        if not slot.ready then return false end
    end
    return #self.slots > 0 and (self.rivals or #self.slots > 1)
end

function Join:start()
    local entrants = {}
    for i, slot in ipairs(self.slots) do
        entrants[i] = { name = "P" .. i, device = slot.device, character = Constants.CHARACTERS[slot.character].id, color = Constants.PLAYER_COLORS[i] }
    end
    while self.rivals and #entrants < Constants.MAX_RUNNERS do
        local free = self:nextFree(0, 1)
        self.slots[#self.slots + 1] = { character = free, ready = true }
        entrants[#entrants + 1] = { name = "CPU", character = Constants.CHARACTERS[free].id, color = Constants.PLAYER_COLORS[#entrants + 1] }
    end
    self.app.go("race", { catalogIndex = self.catalogIndex, entrants = entrants })
end

function Join:pressed(button, device)
    local slot, index = self:slotFor(device)
    if button == "y" then
        self.rivals = not self.rivals
        Sounds.play("move")
    elseif button == "x" then
        self.app.go("controls", { back = self, device = device })
    elseif CONFIRM[button] or button == "start" then
        if not slot then
            self:join(device)
        elseif not slot.ready then
            slot.ready = true
            Sounds.play("ready")
        elseif self:allReady() then
            self:start()
        end
    elseif button == "b" then
        if slot and slot.ready then
            slot.ready = false
        elseif slot then
            table.remove(self.slots, index)
        else
            self.app.go("catalog", { index = self.catalogIndex, device = device })
        end
    elseif slot and not slot.ready and (button == "dpleft" or button == "dpright") then
        slot.character = self:nextFree(slot.character, button == "dpleft" and -1 or 1)
        Sounds.play("move")
    end
end

local function drawSlot(slot, index, rivals)
    local x = (Constants.SCREEN_WIDTH - 4 * SLOT_WIDTH - 3 * SLOT_GAP) / 2 + (index - 1) * (SLOT_WIDTH + SLOT_GAP)
    local color = Constants.PLAYER_COLORS[index]
    Ui.panel(x, SLOT_Y, SLOT_WIDTH, SLOT_HEIGHT, slot and slot.ready and Constants.COLORS.CARD_SELECTED or Constants.COLORS.CARD)
    Ui.outline(x, SLOT_Y, SLOT_WIDTH, SLOT_HEIGHT, slot and color or Constants.COLORS.GRAY)
    if not slot then
        Ui.text("Press A to join", x, SLOT_Y + 140, SLOT_WIDTH, "medium", Constants.COLORS.GRAY)
        if rivals then Ui.text("or a computer rival", x, SLOT_Y + 184, SLOT_WIDTH, "small", Constants.COLORS.GRAY) end
        return
    end
    local character = Constants.CHARACTERS[slot.character]
    Ui.text("P" .. index, x, SLOT_Y + 12, SLOT_WIDTH, "medium", color)
    love.graphics.setColor(1, 1, 1, 1)
    Ui.sprite(Assets.portraits[character.id], x + SLOT_WIDTH / 2, SLOT_Y + 152, 180)
    Ui.text(slot.ready and character.name or "< " .. character.name .. " >", x, SLOT_Y + 254, SLOT_WIDTH, "medium")
    Ui.text(slot.ready and "Ready!" or "A: ready", x, SLOT_Y + 302, SLOT_WIDTH, "small", slot.ready and Constants.COLORS.GOOD or nil)
end

function Join:draw()
    Ui.menuBackground()
    Ui.text("Who is running?", 0, 80, Constants.SCREEN_WIDTH, "medium")
    for i = 1, Constants.MAX_RUNNERS do drawSlot(self.slots[i], i, self.rivals) end
    Ui.text("Y: computer rivals " .. (self.rivals and "ON" or "OFF") .. "    X: how to play    B: back", 0, 540, Constants.SCREEN_WIDTH)
    if self:allReady() then
        Ui.text("Press A to start!", 0, 590, Constants.SCREEN_WIDTH, "medium", Constants.COLORS.YELLOW)
    elseif #self.slots == 1 and not self.rivals then
        Ui.text("One more player needed", 0, 590, Constants.SCREEN_WIDTH, "medium", Constants.COLORS.BAD)
    end
end

return Join
