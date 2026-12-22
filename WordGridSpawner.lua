---@diagnostic disable: need-check-nil
local globals = require("globals")
local WordGridSpawner = {}

local LANGUAGE_MODULES = {
    [Enum.LanguageType.LanguageChs] = "db/db_chinese_simplified",
    [Enum.LanguageType.LanguageCht] = "db/db_chinese_traditional",
    [Enum.LanguageType.LanguageDeu] = "db/db_german",
    [Enum.LanguageType.LanguageEng] = "db/db_english",
    [Enum.LanguageType.LanguageFra] = "db/db_french",
    [Enum.LanguageType.LanguageInd] = "db/db_indonesian",
    [Enum.LanguageType.LanguageIta] = "db/db_italian",
    [Enum.LanguageType.LanguageJpn] = "db/db_japanese",
    [Enum.LanguageType.LanguageKor] = "db/db_korean",
    [Enum.LanguageType.LanguagePor] = "db/db_portuguese",
    [Enum.LanguageType.LanguageRus] = "db/db_russian",
    [Enum.LanguageType.LanguageSpa] = "db/db_spanish",
    [Enum.LanguageType.LanguageTha] = "db/db_thai",
    [Enum.LanguageType.LanguageTur] = "db/db_turkish",
    [Enum.LanguageType.LanguageVie] = "db/db_vietnamese",
}

local DIRECTIONS = {
    { dr = 0,  dc = 1  }, -- Right
    { dr = 1,  dc = 0  }, -- Down
    { dr = 1,  dc = 1  }, -- Down-Right
    { dr = -1, dc = 1  }, -- Up-Right
    { dr = 0,  dc = -1 }, -- Left
    { dr = -1, dc = 0  }, -- Up
    { dr = -1, dc = -1 }, -- Up-Left
    { dr = 1,  dc = -1 }, -- Down-Left
}

local function pickRandom(list)
    if not list or #list == 0 then
        return nil
    end
    return list[math.random(#list)]
end

local function createEmptyGrid(gridSize)
    local grid = {}
    for r = 1, gridSize do
        grid[r] = {}
        for c = 1, gridSize do
            grid[r][c] = nil
        end
    end
    return grid
end

local function filterFittingWords(pool, gridSize, usedWords)
    local valid = {}
    for _, w in ipairs(pool or {}) do
        local str = string.upper(tostring(w))
        if #str > 0 and #str <= gridSize and not (usedWords and usedWords[str]) then
            table.insert(valid, str)
        end
    end
    return valid
end

local function buildTierSlots(wordDb, gridSize, wordCount)
    wordCount = wordCount or 5
    local lower79 = {}
    for _, w in ipairs(wordDb[7] or {}) do
        table.insert(lower79, w)
    end
    for _, w in ipairs(wordDb[9] or {}) do
        table.insert(lower79, w)
    end

    local slots = {}
    if gridSize == 11 then
        table.insert(slots, wordDb[11])
        for _ = 2, wordCount do
            table.insert(slots, lower79)
        end
    elseif gridSize == 9 then
        table.insert(slots, wordDb[9])
        for _ = 2, wordCount do
            table.insert(slots, wordDb[7])
        end
    elseif gridSize == 7 then
        for _ = 1, wordCount do
            table.insert(slots, wordDb[7])
        end
    else
        error("Unsupported gridSize: " .. tostring(gridSize) .. " (expected 7, 9, or 11)")
    end

    return slots
end

local function canPlaceWord(grid, gridSize, word, startR, startC, dr, dc)
    local len = #word
    local endR = startR + (len - 1) * dr
    local endC = startC + (len - 1) * dc

    if startR < 1 or startR > gridSize or startC < 1 or startC > gridSize then
        return false
    end
    if endR < 1 or endR > gridSize or endC < 1 or endC > gridSize then
        return false
    end

    for i = 1, len do
        local r = startR + (i - 1) * dr
        local c = startC + (i - 1) * dc
        local ch = word:sub(i, i)
        local existing = grid[r][c]
        if existing ~= nil and existing ~= ch then
            return false
        end
    end

    return true
end

local function placeWord(grid, word, startR, startC, dr, dc)
    local coords = {}
    for i = 1, #word do
        local r = startR + (i - 1) * dr
        local c = startC + (i - 1) * dc
        grid[r][c] = word:sub(i, i)
        coords[i] = { r = r, c = c }
    end
    return coords
end

local function tryPlaceWordOnGrid(grid, gridSize, word)
    local candidates = {}
    for r = 1, gridSize do
        for c = 1, gridSize do
            for _, dir in ipairs(DIRECTIONS) do
                if canPlaceWord(grid, gridSize, word, r, c, dir.dr, dir.dc) then
                    table.insert(candidates, { r = r, c = c, dr = dir.dr, dc = dir.dc })
                end
            end
        end
    end

    if #candidates == 0 then
        return nil
    end

    local spot = pickRandom(candidates)
    local coords = placeWord(grid, word, spot.r, spot.c, spot.dr, spot.dc)
    return {
        word = word,
        r = spot.r,
        c = spot.c,
        dr = spot.dr,
        dc = spot.dc,
        coords = coords,
        placed = true,
    }
end

local function placeOneFromPool(grid, gridSize, pool, usedWords, maxWordTries)
    maxWordTries = maxWordTries or 25
    local validPool = filterFittingWords(pool, gridSize, usedWords)
    if #validPool == 0 then
        return nil
    end

    for _ = 1, maxWordTries do
        local word = pickRandom(validPool)
        local placement = tryPlaceWordOnGrid(grid, gridSize, word)
        if placement then
            return placement
        end
    end

    return nil
end

-- Generates an N x N grid with `wordCount` (default 5) guaranteed placed words.
function WordGridSpawner.GenerateGrid(gridSize, wordDb, wordCount, fillEmptyWithRandomLetters)
    globals.main:SetStageRound(false)
    local db_language = require(LANGUAGE_MODULES[globals.language])
    local DEFAULT_WORD_DB = db_language.WORD_DB
    local ALPHABET = db_language.ALPHABET
    wordDb = wordDb or DEFAULT_WORD_DB
    wordCount = wordCount or 5
    local maxBoardAttempts = 2100000000
    local slots = buildTierSlots(wordDb, gridSize, wordCount)

    for _ = 1, maxBoardAttempts do
        local grid = createEmptyGrid(gridSize)
        local placements = {}
        local usedWords = {}
        local allPlaced = true

        for i = 1, #slots do
            local placedInfo = placeOneFromPool(grid, gridSize, slots[i], usedWords, 25)
            if not placedInfo then
                allPlaced = false
                break
            end
            usedWords[placedInfo.word] = true
            table.insert(placements, placedInfo)
        end

        if allPlaced then
            for i = 1, #placements do
                globals.words_list[i].fontColor = Color(255,255,255,255)
                globals.words_list[i].text = placements[i].word
            end

            for r = 1, gridSize do
                for c = 1, gridSize do
                    if grid[r][c] == nil then
                        local idx = math.random(#ALPHABET)
                        grid[r][c] = ALPHABET:sub(idx, idx)
                    end
                end
            end
            return grid, placements
        end
    end
end

return WordGridSpawner