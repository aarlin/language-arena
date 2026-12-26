-- lovec . --dev    Four scripted controllers pick characters and play a minute of game time, then the checks print.
-- Set ARENA_SECONDS, ARENA_SEED, ARENA_NO_KICK=1, ARENA_NO_JIT=1, ARENA_CATALOG=1..3 or ARENA_SHOTS=1 (save screenshots) to change the run.
local Constants = require("constants")
local ECS = require("src.ecs")
local Round = require("src.round")

local PLAYERS, STEP = 4, 1 / 60
local SECONDS = tonumber(os.getenv("ARENA_SECONDS") or 60)
local KICKS = not os.getenv("ARENA_NO_KICK")
local CATALOG = tonumber(os.getenv("ARENA_CATALOG") or 1)
local NO_JIT = os.getenv("ARENA_NO_JIT")
-- LuaJIT keeps up to a few MB of compiled code in the same count, so only a run without it shows small leaks
local MEMORY_LIMIT_KB = NO_JIT and 256 or 4096
local SHOTS = os.getenv("ARENA_SHOTS")

local function fakePad(id)
    local pad = { down = {}, x = 0 }
    function pad:isGamepad() return true end
    function pad:getName() return "Fake pad " .. id end
    function pad:getID() return id end
    function pad:isGamepadDown(button) return self.down[button] or false end
    function pad:getGamepadAxis(axis) return axis == "leftx" and self.x or 0 end
    function pad:getAxis(axis) return axis == 1 and self.x or 0 end
    return pad
end

-- Counts calls to a love function without changing what it does
local function count(counts, module, name)
    local original = module[name]
    counts[name] = 0
    module[name] = function(...)
        counts[name] = counts[name] + 1
        return original(...)
    end
end

local function holdMenuButtons(pads, frame)
    for i, pad in ipairs(pads) do
        pad.down = { dpright = frame == 4 + 2 * i, a = frame == 20, start = frame == 30 }
    end
end

-- Steer towards the lowest falling picture of the current word, or to the middle if there is none
local function chase(player)
    local targetX, lowest = Constants.SCREEN_WIDTH / 2, -math.huge
    for _, entity in ipairs(ECS.world:getEntities()) do
        if entity.box and entity.box.word == Round.word and entity.position.y > lowest then
            targetX, lowest = entity.position.x, entity.position.y
        end
    end
    local distance = targetX - player.position.x - Constants.PLAYER_WIDTH / 2
    return math.abs(distance) < 20 and 0 or (distance > 0 and 1 or -1)
end

local function playerFor(pad)
    for _, entity in ipairs(ECS.world:getEntities()) do
        if entity.controller and entity.controller.joystick == pad then return entity end
    end
end

-- The first two pads hunt for words; the others run around, jump and kick
local function holdPlayButtons(pads, frame)
    for i, pad in ipairs(pads) do
        local beat = math.floor(frame / 40) + i
        pad.x = beat % 5 == 0 and 0 or (math.floor(beat / 3) % 2 == 0 and 1 or -1)
        pad.down = { a = beat % 3 == 0, b = beat % 4 == 0, leftshoulder = KICKS and (frame + i * 31) % 97 == 0 }
        if i <= 2 then pad.x = chase(playerFor(pad)) end
    end
end

-- Counts correct catches and frames spent resting on a platform above the ground
local function watchPlay(stats)
    for _, entity in ipairs(ECS.world:getEntities()) do
        local player = entity.player
        if player then
            local feet = entity.position.y + entity.dimensions.height
            if entity.velocity.y == 0 and feet < Constants.GROUND_Y - 1 then stats.standing = stats.standing + 1 end
        end
    end
    if Round.feedback and Round.feedback.correct and Round.feedback ~= stats.last then
        stats.last, stats.catches = Round.feedback, stats.catches + 1
    end
end

local function report(times, counts, memory, stats)
    local total = 0
    for _, ms in ipairs(times) do total = total + ms end
    table.sort(times)
    local p99 = times[math.ceil(#times * 0.99)]
    print(("RESULT frames=%d mean=%.2fms p99=%.2fms max=%.2fms imagesLoaded=%d fontPrints=%d luaMemoryGrowth=%.0fKB soundsLoaded=%d standingFrames=%d correctCatches=%d"):format(
        #times, total / #times, p99, times[#times], counts.newImage, counts.print + counts.printf, memory, counts.newSource, stats.standing, stats.catches))
    local passed = counts.newImage + counts.newSource == 0 and stats.standing > 0 and stats.catches > 0 and counts.print + counts.printf == 0 and memory < MEMORY_LIMIT_KB
    print(passed and "PASS" or "FAIL: play must not load files or use love fonts, memory must stay flat, and platforms and words must work")
    love.event.quit(passed and 0 or 1)
end

return function()
    local stats = { standing = 0, catches = 0 }
    local pads, counts, times, frame, memory = {}, {}, {}, 0, 0
    for i = 1, PLAYERS do pads[i] = fakePad(i) end
    love.joystick.getJoysticks = function() return pads end
    if NO_JIT then jit.off() jit.flush() end
    love.math.setRandomSeed(tonumber(os.getenv("ARENA_SEED") or 7))
    if love.window.setVSync then love.window.setVSync(0) end
    love.audio.setVolume(0)

    local update, draw = love.update, love.draw
    local menuFrames, started = 40, 0
    function love.update()
        frame = frame + 1
        if frame == 1 or frame == 4 then love.gamepadpressed(pads[1], "a") end
        if frame == 2 then for _ = 2, CATALOG do love.gamepadpressed(pads[1], "dpright") end end
        if frame <= menuFrames then holdMenuButtons(pads, frame) else holdPlayButtons(pads, frame) end
        if frame == menuFrames + 60 then  -- let the first second settle before measuring
            for _, name in ipairs({ "newImage", "print", "printf" }) do count(counts, love.graphics, name) end
            count(counts, love.audio, "newSource")
            for i = 1, SECONDS * 60 do times[i] = 0 end  -- allocate now so it does not count as growth
            collectgarbage() collectgarbage()
            memory = collectgarbage("count")
        end
        started = love.timer.getTime()
        update(STEP)
        if frame > menuFrames + 60 then watchPlay(stats) end
    end
    function love.draw()
        draw()
        if frame > menuFrames + 60 then times[frame - menuFrames - 60] = (love.timer.getTime() - started) * 1000 end
        if SHOTS and (frame == 3 or frame == 15 or frame % 600 == 0) then love.graphics.captureScreenshot("shot" .. frame .. ".png") end
        if frame == menuFrames + 60 + SECONDS * 60 then
            collectgarbage() collectgarbage()
            report(times, counts, collectgarbage("count") - memory, stats)
        end
    end
end
