-- Checks the lane, kick, hazard and scoring rules without drawing anything
local Constants = require("constants")
local Course = require("src.race.course")
local Match = require("src.race.match")
local catalogs = require("src.data.catalogs")

local tests = {}
local STEP, SIMULATED_RACES = 1 / 60, 12
local RIGHT, WRONG = catalogs[1].words[1], catalogs[1].words[2]

local function newMatch(lanes)
    local entrants = {}
    for i = 1, #lanes do entrants[i] = { name = "P" .. i, character = "pig", color = {}, device = i } end
    local match = Match.new(catalogs[1].words, entrants, function() end)
    for i, lane in ipairs(lanes) do match.runners[i].lane, match.runners[i].x = lane, lane end
    match.phase = "running"
    return match, unpack(match.runners)
end

local function add(match, object)
    match.objects[#match.objects + 1] = object
    return object
end

local function train(lane, distance, ramp)
    return { kind = "train", lane = lane, distance = distance, length = 12, ramp = ramp, livery = 1 }
end

function tests.onlyTheRoadEdgeStopsAMove()
    local match, a, b = newMatch({ 1, 2 })
    assert(not match:move(a, -1) and a.lane == 1)
    assert(match:move(a, 1) and a.lane == 2 and b.lane == 2, "a rival must never block a move")
    match:arrange()
    assert(a.offset < 0 and b.offset > 0 and a.sharing == 2, "they stand side by side")
    assert(match:move(b, 1) and b.lane == 3)
end

function tests.kickKnocksTheNeighbourOverAndStartsCooldown()
    local match, a, b = newMatch({ 2, 3 })
    match:kick(a, 1)
    assert(a.lane == 2 and b.lane == 4 and b.stun > 0 and a.cooldown == Constants.KICK_COOLDOWN)
    a.lane, b.immune = 3, 0
    match:kick(a, 1)
    assert(b.lane == 4, "cooldown must block a second kick")
    a:update(Constants.KICK_COOLDOWN)
    match:kick(a, 1)
    assert(a.lane == 3 and b.lane == 5, "ready again after the cooldown")
end

function tests.kickClearsASharedLaneFirst()
    for _, side in ipairs({ -1, 1 }) do
        local match, a, b, c = newMatch({ 4, 4, 4 + side })
        match:kick(a, side)
        assert(a.lane == 4 and b.lane == 4 + side and c.lane == 4 + side and c.stun == 0)
    end
end

function tests.kickAtTheRoadEdgeStillLands()
    local match, a, b = newMatch({ Constants.LANES, Constants.LANES })
    b.score = 20
    match:kick(a, 1)
    assert(b.lane == Constants.LANES and b.stun > 0 and b.score == 20 - Constants.KICK_STEAL)
end

function tests.everyoneInALaneSharesWhatComes()
    local match, a, b, c = newMatch({ 3, 3, 3 })
    match:jump(c)
    match:arrive({ kind = "picture", lane = 3, distance = 0, word = RIGHT, answer = RIGHT })
    assert(a.score == Constants.CORRECT_SCORE and b.score == Constants.CORRECT_SCORE and c.score == 0)
    match:arrive(add(match, train(3, 0)))
    assert(a.lane ~= 3 and b.lane ~= 3 and c.lane ~= 3)
end

function tests.kickIntoTrainCrashesTheTarget()
    local match, a, b = newMatch({ 2, 3 })
    b.score = 20
    add(match, train(4, -2))
    match:kick(a, 1)
    assert(a.lane == 2 and b.lane == 3 and b.score == 20 - Constants.CRASH_PENALTY - Constants.KICK_STEAL and b.stun == Constants.CRASH_STUN)
end

function tests.jumpingAndImmunityBeatAKick()
    local match, a, b = newMatch({ 2, 3 })
    match:jump(b)
    match:kick(a, 1)
    assert(a.lane == 2 and b.lane == 3 and a.cooldown == Constants.WHIFF_COOLDOWN)
    a.cooldown, b.air, b.immune = 0, 0, 1
    match:kick(a, 1)
    assert(b.lane == 3)
end

function tests.kickStealsOnlyWhatTheTargetHas()
    local match, a, b, c = newMatch({ 2, 3, 6 })
    b.score, c.score = 20, 1
    match:kick(a, 1)
    assert(a.score == Constants.KICK_STEAL and b.score == 20 - Constants.KICK_STEAL)
    a.cooldown, a.lane = 0, 5
    match:kick(a, 1)
    assert(a.score == Constants.KICK_STEAL + 1 and c.score == 0)
end

function tests.kickHintMatchesWhatAKickWouldDo()
    local match, a, b = newMatch({ 2, 3 })
    assert(a:canKick() and a:kickTarget(1, match) == b and not a:kickTarget(-1, match))
    match:jump(b)
    assert(not a:kickTarget(1, match))
    match:kick(a, 1)
    assert(b.popup.text == "Dodged!" and a.kicking > 0 and not a.impact and not a:canKick())
end

function tests.stunnedRunnerCannotAct()
    local match, a, b = newMatch({ 2, 3 })
    a.stun = 1
    match:move(a, -1) match:jump(a) match:roll(a) match:kick(a, 1)
    assert(a.lane == 2 and a.air == 0 and a.roll == 0 and b.lane == 3)
end

function tests.picturesScore()
    local match, a, b, c = newMatch({ 1, 2, 3 })
    b.score = 20
    match:jump(c)
    match:arrive({ kind = "picture", lane = 1, distance = 0, word = RIGHT, answer = RIGHT })
    match:arrive({ kind = "picture", lane = 2, distance = 0, word = WRONG, answer = RIGHT })
    match:arrive({ kind = "picture", lane = 3, distance = 0, word = RIGHT, answer = RIGHT })
    assert(a.score == Constants.CORRECT_SCORE and b.score == 20 - Constants.WRONG_PENALTY and c.score == 0)
    assert(match.catchers[a] and not match.catchers[b] and not match.catchers[c])
end

function tests.eachBarrierNeedsItsOwnMove()
    for kind, clearedBy in pairs({ low = "jump", log = "jump", poop = "jump", high = "roll" }) do
        for _, action in ipairs({ "jump", "roll", "none" }) do
            local match, a = newMatch({ 3 })
            a.score = 10
            if action ~= "none" then match[action](match, a) end
            match:arrive({ kind = kind, lane = 3, distance = 0 })
            assert((a.stun > 0) == (action ~= clearedBy), kind .. " with " .. action)
        end
    end
end

function tests.crashingProtectsForAMoment()
    local match, a = newMatch({ 3 })
    a.score = 20
    match:arrive({ kind = "low", lane = 3, distance = 0 })
    match:arrive({ kind = "high", lane = 3, distance = 0 })
    assert(a.score == 20 - Constants.CRASH_PENALTY)
end

function tests.trainKnocksRunnerIntoAnOpenLane()
    local match, a, b = newMatch({ 3, 2 })
    a.score = 10
    add(match, train(4, 0))
    match:arrive(add(match, train(3, 0)))
    assert(a.lane == 2 and b.lane == 2 and a.stun > 0 and a.score == 10 - Constants.CRASH_PENALTY)
end

function tests.trainBlocksTheLaneBesideIt()
    local match, a = newMatch({ 3 })
    add(match, train(4, -3))
    assert(not match:move(a, 1) and a.lane == 3 and match:move(a, -1))
end

function tests.rampLeadsOverTheRoof()
    local match, a = newMatch({ 3 })
    match.speed = 10
    local parked = add(match, train(3, 0.1, true))
    add(match, { kind = "marker", lane = 0, distance = 1000 })
    match:updateObjects(STEP)
    assert(a.roof == parked and a.score == 0 and a.stun == 0)
    match:arrive({ kind = "picture", lane = 3, distance = 0, word = RIGHT, answer = RIGHT })
    assert(a.score == 0, "a picture on the ground is out of reach")
    match:arrive({ kind = "picture", lane = 3, distance = 0, word = RIGHT, answer = RIGHT, roof = true })
    assert(a.score == Constants.CORRECT_SCORE)
    for _ = 1, 90 do match:updateObjects(STEP) end
    assert(a.roof == nil, "back on the ground after the train")
end

function tests.everyPictureRowHasEnoughMatches()
    for i = 1, 3000 do
        local words = catalogs[i % #catalogs + 1].words
        local rows, places = {}, {}
        for _, object in ipairs(Course.stretch(words, words[i % #words + 1], Constants.START_SPEED, love.math.random)) do
            assert(object.kind == "marker" or (object.lane >= 1 and object.lane <= Constants.LANES))
            local place = object.kind .. object.lane .. ":" .. object.distance
            assert(not places[place], "two things in one place")
            places[place] = true
            if object.kind == "picture" and not object.roof then
                local row = rows[object.distance] or { right = 0, wrong = 0 }
                rows[object.distance] = row
                local side = object.word == object.answer and "right" or "wrong"
                row[side] = row[side] + 1
            end
        end
        local count = 0
        for _, row in pairs(rows) do
            count = count + 1
            assert(row.right >= Constants.MIN_MATCHES and row.right <= Constants.MAX_MATCHES and row.wrong >= 1)
        end
        assert(count == 2)
    end
end

local function checkPositions(match)
    for _, runner in ipairs(match.runners) do
        assert(runner.lane >= 1 and runner.lane <= Constants.LANES)
        assert(runner.roof or not match:trainAt(runner.lane), "a runner is inside a train")
    end
end

function tests.computerRacesStayFair()
    local seen, points = {}, 0
    for race = 1, SIMULATED_RACES do
        local match = Match.new(catalogs[race % #catalogs + 1].words, { {}, {}, {}, {} }, function(name) seen[name] = (seen[name] or 0) + 1 end)
        local frames = 0
        while match.phase ~= "finished" do
            match:update(STEP)
            checkPositions(match)
            frames = frames + 1
            assert(frames < 60 * (Constants.RACE_DURATION + 30), "the race never ended")
        end
        for _, runner in ipairs(match.runners) do points = points + runner.score end
    end
    for _, name in ipairs({ "correct", "wrong", "crash", "kick", "jump", "roll", "horn" }) do assert(seen[name], "never happened: " .. name) end
    print(("SIMULATED %d races: average score %d; per race: %d correct, %d wrong, %d crashes, %d kicks"):format(SIMULATED_RACES,
        points / SIMULATED_RACES / 4, seen.correct / SIMULATED_RACES, seen.wrong / SIMULATED_RACES, seen.crash / SIMULATED_RACES, seen.kick / SIMULATED_RACES))
end

function tests.tiesShareAPlace()
    local match, a, b, c = newMatch({ 1, 2, 3 })
    a.score, b.score, c.score = 5, 10, 10
    local order = match:standings()
    assert(order[1].place == 1 and order[2].place == 1 and order[3].place == 3 and order[3].runner == a)
end

return function()
    local passed, failed = 0, 0
    for name, test in pairs(tests) do
        local ok, message = pcall(test)
        if ok then passed = passed + 1 else failed = failed + 1 print("FAILED " .. name .. ": " .. tostring(message)) end
    end
    print(("RULES %d passed, %d failed"):format(passed, failed))
    return failed == 0
end
