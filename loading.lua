local globals = require("globals")

function OnInit()
    globals.loading = script.object
    globals.loading_bg = script.object:GetChild("bg")
    globals.loading_img = script.object:GetChild("img")
end