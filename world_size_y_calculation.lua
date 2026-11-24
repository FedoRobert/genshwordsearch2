local GLOBALS = require("globals")

function OnInit()
    local _, y = script.object:GetSizeDelta()
    GLOBALS.screen_size_y = y
end
