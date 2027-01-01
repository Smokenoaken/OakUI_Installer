local _, addonTable = ...

-- ==========================================
-- OAKUI WINDOW KIT
-- ==========================================
-- Shared colours, text and controls for every OakUI page.
local Kit = {}
addonTable.Kit = Kit

local UI_PATH = "Interface\\AddOns\\OakUI_Installer\\Media\\UI\\"
local HEADING_FONT = "Interface\\AddOns\\OakUI_Installer\\Media\\OakFont.ttf"
local FLAT = "Interface\\Buttons\\WHITE8x8"

Kit.CONTENT_WIDTH = 716
addonTable.cWrap = "|cffecb758"

-- ------------------------------------------
-- Theme
-- ------------------------------------------
-- The styles and accents carry the same names and colours as OAK LFG Sorter's.
-- A style is a background, a raised surface, a line and the tint of the header art.
Kit.STYLES = {
    { key = "OAK", label = "Oak", bg = { 0.050, 0.072, 0.070 }, raised = { 0.098, 0.134, 0.128 }, line = { 0.180, 0.235, 0.222 }, art = { 0.58, 0.82, 0.74 } },
    { key = "DUSK", label = "Dusk", bg = { 0.058, 0.066, 0.118 }, raised = { 0.110, 0.124, 0.204 }, line = { 0.196, 0.216, 0.330 }, art = { 0.56, 0.66, 1.00 } },
    { key = "DARK", label = "Dark", bg = { 0.050, 0.050, 0.055 }, raised = { 0.100, 0.100, 0.108 }, line = { 0.195, 0.195, 0.208 }, art = { 0.72, 0.74, 0.80 } },
    { key = "AMBER", label = "Amber", bg = { 0.082, 0.060, 0.045 }, raised = { 0.150, 0.110, 0.082 }, line = { 0.290, 0.205, 0.140 }, art = { 1.00, 0.74, 0.50 } },
    { key = "BLIZZARD", label = "Blizzard Brown", bg = { 0.165, 0.145, 0.125 }, raised = { 0.235, 0.210, 0.180 }, line = { 0.360, 0.315, 0.255 }, art = { 0.96, 0.93, 0.84 } },
    { key = "BLIZZARD_GRAY", label = "Blizzard Gray", bg = { 0.145, 0.140, 0.135 }, raised = { 0.210, 0.204, 0.196 }, line = { 0.330, 0.320, 0.305 }, art = { 0.90, 0.90, 0.90 } },
}
Kit.ACCENTS = {
    { key = "GOLD", label = "Oak Gold", color = { 0.925, 0.718, 0.345 } },
    { key = "CLASS", label = "Class Color" },
    { key = "SKY", label = "Sky Blue", color = { 0.30, 0.76, 0.98 } },
    { key = "MINT", label = "Mint", color = { 0.35, 0.90, 0.66 } },
    { key = "LIGHT_GRAY", label = "Light Gray", color = { 0.741, 0.725, 0.706 } },
    { key = "HORDE", label = "Horde", color = { 0.80, 0.16, 0.16 } },
    { key = "ALLIANCE", label = "Alliance", color = { 0.24, 0.51, 0.96 } },
    { key = "MIDNIGHT", label = "Midnight", color = { 0.52, 0.45, 0.92 } },
    { key = "AMBER", label = "Amber", color = { 0.98, 0.65, 0.18 } },
    { key = "ROSE", label = "Rose", color = { 0.92, 0.43, 0.61 } },
    { key = "EMERALD", label = "Emerald", color = { 0.20, 0.82, 0.58 } },
    { key = "CUSTOM", label = "Custom" },
}
local WHITE, INK = { 1, 1, 1 }, { 0.07, 0.06, 0.04 }
local DEFAULT_OPACITY = 0.9

local COLORS, opacity = {}, DEFAULT_OPACITY

local function Mix(from, to, amount)
    return { from[1] + (to[1] - from[1]) * amount, from[2] + (to[2] - from[2]) * amount, from[3] + (to[3] - from[3]) * amount }
end

local function Find(list, key)
    for _, entry in ipairs(list) do
        if entry.key == key then return entry end
    end
    return list[1]
end

local function GetTheme()
    return OakUI_DB and OakUI_DB.theme or {}
end

function Kit.GetAccentColor(key)
    local entry = Find(Kit.ACCENTS, key)
    if entry.key == "CLASS" then
        local _, class = UnitClass("player")
        local color = RAID_CLASS_COLORS[class]
        if color then return { color.r, color.g, color.b } end
    elseif entry.key == "CUSTOM" then
        return GetTheme().custom or Kit.ACCENTS[1].color
    end
    return entry.color or Kit.ACCENTS[1].color
end

local function LoadColors()
    local theme = GetTheme()
    local style, accent = Find(Kit.STYLES, theme.style), Kit.GetAccentColor(theme.accent)
    local isBright = accent[1] * 0.21 + accent[2] * 0.72 + accent[3] * 0.07 > 0.4
    opacity = theme.opacity or DEFAULT_OPACITY
    COLORS.window, COLORS.panel, COLORS.line, COLORS.art = style.bg, style.raised, style.line, style.art
    COLORS.edge = style.line
    COLORS.outline = Mix(style.line, WHITE, 0.14)
    COLORS.off = Mix(style.bg, { 0, 0, 0 }, 0.35)
    COLORS.hover = Mix(style.raised, WHITE, 0.07)
    COLORS.scene = Mix(style.bg, style.raised, 0.4)
    COLORS.text = { 0.94, 0.95, 0.95 }
    COLORS.soft = Mix(style.line, WHITE, 0.72)
    COLORS.muted = Mix(style.line, WHITE, 0.52)
    COLORS.gold, COLORS.goldText, COLORS.goldHover = accent, Mix(accent, WHITE, 0.25), Mix(accent, WHITE, 0.2)
    COLORS.onGold = isBright and INK or WHITE
    COLORS.card = Mix(style.raised, accent, 0.12)
    COLORS.warn = Mix(style.bg, accent, 0.2)
    COLORS.warnText = Mix(accent, WHITE, 0.6)
end
LoadColors()

-- Takes one of the names above, a hex colour or a table of three numbers.
local function RGB(color)
    local value = COLORS[color] or color
    if type(value) == "table" then return value[1], value[2], value[3] end
    return tonumber(value:sub(1, 2), 16) / 255, tonumber(value:sub(3, 4), 16) / 255, tonumber(value:sub(5, 6), 16) / 255
end
Kit.RGB = RGB

-- Everything that was given a colour, so a new theme can colour it again.
local painted = setmetatable({}, { __mode = "k" })

local function Repaint(object, paint)
    local r, g, b = RGB(paint.color)
    if paint.alpha == "fade" then
        object:SetGradient("HORIZONTAL", CreateColor(r, g, b, 1), CreateColor(r, g, b, 0))
        return
    end
    local alpha = paint.alpha == "window" and opacity or paint.alpha or 1
    if object:GetObjectType() == "FontString" then
        object:SetTextColor(r, g, b, alpha)
    else
        object:SetVertexColor(r, g, b, alpha)
    end
end

-- alpha can be "window", which follows the window opacity, or "fade", which
-- fades out to the right.
local function Tint(object, color, alpha)
    local paint = painted[object] or {}
    painted[object] = paint
    paint.color, paint.alpha = color, alpha
    Repaint(object, paint)
end
Kit.Tint = Tint

function Kit.LoadTheme()
    LoadColors()
    for object, paint in pairs(painted) do Repaint(object, paint) end
end

function Kit.GetTheme(field)
    local value = GetTheme()[field]
    if field == "style" then return Find(Kit.STYLES, value).key end
    if field == "accent" then return Find(Kit.ACCENTS, value).key end
    return field == "opacity" and opacity or value
end

function Kit.SetTheme(field, value)
    OakUI_DB.theme = OakUI_DB.theme or {}
    OakUI_DB.theme[field] = value
    Kit.LoadTheme()
end

-- ------------------------------------------
-- Text and shapes
-- ------------------------------------------
function Kit.Text(parent, size, color, text, width)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(GameFontHighlight:GetFont(), size, "")
    Tint(label, color or "text")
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

-- Flat is a plain area. The other shapes are pictures that stretch in the middle.
function Kit.Shape(parent, layer, shape, color, alpha)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(shape == "Flat" and FLAT or UI_PATH .. shape .. ".tga")
    if shape ~= "Flat" then texture:SetTextureSliceMargins(11, 11, 11, 11) end
    texture:SetAllPoints()
    Tint(texture, color, alpha)
    return texture
end

-- Icons.png holds four icons in each row.
local ICONS = {
    home = 0, install = 1, update = 2, alt = 3, tweaks = 4, theme = 5,
    help = 6, reload = 7, close = 8, chevron = 9, check = 10,
}

function Kit.SetIcon(icon, name, isFlipped)
    local left, top = ICONS[name] % 4 / 4, math.floor(ICONS[name] / 4) / 4
    icon:SetTexCoord(left, left + 0.25, isFlipped and top + 0.25 or top, isFlipped and top or top + 0.25)
end

function Kit.Icon(parent, name, size, color)
    local icon = parent:CreateTexture(nil, "OVERLAY")
    icon:SetTexture(UI_PATH .. "Icons.png", nil, nil, "TRILINEAR")
    Kit.SetIcon(icon, name)
    icon:SetSize(size, size)
    Tint(icon, color or "text")
    return icon
end

function Kit.Rule(parent, point, color)
    local rule = parent:CreateTexture(nil, "ARTWORK")
    rule:SetTexture(FLAT)
    Tint(rule, color or "line")
    rule:SetHeight(1)
    rule:SetPoint(point .. "LEFT")
    rule:SetPoint(point .. "RIGHT")
    return rule
end

-- The night forest behind a title, with an accent line under the title. The
-- picture is eight times as wide as it is high, and is cut off at the edges.
function Kit.Header(parent, height, artHeight, artWidth)
    local art = CreateFrame("Frame", nil, parent)
    art:SetClipsChildren(true)
    art:SetPoint("TOPLEFT", 1, -1)
    art:SetPoint("TOPRIGHT", -1, -1)
    art:SetHeight(artHeight)
    for _, layer in ipairs({ { "HeaderArt", "BACKGROUND", "art" }, { "HeaderGlow", "BORDER", "gold" } }) do
        local texture = art:CreateTexture(nil, layer[2])
        texture:SetTexture(UI_PATH .. layer[1] .. ".png")
        texture:SetPoint("TOPRIGHT")
        texture:SetSize(artWidth, artWidth / 8)
        Tint(texture, layer[3])
    end
    local line = Kit.Shape(art, "ARTWORK", "Flat", "line")
    local accent = Kit.Shape(art, "OVERLAY", "Flat", "gold", "fade")
    for _, texture in ipairs({ line, accent }) do
        texture:ClearAllPoints()
        texture:SetPoint("TOPLEFT", 0, 1 - height)
        texture:SetHeight(1)
    end
    line:SetPoint("TOPRIGHT", 0, 1 - height)
    accent:SetWidth(220)
    return art
end

-- A box with a one pixel edge.
function Kit.Panel(parent, width, height, fill, edge)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetSize(width, height)
    panel.fill = Kit.Shape(panel, "BACKGROUND", "Flat", fill or "panel")
    panel.edge = Kit.Shape(panel, "BORDER", "Line", edge or "edge")
    return panel
end

-- ------------------------------------------
-- Controls
-- ------------------------------------------
function Kit.Button(parent, text, primary, onClick, height)
    local button = CreateFrame("Button", nil, parent)
    button.fill = Kit.Shape(button, "BACKGROUND", "Flat", primary and "gold" or "panel")
    if not primary then button.edge = Kit.Shape(button, "BORDER", "Line", "outline") end
    button.label = Kit.Text(button, height and height > 40 and 17 or 15, primary and "onGold" or "text", text)
    button.label:SetPoint("CENTER")

    function button:SetLabel(value)
        self.label:SetText(value)
        self:SetSize(math.ceil(self.label:GetStringWidth()) + 36, height or 36)
    end
    function button:SetUsable(usable)
        self:SetEnabled(usable)
        self:SetAlpha(usable and 1 or 0.4)
    end
    button:SetScript("OnEnter", function(self) Tint(self.fill, primary and "goldHover" or "hover") end)
    button:SetScript("OnLeave", function(self) Tint(self.fill, primary and "gold" or "panel") end)
    button:SetScript("OnClick", onClick)
    button:SetLabel(text)
    return button
end

-- A choice that is highlighted while it is the picked one.
function Kit.Card(parent, width, height, title, desc, isPicked, onPick)
    local card = CreateFrame("Button", nil, parent)
    card:SetSize(width, height)
    card.fill = Kit.Shape(card, "BACKGROUND", "Flat", "panel")
    card.edge = Kit.Shape(card, "BORDER", "Line", "line")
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
    both = { text = "Also in EllesmereUI", color = "soft", fill = "hover" },
    eui = { text = "EllesmereUI setting", color = "muted", fill = "panel" },
    wow = { text = "WoW setting", color = "muted", fill = "panel" },
}

function Kit.Tag(parent, kind)
    local info = TAGS[kind]
    local tag = CreateFrame("Frame", nil, parent)
    Kit.Shape(tag, "BACKGROUND", "Flat", info.fill)
    local label = Kit.Text(tag, 12, info.color, info.text)
    label:SetPoint("CENTER")
    tag:SetSize(math.ceil(label:GetStringWidth()) + 16, 20)
    return tag
end

-- A square tick box. box.tick is shown while it is ticked.
function Kit.Box(parent)
    local box = CreateFrame("Button", nil, parent)
    box:SetSize(18, 18)
    Kit.Shape(box, "BACKGROUND", "Flat", "off")
    Kit.Shape(box, "BORDER", "Line", "outline")
    box.tick = CreateFrame("Frame", nil, box)
    box.tick:SetAllPoints()
    Kit.Shape(box.tick, "ARTWORK", "Flat", "gold")
    Kit.Icon(box.tick, "check", 14, "onGold"):SetPoint("CENTER")
    return box
end

-- A full-width row with a tick box.
function Kit.Toggle(parent, width, title, desc, get, set, tag)
    local row = CreateFrame("Button", nil, parent)
    row:SetWidth(width)
    Kit.Rule(row, "BOTTOM")
    local box = Kit.Box(row)
    box:SetPoint("LEFT", 4, 0)
    box:EnableMouse(false)

    row.title = Kit.Text(row, 15, "text", title)
    row.title:SetPoint("TOPLEFT", 36, -10)
    if tag then
        row.tag = Kit.Tag(row, tag)
        row.tag:SetPoint("LEFT", row.title, "RIGHT", 10, 0)
    end
    row.desc = Kit.Text(row, 13, "soft", desc, width - 44)
    row.desc:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -5)
    row:SetHeight(math.max(54, 27 + row.title:GetStringHeight() + row.desc:GetStringHeight()))

    function row:Refresh()
        box.tick:SetShown(get() and true or false)
    end
    row:SetScript("OnEnter", function(self) Tint(self.title, "goldText") end)
    row:SetScript("OnLeave", function(self) Tint(self.title, "text") end)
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
    slider:SetThumbTexture(FLAT)
    local thumb = slider:GetThumbTexture()
    thumb:SetSize(9, 16)
    Tint(thumb, "gold")
    for _, color in ipairs({ "outline", "gold" }) do
        local track = Kit.Shape(slider, color == "gold" and "BORDER" or "BACKGROUND", "Flat", color)
        track:ClearAllPoints()
        track:SetHeight(3)
        track:SetPoint("LEFT")
        if color == "gold" then track:SetPoint("RIGHT", thumb, "CENTER") else track:SetPoint("RIGHT") end
    end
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
    box:SetSize(width, 34)
    Kit.Shape(box, "BACKGROUND", "Flat", "off")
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

-- A message box with an accent bar. Hidden while it has no text.
function Kit.Notice(parent, width)
    local notice = CreateFrame("Frame", nil, parent)
    notice:SetWidth(width)
    Kit.Shape(notice, "BACKGROUND", "Flat", "warn")
    local bar = Kit.Shape(notice, "ARTWORK", "Flat", "gold")
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("BOTTOMLEFT")
    bar:SetWidth(2)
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
    bar:SetThumbTexture(FLAT)
    local thumb = bar:GetThumbTexture()
    thumb:SetSize(4, 60)
    Tint(thumb, "gold", 0.55)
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
        bar:SetTexture(FLAT)
        Tint(bar, line[2], 0.9)
        bar:SetSize((width - 16) * line[1], 4)
        bar:SetPoint("BOTTOMLEFT", 8, bottom + (#lines - index) * 9)
    end
end

local TALK = { { 0.7, "7fa8d8" }, { 0.5, "79c27e" }, { 0.85, "7fa8d8" }, { 0.6, "c6cdbd" } }
local LOOT = { { 0.6, "e8bd55" }, { 0.8, "79c27e" }, { 0.45, "e8bd55" } }
local MIXED = { { 0.7, "7fa8d8" }, { 0.6, "e8bd55" }, { 0.5, "79c27e" }, { 0.8, "e8bd55" } }

local function DrawChatExample(parent, mode)
    local screen = Kit.Panel(parent, 196, 160, "scene", "edge")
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

-- The title and the line under it, in the window's header.
function Kit.PageTitle(page, title, detail)
    page.title, page.detail = title, detail
    if Kit.ShowTitle then Kit.ShowTitle(page) end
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
        copyBox.input:SetPoint("BOTTOMLEFT", 24, 74)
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
