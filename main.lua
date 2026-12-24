local WordGridSpawner = require("WordGridSpawner")
local globals = require("globals")

globals.main = script

local temp = script.object:GetChild("words_list")
if temp ~= nil then
    globals.words_list = {}
    for i = 1, 5 do
        globals.words_list[i] = temp:GetChild("word_" .. i)
    end
end

local function makeColor(r, g, b, a)
    a = a or 255
    if Color and type(Color.FromRGBA) == "function" then
        return Color.FromRGBA(r, g, b, a)
    end
    return Color(r, g, b, a)
end

local CONFIG = {
    START_X = 0,
    START_Y = 0,
    SPACING = 63,
    CELL_PREFAB_ID = 1073741870,
    GRID_SIZE = -1,

    COLOR_NORMAL = makeColor(149, 121, 74, 255),
    COLOR_SELECTED = makeColor(197, 201, 64, 255),
    COLOR_MATCHED = makeColor(50, 168, 82, 255),
}

local MATCH_PALETTE_RGB = {
    { r = 82,  g = 196, b = 124 }, -- emerald
    { r = 72,  g = 169, b = 230 }, -- sky blue
    { r = 235, g = 134, b = 70  }, -- tangerine
    { r = 176, g = 118, b = 232 }, -- soft violet
    { r = 232, g = 96,  b = 146 }, -- rose
    { r = 58,  g = 196, b = 186 }, -- teal
    { r = 235, g = 190, b = 68  }, -- warm gold
    { r = 126, g = 145, b = 240 }, -- periwinkle
}

local THEME_BOARD_RGB = {
    [1] = { r = 179, g = 221, b = 226 },
    [2] = { r = 45,  g = 43,  b = 75  },
    [3] = { r = 247, g = 223, b = 182 },
    [4] = { r = 232, g = 149, b = 112 },
    [5] = { r = 219, g = 197, b = 223 },
    [6] = { r = 66,  g = 90,  b = 90  },
    [7] = { r = 200, g = 114, b = 200 },
}

local SELECTED_RGB = { r = 197, g = 201, b = 64 }

local state = {
    grid = nil,
    placements = {},
    wordColors = {},
    cells = {},
    selected = {},
    selectedSet = {},
    matchedWords = {},
    roundComplete = false,
    dirI = nil,
    dirJ = nil,
}

local function cellKey(i, j)
    return tostring(i) .. "_" .. tostring(j)
end

local function getActiveThemeIndex()
    local idx = globals.themeInt
    if type(idx) == "number" and idx >= 1 and idx <= 7 then
        return idx
    end
    return 1
end

local function rgbDistanceSq(a, b)
    if not a or not b then
        return math.huge
    end
    local dr = a.r - b.r
    local dg = a.g - b.g
    local db = a.b - b.b
    return dr * dr + dg * dg + db * db
end

local function isRgbTooSimilar(candidate, forbidden, minDist)
    if not candidate or not forbidden then
        return false
    end
    return rgbDistanceSq(candidate, forbidden) < (minDist * minDist)
end

local function buildWordColorMap(placements, normalRgb, selectedRgb)
    local map = {}
    local pool = {}

    for _, rgb in ipairs(MATCH_PALETTE_RGB) do
        if not isRgbTooSimilar(rgb, normalRgb, 65)
            and not isRgbTooSimilar(rgb, selectedRgb, 65)
        then
            table.insert(pool, rgb)
        end
    end

    if #pool == 0 then
        pool = {
            { r = 50,  g = 168, b = 82  },
            { r = 40,  g = 130, b = 220 },
            { r = 220, g = 90,  b = 180 },
        }
    end

    for i = #pool, 2, -1 do
        local j = math.random(i)
        pool[i], pool[j] = pool[j], pool[i]
    end

    local colorIdx = 1
    for _, p in ipairs(placements or {}) do
        if p.placed ~= false and p.word and not map[p.word] then
            local chosenRgb = pool[((colorIdx - 1) % #pool) + 1]
            colorIdx = colorIdx + 1

            if isRgbTooSimilar(chosenRgb, normalRgb, 20)
                or isRgbTooSimilar(chosenRgb, selectedRgb, 20)
            then
                chosenRgb = { r = 90, g = 220, b = 140 }
            end

            map[p.word] = makeColor(chosenRgb.r, chosenRgb.g, chosenRgb.b, 255)
        end
    end

    return map
end

function SetStageRound(bool)
    state.roundComplete = bool
end

local function setCellVisual(cell, color)
    if not cell or not cell.button or not color then
        return
    end

    cell.button.imageColor = color
end

local function clearCurrentSelection()
    for _, pos in ipairs(state.selected) do
        local cell = state.cells[pos.i] and state.cells[pos.i][pos.j]
        if cell then
            if cell.matched then
                setCellVisual(cell, cell.matchColor or CONFIG.COLOR_MATCHED)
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
    for _, isMatched in pairs(state.matchedWords) do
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

    if globals.save and globals.save.SolvedBoard then
        globals.save:SolvedBoard(globals.board_size)
    end

    local res = script.object:GetChild("result")
    if res ~= nil then
        local str = "solved_" .. tostring(globals.board_size)
        local boardSizeLbl = res:GetChild("board_size")
        local boardsSolvedLbl = res:GetChild("boards_solved")
        if boardSizeLbl then boardSizeLbl.text = tostring(globals.board_size) end
        if boardsSolvedLbl then boardsSolvedLbl.text = tostring(globals[str] or 0) end
        res:SetVisible(true)
    end

    local continueBtn = script.object:GetChild("continue")
    local wordsList = script.object:GetChild("words_list")
    if continueBtn then continueBtn:SetVisible(true) end
    if wordsList then wordsList:SetVisible(false) end
end

local function markWordLabelAsFound(word, color)
    if not globals.words_list then
        return
    end

    local labelColor = color or makeColor(38, 241, 48, 255)
    for _, wordLabel in ipairs(globals.words_list) do
        if wordLabel and wordLabel.text == word then
            wordLabel.fontColor = labelColor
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
        local cell = state.cells[pos.i] and state.cells[pos.i][pos.j]
        chars[idx] = (cell and cell.letter) or ""
    end
    local candidateWord = table.concat(chars)
    local reversedWord = string.reverse(candidateWord)

    for _, p in ipairs(state.placements) do
        if p.placed ~= false
            and (p.word == candidateWord or p.word == reversedWord)
        then
            local isNewMatch = not state.matchedWords[p.word]
            state.matchedWords[p.word] = true

            local matchColor = state.wordColors[p.word] or CONFIG.COLOR_MATCHED

            for _, pos in ipairs(state.selected) do
                local cell = state.cells[pos.i][pos.j]
                cell.matched = true
                cell.matchColor = matchColor
                setCellVisual(cell, matchColor)
            end

            state.dirI = nil
            state.dirJ = nil
            state.selected = {}
            state.selectedSet = {}

            if isNewMatch then
                markWordLabelAsFound(p.word, matchColor)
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
    if not button then return end
    button:AddCursorEventListener(Enum.CursorEventType.CursorClick, function(eventData)
        onCellSelected(i, j)
    end)
end

function GenerateBoard()
    if CONFIG.GRID_SIZE <= 0 or not state.cells[1] or not state.cells[1][1] then
        return
    end

    local themeIdx = getActiveThemeIndex()
    local normalRgb = THEME_BOARD_RGB[themeIdx] or THEME_BOARD_RGB[1]
    CONFIG.COLOR_NORMAL = (globals.theme_boards and globals.theme_boards[themeIdx])
        or makeColor(normalRgb.r, normalRgb.g, normalRgb.b, 255)

    local grid, placements = WordGridSpawner.GenerateGrid(CONFIG.GRID_SIZE)
    state.grid = grid
    state.placements = placements or {}
    state.wordColors = buildWordColorMap(state.placements, normalRgb, SELECTED_RGB)
    state.selected = {}
    state.selectedSet = {}
    state.matchedWords = {}
    state.dirI = nil
    state.dirJ = nil

    local outlineColor = globals.theme_button_outlines and globals.theme_button_outlines[themeIdx]

    for i = 1, CONFIG.GRID_SIZE do
        for j = 1, CONFIG.GRID_SIZE do
            local cell = state.cells[i][j]
            local letter = (grid and grid[i] and grid[i][j]) or ""

            cell.letter = letter
            cell.matched = false
            cell.matchColor = nil

            if cell.root then
                local letterChild = cell.root:GetChild("letter")
                if letterChild then
                    letterChild.text = letter
                end
                local outlineChild = cell.root:GetChild("ImageControl")
                if outlineChild and outlineColor then
                    outlineChild.imageColor = outlineColor
                end
            end

            setCellVisual(cell, CONFIG.COLOR_NORMAL)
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
                matchColor = nil,
            }

            registerCellCursor(button:GetChild("cursor"), i, j)
        end
    end

    GenerateBoard()

    local device = game.GetDevice()
    if device ~= Enum.Device.KeyboardAndMouse and device ~= Enum.Device.Mobile then
        local firstRoot = state.cells[1] and state.cells[1][1] and state.cells[1][1].root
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
    state.wordColors = {}
    state.cells = {}
    state.selected = {}
    state.selectedSet = {}
    state.matchedWords = {}
    state.dirI = nil
    state.dirJ = nil
    CONFIG.GRID_SIZE = -1

    script.object:SetVisible(false)
end