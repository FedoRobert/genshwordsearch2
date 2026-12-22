local globals = require("globals")

local theme_buttons = {
    [1] = 107153,
    [2] = 107165,
    [3] = 107223,
    [4] = 107222,
    [5] = 107197,
    [6] = 107186,
    [7] = 107139,
}

local theme_bgs = {
    [1] = 1073745883,
    [2] = 1073746487,
    [3] = 1073746739,
    [4] = 1073746991,
    [5] = 1073747243,
    [6] = 1073749465,
    [7] = 1073746135,
}

globals.theme_boards = {
    [1] = Color(179,221,226,255),
    [2] = Color(45,43,75,255),
    [3] = Color(247,223,182,255),
    [4] = Color(232,149,112,255),
    [5] = Color(219,197,223,255),
    [6] = Color(66,90,90,255),
    [7] = Color(200,114,200,255),
}

globals.theme_button_outlines = {
    [1] = Color(0,47,112,255),--Color(53,89,126,255),
    [2] = Color(105,107,106,255),
    [3] = Color(110,68,23,255),
    [4] = Color(113,43,24,255),
    [5] = Color(93,62,100,255),
    [6] = Color(49,71,70,255),
    [7] = Color(57,0,150,255),
}

local button_paths = {
    { "board", "main_menu" },
    { "board", "continue" },
    { "board", "skip" },
    { "MAIN_MENU", "main_play" },
    { "MAIN_MENU", "main_settings"},
    { "MAIN_MENU", "main_exit" },
    { "BOARD_SIZE", "11x11" },
    { "BOARD_SIZE", "9x9" },
    { "BOARD_SIZE", "7x7" },
    { "LANGUAGE", "simplified_chinese" },
    { "LANGUAGE", "traditional_chinese" },
    { "LANGUAGE", "german" },
    { "LANGUAGE", "english" },
    { "LANGUAGE", "french" },
    { "LANGUAGE", "indonesian" },
    { "LANGUAGE", "italian" },
    { "LANGUAGE", "japanese" },
    { "LANGUAGE", "korean" },
    { "LANGUAGE", "portuguese" },
    { "LANGUAGE", "russian" },
    { "LANGUAGE", "spanish" },
    { "LANGUAGE", "thai" },
    { "LANGUAGE", "turkish" },
    { "LANGUAGE", "vietnamese" },
    { "THEMES", "theme_1" },
    { "THEMES", "theme_2" },
    { "THEMES", "theme_3" },
    { "THEMES", "theme_4" },
    { "THEMES", "theme_5" },
    { "THEMES", "theme_6" },
    { "THEMES", "theme_7" },
    { "THEMES", "themes_back" },
}

local function changeOneButton(button)
    local imageId = theme_buttons[globals.themeInt]
    if not imageId then return end

    for _, state in ipairs({ "default", "pressed", "hover" }) do
        local stateObj = button:GetChild(state)
        local imageControl = stateObj and stateObj:GetChild("ImageControl")
        if imageControl then
            imageControl:SetImage(Enum.ImageSource.StaticReference, imageId)
        end
    end
end

local function changeButtons()
    local root = script.object
    if not root then return end

    for _, path in ipairs(button_paths) do
        local current = root
        for _, childName in ipairs(path) do
            current = current and current:GetChild(childName)
            if not current then break end
        end

        if current then
            changeOneButton(current)
        end
    end
end

function ChangeTheme(theme_id)
    globals.themeInt = theme_id
    game.DestroyClientUIControl(script.object:GetChild("bg"))
    local temp = game.InstantiateClientUIControl(theme_bgs[globals.themeInt], script.object)
    temp.name = "bg"
    temp:SetAsFirstSibling()

    script.object:GetChild("board"):GetChild("main_board"):GetChild("board").imageColor = globals.theme_boards[globals.themeInt]
    script.object:GetChild("board"):GetChild("words_list"):GetChild("board").imageColor = globals.theme_boards[globals.themeInt]

    changeButtons()

end

function OnInit()
    globals.theme_script = script

    ---@class box_query
    ---@field [1] boolean
    ---@field [2] boolean
    ---@field [3] boolean
    ---@field [4] boolean
    ---@field [5] boolean
    ---@field [6] boolean

    script:RegisterServerSignalHandler("box_query", function(signalName, signalParams)
        globals.theme_booleans = {true, signalParams[1], signalParams[2], signalParams[3],
                                        signalParams[4], signalParams[5], signalParams[6]};

        local themes = script.object:GetChild("THEMES")
        if themes == nil then return end
        if signalParams[1] then themes:GetChild("theme_2_text").text = "Owned" end
        if signalParams[2] then themes:GetChild("theme_3_text").text = "Owned" end
        if signalParams[3] then themes:GetChild("theme_4_text").text = "Owned" end
        if signalParams[4] then themes:GetChild("theme_5_text").text = "Owned" end
        if signalParams[5] then themes:GetChild("theme_6_text").text = "Owned" end
        if signalParams[6] then themes:GetChild("theme_7_text").text = "Owned" end

        themes:GetChild("theme_" .. globals.themeInt .. "_text").text = "<color=#5afc44>Current</color>"

        if not globals.theme_booleans[globals.themeInt] then
            ChangeTheme(globals.old_themeInt)
        end
    end)
end