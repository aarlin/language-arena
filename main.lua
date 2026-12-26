local App = require("src.app")

function love.load(args)
    App.load()
    -- PC only: "lovec . --dev" runs the checks in dev/, which is not shipped
    if args and args[1] == "--dev" then require("dev.selftest")(App) end
end
