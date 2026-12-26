-- Timestamped messages on the console
local logger = {}

local function log(level, message, ...)
    print(("[%s][%s] %s"):format(os.date("%H:%M:%S"), level, message:format(...)))
end

function logger:info(message, ...) log("INFO", message, ...) end
function logger:error(message, ...) log("ERROR", message, ...) end

return logger
