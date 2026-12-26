-- Game constants. Everything is laid out on a 1280x720 screen and scaled to the real one.
local Constants = {}

Constants.SCREEN_WIDTH, Constants.SCREEN_HEIGHT = 1280, 720
Constants.SHOW_FPS = true

-- The race. Distances are in road units ahead of the runners; times are in seconds.
Constants.LANES = 7
Constants.MAX_RUNNERS = 4
Constants.COUNTDOWN = 3
Constants.RACE_DURATION = 90
Constants.START_SPEED, Constants.TOP_SPEED = 9.5, 14
Constants.SPAWN_DISTANCE = 40  -- The first pictures for a new word appear this far ahead

-- What each word's stretch of road holds
Constants.MIN_MATCHES, Constants.MAX_MATCHES = 2, 4  -- Pictures of the called word in each row
Constants.WRONG_PER_ROW = 2
Constants.POOP_CHANCE = 0.5
Constants.WALL_CHANCE = 0.35  -- A barrier in every open lane, so everyone has to jump or roll
Constants.MIN_BARRIERS, Constants.MAX_BARRIERS = 3, 5
Constants.PARKED_CHANCE, Constants.ONCOMING_CHANCE = 0.45, 0.35
Constants.MAX_TRAINS = 2  -- Side by side; the rest of the road stays open
Constants.RAMP_CHANCE = 0.5
Constants.RAMP_LENGTH = 4
Constants.TRAIN_MIN_LENGTH, Constants.TRAIN_MAX_LENGTH = 11, 16
Constants.ONCOMING_SPEED = 9  -- On top of the runners' own speed
Constants.HORN_TIME = 2.4  -- Warning before an oncoming train arrives

-- Runners
Constants.JUMP_DURATION, Constants.ROLL_DURATION = 0.75, 0.65
Constants.KICK_COOLDOWN = 3
Constants.KICK_DURATION = 0.35  -- How long the leg stays out
Constants.KICK_STEAL = 3  -- Points taken from a kicked runner, if they have them
Constants.WHIFF_COOLDOWN = 0.6  -- After kicking at nobody
Constants.KICKED_STUN = 0.5
Constants.KICK_IMMUNITY = 1.5  -- After being kicked, so nobody is pushed around forever
Constants.CRASH_STUN = 0.8
Constants.CRASH_SAFETY = 1.6  -- After a crash, barriers do no harm for this long
Constants.LANE_CHANGE_SPEED = 9  -- Lanes per second
Constants.CLIMB_SPEED = 2.5  -- Train heights per second

-- Score
Constants.CORRECT_SCORE, Constants.WRONG_PENALTY, Constants.CRASH_PENALTY = 10, 5, 5
Constants.FEEDBACK_DURATION = 2.2

Constants.CHARACTERS = {
    { id = "raccoon", name = "Raccoon" }, { id = "sheep", name = "Sheep" }, { id = "pig", name = "Pig" },
    { id = "cow", name = "Cow" }, { id = "chicken", name = "Chicken" }
}
Constants.PLAYER_COLORS = { { 0.95, 0.33, 0.36 }, { 0.3, 0.66, 0.98 }, { 1, 0.8, 0.25 }, { 0.42, 0.85, 0.45 } }

Constants.COLORS = {
    WHITE = {1, 1, 1, 1}, YELLOW = {1, 0.9, 0.3, 1}, GRAY = {0.55, 0.58, 0.62, 1}, GOOD = {0.6, 1, 0.6, 1}, BAD = {1, 0.55, 0.5, 1},
    MENU = {0.07, 0.1, 0.12, 1}, PANEL = {0.08, 0.1, 0.12, 0.78}, CARD = {0.13, 0.16, 0.2, 1}, CARD_SELECTED = {0.2, 0.32, 0.27, 1}
}

return Constants
