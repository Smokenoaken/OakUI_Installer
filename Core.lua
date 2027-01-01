local addonName, addonTable = ...
local P = addonTable.Profiles 

local Kit = addonTable.Kit

local function GetCharacterInstallKey()
    local name = UnitName("player") or "Unknown"
    local realm = GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName() or "Unknown"
    return name .. "-" .. realm
end

local function IsCurrentOakInstallIncomplete()
    if not OakUI_DB or not OakUI_DB.install or not OakUI_DB.install.characters then return true end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()]
    return not state or state.completed ~= true
end

local ELLESMERE_OAKUI_MODULES = {
    "EllesmereUIActionBars",
    "EllesmereUIAuraBuffReminders",
    "EllesmereUIBags",
    "EllesmereUIBlizzardSkin",
    "EllesmereUIChat",
    "EllesmereUICooldownManager",
    "EllesmereUIDataBars",
    "EllesmereUIDamageMeters",
    "EllesmereUIFriends",
    "EllesmereUIMinimap",
    "EllesmereUIMythicTimer",
    "EllesmereUINameplates",
    "EllesmereUIQoL",
    "EllesmereUIQuestTracker",
    "EllesmereUIRaidFrames",
    "EllesmereUIResourceBars",
    "EllesmereUIUnitFrames",
}

local function IsAddonInstalled(folder)
    if not C_AddOns or not C_AddOns.GetAddOnInfo then return false end
    local name, _, _, _, reason = C_AddOns.GetAddOnInfo(folder)
    return name ~= nil and reason ~= "MISSING"
end

local function SetAddonEnabledForOakUI(folder, enabled)
    if not C_AddOns or not IsAddonInstalled(folder) then return end
    if enabled then
        if C_AddOns.EnableAddOn then
            pcall(C_AddOns.EnableAddOn, folder)
        end
    else
        if C_AddOns.DisableAddOn then
            local ok = pcall(C_AddOns.DisableAddOn, folder, UnitName("player"))
            if not ok then
                pcall(C_AddOns.DisableAddOn, folder)
            end
        end
    end
end

local function HideEllesmereFirstInstallPopup()
    if _G.EUIFirstInstallPopup and _G.EUIFirstInstallPopup.Hide then
        _G.EUIFirstInstallPopup:Hide()
    end
    if _G.EUIFirstInstallDimmer and _G.EUIFirstInstallDimmer.Hide then
        _G.EUIFirstInstallDimmer:Hide()
    end
end

local function HideEllesmereIncompatibleAddonPopup()
    local popup = _G.EUIConfirmPopup
    local title = popup and popup._title and popup._title.GetText and popup._title:GetText()
    if title ~= "Incompatible Addon Detected" then return end

    if popup._dimmer and popup._dimmer.Hide then
        popup._dimmer:Hide()
    end
    if popup.Hide then
        popup:Hide()
    end
end

local function ClaimEllesmereFirstInstallForOakUI()
    if addonTable.IsForever then return end
    if P.BASE_UI_PROVIDER ~= "Ellesmere" or not IsAddonInstalled("EllesmereUI") then return end

    local wasFresh = type(_G.EllesmereUIDB) ~= "table" or _G.EllesmereUIDB.firstInstallPopupShown ~= true
    _G.EllesmereUIDB = _G.EllesmereUIDB or {}
    _G.EllesmereUIDB.firstInstallPopupShown = true
    _G.EllesmereUIDB.bagsUserChosen = true

    if wasFresh or IsCurrentOakInstallIncomplete() then
        _G._EUI_ConflictCheckRan = true
        HideEllesmereIncompatibleAddonPopup()
    end

    if wasFresh then
        for _, folder in ipairs(ELLESMERE_OAKUI_MODULES) do
            SetAddonEnabledForOakUI(folder, true)
        end
    end

    HideEllesmereFirstInstallPopup()
end

local DB_Frame = CreateFrame("Frame")
DB_Frame:RegisterEvent("ADDON_LOADED")
DB_Frame:RegisterEvent("PLAYER_LOGIN")
DB_Frame:RegisterEvent("PLAYER_LOGOUT")
DB_Frame:SetScript("OnEvent", function(self, event, addon)
    if event == "ADDON_LOADED" and addon == addonName then
        if not OakUI_DB then OakUI_DB = {} end
        if not OakUI_DB.install then OakUI_DB.install = { characters = {} } end
        if not OakUI_DB.install.characters then OakUI_DB.install.characters = {} end
        if not OakUI_DB.minimap then OakUI_DB.minimap = { hide = false, angle = -45 } end
        if OakUI_DB.minimap.hide == nil then OakUI_DB.minimap.hide = false end
        if not OakUI_DB.minimap.angle then OakUI_DB.minimap.angle = -45 end
        if not OakUI_DB.chatFilters then
            OakUI_DB.chatFilters = {
                achievements = true, auctions = true, channels = true, experience = true,
                loot = true, names = true, quests = true, collections = true,
                reputation = true, spells = true, status = true, tradeskills = true, money = true,
            }
        end
        if addonTable.RegisterOakMedia then
            addonTable.RegisterOakMedia()
        elseif addonTable.RegisterOakFonts then
            addonTable.RegisterOakFonts()
        end
        Kit.LoadTheme()
        ClaimEllesmereFirstInstallForOakUI()
        self:UnregisterEvent("ADDON_LOADED")
    end
end)

-- ==========================================
-- MINIMAP BUTTON
-- ==========================================
local MinimapButton
local function EnsureMinimapDB()
    if not OakUI_DB then OakUI_DB = {} end
    if not OakUI_DB.minimap then OakUI_DB.minimap = { hide = false, angle = -45 } end
    if OakUI_DB.minimap.hide == nil then OakUI_DB.minimap.hide = false end
    if not OakUI_DB.minimap.angle then OakUI_DB.minimap.angle = -45 end
    return OakUI_DB.minimap
end

local function UpdateMinimapButtonPosition()
    if not MinimapButton or not Minimap then return end
    local db = EnsureMinimapDB()
    local angle = math.rad(db.angle or -45)
    local radius = 80
    MinimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function UpdateMinimapButtonVisibility()
    if not MinimapButton then return end
    local db = EnsureMinimapDB()
    if db.hide then MinimapButton:Hide() else MinimapButton:Show() end
end

function addonTable.IsMinimapButtonHidden()
    return EnsureMinimapDB().hide == true
end

function addonTable.SetMinimapButtonHidden(hidden)
    local db = EnsureMinimapDB()
    db.hide = hidden and true or false
    UpdateMinimapButtonVisibility()
end

-- WoW shrinks a large picture roughly, so each one is saved near the size it is
-- shown at, with a larger copy for screens taller than 1440.
local function GetLogo(name, largeName)
    local _, height = GetPhysicalScreenSize()
    return "Interface\\AddOns\\OakUI_Installer\\Media\\" .. (height > 1440 and largeName or name)
end

local function CreateOakMinimapButton()
    if MinimapButton or not Minimap then return end
    EnsureMinimapDB()

    MinimapButton = CreateFrame("Button", "OakUI_MinimapButton", Minimap)
    MinimapButton:SetSize(32, 32)
    MinimapButton:SetFrameStrata("MEDIUM")
    MinimapButton:RegisterForClicks("LeftButtonUp")
    MinimapButton:RegisterForDrag("LeftButton")
    MinimapButton:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local overlay = MinimapButton:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(52, 52)
    overlay:SetPoint("TOPLEFT")
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local icon = MinimapButton:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(22, 22)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexture(GetLogo("Logo.png", "LogoSmall64.png"))
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)

    MinimapButton:SetScript("OnClick", function()
        if addonTable.OpenInstaller then addonTable.OpenInstaller("home") end
    end)
    MinimapButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(addonTable.cWrap .. "OakUI|r")
        GameTooltip:AddLine("Click to open OakUI.", 1, 1, 1)
        GameTooltip:AddLine("Drag to move.", 0.75, 0.75, 0.75)
        GameTooltip:Show()
    end)
    MinimapButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    MinimapButton:SetScript("OnDragStart", function(self)
        self.dragging = true
        self:SetScript("OnUpdate", function()
            local scale = Minimap:GetEffectiveScale()
            local cx, cy = Minimap:GetCenter()
            local x, y = GetCursorPosition()
            x, y = x / scale, y / scale
            local radians = math.atan2 and math.atan2(y - cy, x - cx) or math.atan(y - cy, x - cx)
            EnsureMinimapDB().angle = math.deg(radians)
            UpdateMinimapButtonPosition()
        end)
    end)
    MinimapButton:SetScript("OnDragStop", function(self)
        self.dragging = false
        self:SetScript("OnUpdate", nil)
    end)

    UpdateMinimapButtonPosition()
    UpdateMinimapButtonVisibility()
end

-- ==========================================
-- WINDOW
-- ==========================================
local WINDOW_WIDTH, WINDOW_HEIGHT, RAIL_WIDTH = 888, 680, 84
local HEADER_HEIGHT, RAIL_BUTTON_HEIGHT = 72, 60

local NAV = {
    { key = "home", label = "Home" },
    { key = "install", label = "Install" },
    { key = "update", label = "Update" },
    { key = "alt", label = "Alts" },
    { key = "tweaks", label = "Tweaks" },
    { key = "theme", label = "Theme", isBottom = true },
    { key = "help", label = "Help", isBottom = true },
    { key = "reload", label = "Reload", isBottom = true, onClick = function() addonTable.ShowReloadPrompt() end },
}

local UI
local navButtons, builtPages = {}, {}
local currentPage

-- The window keeps one size on screen whatever the UI scale is, and always fits.
local function FitWindow()
    local width, height = UIParent:GetSize()
    local scale = math.max(1, math.min(2, height / 1200))
    UI:SetScale(math.min(scale, width / (WINDOW_WIDTH + 20), height / (WINDOW_HEIGHT + 20)))
end

local function CreateNavButton(rail, entry)
    local button = CreateFrame("Button", nil, rail)
    button:SetSize(RAIL_WIDTH - 2, RAIL_BUTTON_HEIGHT)
    button.fill = Kit.Shape(button, "BACKGROUND", "Flat", "text", 0.06)
    button.bar = Kit.Shape(button, "ARTWORK", "Flat", "gold")
    button.bar:ClearAllPoints()
    button.bar:SetPoint("TOPLEFT")
    button.bar:SetPoint("BOTTOMLEFT")
    button.bar:SetWidth(2)
    button.icon = Kit.Icon(button, entry.key, 26)
    button.icon:SetPoint("TOP", 0, -9)
    button.label = Kit.Text(button, 13, "muted", entry.label)
    button.label:SetPoint("TOP", button.icon, "BOTTOM", 0, -3)

    function button:SetPicked(picked, hovered)
        self.picked = picked
        self.fill:SetShown(picked or hovered or false)
        self.bar:SetShown(picked or false)
        Kit.Tint(self.icon, picked and "gold" or hovered and "text" or "muted")
        Kit.Tint(self.label, (picked or hovered) and "text" or "muted")
    end
    button:SetScript("OnEnter", function(self) self:SetPicked(self.picked, true) end)
    button:SetScript("OnLeave", function(self) self:SetPicked(self.picked) end)
    button:SetScript("OnClick", entry.onClick or function() addonTable.ShowPage(entry.key) end)
    button:SetPicked(false)
    return button
end

local function CreateRail()
    local rail = CreateFrame("Frame", nil, UI)
    rail:SetPoint("TOPLEFT", 1, -1)
    rail:SetPoint("BOTTOMLEFT", 1, 1)
    rail:SetWidth(RAIL_WIDTH)
    Kit.Shape(rail, "BACKGROUND", "Flat", "000000", 0.28)
    local divider = Kit.Shape(rail, "ARTWORK", "Flat", "line")
    divider:ClearAllPoints()
    divider:SetWidth(1)
    divider:SetPoint("TOPRIGHT")
    divider:SetPoint("BOTTOMRIGHT")

    local logo = rail:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(GetLogo("Logo.tga", "Logo256.tga"))
    logo:SetSize(60, 60)
    logo:SetPoint("TOP", 0, -7)
    local top, bottom = HEADER_HEIGHT + 4, 4
    for _, entry in ipairs(NAV) do
        local button = CreateNavButton(rail, entry)
        if not entry.isBottom then
            button:SetPoint("TOP", 0, -top)
            top = top + RAIL_BUTTON_HEIGHT
        end
        navButtons[entry.key] = button
    end
    for index = #NAV, 1, -1 do
        if NAV[index].isBottom then
            navButtons[NAV[index].key]:SetPoint("BOTTOM", 0, bottom)
            bottom = bottom + RAIL_BUTTON_HEIGHT
        end
    end
end

local function CreateHeader()
    local header = CreateFrame("Frame", nil, UI)
    header:SetPoint("TOPLEFT", RAIL_WIDTH, 0)
    header:SetPoint("TOPRIGHT")
    header:SetHeight(HEADER_HEIGHT)
    Kit.Header(header, HEADER_HEIGHT, 101, 804)
    -- Above the picture and the page.
    local text = CreateFrame("Frame", nil, header)
    text:SetAllPoints()
    text:SetFrameLevel(UI:GetFrameLevel() + 60)
    local title = Kit.Heading(text, 26, "")
    local detail = Kit.Text(text, 14, "soft", "")
    title:SetPoint("TOPLEFT", 44, -14)
    detail:SetPoint("TOPLEFT", 44, -45)

    local close = CreateFrame("Button", nil, text)
    close:SetSize(32, 32)
    close:SetPoint("TOPRIGHT", -10, -10)
    local cross = Kit.Icon(close, "close", 20, "soft")
    cross:SetPoint("CENTER")
    close:SetScript("OnEnter", function() Kit.Tint(cross, "gold") end)
    close:SetScript("OnLeave", function() Kit.Tint(cross, "soft") end)
    close:SetScript("OnClick", function() UI:Hide() end)

    function Kit.ShowTitle(page)
        if page ~= currentPage then return end
        title:SetText(page.title or "")
        detail:SetText(page.detail or "")
    end
end

local function CreateWindow()
    if UI then return end
    UI = CreateFrame("Frame", "OakUIProfileManager", UIParent)
    UI:Hide()
    UI:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
    UI:SetPoint("CENTER")
    UI:SetFrameStrata("FULLSCREEN_DIALOG")
    UI:SetFrameLevel(900)
    UI:SetToplevel(true)
    UI:SetClampedToScreen(true)
    UI:SetMovable(true)
    UI:EnableMouse(true)
    UI:RegisterForDrag("LeftButton")
    UI:SetScript("OnDragStart", UI.StartMoving)
    UI:SetScript("OnDragStop", UI.StopMovingOrSizing)
    UI:SetScript("OnHide", UI.StopMovingOrSizing)
    table.insert(UISpecialFrames, "OakUIProfileManager")
    Kit.Shape(UI, "BACKGROUND", "Flat", "window", "window")
    CreateRail()
    CreateHeader()

    -- Above the page, so the page never covers the window edge.
    local edge = CreateFrame("Frame", nil, UI)
    edge:SetAllPoints()
    edge:SetFrameLevel(UI:GetFrameLevel() + 60)
    Kit.Shape(edge, "BORDER", "Line", "edge")
end

-- Opens a page inside the window. Anything after the key goes to its Refresh.
function addonTable.ShowPage(key, ...)
    local info = Kit.pages[key]
    if not info or not UI then return end
    local page = builtPages[key]
    if not page then
        page = CreateFrame("Frame", nil, UI)
        page:SetPoint("TOPLEFT", RAIL_WIDTH, 0)
        page:SetPoint("BOTTOMRIGHT")
        page:SetFrameLevel(UI:GetFrameLevel() + 4)
        page:Hide()
        info.build(page)
        builtPages[key] = page
    end
    if currentPage and currentPage ~= page then currentPage:Hide() end
    currentPage = page
    page:Show()
    for navKey, button in pairs(navButtons) do button:SetPicked(navKey == info.navKey) end
    if page.Refresh then page:Refresh(...) end
    Kit.ShowTitle(page)
end

-- Keeps the open page in step with settings changed elsewhere.
function addonTable.RefreshVisibilityCheckboxes()
    if UI and UI:IsShown() and currentPage and currentPage.RefreshValues then currentPage:RefreshValues() end
end

local function BringInstallerToFront()
    ClaimEllesmereFirstInstallForOakUI()
    HideEllesmereFirstInstallPopup()
    HideEllesmereIncompatibleAddonPopup()
    if UI:IsShown() then
        UI:SetFrameStrata("FULLSCREEN_DIALOG")
        UI:Raise()
    end
end

function addonTable.OpenInstaller(key)
    CreateWindow()
    FitWindow()
    UI:Show()
    addonTable.ShowPage(Kit.pages[key] and key or "home")
    BringInstallerToFront()
    -- EllesmereUI can open its own first-run windows a moment later.
    C_Timer.After(0.6, BringInstallerToFront)
    C_Timer.After(1.5, BringInstallerToFront)
end

function addonTable.CloseInstaller()
    if UI then UI:Hide() end
end

function addonTable.MarkInstallerSeen()
    if not OakUI_DB then OakUI_DB = {} end
    if not OakUI_DB.install then OakUI_DB.install = { characters = {} } end
    if not OakUI_DB.install.characters then OakUI_DB.install.characters = {} end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()] or {}
    state.seen = true
    state.seenVersion = P.VERSION or "Unknown"
    state.seenTime = time and time() or 0
    OakUI_DB.install.characters[GetCharacterInstallKey()] = state
end

function addonTable.MarkInstallerComplete()
    if not OakUI_DB then OakUI_DB = {} end
    if not OakUI_DB.install then OakUI_DB.install = { characters = {} } end
    if not OakUI_DB.install.characters then OakUI_DB.install.characters = {} end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()] or {}
    state.seen = true
    state.seenVersion = P.VERSION or "Unknown"
    state.seenTime = state.seenTime or (time and time() or 0)
    state.completed = true
    state.version = P.VERSION or "Unknown"
    state.time = time and time() or 0
    OakUI_DB.install.characters[GetCharacterInstallKey()] = state
    if addonTable.CaptureCurrentOakProfileSnapshot then
        addonTable.CaptureCurrentOakProfileSnapshot()
    end
end

function addonTable.MarkEditModeActivationAfterReload(layoutName)
    if not OakUI_DB then OakUI_DB = {} end
    if not OakUI_DB.install then OakUI_DB.install = { characters = {} } end
    if not OakUI_DB.install.characters then OakUI_DB.install.characters = {} end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()] or {}
    state.pendingOakEditModeActivation = true
    state.pendingEditModeLayoutName = layoutName or "OakUI"
    state.pendingOakEditModeActivationTime = time and time() or 0
    OakUI_DB.install.characters[GetCharacterInstallKey()] = state
end

function addonTable.MarkOakEditModeActivationAfterReload()
    addonTable.MarkEditModeActivationAfterReload("OakUI")
end

local INSTALLER_VISIBILITY_KEYS = {
    "unitFrames",
    "showPlayerInGroup",
    "actionBars",
    "chat",
    "cdm",
}

function addonTable.MarkInstallerVisibilityAfterReload(options)
    if type(options) ~= "table" then return end
    if not OakUI_DB then OakUI_DB = {} end
    if not OakUI_DB.install then OakUI_DB.install = { characters = {} } end
    if not OakUI_DB.install.characters then OakUI_DB.install.characters = {} end

    local pending = {}
    for _, key in ipairs(INSTALLER_VISIBILITY_KEYS) do
        if options[key] ~= nil then
            pending[key] = options[key] == true
        end
    end

    local state = OakUI_DB.install.characters[GetCharacterInstallKey()] or {}
    state.pendingInstallerVisibility = pending
    state.pendingInstallerVisibilityTime = time and time() or 0
    OakUI_DB.install.characters[GetCharacterInstallKey()] = state
end

local function ConsumeInstallerVisibilityAfterReload()
    if not OakUI_DB or not OakUI_DB.install or not OakUI_DB.install.characters then return end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()]
    if not state or type(state.pendingInstallerVisibility) ~= "table" then return end

    local attempts = 0
    local delays = { 0, 0.5, 1, 1.5 }
    local function TryApply()
        local currentState = OakUI_DB
            and OakUI_DB.install
            and OakUI_DB.install.characters
            and OakUI_DB.install.characters[GetCharacterInstallKey()]
        local options = currentState and currentState.pendingInstallerVisibility
        if type(options) ~= "table" then return end

        attempts = attempts + 1
        if addonTable.ApplyOakInstallerVisibilityTweaks then
            pcall(addonTable.ApplyOakInstallerVisibilityTweaks, options)
        end

        if attempts < #delays and C_Timer and C_Timer.After then
            C_Timer.After(delays[attempts + 1], TryApply)
            return
        end

        currentState.pendingInstallerVisibility = nil
        currentState.pendingInstallerVisibilityTime = nil
        OakUI_DB.install.characters[GetCharacterInstallKey()] = currentState
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(delays[1], TryApply)
    else
        TryApply()
    end
end

local function ConsumeOakEditModeActivationAfterReload()
    if not OakUI_DB or not OakUI_DB.install or not OakUI_DB.install.characters then return end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()]
    if not state or state.pendingOakEditModeActivation ~= true then return end

    local attempts = 0
    local layoutName = state.pendingEditModeLayoutName or "OakUI"
    local function TryActivate()
        attempts = attempts + 1
        local ok, active = false, false
        if addonTable.ActivateEditModeLayout then
            ok, active = pcall(addonTable.ActivateEditModeLayout, layoutName)
        elseif layoutName == "OakUI" and addonTable.EnsureOakEditModeActive then
            ok, active = pcall(addonTable.EnsureOakEditModeActive)
        end

        if ok and active == true then
            state.pendingOakEditModeActivation = nil
            state.pendingEditModeLayoutName = nil
            state.pendingOakEditModeActivationTime = nil
            OakUI_DB.install.characters[GetCharacterInstallKey()] = state
            return
        end

        -- Edit Mode can finish rebuilding its account layouts after PLAYER_LOGIN,
        -- and another addon may restore its previous layout shortly afterward.
        -- Retry only for this one pending install operation, then leave the flag
        -- for the next login if Blizzard never exposes the layout in time.
        if attempts < 8 and C_Timer and C_Timer.After then
            C_Timer.After(1, TryActivate)
        end
    end

    TryActivate()
end

function addonTable.MarkEllesmereCDMRepopulateAfterReload()
    if not OakUI_DB then OakUI_DB = {} end
    if not OakUI_DB.install then OakUI_DB.install = { characters = {} } end
    if not OakUI_DB.install.characters then OakUI_DB.install.characters = {} end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()] or {}
    state.pendingEllesmereCDMRepopulate = true
    state.pendingEllesmereCDMRepopulateTime = time and time() or 0
    OakUI_DB.install.characters[GetCharacterInstallKey()] = state
end

function addonTable.MarkOakChatGeometryAfterReload()
    if not OakUI_DB then OakUI_DB = {} end
    if not OakUI_DB.install then OakUI_DB.install = { characters = {} } end
    if not OakUI_DB.install.characters then OakUI_DB.install.characters = {} end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()] or {}
    state.pendingChatGeometry = true
    state.pendingChatGeometryTime = time and time() or 0
    OakUI_DB.install.characters[GetCharacterInstallKey()] = state
end

-- The tour runs once per account, after the first install is reloaded.
function addonTable.MarkTourAfterReload()
    if OakUI_DB.tourSeen ~= true then addonTable.GetOakCharacterState(true).pendingTour = true end
end

local function ConsumeEllesmereCDMRepopulateAfterReload()
    if not OakUI_DB or not OakUI_DB.install or not OakUI_DB.install.characters then return end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()]
    if not state or state.pendingEllesmereCDMRepopulate ~= true then return end

    local attempts = 0
    local function TryRepopulate()
        attempts = attempts + 1
        local done = false
        if addonTable.RepopulateActiveEllesmereCDMFromBlizzard then
            local ok, result = pcall(addonTable.RepopulateActiveEllesmereCDMFromBlizzard, true)
            done = ok and result == true
        end

        if done or attempts >= 8 then
            state.pendingEllesmereCDMRepopulate = nil
            state.pendingEllesmereCDMRepopulateTime = nil
            OakUI_DB.install.characters[GetCharacterInstallKey()] = state
            return
        end

        if C_Timer and C_Timer.After then
            C_Timer.After(2, TryRepopulate)
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(2, TryRepopulate)
    else
        TryRepopulate()
    end
end

local pendingChatGeometryFrame

local OAK_CHAT_GEOMETRY_SETTLE_DELAY = 0.25
local OAK_CHAT_GEOMETRY_FALLBACK_DELAY = 2
local OAK_CHAT_GEOMETRY_RETRY_DELAY = 1
local OAK_CHAT_GEOMETRY_MAX_ATTEMPTS = 5

local function ConsumeOakChatGeometryAfterReload()
    if not OakUI_DB or not OakUI_DB.install or not OakUI_DB.install.characters then return end
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()]
    if not state or state.pendingChatGeometry ~= true then return end
    if pendingChatGeometryFrame then return end

    pendingChatGeometryFrame = CreateFrame("Frame")
    pendingChatGeometryFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    pendingChatGeometryFrame:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")

    local enteredWorld = false
    local editModeLayoutsUpdated = false
    local queueGeneration = 0
    local attempts = 0

    local function StopWaiting(self)
        self:UnregisterAllEvents()
        if pendingChatGeometryFrame == self then
            pendingChatGeometryFrame = nil
        end
    end

    local QueueGeometry
    local function ApplyGeometry(self)
        local currentState = OakUI_DB
            and OakUI_DB.install
            and OakUI_DB.install.characters
            and OakUI_DB.install.characters[GetCharacterInstallKey()]
        if not currentState or currentState.pendingChatGeometry ~= true then
            StopWaiting(self)
            return
        end

        attempts = attempts + 1
        local done = false
        local metersDone = true
        if addonTable.ApplyOakDamageMeterPlacementAfterReload then
            local ok, result = pcall(addonTable.ApplyOakDamageMeterPlacementAfterReload)
            metersDone = ok and result == true
        end
        if addonTable.ApplyOakChatWindowGeometry then
            local ok, result = pcall(addonTable.ApplyOakChatWindowGeometry, true)
            done = ok and result == true
        end

        if not done or not metersDone then
            if attempts < OAK_CHAT_GEOMETRY_MAX_ATTEMPTS then
                QueueGeometry(self, OAK_CHAT_GEOMETRY_RETRY_DELAY)
            else
                -- Leave the pending flag intact so the next login can try again.
                StopWaiting(self)
            end
            return
        end

        currentState.pendingChatGeometry = nil
        currentState.pendingChatGeometryTime = nil
        OakUI_DB.install.characters[GetCharacterInstallKey()] = currentState
        StopWaiting(self)
        if addonTable.GetOakChatMode() ~= "default" then
            print("|cff17ee15[OakUI]|r Chat windows are in place.")
        end
    end

    QueueGeometry = function(self, delay)
        queueGeneration = queueGeneration + 1
        local generation = queueGeneration
        local function Run()
            if pendingChatGeometryFrame ~= self or generation ~= queueGeneration then
                return
            end
            ApplyGeometry(self)
        end

        if C_Timer and C_Timer.After then
            C_Timer.After(delay or 0, Run)
        else
            Run()
        end
    end

    pendingChatGeometryFrame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_ENTERING_WORLD" then
            enteredWorld = true
            QueueGeometry(
                self,
                editModeLayoutsUpdated and OAK_CHAT_GEOMETRY_SETTLE_DELAY or OAK_CHAT_GEOMETRY_FALLBACK_DELAY
            )
            return
        end

        if event == "EDIT_MODE_LAYOUTS_UPDATED" then
            editModeLayoutsUpdated = true
            if enteredWorld then
                -- Blizzard dispatches this event from inside its layout pass.
                QueueGeometry(self, OAK_CHAT_GEOMETRY_SETTLE_DELAY)
            end
        end
    end)
end

DB_Frame:HookScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGOUT" then
        if addonTable.CaptureCurrentOakProfileSnapshot then
            addonTable.CaptureCurrentOakProfileSnapshot()
        end
        return
    end
    if event ~= "PLAYER_LOGIN" then return end
    if not OakUI_DB or not OakUI_DB.install or not OakUI_DB.install.characters then return end

    CreateOakMinimapButton()
    ClaimEllesmereFirstInstallForOakUI()
    ConsumeInstallerVisibilityAfterReload()
    if addonTable.RecoverMalformedOakEditMode and addonTable.RecoverMalformedOakEditMode() then
        local state = OakUI_DB.install.characters[GetCharacterInstallKey()]
        if state and (state.pendingEditModeLayoutName or "OakUI") == "OakUI" then
            state.pendingOakEditModeActivation = nil
            state.pendingEditModeLayoutName = nil
            state.pendingOakEditModeActivationTime = nil
        end
    end
    ConsumeOakEditModeActivationAfterReload()
    ConsumeOakChatGeometryAfterReload()
    addonTable.CaptureOakImportBaseline()
    local state = OakUI_DB.install.characters[GetCharacterInstallKey()]
    if state and state.pendingTour == true then
        -- The tour offers the cooldown bars itself, so the prompt waits for it.
        C_Timer.After(4, function() addonTable.StartTour(ConsumeEllesmereCDMRepopulateAfterReload) end)
    else
        ConsumeEllesmereCDMRepopulateAfterReload()
    end
    if state and state.completed == true and addonTable.CaptureCurrentOakProfileSnapshot and C_Timer and C_Timer.After then
        C_Timer.After(3, addonTable.CaptureCurrentOakProfileSnapshot)
    end
    if not state or state.seen ~= true then
        C_Timer.After(1, function()
            if addonTable.OpenInstaller then
                addonTable.OpenInstaller("home")
                addonTable.MarkInstallerSeen()
            end
        end)
    end

    self:UnregisterEvent("PLAYER_LOGIN")
end)

SLASH_OAKINSTALL1 = "/oakui"; SLASH_OAKINSTALL2 = "/oak"
SlashCmdList["OAKINSTALL"] = function() if UI and UI:IsShown() then UI:Hide() else addonTable.OpenInstaller("home") end end

SLASH_OAKCDMREPOPULATE1 = "/oakcdm"
SlashCmdList["OAKCDMREPOPULATE"] = function()
    if addonTable.RepopulateActiveEllesmereCDMFromBlizzard then
        addonTable.RepopulateActiveEllesmereCDMFromBlizzard(false)
    end
end
