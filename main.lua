local WordGridSpawner = require("WordGridSpawner")
local GLOBALS = require("globals")

local cursor
local screen_size_x = GLOBALS.screen_size_x
local screen_size_y = GLOBALS.screen_size_y

local CONFIG = {
    START_X = -314,
    START_Y = 315,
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
        if cell and not cell.matched then
            setCellVisual(cell, CONFIG.COLOR_NORMAL)
        end
    end
    state.dirI = nil
    state.dirJ = nil
    state.selected = {}
    state.selectedSet = {}
end

local function checkSelectedWord()
    if #state.selected == 0 then
        return
    end

    local chars = {}
    for idx, pos in ipairs(state.selected) do
        chars[idx] = state.cells[pos.i][pos.j].letter
    end
    local candidateWord = table.concat(chars)

    for _, p in ipairs(state.placements) do
        if p.placed ~= false and p.word == candidateWord and not state.matchedWords[p.word] then
            state.matchedWords[p.word] = true

            for _, pos in ipairs(state.selected) do
                local cell = state.cells[pos.i][pos.j]
                cell.matched = true
                setCellVisual(cell, CONFIG.COLOR_MATCHED)
            end

            state.selected = {}
            state.selectedSet = {}
            -- TODO: Trigger score / word-found UI update here
            return true
        end
    end

    return false
end

local function checkSelectedWord()
    if #state.selected == 0 then
        return
    end

    local chars = {}
    for idx, pos in ipairs(state.selected) do
        chars[idx] = state.cells[pos.i][pos.j].letter
    end
    local candidateWord = table.concat(chars)

    for _, p in ipairs(state.placements) do
        if p.placed ~= false and p.word == candidateWord and not state.matchedWords[p.word] then
            state.matchedWords[p.word] = true

            for _, pos in ipairs(state.selected) do
                local cell = state.cells[pos.i][pos.j]
                cell.matched = true
                setCellVisual(cell, CONFIG.COLOR_MATCHED)
            end

            state.selected = {}
            state.selectedSet = {}
            -- TODO: Trigger score / word-found UI update here
            return true
        end
    end

    return false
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

local function onCellSelected(i, j)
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
end

local function registerCellCursor(button, i, j)
    button:AddCursorEventListener(Enum.CursorEventType.CursorClick, function(eventData)
        onCellSelected(i,j)
    end)
end

function OnStart()


    cursor = game.InstantiateClientUIControl(1073741898, script.object.parent)
    script:EnableUpdate(true)

    local grid, placements  = WordGridSpawner.GenerateGrid(11)
    state.grid = grid
    state.placements = placements
    state.cells = {}
    CONFIG.GRID_SIZE = 11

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
                button = button:GetChild("main"),
                i = i,
                j = j,
                letter = letter,
                matched = false,
            }

            registerCellCursor(button:GetChild("cursor"), i, j)
        end
    end

end


function OnUpdate()
    local x, y = game.GetCursorUIPos()
    cursor:SetAnchoredPosition(x - screen_size_x/2 , y - screen_size_y/2)
end
