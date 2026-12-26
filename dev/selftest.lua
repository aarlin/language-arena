-- lovec . --dev    Runs dev/rules.lua, then plays a whole race through the real menus with scripted controllers.
-- ARENA_PLAYERS=1..4, ARENA_CATALOG=1..3, ARENA_SEED=n, ARENA_NO_JIT=1 and ARENA_SHOTS=1 (screenshots) change the run.
local Constants = require("constants")
local Cpu = require("src.race.cpu")

local function setting(name, default) return tonumber(os.getenv("ARENA_" .. name) or default) end
local STEP = 1 / 60
local PLAYERS, CATALOG, SHOTS, NO_JIT = setting("PLAYERS", 2), setting("CATALOG", 1), setting("SHOTS", 0) > 0, setting("NO_JIT", 0) > 0
-- LuaJIT keeps up to a few MB of compiled code in the same count, so only a run without it shows small leaks
local MEMORY_LIMIT_KB = NO_JIT and 256 or 4096
local CONTROLS_END = 300  -- Long enough for the kick demos to loop
local TIME_LIMIT = Constants.RACE_DURATION + 40

local function fakePad(id)
    return { getID = function() return id end }
end

local function count(counts, module, name)
    local original = module[name]
    counts[name] = 0
    module[name] = function(...)
        counts[name] = counts[name] + 1
        return original(...)
    end
end

-- Human runners are steered by the computer rival's brain, but through real button presses
local function buttonPresser(pad, match)
    local function press(button) love.gamepadpressed(pad, button) end
    return {
        objects = match.objects, speed = match.speed, runners = match.runners,
        trainAt = function(_, ...) return match:trainAt(...) end,
        move = function(_, runner, direction)
            local before = runner.lane
            press(direction < 0 and "dpleft" or "dpright")
            return runner.lane ~= before
        end,
        kick = function(_, _, direction) press(direction < 0 and "leftshoulder" or "a") end,
        jump = function() press("b") end,
        roll = function() press("dpdown") end
    }
end

local function walkMenus(pads)
    love.gamepadpressed(pads[1], "b")  -- close the how-to-play screen
    love.gamepadpressed(pads[1], "a")
    for _ = 2, CATALOG do love.gamepadaxis(pads[1], "leftx", 0.9) love.gamepadaxis(pads[1], "leftx", 0) end
    love.gamepadpressed(pads[1], "a")
    for i = 2, PLAYERS do love.gamepadpressed(pads[i], "a") end
    for i = 1, PLAYERS do love.gamepadpressed(pads[i], "a") end
end

local function report(times, counts, memory, events, scores)
    local total = 0
    for _, ms in ipairs(times) do total = total + ms end
    table.sort(times)
    print(("RESULT frames=%d mean=%.2fms p99=%.2fms max=%.2fms imagesLoaded=%d soundsLoaded=%d fontPrints=%d memoryGrowth=%.0fKB"):format(
        #times, total / #times, times[math.ceil(#times * 0.99)], times[#times], counts.newImage, counts.newSource, counts.print, memory))
    print(("PLAY words=%d correct=%d wrong=%d kicks=%d whiffs=%d jumps=%d rolls=%d crashes=%d scores=%s"):format(events.word or 0, events.correct or 0,
        events.wrong or 0, events.kick or 0, events.whiff or 0, events.jump or 0, events.roll or 0, events.crash or 0, table.concat(scores, ",")))
    return counts.newImage + counts.newSource + counts.print == 0 and memory < MEMORY_LIMIT_KB
        and (events.correct or 0) > 5 and (events.kick or 0) > 0 and (events.jump or 0) > 0 and (events.roll or 0) > 0
end

return function(App)
    if NO_JIT then jit.off() jit.flush() end
    love.math.setRandomSeed(setting("SEED", 7))
    love.audio.setVolume(0)
    if love.window.setVSync then love.window.setVSync(0) end
    love.focus = nil  -- the test window may lose focus, which would pause the race
    local rulesPassed = require("dev.rules")()

    local pads, brains, counts, times, events, scores = {}, {}, {}, {}, {}, {}
    for i = 1, PLAYERS do pads[i] = fakePad(i) end
    local update, draw, frame, started, memory, match, passed = love.update, love.draw, 0, 0, 0, nil, false

    local function beginRace()
        match = App.scene.match
        local onEvent = match.onEvent
        match.onEvent = function(name, detail)
            events[name] = (events[name] or 0) + 1
            onEvent(name, detail)
        end
        for i = 1, PLAYERS do brains[i] = Cpu.new(match.runners[i], love.math.random) end
        for _, name in ipairs({ "newImage", "print" }) do count(counts, love.graphics, name) end
        count(counts, love.audio, "newSource")
        for i = 1, 60 * TIME_LIMIT do times[i] = 0 end  -- allocate now so it does not count as growth
        collectgarbage() collectgarbage()
        memory = collectgarbage("count")
    end

    local function endRace()
        for i = #times, frame, -1 do times[i] = nil end
        collectgarbage() collectgarbage()
        for i, entry in ipairs(App.scene.standings) do scores[i] = entry.runner.name .. ":" .. entry.runner.score end
        passed = report(times, counts, collectgarbage("count") - memory, events, scores)
    end

    local function shot(name) if SHOTS then love.graphics.captureScreenshot(name .. ".png") end end

    local function someoneOnRoof()
        for _, runner in ipairs(match and match.runners or {}) do
            if runner.height == 1 then return true end
        end
        return false
    end

    local function someoneHitByKick()
        for _, runner in ipairs(match and match.runners or {}) do
            if runner.impact and runner.device and runner.kicking > 0 and runner.kicking < 0.25 then return true end
        end
        return false
    end

    local menuStep, resultFrames, roofShot, kickShot = 0, 0, false, false
    function love.update()
        if not match then
            menuStep = menuStep + 1
            if menuStep == 2 then shot("title")
            elseif menuStep == 4 then love.gamepadpressed(pads[1], "x")
            elseif menuStep > 4 and menuStep < CONTROLS_END then
                update(STEP)
                if menuStep == 65 or menuStep == 80 or menuStep == 90 or menuStep == 180 then shot("controls" .. menuStep) end
            elseif menuStep == CONTROLS_END then walkMenus(pads)
            elseif menuStep == CONTROLS_END + 2 then shot("join")
            elseif menuStep == CONTROLS_END + 4 then
                love.gamepadpressed(pads[1], "a")
                beginRace()
            end
            return
        end
        frame = frame + 1
        started = love.timer.getTime()
        if match.phase == "running" then
            for i, brain in ipairs(brains) do brain:update(STEP, buttonPresser(pads[i], match)) end
        end
        update(STEP)
        if App.scene.standings then
            resultFrames = resultFrames + 1
            if resultFrames == 1 then endRace() end
            if resultFrames == 60 then shot("results") end
            if resultFrames == 90 then
                love.gamepadpressed(pads[1], "a")
                assert(App.scene.match, "A must start another race")
                print((rulesPassed and passed) and "PASS" or "FAIL")
                love.event.quit((rulesPassed and passed) and 0 or 1)
            end
        elseif frame > TIME_LIMIT * 60 then
            print("FAIL: the race never finished")
            love.event.quit(1)
        end
    end

    function love.draw()
        draw()
        if match and resultFrames == 0 then times[frame] = (love.timer.getTime() - started) * 1000 end
        if not roofShot and someoneOnRoof() then roofShot = true shot("roof") end
        if not kickShot and someoneHitByKick() then kickShot = true shot("kick") end
        if frame == 100 or (frame > 300 and frame % 250 == 0) then shot("race" .. frame) end
    end
end
