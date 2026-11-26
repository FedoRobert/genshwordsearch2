local WordGridSpawner = require("WordGridSpawner")

local CONFIG = {
    START_X = 0,
    START_Y = 0,
    SPACING = 63,
    CELL_PREFAB_ID = 1073741870,
    GRID_SIZE = -1,

    COLOR_NORMAL = Color(149,121,74,255),
    COLOR_SELECTED = Color(197,201,64,255),
    COLOR_MATCHED = Color(50,168,82,255),
}

local state = {
    grid = nil,
    placements = {},
    cells = {},
    selected = {},
    selectedSet = {},
    matchedWords = {},
 }

local function cellKey(i, j)
    return tostring(i) .. "_" .. tostring(j)
end

local function setCellVisual(cell, color)
    if not cell or not cell.button then
        return
    end

    cell.button.imageColor = color
end

local function clearCurrentSelection()
    for _, pos in ipairs(state.selected) do
        local cell = state.cells[pos.i][pos.j]
        if cell then
            if cell.matched then
                setCellVisual(cell, CONFIG.COLOR_MATCHED)
            else
                setCellVisual(cell, CONFIG.COLOR_NORMAL)
            end
        end
    end
    state.dirI = nil
    state.dirJ = nil
    state.selected = {}
    state.selectedSet = {}
end


local function checkSelectedWord()
    if #state.selected == 0 then
        return false
    end

    local chars = {}
    for idx, pos in ipairs(state.selected) do
        chars[idx] = state.cells[pos.i][pos.j].letter
    end
    local candidateWord = table.concat(chars)
    local reversedWord = string.reverse(candidateWord)

    for _, p in ipairs(state.placements) do
        if p.placed ~= false
            and (p.word == candidateWord or p.word == reversedWord)
        then
            local isNewMatch = not state.matchedWords[p.word]
            state.matchedWords[p.word] = true

            for _, pos in ipairs(state.selected) do
                local cell = state.cells[pos.i][pos.j]
                cell.matched = true
                setCellVisual(cell, CONFIG.COLOR_MATCHED)
            end

            state.dirI = nil
            state.dirJ = nil
            state.selected = {}
            state.selectedSet = {}

            if isNewMatch then
                -- TODO: Trigger score / word-found UI update here
            end

            return true
        end
    end

    return false
end

local function tryExtendSelection(i, j)
    if state.selectedSet[cellKey(i, j)] then
        return "already_selected"
    end

    local count = #state.selected
    if count == 0 then
        return "append"
    end

    if count == 1 then
        local first = state.selected[1]
        local stepI = i - first.i
        local stepJ = j - first.j

        if math.abs(stepI) > 1 or math.abs(stepJ) > 1 or (stepI == 0 and stepJ == 0) then
            return nil
        end

        state.dirI = stepI
        state.dirJ = stepJ
        return "append"
    end

    local first = state.selected[1]
    local last = state.selected[count]

    if i - last.i == state.dirI and j - last.j == state.dirJ then
        return "append"
    end

    if first.i - i == state.dirI and first.j - j == state.dirJ then
        return "prepend"
    end

    return nil
end

local function onCellSelected(i, j)
    local cell = state.cells[i] and state.cells[i][j]
    if not cell then
        return
    end

    local mode = tryExtendSelection(i, j)
    if mode == "already_selected" then
        return
    end

    if not mode then
        clearCurrentSelection()
        mode = tryExtendSelection(i, j)
        if not mode or mode == "already_selected" then
            return
        end
    end

    local entry = { i = i, j = j }
    if mode == "prepend" then
        table.insert(state.selected, 1, entry)
    else
        table.insert(state.selected, entry)
    end

    state.selectedSet[cellKey(i, j)] = true

    setCellVisual(cell, CONFIG.COLOR_SELECTED)

    checkSelectedWord()
end


-- Helper to normalize a step delta to {-1, 0, 1}
local function sign(n)
    if n > 0 then return 1 elseif n < 0 then return -1 else return 0 end
end

local function isValidNextCell(i, j)
    if state.selectedSet[cellKey(i, j)] then
        return false
    end

    local count = #state.selected

    if count == 0 then
        return true
    end

    local prev = state.selected[count]
    local stepI = i - prev.i
    local stepJ = j - prev.j

    if math.abs(stepI) > 1 or math.abs(stepJ) > 1 or (stepI == 0 and stepJ == 0) then
        return false
    end

    if count == 1 then
        state.dirI = stepI
        state.dirJ = stepJ
        return true
    end

    return stepI == state.dirI and stepJ == state.dirJ
end

--[[local function onCellSelected(i, j)
    local cell = state.cells[i] and state.cells[i][j]
    if not cell then
        return
    end

    if not isValidNextCell(i, j) then
        clearCurrentSelection()
        return
    end

    table.insert(state.selected, { i = i, j = j })
    state.selectedSet[cellKey(i, j)] = true

    if not cell.matched then
        setCellVisual(cell, CONFIG.COLOR_SELECTED)
    end

    checkSelectedWord()
end]]

local function registerCellCursor(button, i, j)
    button:AddCursorEventListener(Enum.CursorEventType.CursorClick, function(eventData)
        onCellSelected(i, j)
    end)
end

function CreateBoard(size)

    CONFIG.GRID_SIZE = size
    CONFIG.START_X = (-1) * math.floor(CONFIG.GRID_SIZE/2) * CONFIG.SPACING
    CONFIG.START_Y = (-1) * CONFIG.START_X
    local grid, placements  = WordGridSpawner.GenerateGrid(CONFIG.GRID_SIZE)
    state.grid = grid
    state.placements = placements
    state.cells = {}

    for i = 1, CONFIG.GRID_SIZE do
        state.cells[i] = {}
        for j = 1, CONFIG.GRID_SIZE do
            local button = game.InstantiateClientUIControl(CONFIG.CELL_PREFAB_ID, script.object)
            local letter = grid[i][j] or ""

            button:SetAnchoredPosition(
                CONFIG.START_X + (i - 1) * CONFIG.SPACING,
                CONFIG.START_Y - (j - 1) * CONFIG.SPACING
            )
            button:GetChild("letter").text = letter
            setCellVisual(button, CONFIG.COLOR_NORMAL)

            state.cells[i][j] = {
                root = button,
                button = button:GetChild("main"),
                i = i,
                j = j,
                letter = letter,
                matched = false,
            }

            registerCellCursor(button:GetChild("cursor"), i, j)
        end
    end

    local device = game.GetDevice()
    if device ~= Enum.Device.KeyboardAndMouse and device ~= Enum.Device.Mobile then
        game.SetControllerFocus(state.cells[1][1].parent:GetChild("cursor"))
    end
end

function DestroyBoard()
    for _, row in pairs(state.cells or {}) do
        if type(row) == "table" then
            for _, cell in pairs(row) do
                if type(cell) == "table" then
                    local target = cell.root or cell.button
                    if target then game.DestroyClientUIControl(target) end
                end
            end
        end
    end

    state.grid = nil
    state.placements = {}
    state.cells = {}
    state.selected = {}
    state.selectedSet = {}
    state.matchedWords = {}
    state.dirI = nil
    state.dirJ = nil
    CONFIG.GRID_SIZE = -1
end
