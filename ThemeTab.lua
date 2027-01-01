local _, addonTable = ...
local Kit = addonTable.Kit
local WIDTH = Kit.CONTENT_WIDTH

-- ==========================================
-- THEME
-- ==========================================
-- Colours of the OakUI window only. Nothing here touches EllesmereUI.
local function PickCustomAccent(onChange)
    local before = Kit.GetTheme("accent")
    local custom = Kit.GetTheme("custom")
    local color = Kit.GetAccentColor(before)
    local window = _G.OakUIProfileManager
    local function Use(accent, value)
        Kit.SetTheme("custom", value)
        Kit.SetTheme("accent", accent)
        onChange()
    end
    ColorPickerFrame:SetupColorPickerAndShow({
        r = color[1], g = color[2], b = color[3], hasOpacity = false,
        swatchFunc = function() Use("CUSTOM", { ColorPickerFrame:GetColorRGB() }) end,
        cancelFunc = function() Use(before, custom) end,
    })
    -- The window steps behind the colour picker until that closes.
    window:SetFrameStrata("HIGH")
    if not window.hasPickerHook then
        window.hasPickerHook = true
        ColorPickerFrame:HookScript("OnHide", function() window:SetFrameStrata("FULLSCREEN_DIALOG") end)
    end
end

local function CreateStyleCard(page, style, width, onPick)
    local card = Kit.Card(page, width, 112, style.label, "", function() return Kit.GetTheme("style") == style.key end, onPick)
    card.title:ClearAllPoints()
    card.title:SetPoint("BOTTOMLEFT", 14, 11)

    -- A small window in the style's own colours.
    local sample = Kit.Panel(card, width - 28, 62, style.bg, style.line)
    sample:SetPoint("TOP", 0, -12)
    local function Block(color, x, y, blockWidth, height)
        local block = Kit.Shape(sample, "ARTWORK", "Flat", color)
        block:ClearAllPoints()
        block:SetPoint("TOPLEFT", x, -y)
        block:SetSize(blockWidth, height)
    end
    Block(style.raised, 1, 1, 22, 60)
    Block("gold", 1, 20, 2, 14)
    Block(style.art, 34, 11, 62, 5)
    Block(style.line, 24, 22, width - 53, 1)
    Block(style.raised, 34, 31, width - 74, 9)
    Block("gold", 34, 46, 44, 8)
    return card
end

Kit.Page("theme", function(page)
    Kit.PageTitle(page, "Theme", "Colors of this window")
    local cards, customSwatch = {}, nil
    local function Refresh()
        for _, card in ipairs(cards) do card:Refresh() end
        Kit.Tint(customSwatch, Kit.GetAccentColor("CUSTOM"))
    end
    local function Pick(field, key)
        Kit.SetTheme(field, key)
        Refresh()
    end

    Kit.Text(page, 15, "goldText", "Style"):SetPoint("TOPLEFT", 44, -96)
    local width = (WIDTH - 24) / 3
    for index, style in ipairs(Kit.STYLES) do
        local card = CreateStyleCard(page, style, width, function() Pick("style", style.key) end)
        card:SetPoint("TOPLEFT", 44 + (index - 1) % 3 * (width + 12), -122 - math.floor((index - 1) / 3) * 124)
        cards[#cards + 1] = card
    end

    Kit.Text(page, 15, "goldText", "Accent"):SetPoint("TOPLEFT", 44, -384)
    width = (WIDTH - 24) / 4
    for index, accent in ipairs(Kit.ACCENTS) do
        local card = Kit.Card(page, width, 36, "", accent.label, function() return Kit.GetTheme("accent") == accent.key end, function()
            if accent.key == "CUSTOM" then PickCustomAccent(Refresh) else Pick("accent", accent.key) end
        end)
        card:SetPoint("TOPLEFT", 44 + (index - 1) % 4 * (width + 8), -410 - math.floor((index - 1) / 4) * 44)
        card.desc:ClearAllPoints()
        card.desc:SetPoint("LEFT", 40, 0)
        card.desc:SetWidth(width - 48)
        local swatch = Kit.Shape(card, "ARTWORK", "Flat", Kit.GetAccentColor(accent.key))
        swatch:ClearAllPoints()
        swatch:SetPoint("LEFT", 12, 0)
        swatch:SetSize(16, 16)
        if accent.key == "CUSTOM" then customSwatch = swatch end
        cards[#cards + 1] = card
    end

    local opacity = Kit.Slider(page, WIDTH, "Window opacity", "How much of the game shows through this window.", 0.35, 1, 0.05,
        function(value) return math.floor(value * 100 + 0.5) .. "%" end,
        function() return Kit.GetTheme("opacity") end, function(value) Kit.SetTheme("opacity", value) end)
    opacity:SetPoint("TOPLEFT", 44, -552)
    page.Refresh = Refresh
end)
