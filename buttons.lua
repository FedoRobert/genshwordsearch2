local globals = require("globals")

local function StartGame(language_enum)
    script.object.parent:SetVisible(false)
    script.object.parent.parent:GetChild("board"):SetVisible(true)
    globals.language = language_enum
    globals.main:CreateBoard()
end

local functions = {
    ["main_play"] = function()
        script.object.parent:SetVisible(false)
        script.object.parent.parent:GetChild("BOARD_SIZE"):SetVisible(true)
    end,
    ["main_settings"] = function()
        script.object.parent:SetVisible(false)
        script.object.parent.parent:GetChild("THEMES"):SetVisible(true)
        game.ServerSignal("box_query"):SendSignal()
    end,
    ["themes_back"] = function()
        script.object.parent:SetVisible(false)
        script.object.parent.parent:GetChild("MAIN_MENU"):SetVisible(true)
        globals.theme_check = true
        game.ServerSignal("box_query"):SendSignal()
    end,
    ["main_exit"] = function()
        game.ServerSignal("end_game"):SendSignal()
    end,
    ["main_menu"] = function()
        script.object.parent:SetVisible(false)
        script.object.parent.parent:GetChild("MAIN_MENU"):SetVisible(true)
    end,
    ["skip"] = function()
        StartGame(globals.language)
    end,
    ["continue"] = function()
        script.object.parent:GetChild("continue"):SetVisible(false)
        script.object.parent:GetChild("words_list"):SetVisible(true)
        StartGame(globals.language)
    end,
    ["11x11"] = function()
        script.object.parent:SetVisible(false)
        script.object.parent.parent:GetChild("LANGUAGE"):SetVisible(true)
        globals.board_size = 11
    end,
    ["9x9"] = function()
        script.object.parent:SetVisible(false)
        script.object.parent.parent:GetChild("LANGUAGE"):SetVisible(true)
        globals.board_size = 9
    end,
    ["7x7"] = function()
        script.object.parent:SetVisible(false)
        script.object.parent.parent:GetChild("LANGUAGE"):SetVisible(true)
        globals.board_size = 7
    end,
    ["english"] = function()
        StartGame(Enum.LanguageType.LanguageEng)
    end,
    ["theme_1"] = function()
        globals.theme_script:ChangeTheme(1)
    end,
    ["theme_2"] = function()
        globals.theme_script:ChangeTheme(2)
    end,
    ["theme_3"] = function()
        globals.theme_script:ChangeTheme(3)
    end,
    ["theme_4"] = function()
        globals.theme_script:ChangeTheme(4)
    end,
    ["theme_5"] = function()
        globals.theme_script:ChangeTheme(5)
    end,
    ["theme_6"] = function()
        globals.theme_script:ChangeTheme(6)
    end,
    ["theme_7"] = function()
        globals.theme_script:ChangeTheme(7)
    end,
}

local function InTween()
    globals.loading:SetVisible(true)
    local color = globals.loading_bg.imageColor
    local r,g,b,a = Color.ToRGBA(color)
    local target = Color.FromRGBA(r,g,b,255)
    local tween = game.Tween(globals.loading_bg, {imageColor = target}, 0.5)
    tween:SetOnComplete(function()
        globals.loading_img:SetVisible(true)
    end)
    return tween
end

local function OutTween()
    local t = game.Tween(script.object, {}, 0.5)
    t:SetOnComplete(function()
        globals.loading_img:SetVisible(false)
        local color = globals.loading_bg.imageColor
        local r,g,b,a = Color.ToRGBA(color)
        local target = Color.FromRGBA(r,g,b,0)
        local tween = game.Tween(globals.loading_bg, {imageColor = target}, 0.5)
        tween:SetOnComplete(function()
            globals.loading:SetVisible(false)
            globals.can_click = true
        end)
        tween:Play()
    end)
    t:Play()
end

local function triggerClick(button_name)
    functions[button_name]()
    OutTween()
end

local function loading_tween(button_name)
    if globals.can_click == false then return end
    globals.can_click = false
    local func = functions[button_name]
    if func == nil then return end

    local tween = InTween()
    tween:SetOnComplete(function()
        globals.loading_img:SetVisible(true)
        triggerClick(button_name)
    end)
    tween:Play()
end

function OnInit()
    script.object:AddCursorEventListener(Enum.CursorEventType.CursorClick, function(eventData)
        loading_tween(script.object.name)
    end)


end




