-- Player component
local Concord = require("lib.concord.init")

-- Animation states
local ANIMATION_STATES = {
    IDLE = "idle",
    WALK = "walk",
    RUN = "run",
    JUMP = "jump",
    CROUCH = "crouch",
    KO = "ko",
    DANCE = "dance",
    KICK = "kick",
    AIR_DODGE = "air_dodge",
    WAVE_DASH = "wave_dash",
    WAVE_LAND = "wave_land"
}

local Player = Concord.component("player", function(p, name, color, controls, characterType)
    -- Basic properties
    p.name = name or "Player"
    p.color = color or {1, 1, 1}
    p.controls = controls or {}
    p.characterType = characterType or "raccoon"
    
    -- Movement properties
    p.isGrounded = false
    p.isJumping = false
    p.isRunning = false
    p.isCrouching = false
    p.isAirDodging = false
    p.isWaveDashing = false
    p.isWaveLanding = false
    p.facingRight = true
    
    -- Combat properties
    p.isKicking = false
    p.kickTimer = 0
    p.isInvulnerable = false
    p.invulnerabilityTimer = 0
    p.isImmobile = false
    p.immobilityTimer = 0
    p.isKnockback = false
    p.knockbackTimer = 0
    p.bounceCount = 0
    
    -- Animation properties
    p.currentAnimation = ANIMATION_STATES.IDLE
    p.animationTimer = 0
    p.currentFrame = 1
    
    -- Game properties
    p.score = 0
    p.collectedApples = {}
end)

return Player 