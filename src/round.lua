-- The word hunt: one word is shown and spoken, and players catch the falling picture that matches it.
local catalogs = require("src.data.catalogs")
local Constants = require("constants")
local Voice = require("src.voice")
local logger = require("logger")

local Round = { catalog = catalogs[1], word = nil, timer = 0, feedback = nil }

local function randomWord(words, except)
    local word
    repeat
        word = words[love.math.random(#words)]
    until word ~= except
    return word
end

local function nextWord()
    Round.word = randomWord(Round.catalog.words, Round.word)
    Round.timer = love.math.random(Constants.CHARACTER_CHANGE_MIN_TIME, Constants.CHARACTER_CHANGE_MAX_TIME)
    Voice.say(Round.word)
end

function Round.start(catalog)
    Round.catalog, Round.word, Round.feedback = catalog, nil, nil
    Voice.load(catalog.words)
    nextWord()
    logger:info("Round started with catalog: %s", catalog.id)
end

function Round.update(dt)
    Round.timer = Round.timer - dt
    if Round.timer <= 0 then nextWord() end

    local feedback = Round.feedback
    if feedback then
        feedback.timer = feedback.timer - dt
        if feedback.timer <= 0 then Round.feedback = nil end
    end
end

-- The word for the next falling picture; often the one being hunted, so there is always something to catch
function Round.pickFallingWord()
    if love.math.random() < Constants.MATCHING_SPAWN_CHANCE then return Round.word end
    return randomWord(Round.catalog.words, Round.word)
end

-- Score a caught picture and show what it was
function Round.catch(player, word)
    local correct = word == Round.word
    if correct then
        player.score = player.score + Constants.CORRECT_MATCH_SCORE
    else
        player.score = math.max(0, player.score - Constants.WRONG_MATCH_PENALTY)
    end
    Round.feedback = {
        text = ("%s: %s %s = %s"):format(player.name, word.character, word.pinyin, word.meaning),
        correct = correct,
        timer = Constants.FEEDBACK_DURATION
    }
    logger:info("Player %s caught %s (%s)", player.name, word.id, correct and "correct" or "wrong")
    if correct then nextWord() end
end

function Round.repeatWord()
    if Round.word then Voice.say(Round.word) end
end

return Round
