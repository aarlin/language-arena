-- Builds the stretch of road for one word: rows of pictures with barriers and trains in between.
-- Everything is an object { kind, lane, distance }. Trains add length, closing (extra speed) and ramp.
--   picture: catch it      low, log, poop: jump      high: roll      train: change lane, or run up the ramp
--   marker: not drawn; the word is over once it passes
local Constants = require("constants")

local Course = {}

local PICTURE_ROWS, BARRIER_ROWS, TRAIN_ROWS = { 0, 26 }, { 13, 39, 52 }, { 13, 39 }
local CLEARANCE = 3  -- Free road needed between two things in the same lane
local LIVERIES = 3

local function shuffled(list, random)
    for i = #list, 2, -1 do
        local j = random(i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

local function between(low, high, random) return low + random(high - low + 1) - 1 end

function Course.pickWord(words, except, random)
    local word
    repeat word = words[random(#words)] until not except[word]
    return word
end

-- Lanes with nothing between those distances, in random order. An oncoming train keeps its whole lane clear.
local function openLanes(objects, from, to, random)
    local taken, lanes = {}, {}
    for _, object in ipairs(objects) do
        local clear = object.distance > to + CLEARANCE or object.distance + (object.length or 0) < from - CLEARANCE
        if (object.closing or 0) > 0 or not clear then taken[object.lane] = true end
    end
    for lane = 1, Constants.LANES do
        if not taken[lane] then lanes[#lanes + 1] = lane end
    end
    return shuffled(lanes, random)
end

local function addParked(objects, lane, distance, word, random)
    local ramp = random() < Constants.RAMP_CHANCE
    local length = between(Constants.TRAIN_MIN_LENGTH, Constants.TRAIN_MAX_LENGTH, random)
    objects[#objects + 1] = { kind = "train", lane = lane, distance = distance, length = length, ramp = ramp, livery = random(LIVERIES) }
    if ramp then  -- a bonus picture on the roof
        objects[#objects + 1] = { kind = "picture", lane = lane, distance = distance + Constants.RAMP_LENGTH + 4, word = word, answer = word, roof = true }
    end
end

-- It covers extra ground, so it starts further away to arrive on cue
local function addOncoming(objects, lane, distance, speed, random)
    objects[#objects + 1] = {
        kind = "train", lane = lane, distance = distance * (speed + Constants.ONCOMING_SPEED) / speed,
        length = Constants.TRAIN_MIN_LENGTH, closing = Constants.ONCOMING_SPEED, livery = random(LIVERIES)
    }
end

local function addTrains(objects, distance, word, speed, random)
    local roll = random()
    local parked = roll < Constants.PARKED_CHANCE
    if not parked and roll > Constants.PARKED_CHANCE + Constants.ONCOMING_CHANCE then return end
    local lanes = openLanes(objects, distance, distance + Constants.TRAIN_MAX_LENGTH, random)
    for i = 1, random(Constants.MAX_TRAINS) do
        if parked then
            addParked(objects, lanes[i], distance, word, random)
        else
            addOncoming(objects, lanes[i], distance, speed, random)
        end
    end
end

local function addPictures(objects, distance, words, word, random)
    local lanes, used, nextLane = openLanes(objects, distance, distance, random), { [word] = true }, 0
    local function place(object)
        nextLane = nextLane + 1
        if not lanes[nextLane] then return end
        object.lane, object.distance = lanes[nextLane], distance
        objects[#objects + 1] = object
    end

    local room = math.max(Constants.MIN_MATCHES, #lanes - Constants.WRONG_PER_ROW)
    for _ = 1, math.min(room, between(Constants.MIN_MATCHES, Constants.MAX_MATCHES, random)) do
        place({ kind = "picture", word = word, answer = word })
    end
    for _ = 1, Constants.WRONG_PER_ROW do
        local other = Course.pickWord(words, used, random)
        used[other] = true
        place({ kind = "picture", word = other, answer = word })
    end
    if random() < Constants.POOP_CHANCE then place({ kind = "poop" }) end
end

local function addBarriers(objects, distance, random)
    local lanes = openLanes(objects, distance, distance, random)
    local count = random() < Constants.WALL_CHANCE and #lanes or between(Constants.MIN_BARRIERS, Constants.MAX_BARRIERS, random)
    local kinds = { "low", "high", "log", "high", "low" }
    for i = 1, math.min(count, #lanes) do
        objects[#objects + 1] = { kind = kinds[random(#kinds)], lane = lanes[i], distance = distance }
    end
end

function Course.stretch(words, word, speed, random)
    local objects, start = {}, Constants.SPAWN_DISTANCE
    for _, offset in ipairs(TRAIN_ROWS) do addTrains(objects, start + offset, word, speed, random) end
    for _, offset in ipairs(PICTURE_ROWS) do addPictures(objects, start + offset, words, word, random) end
    for _, offset in ipairs(BARRIER_ROWS) do addBarriers(objects, start + offset, random) end
    objects[#objects + 1] = { kind = "marker", lane = 0, distance = start + PICTURE_ROWS[#PICTURE_ROWS] + 0.5 }
    return objects
end

return Course
