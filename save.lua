local globals = require("globals")
local MAX_SOLVED = 1000000000
globals.save = script

---@class save
---@field [1] number -- 11
---@field [2] number -- 9
---@field [3] number -- 7

local function save()
    local signal = game.ServerSignal("save")
    signal:AddInt(globals.solved_11)
    signal:AddInt(globals.solved_9)
    signal:AddInt(globals.solved_7)
    signal:SendSignal()
    globals.can_click = true
end

function SolvedBoard(board_size)
    globals.can_click = false
    local str = "solved_" .. tostring(board_size)
    globals[str] = globals[str] + 1
    if globals[str] > MAX_SOLVED then globals[str] = MAX_SOLVED end
    save()
end

function OnInit()
    script:RegisterServerSignalHandler("save", function(signalName, signalParams)
        globals.solved_11 = signalParams[1]
        globals.solved_9 = signalParams[2]
        globals.solved_7 = signalParams[3]
        globals.themeInt = signalParams[4]
        globals.old_themeInt = signalParams[4]
    end)

    local signal = game.ServerSignal("request_save")
    signal:SendSignal()
end
