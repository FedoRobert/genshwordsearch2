local WordGridSpawner = require("WordGridSpawner")
local globals = require("globals")

globals.main = script

local temp = script.object:GetChild("words_list")
if temp ~= nil then
    globals.words_list = {}
    for i=1, 5 do
        globals.words_list[i] = temp:GetChild("word_" .. i)
    end
end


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
    roundComplete = false,
 }

local function cellKey(i, j)
    return tostring(i) .. "_" .. tostring(j)
end

function SetStageRound(bool)
    state.roundComplete = bool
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

local function countMatchedWords()
    local count = 0
    for word, isMatched in pairs(state.matchedWords) do
        if isMatched then
            count = count + 1
        end
    end
    return count
end

local function getTotalPlacedWords()
    local total = 0
    for _, p in ipairs(state.placements or {}) do
        if p.placed ~= false and p.word then
            total = total + 1
        end
    end
    return total
end

local function onAllWordsFound()
    if state.roundComplete then
        return
    end
    state.roundComplete = true

    -- TODO: 
    globals.save:SolvedBoard(globals.board_size)
    local res = script.object:GetChild("result")
    if res ~= nil then
        local str = "solved_" .. globals.board_size
        res:GetChild("board_size").text = tostring(globals.board_size)
        res:GetChild("boards_solved").text = tostring(globals[str])
        res:SetVisible(true)
    end
    
    script.object:GetChild("continue"):SetVisible(true)
    script.object:GetChild("words_list"):SetVisible(false)

end

local function markWordLabelAsFound(word)
    if not globals.words_list then
        return
    end

    for _, wordLabel in ipairs(globals.words_list) do
        if wordLabel and wordLabel.text == word then
            wordLabel.fontColor = Color(38, 241, 48, 255)
            break
        end
    end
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
                markWordLabelAsFound(p.word)
                if getTotalPlacedWords() > 0 and countMatchedWords() >= getTotalPlacedWords() then
                    onAllWordsFound()
                end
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

local function registerCellCursor(button, i, j)
    button:AddCursorEventListener(Enum.CursorEventType.CursorClick, function(eventData)
        onCellSelected(i, j)
    end)
end

function GenerateBoard()
    if CONFIG.GRID_SIZE <= 0 or not state.cells[1] or not state.cells[1][1] then
        return
    end

    CONFIG.COLOR_NORMAL = globals.theme_boards[globals.themeInt]
    local grid, placements = WordGridSpawner.GenerateGrid(CONFIG.GRID_SIZE)
    state.grid = grid
    state.placements = placements
    state.selected = {}
    state.selectedSet = {}
    state.matchedWords = {}
    state.dirI = nil
    state.dirJ = nil

    for i = 1, CONFIG.GRID_SIZE do
        for j = 1, CONFIG.GRID_SIZE do
            local cell = state.cells[i][j]
            local letter = (grid and grid[i] and grid[i][j]) or ""

            cell.letter = letter
            cell.matched = false

            if cell.root then
                local letterChild = cell.root:GetChild("letter")
                if letterChild then
                    letterChild.text = letter
                end
            end
            setCellVisual(cell, CONFIG.COLOR_NORMAL)
            cell.root:GetChild("ImageControl").imageColor = globals.theme_button_outlines[globals.themeInt]
        end
    end
end

function CreateBoard()
    DestroyBoard()

    CONFIG.GRID_SIZE = globals.board_size
    CONFIG.START_X = (-1) * math.floor(CONFIG.GRID_SIZE / 2) * CONFIG.SPACING
    CONFIG.START_Y = (-1) * CONFIG.START_X
    state.cells = {}

    for i = 1, CONFIG.GRID_SIZE do
        state.cells[i] = {}
        for j = 1, CONFIG.GRID_SIZE do
            local button = game.InstantiateClientUIControl(CONFIG.CELL_PREFAB_ID, script.object)

            button:SetAnchoredPosition(
                CONFIG.START_X + (i - 1) * CONFIG.SPACING,
                CONFIG.START_Y - (j - 1) * CONFIG.SPACING
            )

            state.cells[i][j] = {
                root = button,
                button = button:GetChild("main"),
                i = i,
                j = j,
                letter = "",
                matched = false,
            }

            registerCellCursor(button:GetChild("cursor"), i, j)
        end
    end

    GenerateBoard()

    local device = game.GetDevice()
    if device ~= Enum.Device.KeyboardAndMouse and device ~= Enum.Device.Mobile then
        local firstRoot = state.cells[1][1].root
        if firstRoot then
            game.SetControllerFocus(firstRoot:GetChild("cursor"))
        end
    end

    script.object:SetVisible(true)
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

    script.object:SetVisible(false)
end
