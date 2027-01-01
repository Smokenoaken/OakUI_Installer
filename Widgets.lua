local _, addonTable = ...

-- ==========================================
-- OAKUI WINDOW KIT
-- ==========================================
-- Shared colours, text and controls for every OakUI page.
local Kit = {}
addonTable.Kit = Kit

local UI_PATH = "Interface\\AddOns\\OakUI_Installer\\Media\\UI\\"
local HEADING_FONT = "Interface\\AddOns\\OakUI_Installer\\Media\\OakFont.ttf"

Kit.CONTENT_WIDTH = 716

local COLORS = {
    window = "10160f", panel = "182018", line = "2b3628", edge = "3a4833", outline = "55664b",
    text = "eef0e6", soft = "c6cdbd", muted = "a9b3a0",
    gold = "e8bd55", goldText = "f4d484", onGold = "1b1605", goldHover = "f4d484",
    selected = "2f3a24", hover = "232d21", card = "2a2a16",
    warn = "33290f", warnText = "f6dfa4", off = "46533f", knob = "dfe4d6",
}

local function RGB(name)
    local hex = COLORS[name] or name
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end
Kit.RGB = RGB

addonTable.cWrap = "|cff" .. COLORS.gold

-- ------------------------------------------
-- Text and shapes
-- ------------------------------------------
function Kit.Text(parent, size, color, text, width)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(GameFontHighlight:GetFont(), size, "")
    label:SetTextColor(RGB(color or "text"))
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    label:SetSpacing(2)
    if width then label:SetWidth(width) end
    label:SetText(text or "")
    return label
end

function Kit.Heading(parent, size, text, width)
    local label = Kit.Text(parent, size, "text", "", width)
    label:SetFont(HEADING_FONT, size, "")
    label:SetText(text or "")
    return label
end

function Kit.Shape(parent, layer, shape, color, alpha)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(UI_PATH .. shape .. ".tga")
    if shape ~= "Dot" then texture:SetTextureSliceMargins(11, 11, 11, 11) end
    local r, g, b = RGB(color)
    texture:SetVertexColor(r, g, b, alpha or 1)
    texture:SetAllPoints()
    return texture
end

local function Tint(texture, color, alpha)
    local r, g, b = RGB(color)
    texture:SetVertexColor(r, g, b, alpha or 1)
end
Kit.Tint = Tint

function Kit.Rule(parent, point, color)
    local rule = parent:CreateTexture(nil, "ARTWORK")
    local r, g, b = RGB(color or "line")
    rule:SetColorTexture(r, g, b, 1)
    rule:SetHeight(1)
    rule:SetPoint(point .. "LEFT")
    rule:SetPoint(point .. "RIGHT")
    return rule
end

-- A rounded box with a one pixel edge.
function Kit.Panel(parent, width, height, fill, edge)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetSize(width, height)
    panel.fill = Kit.Shape(panel, "BACKGROUND", "Fill", fill or "panel")
    panel.edge = Kit.Shape(panel, "BORDER", "Line", edge or "edge")
    return panel
end

-- ------------------------------------------
-- Controls
-- ------------------------------------------
function Kit.Button(parent, text, primary, onClick, height)
    local button = CreateFrame("Button", nil, parent)
    button.fill = Kit.Shape(button, "BACKGROUND", "Fill", primary and "gold" or "window")
    if not primary then button.edge = Kit.Shape(button, "BORDER", "Line", "outline") end
    button.label = Kit.Text(button, height and height > 46 and 17 or 15, primary and "onGold" or "text", text)
    button.label:SetPoint("CENTER")

    function button:SetLabel(value)
        self.label:SetText(value)
        self:SetSize(math.ceil(self.label:GetStringWidth()) + 44, height or 44)
    end
    function button:SetUsable(usable)
        self:SetEnabled(usable)
        self:SetAlpha(usable and 1 or 0.4)
    end
    button:SetScript("OnEnter", function(self) Tint(self.fill, primary and "goldHover" or "hover") end)
    button:SetScript("OnLeave", function(self) Tint(self.fill, primary and "gold" or "window") end)
    button:SetScript("OnClick", onClick)
    button:SetLabel(text)
    return button
end

-- A choice that is highlighted while it is the picked one.
function Kit.Card(parent, width, height, title, desc, isPicked, onPick)
    local card = CreateFrame("Button", nil, parent)
    card:SetSize(width, height)
    card.fill = Kit.Shape(card, "BACKGROUND", "Fill", "panel")
    card.edge = Kit.Shape(card, "BORDER", "Line2", "line")
    card.title = Kit.Text(card, 17, "text", title, width - 36)
    card.title:SetPoint("TOPLEFT", 18, -14)
    card.desc = Kit.Text(card, 14, "soft", desc, width - 36)
    card.desc:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -5)

    function card:Refresh()
        local picked = isPicked()
        Tint(self.fill, picked and "card" or "panel")
        Tint(self.edge, picked and "gold" or "line")
    end
    card:SetScript("OnEnter", function(self) if not isPicked() then Tint(self.fill, "hover") end end)
    card:SetScript("OnLeave", card.Refresh)
    card:SetScript("OnClick", onPick)
    card:Refresh()
    return card
end

local TAGS = {
    oak = { text = "OakUI only", color = "goldText", fill = "card" },
    both = { text = "Also in EllesmereUI", color = "soft", fill = "selected" },
    eui = { text = "EllesmereUI setting", color = "muted", fill = "panel" },
    wow = { text = "WoW setting", color = "muted", fill = "panel" },
}

function Kit.Tag(parent, kind)
    local info = TAGS[kind]
    local tag = CreateFrame("Frame", nil, parent)
    Kit.Shape(tag, "BACKGROUND", "Pill", info.fill)
    local label = Kit.Text(tag, 12, info.color, info.text)
    label:SetPoint("CENTER")
    tag:SetSize(math.ceil(label:GetStringWidth()) + 20, 22)
    return tag
end

-- A full-width row with a switch on the right.
function Kit.Toggle(parent, width, title, desc, get, set, tag)
    local row = CreateFrame("Button", nil, parent)
    row:SetWidth(width)
    Kit.Rule(row, "BOTTOM")
    local track = CreateFrame("Frame", nil, row)
    track:SetSize(40, 22)
    track:SetPoint("RIGHT", -4, 0)
    track.fill = Kit.Shape(track, "BACKGROUND", "Pill", "off")
    track.knob = Kit.Shape(track, "ARTWORK", "Dot", "knob")
    track.knob:ClearAllPoints()
    track.knob:SetSize(16, 16)

    local textWidth = width - 64
    row.title = Kit.Text(row, 15, "text", title)
    row.title:SetPoint("TOPLEFT", 4, -10)
    if tag then
        row.tag = Kit.Tag(row, tag)
        row.tag:SetPoint("LEFT", row.title, "RIGHT", 10, 0)
    end
    row.desc = Kit.Text(row, 13, "soft", desc, textWidth)
    row.desc:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -5)
    row:SetHeight(math.max(54, 27 + row.title:GetStringHeight() + row.desc:GetStringHeight()))

    function row:Refresh()
        local on = get() and true or false
        Tint(track.fill, on and "gold" or "off")
        Tint(track.knob, on and "onGold" or "knob")
        track.knob:ClearAllPoints()
        track.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
    end
    row:SetScript("OnEnter", function(self) self.title:SetTextColor(RGB("goldText")) end)
    row:SetScript("OnLeave", function(self) self.title:SetTextColor(RGB("text")) end)
    row:SetScript("OnClick", function(self)
        set(not get())
        self:Refresh()
    end)
    row:Refresh()
    return row
end

-- A row with a slider. Values are written when the thumb moves to a new step.
function Kit.Slider(parent, width, title, desc, low, high, step, format, get, set, tag)
    local row = CreateFrame("Frame", nil, parent)
    row:SetWidth(width)
    Kit.Rule(row, "BOTTOM")
    row.title = Kit.Text(row, 15, "text", title)
    row.title:SetPoint("TOPLEFT", 4, -10)
    if tag then
        row.tag = Kit.Tag(row, tag)
        row.tag:SetPoint("LEFT", row.title, "RIGHT", 10, 0)
    end
    row.desc = Kit.Text(row, 13, "soft", desc, width - 300)
    row.desc:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -5)
    row:SetHeight(math.max(54, 27 + row.title:GetStringHeight() + row.desc:GetStringHeight()))

    local value = Kit.Text(row, 15, "goldText", "")
    value:SetPoint("RIGHT", -4, 0)
    local slider = CreateFrame("Slider", nil, row)
    slider:SetOrientation("HORIZONTAL")
    slider:SetSize(200, 22)
    slider:SetPoint("RIGHT", -64, 0)
    local rail = slider:CreateTexture(nil, "BACKGROUND")
    rail:SetColorTexture(RGB("off"))
    rail:SetHeight(4)
    rail:SetPoint("LEFT")
    rail:SetPoint("RIGHT")
    slider:SetThumbTexture(UI_PATH .. "Dot.tga")
    local thumb = slider:GetThumbTexture()
    thumb:SetSize(18, 18)
    Tint(thumb, "gold")
    slider:SetMinMaxValues(low, high)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)

    local refreshing
    function row:Refresh()
        refreshing = true
        local current = get()
        slider:SetValue(current)
        value:SetText(format(current))
        refreshing = nil
    end
    slider:SetScript("OnValueChanged", function(_, current)
        current = low + math.floor((current - low) / step + 0.5) * step
        value:SetText(format(current))
        if not refreshing and math.abs(current - get()) > step / 2 then set(current) end
    end)
    row:Refresh()
    return row
end

function Kit.Input(parent, width, hint)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetSize(width, 40)
    Kit.Shape(box, "BACKGROUND", "Fill", "panel")
    Kit.Shape(box, "BORDER", "Line", "outline")
    box:SetFont(GameFontHighlight:GetFont(), 15, "")
    box:SetTextColor(RGB("text"))
    box:SetTextInsets(14, 14, 0, 0)
    box:SetAutoFocus(false)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    if hint then
        local label = Kit.Text(box, 15, "muted", hint)
        label:SetPoint("LEFT", 14, 0)
        box:SetScript("OnTextChanged", function(self)
            label:SetShown(self:GetText() == "")
            if self.OnChange then self:OnChange() end
        end)
    end
    return box
end

-- A label and a value on one line.
function Kit.Info(parent, width, title, labelWidth)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 42)
    Kit.Rule(row, "BOTTOM")
    row.title = Kit.Text(row, 15, "muted", title)
    row.title:SetPoint("LEFT")
    row.value = Kit.Text(row, 15, "text", "", width - (labelWidth or 180))
    row.value:SetPoint("LEFT", labelWidth or 180, 0)
    return row
end

-- An amber message box. Hidden while it has no text.
function Kit.Notice(parent, width)
    local notice = CreateFrame("Frame", nil, parent)
    notice:SetWidth(width)
    Kit.Shape(notice, "BACKGROUND", "Fill", "warn")
    notice.label = Kit.Text(notice, 14, "warnText", "", width - 32)
    notice.label:SetPoint("LEFT", 16, 0)
    function notice:SetMessage(text)
        self.label:SetText(text or "")
        self:SetHeight(self.label:GetStringHeight() + 24)
        self:SetShown(text ~= nil and text ~= "")
    end
    notice:SetMessage(nil)
    return notice
end

-- ------------------------------------------
-- Scrolling
-- ------------------------------------------
function Kit.Scroll(parent, width, height)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetSize(width, height)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width - 20, 1)
    scroll:SetScrollChild(child)
    scroll.child = child

    local bar = CreateFrame("Slider", nil, scroll)
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(6)
    bar:SetPoint("TOPRIGHT")
    bar:SetPoint("BOTTOMRIGHT")
    bar:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
    local thumb = bar:GetThumbTexture()
    thumb:SetSize(6, 60)
    Tint(thumb, "outline")
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    bar:SetScript("OnValueChanged", function(_, value) scroll:SetVerticalScroll(value) end)

    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        local _, high = bar:GetMinMaxValues()
        bar:SetValue(math.max(0, math.min(high, bar:GetValue() - delta * 60)))
    end)
    function scroll:SetContentHeight(contentHeight, keepPosition)
        child:SetHeight(math.max(1, contentHeight))
        local high = math.max(0, contentHeight - self:GetHeight())
        bar:SetMinMaxValues(0, high)
        bar:SetShown(high > 0)
        bar:SetValue(keepPosition and math.min(bar:GetValue(), high) or 0)
    end
    return scroll
end

-- ------------------------------------------
-- Chat setup choice, used by Install, Set up an alt and Tweaks
-- ------------------------------------------
local CHAT_CHOICES = {
    { key = "window", title = "Loot window", desc = "Loot gets its own window above chat. You type in the main one." },
    { key = "tab", title = "Loot tab", desc = "One window, with Loot and Trade as tabs next to General." },
    { key = "default", title = "WoW default", desc = "OakUI leaves your chat windows as WoW sets them up." },
}

function Kit.ChatChoiceName(mode)
    for _, choice in ipairs(CHAT_CHOICES) do
        if choice.key == mode then return choice.title end
    end
end

local function DrawChatWindow(parent, x, y, width, height, tabs, lines, hasInput)
    local panel = Kit.Panel(parent, width, height, "window", "outline")
    panel:SetPoint("BOTTOMLEFT", x, y)
    local previous
    for index, name in ipairs(tabs) do
        local tab = Kit.Text(parent, 11, index == 1 and "goldText" or "soft", name)
        if previous then
            tab:SetPoint("LEFT", previous, "RIGHT", 10, 0)
        else
            tab:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", 5, 3)
        end
        previous = tab
    end
    local bottom = 7
    if hasInput then
        local input = Kit.Panel(panel, width - 10, 14, "panel", "gold")
        input:SetPoint("BOTTOMLEFT", 5, 5)
        bottom = 25
    end
    for index, line in ipairs(lines) do
        local bar = panel:CreateTexture(nil, "ARTWORK")
        local r, g, b = RGB(line[2])
        bar:SetColorTexture(r, g, b, 0.9)
        bar:SetSize((width - 16) * line[1], 4)
        bar:SetPoint("BOTTOMLEFT", 8, bottom + (#lines - index) * 9)
    end
end

local TALK = { { 0.7, "7fa8d8" }, { 0.5, "79c27e" }, { 0.85, "7fa8d8" }, { 0.6, "c6cdbd" } }
local LOOT = { { 0.6, "e8bd55" }, { 0.8, "79c27e" }, { 0.45, "e8bd55" } }
local MIXED = { { 0.7, "7fa8d8" }, { 0.6, "e8bd55" }, { 0.5, "79c27e" }, { 0.8, "e8bd55" } }

local function DrawChatExample(parent, mode)
    local screen = Kit.Panel(parent, 196, 160, "243024", "edge")
    if mode == "window" then
        DrawChatWindow(screen, 10, 10, 150, 54, { "General", "Trade" }, { TALK[1], TALK[2], TALK[3] }, true)
        DrawChatWindow(screen, 10, 86, 150, 40, { "Loot" }, LOOT, false)
    elseif mode == "tab" then
        DrawChatWindow(screen, 10, 10, 150, 66, { "General", "Loot", "Trade" }, TALK, true)
    else
        DrawChatWindow(screen, 10, 10, 150, 66, { "General", "Combat Log" }, MIXED, true)
    end
    return screen
end

-- Three example cards side by side. get and set use the chat mode names.
function Kit.ChatChoice(parent, get, set)
    local group = CreateFrame("Frame", nil, parent)
    group:SetSize(Kit.CONTENT_WIDTH - 20, 278)
    group.cards = {}
    local width = 224
    for index, choice in ipairs(CHAT_CHOICES) do
        local card = Kit.Card(group, width, 278, choice.title, choice.desc,
            function() return get() == choice.key end,
            function()
                set(choice.key)
                group:Refresh()
            end)
        card:SetPoint("TOPLEFT", (index - 1) * (width + 12), 0)
        card.title:ClearAllPoints()
        card.title:SetPoint("TOPLEFT", 16, -186)
        card.title:SetWidth(width - 32)
        card.desc:SetWidth(width - 32)
        card.desc:SetFont(GameFontHighlight:GetFont(), 13, "")
        DrawChatExample(card, choice.key):SetPoint("TOP", 0, -14)
        group.cards[index] = card
    end
    function group:Refresh()
        for _, card in ipairs(self.cards) do card:Refresh() end
    end
    return group
end

-- ------------------------------------------
-- Pages
-- ------------------------------------------
Kit.pages = {}

-- ------------------------------------------
-- Healing talents choice on Forever, used by Install and Tweaks
-- ------------------------------------------
local HEAL_SETS = {
    { key = 1, title = "My first set", desc = "First set: Healer profile. Second set: Tank/DPS profile." },
    { key = 2, title = "My second set", desc = "First set: Tank/DPS profile. Second set: Healer profile." },
    { key = "always", title = "Both sets", desc = "This character always uses the Healer profile." },
    { key = "never", title = "I don't heal", desc = "This character always uses the Tank/DPS profile." },
}

function Kit.DescribeHealSet(key)
    for _, choice in ipairs(HEAL_SETS) do
        if choice.key == key then return choice.desc end
    end
    return "Pick one, so OakUI knows when to switch."
end

function Kit.HealChoice(parent, width, get, set)
    local group = CreateFrame("Frame", nil, parent)
    group:SetSize(width, 72)
    Kit.Text(group, 13, "muted", "Which talents do you heal with on this character?"):SetPoint("TOPLEFT", 4, 0)
    local cards, cardWidth = {}, (width - 24) / 4
    for index, choice in ipairs(HEAL_SETS) do
        cards[index] = Kit.Card(group, cardWidth, 44, choice.title, "", function() return get() == choice.key end, function()
            set(choice.key)
            group:Refresh()
        end)
        cards[index]:SetPoint("TOPLEFT", (index - 1) * (cardWidth + 8), -22)
    end
    function group:Refresh()
        for _, card in ipairs(cards) do card:Refresh() end
    end
    return group
end

-- build(page) runs the first time the page is opened. page.Refresh, if the
-- build sets one, runs each time it is shown. navKey is the menu entry to light
-- up for pages that are reached from another page.
function Kit.Page(key, build, navKey)
    Kit.pages[key] = { build = build, navKey = navKey or key }
end

function Kit.PageTitle(page, text)
    local title = Kit.Heading(page, 34, text)
    title:SetPoint("TOPLEFT", 44, -36)
    return title
end

-- ==========================================
-- COPY BOX AND RELOAD PROMPT
-- ==========================================
local copyBox
function addonTable.ShowCopyBox(text, instructions)
    if not copyBox then
        copyBox = Kit.Panel(UIParent, 480, 190, "window", "outline")
        copyBox:SetPoint("CENTER")
        copyBox:SetFrameStrata("FULLSCREEN_DIALOG")
        copyBox:SetFrameLevel(1100)
        copyBox:SetToplevel(true)
        copyBox:EnableMouse(true)
        copyBox.label = Kit.Text(copyBox, 15, "text", "", 432)
        copyBox.label:SetPoint("TOPLEFT", 24, -22)
        copyBox.input = Kit.Input(copyBox, 432)
        copyBox.input:SetPoint("BOTTOMLEFT", 24, 76)
        copyBox.input:SetMaxLetters(0)
        copyBox.input:SetScript("OnEditFocusGained", copyBox.input.HighlightText)
        copyBox.input:SetScript("OnEscapePressed", function() copyBox:Hide() end)
        -- Keep the text intact if a key is pressed by mistake.
        copyBox.input:SetScript("OnChar", function(self)
            self:SetText(copyBox.text)
            self:HighlightText()
        end)
        local close = Kit.Button(copyBox, "Close", false, function() copyBox:Hide() end)
        close:SetPoint("BOTTOMRIGHT", -24, 20)
    end
    copyBox.text = text and text ~= "" and text or "Nothing to copy."
    copyBox.label:SetText(instructions or "Press Ctrl+C to copy:")
    copyBox.input:SetText(copyBox.text)
    copyBox:Show()
    copyBox:Raise()
    copyBox.input:SetFocus()
    copyBox.input:HighlightText()
end

-- Use Blizzard's popup click handler for the protected reload action.
-- Custom installer callbacks can be tainted after an Edit Mode import.
StaticPopupDialogs["OAKUI_RELOAD"] = {
    text = "%s",
    button1 = "Reload UI",
    button2 = "Later",
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function addonTable.ShowReloadPrompt(message)
    local popup = StaticPopup_Show("OAKUI_RELOAD", message or "A UI reload is required to apply the changes.")
    if popup then
        -- OakUI's manager uses FULLSCREEN_DIALOG; keep this prompt clickable.
        popup:SetFrameStrata("TOOLTIP")
        popup:Raise()
    end
end
