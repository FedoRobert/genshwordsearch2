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
    ["11x11"] = function()
        script.object.parent:SetVisible(false)
        script.object.parent.parent:GetChild("LANGUAGE"):SetVisible(true)
        globals.board_size = 11
    end,
    ["english"] = function()
        StartGame(Enum.LanguageType.LanguageEng)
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




