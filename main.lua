local WordGridSpawner = require("WordGridSpawner")

function OnStart()
    local start_x = -314
    local start_y = 315
    local spacing = 63
    local grid = WordGridSpawner.GenerateGrid(11)

    for i = 1, 11 do
        for j = 1, 11 do
            local button = game.InstantiateClientUIControl(1073741870, script.object)
            button:SetAnchoredPosition(start_x + (i-1) * spacing, start_y - (j-1) * spacing)
            button:GetChild("letter").text = grid[i][j]
        end
    end

end

