local GLOBALS = require("globals")

function OnInit()
    local x, _ = script.object:GetSizeDelta()
    GLOBALS.screen_size_x = x
end
