function love.conf(t)
    t.identity = "language-arena"
    t.version = "11.4"

    t.window.title = "Language Arena"
    t.window.width = 1280
    t.window.height = 720
    t.window.resizable = true

    t.modules.physics = false
    t.modules.video = false
    -- Never set t.console: on Switch it can block at boot waiting for a network debugger.
end
