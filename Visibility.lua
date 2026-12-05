local addonName, addonTable = ...

local _, playerClass = UnitClass("player")
local classColor = C_ClassColor.GetClassColor(playerClass)
local r, g, b = classColor.r, classColor.g, classColor.b
local cWrap = "|c" .. classColor:GenerateHexColor()

local function MakeVisibilityCheckbox(parent, text, updateFunc, getStateFunc, afterUpdateFunc)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(20, 20)
    local border = btn:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetColorTexture(0.3, 0.32, 0.38, 1)
    local inner = btn:CreateTexture(nil, "ARTWORK")
    inner:SetPoint("TOPLEFT", 2, -2)
    inner:SetPoint("BOTTOMRIGHT", -2, 2)
    local label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    label:SetPoint("LEFT", btn, "RIGHT", 10, 0)
    label:SetJustifyH("LEFT")
    label:SetText(text)

    btn.UpdateState = function(self)
        if getStateFunc() then
            inner:SetColorTexture(r, g, b, 1)
        else
            inner:SetColorTexture(0.137, 0.141, 0.172, 1)
        end
    end

    btn:SetScript("OnClick", function(self)
        local newState = not getStateFunc()
        updateFunc(newState)
        if afterUpdateFunc then afterUpdateFunc(newState) end
        self:UpdateState()
        if parent.UpdateVisibilityCheckboxes then
            parent:UpdateVisibilityCheckboxes()
        end

    end)

    return btn, label
end

local function EnsureVisibilityDB()
    if not OakUI_DB then OakUI_DB = {} end
    if not OakUI_DB.visibility then OakUI_DB.visibility = {} end
    return OakUI_DB.visibility
end

local WMARKER_DEFAULT_FADED_ALPHA = 0.10
local WMARKER_FADE_DURATION = 0.2
local ApplyWMarkerMouseoverFade
local WMarkerFadeWatcher
local wMarkerFadeHooked = setmetatable({}, { __mode = "k" })

local function GetWMarkerProfile()
    local wMarkerAce = _G.wMarkerAce
    local db = wMarkerAce and wMarkerAce.db
    local profile = db and db.profile
    return wMarkerAce, profile
end

local function IsWMarkerAvailable()
    if addonTable.IsForever then return false end
    if _G.wMarkerAce then return true end
    return C_AddOns and C_AddOns.IsAddOnLoaded
        and C_AddOns.IsAddOnLoaded("wMarker") == true
end

local function GetWMarkerMouseoverFadeEnabled()
    local db = EnsureVisibilityDB()
    if db.wmarkerMouseoverFade == nil then
        local _, profile = GetWMarkerProfile()
        db.wmarkerMouseoverFade = not (type(profile) == "table"
            and profile.oakuiMouseoverFade == false)
    end
    return db.wmarkerMouseoverFade == true
end

local function GetWMarkerFadedAlpha()
    local db = EnsureVisibilityDB()
    local alpha = tonumber(db.wmarkerFadedAlpha)
    if alpha == nil then
        local _, profile = GetWMarkerProfile()
        alpha = tonumber(type(profile) == "table"
            and profile.oakuiMouseoverFadeAlpha)
            or WMARKER_DEFAULT_FADED_ALPHA
        db.wmarkerFadedAlpha = alpha
    end
    return math.max(0, math.min(1, alpha))
end

local function SetWMarkerFadedAlpha(value)
    local alpha = tonumber(value) or WMARKER_DEFAULT_FADED_ALPHA
    alpha = math.max(0, math.min(1, alpha))
    EnsureVisibilityDB().wmarkerFadedAlpha = alpha
    ApplyWMarkerMouseoverFade()
end

local function SetWMarkerFrameAlpha(frame, alpha)
    if not (frame and frame.SetAlpha and frame.GetAlpha) then return end
    alpha = math.max(0, math.min(1, tonumber(alpha) or 1))
    if frame._oakWMarkerFadeTarget == alpha then return end
    local currentAlpha = frame:GetAlpha() or 1

    frame._oakWMarkerFadeTarget = alpha
    frame._oakWMarkerFadeStart = currentAlpha
    frame._oakWMarkerFadeElapsed = 0
    frame._oakWMarkerFadeDuration = WMARKER_FADE_DURATION
    if math.abs(alpha - currentAlpha) < 0.001 then
        frame:SetAlpha(alpha)
        frame._oakWMarkerFadeStart = nil
        frame._oakWMarkerFadeElapsed = nil
        frame._oakWMarkerFadeDuration = nil
    elseif WMarkerFadeWatcher then
        WMarkerFadeWatcher:Show()
    end
end

local function HookWMarkerMouseoverFrame(frame)
    if not (frame and frame.HookScript) or wMarkerFadeHooked[frame] then return end
    wMarkerFadeHooked[frame] = true
    local function Refresh()
        if ApplyWMarkerMouseoverFade then ApplyWMarkerMouseoverFade() end
    end
    frame:HookScript("OnEnter", Refresh)
    frame:HookScript("OnLeave", Refresh)
    frame:HookScript("OnShow", Refresh)
    frame:HookScript("OnHide", Refresh)
end

local function UpdateWMarkerFrameFade(frame, elapsed)
    if not (frame and frame.SetAlpha and frame._oakWMarkerFadeTarget) then return end

    local target = frame._oakWMarkerFadeTarget
    local start = frame._oakWMarkerFadeStart or frame:GetAlpha() or target
    local duration = frame._oakWMarkerFadeDuration or WMARKER_FADE_DURATION
    local fadeElapsed = (frame._oakWMarkerFadeElapsed or 0) + (elapsed or 0)
    local progress = duration > 0 and math.min(1, fadeElapsed / duration) or 1
    local alpha = start + ((target - start) * progress)

    -- Do not use UIFrameFade here. It may call Show() while fading in, which
    -- is protected on wMarker's secure-action frame during combat.
    frame:SetAlpha(alpha)
    frame._oakWMarkerFadeElapsed = fadeElapsed

    if progress >= 1 then
        frame:SetAlpha(target)
        frame._oakWMarkerFadeStart = nil
        frame._oakWMarkerFadeElapsed = nil
        frame._oakWMarkerFadeDuration = nil
    end
end

local function UpdateWMarkerFadeAnimations(elapsed)
    local wMarkerAce = _G.wMarkerAce
    if not wMarkerAce then return end
    UpdateWMarkerFrameFade(wMarkerAce.raidMain, elapsed)
    UpdateWMarkerFrameFade(wMarkerAce.worldMain, elapsed)
end

local function IsWMarkerFrameMouseOver(frame)
    return frame and frame.IsShown and frame:IsShown()
        and frame.IsMouseOver and frame:IsMouseOver()
end

local function IsWMarkerMouseOver(frame)
    if not frame then return false end
    if IsWMarkerFrameMouseOver(frame) then return true end
    if IsWMarkerFrameMouseOver(frame.controlFrame) then return true end

    -- Keep this resilient to wMarker versions that expose the control
    -- buttons without attaching the control frame to the main frame table.
    if type(frame.controlButtons) == "table" then
        for _, button in pairs(frame.controlButtons) do
            if IsWMarkerFrameMouseOver(button) then return true end
        end
    end
    return false
end

ApplyWMarkerMouseoverFade = function()
    local wMarkerAce, profile = GetWMarkerProfile()
    if not (wMarkerAce and type(profile) == "table") then return false end

    local raidFrame = wMarkerAce.raidMain
    local worldFrame = wMarkerAce.worldMain
    HookWMarkerMouseoverFrame(raidFrame)
    HookWMarkerMouseoverFrame(worldFrame)
    HookWMarkerMouseoverFrame(raidFrame and raidFrame.controlFrame)
    HookWMarkerMouseoverFrame(worldFrame and worldFrame.controlFrame)
    if raidFrame and type(raidFrame.controlButtons) == "table" then
        for _, button in pairs(raidFrame.controlButtons) do HookWMarkerMouseoverFrame(button) end
    end
    if worldFrame and type(worldFrame.controlButtons) == "table" then
        for _, button in pairs(worldFrame.controlButtons) do HookWMarkerMouseoverFrame(button) end
    end
    local raidAlpha = tonumber(profile.raid and profile.raid.alpha) or 1
    local worldAlpha = tonumber(profile.world and profile.world.alpha) or 1
    local enabled = GetWMarkerMouseoverFadeEnabled()
    local fadedAlpha = GetWMarkerFadedAlpha()
    local mouseOver = IsWMarkerMouseOver(raidFrame)
        or IsWMarkerMouseOver(worldFrame)

    if enabled then
        SetWMarkerFrameAlpha(raidFrame, mouseOver and raidAlpha or fadedAlpha)
        SetWMarkerFrameAlpha(worldFrame, mouseOver and worldAlpha or fadedAlpha)
    else
        SetWMarkerFrameAlpha(raidFrame, raidAlpha)
        SetWMarkerFrameAlpha(worldFrame, worldAlpha)
    end

    return true
end

function addonTable.ApplyOakWMarkerMouseoverFade()
    return ApplyWMarkerMouseoverFade()
end

local function SetWMarkerMouseoverFade(state)
    EnsureVisibilityDB().wmarkerMouseoverFade = state == true
    ApplyWMarkerMouseoverFade()
end

local function GetWMarkerMouseoverFade()
    return GetWMarkerMouseoverFadeEnabled()
end

local oakErrorFrameOriginalHandler
local oakErrorFrameHooked
local OAK_ALLOWED_ERROR_MESSAGES = {}

local function BuildAllowedErrorMessages()
    for key in pairs(OAK_ALLOWED_ERROR_MESSAGES) do
        OAK_ALLOWED_ERROR_MESSAGES[key] = nil
    end
    local allowed = {
        "ERR_INV_FULL",
        "ERR_QUEST_LOG_FULL",
        "ERR_RAID_GROUP_ONLY",
        "ERR_PARTY_LFG_BOOT_LIMIT",
        "ERR_PARTY_LFG_BOOT_DUNGEON_COMPLETE",
        "ERR_PARTY_LFG_BOOT_IN_COMBAT",
        "ERR_PARTY_LFG_BOOT_IN_PROGRESS",
        "ERR_PARTY_LFG_BOOT_LOOT_ROLLS",
        "ERR_PARTY_LFG_TELEPORT_IN_COMBAT",
        "ERR_PET_SPELL_DEAD",
        "ERR_PLAYER_DEAD",
        "SPELL_FAILED_TARGET_NO_POCKETS",
        "ERR_ALREADY_PICKPOCKETED",
    }
    for _, globalName in ipairs(allowed) do
        local message = _G[globalName]
        if type(message) == "string" then
            OAK_ALLOWED_ERROR_MESSAGES[message] = true
        end
    end
end

local function IsAllowedErrorMessage(message)
    if type(message) ~= "string" then return false end
    if not next(OAK_ALLOWED_ERROR_MESSAGES) then
        BuildAllowedErrorMessages()
    end
    if OAK_ALLOWED_ERROR_MESSAGES[message] then return true end

    if type(ERR_PARTY_LFG_BOOT_NOT_ELIGIBLE_S) == "string" then
        local prefix = ERR_PARTY_LFG_BOOT_NOT_ELIGIBLE_S:match("^(.-)%%s")
        if prefix and prefix ~= "" and message:find(prefix, 1, true) then
            return true
        end
    end

    return false
end

local function SetErrorMessagesHidden(state)
    local db = EnsureVisibilityDB()
    db.errorMessagesHidden = state == true

    local frame = _G.UIErrorsFrame
    if not frame or type(frame.GetScript) ~= "function" or type(frame.SetScript) ~= "function" then return end

    if state then
        if not oakErrorFrameHooked then
            oakErrorFrameOriginalHandler = frame:GetScript("OnEvent")
            oakErrorFrameHooked = true
        end
        frame:SetScript("OnEvent", function(self, event, id, message, ...)
            if event == "UI_ERROR_MESSAGE" and not IsAllowedErrorMessage(message) then
                if self.Clear then self:Clear() end
                return
            end
            if oakErrorFrameOriginalHandler then
                return oakErrorFrameOriginalHandler(self, event, id, message, ...)
            end
        end)
        if frame.Clear then frame:Clear() end
    elseif oakErrorFrameHooked then
        frame:SetScript("OnEvent", oakErrorFrameOriginalHandler)
        oakErrorFrameHooked = false
        oakErrorFrameOriginalHandler = nil
    end
end

local function GetErrorMessagesHidden()
    return EnsureVisibilityDB().errorMessagesHidden == true
end

function addonTable.ApplyOakErrorMessageVisibility()
    SetErrorMessagesHidden(GetErrorMessagesHidden())
end

local function GetEllesmereAddonProfile(addonKey, create)
    if type(_G.EllesmereUIDB) ~= "table" then return nil end
    local profileKey = _G.EllesmereUIDB.activeProfile
    local profiles = _G.EllesmereUIDB.profiles
    local profile = profileKey and profiles and profiles[profileKey]
    if type(profile) ~= "table" then return nil end
    local addons = profile.addons
    if type(addons) ~= "table" then
        if not create then return nil end
        addons = {}
        profile.addons = addons
    end
    local addonProfile = addons[addonKey]
    if type(addonProfile) ~= "table" then
        if not create then return nil end
        addonProfile = {}
        addons[addonKey] = addonProfile
    end
    return addonProfile
end

local function GetEllesmereUnitHideNoTarget(unit)
    local unitFrames = GetEllesmereAddonProfile("EllesmereUIUnitFrames")
    local settings = unitFrames and unitFrames[unit]
    if type(settings) ~= "table" or settings.visHideNoTarget == nil then return nil end
    return settings.visHideNoTarget == true
end

local ELLESMERE_VISIBILITY_OPTION_KEYS = {
    "visOnlyInstances",
    "visHideHousing",
    "visHideMounted",
    "visHideNoTarget",
    "visHideNoEnemy",
}

local function SetEllesmereHideNoTargetOption(settings, state)
    if type(settings) ~= "table" then return end
    for _, key in ipairs(ELLESMERE_VISIBILITY_OPTION_KEYS) do
        settings[key] = false
    end
    settings.visHideNoTarget = state == true
end

local function SetEllesmereVisibilityAlways(settings)
    if type(settings) ~= "table" then return end
    local EUI = type(_G.EllesmereUI) == "table" and _G.EllesmereUI

    if EUI and type(EUI.SetVisibilitySelection) == "function" then
        EUI.SetVisibilitySelection(settings, "barVisibility", { always = true })
    else
        settings.barVisibility = "always"
        settings.visibilityModes = nil
    end

    -- Match EUI's exclusive Always selection by clearing both sides of every
    -- visibility option row. The match mode can remain saved for later use.
    local axes = EUI and EUI.VIS_OPT_AXES
    if type(axes) == "table" then
        for _, axis in ipairs(axes) do
            settings[axis.show] = nil
            settings[axis.hide] = nil
        end
    else
        for _, key in ipairs(ELLESMERE_VISIBILITY_OPTION_KEYS) do
            settings[key] = false
        end
    end
end

local function RefreshEllesmereOptionsPage()
    if _G.EllesmereUI and type(_G.EllesmereUI.RefreshPage) == "function" then
        pcall(_G.EllesmereUI.RefreshPage, _G.EllesmereUI)
    end
end

local OAK_BORDER_NIL = "__OAKUI_NIL__"
local OAK_RESOURCE_BORDER_FIELDS = {
    "cornerRadius",
    "borderSize",
    "borderR", "borderG", "borderB", "borderA",
    "borderTexture", "borderTextureOffset", "borderTextureOffsetY",
    "borderTextureShiftX", "borderTextureShiftY", "borderBehind",
}
local OAK_UNIT_BORDER_FIELDS = {
    "party_cornerRadius", "party_borderTexture",
    "cornerRadius",
    "borderSize", "borderColor", "borderAlpha", "borderTexture", "borderBehind",
    "borderTextureOffset", "borderTextureOffsetY", "borderTextureShiftX", "borderTextureShiftY",
}
local OAK_DAMAGE_METER_BORDER_FIELDS = {
    "borderSize",
    "borderR", "borderG", "borderB", "borderA",
    "borderTexture", "borderTextureOffset", "borderTextureOffsetY",
    "borderTextureShiftX", "borderTextureShiftY",
}
local OAK_TRACKING_BAR_BORDER_FIELDS = {
    "borderCornerRadius",
    "borderSize",
    "borderR", "borderG", "borderB", "borderA",
    "borderClassColor", "borderTexture", "borderTextureOffset", "borderTextureOffsetY",
    "borderTextureShiftX", "borderTextureShiftY", "borderBehind", "borderThickness",
}
local OAK_NAMEPLATE_BORDER_FIELDS = {
    "cornerRadius",
    "wrapBorderCastbar", "customBorderEnabled", "customBorderTexture", "customBorderSize", "customBorderColor",
    "customBorderAlpha", "customBorderBehind", "customBorderOffset", "customBorderOffsetY",
    "customBorderShiftX", "customBorderShiftY", "castBorderSize", "castBorderColor",
}
local OAK_RESOURCE_BORDER_KEYS = { "health", "primary", "secondary", "castBar", "totemBar", "swingTimer" }
local OAK_UNIT_FRAME_KEYS = { "player", "target", "targettarget", "pet", "totPet", "focus", "focustarget", "boss" }

local function DeepCopy(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local copy = {}
    seen[value] = copy
    for k, v in pairs(value) do
        copy[DeepCopy(k, seen)] = DeepCopy(v, seen)
    end
    return copy
end

local function GetActiveEllesmereProfileName(profileName)
    if profileName and profileName ~= "" then return profileName end
    if type(_G.EllesmereUIDB) ~= "table" then return nil end
    return _G.EllesmereUIDB.activeProfile
end

local function GetOakRoundThinBorderKey()
    if addonTable.RegisterOakMedia then
        addonTable.RegisterOakMedia()
    elseif addonTable.RegisterOakFonts then
        addonTable.RegisterOakFonts()
    end

    local mediaName = addonTable.OAK_ROUND_THIN_BORDER_NAME or "OakUI Round Thin"
    local LSM = _G.LibStub and _G.LibStub("LibSharedMedia-3.0", true)
    if LSM and LSM.Fetch and LSM:Fetch("border", mediaName, true) then
        return "sm:" .. mediaName
    end
    return addonTable.OAK_ROUND_THIN_BORDER_PATH or "Interface\\AddOns\\OakUI_Installer\\Media\\Borders\\OakRoundThinBorder.png"
end

local function GetFrameChildrenSafe(frame)
    if not frame or type(frame.GetChildren) ~= "function" then return nil end
    local ok, children = pcall(function()
        return { frame:GetChildren() }
    end)
    if ok then return children end
    return nil
end

local function CallFrameMethodSafe(frame, methodName)
    if not frame or type(frame[methodName]) ~= "function" then return nil end
    local ok, result = pcall(frame[methodName], frame)
    if ok then return result end
    return nil
end

local function GetFrameNameSafe(frame)
    return CallFrameMethodSafe(frame, "GetName")
end

local function GetFrameParentSafe(frame)
    return CallFrameMethodSafe(frame, "GetParent")
end

local function GetFrameLevelSafe(frame)
    return CallFrameMethodSafe(frame, "GetFrameLevel")
end

local function EnsureOakRoundThinRenderer()
    if addonTable.RegisterOakMedia then
        addonTable.RegisterOakMedia()
    elseif addonTable.RegisterOakFonts then
        addonTable.RegisterOakFonts()
    end
    if addonTable.RegisterOakRoundThinBorderRenderer then
        addonTable.RegisterOakRoundThinBorderRenderer()
    end
end

local function SaveBorderFields(backup, settings, fields)
    if type(settings) ~= "table" or type(fields) ~= "table" or type(backup) ~= "table" then return end
    for _, field in ipairs(fields) do
        local value = settings[field]
        backup[field] = value == nil and OAK_BORDER_NIL or DeepCopy(value)
    end
end

local function RestoreBorderFields(backup, settings, fields)
    if type(settings) ~= "table" or type(fields) ~= "table" then return end
    if type(backup) ~= "table" then return end
    for _, field in ipairs(fields) do
        local value = backup[field]
        if value == OAK_BORDER_NIL then
            settings[field] = nil
        elseif value ~= nil then
            settings[field] = DeepCopy(value)
        else
            settings[field] = nil
        end
    end
    return true
end

local function IsOakRoundThinBorderValue(value)
    if not value or value == "" then return false end
    if addonTable.IsOakRoundThinBorderKey and addonTable.IsOakRoundThinBorderKey(value) then
        return true
    end
    local mediaName = addonTable.OAK_ROUND_THIN_BORDER_NAME or "OakUI Round Thin"
    local mediaPath = addonTable.OAK_ROUND_THIN_BORDER_PATH or "Interface\\AddOns\\OakUI_Installer\\Media\\Borders\\OakRoundThinBorder.png"
    return value == mediaName or value == ("sm:" .. mediaName) or value == mediaPath
end

local function RestoreBorderFieldsOrFallback(backup, settings, fields, fallbackFunc, fallbackField)
    if type(settings) ~= "table" then return end
    RestoreBorderFields(backup, settings, fields)
    -- Off means square, even when a saved profile or backup was already rounded.
    for _, field in ipairs(fields) do
        if field == "cornerRadius" or field == "party_cornerRadius" or field == "borderCornerRadius" then
            settings[field] = 0
        elseif field == "party_borderTexture" and IsOakRoundThinBorderValue(settings[field]) then
            settings[field] = "solid"
        end
    end
    local borderValue = type(settings) == "table" and settings[fallbackField or "borderTexture"]
    if fallbackFunc and type(settings) == "table" and IsOakRoundThinBorderValue(borderValue) then
        fallbackFunc(settings)
    end
end

local function ApplyResourceRoundThin(settings, borderKey, native)
    if type(settings) ~= "table" then return end
    if native and addonTable.ApplyOakNativeCornerSettings(settings, "borderTexture") then
        return
    end
    settings.borderSize = settings.borderSize and math.max(settings.borderSize, 1) or 1
    settings.borderR, settings.borderG, settings.borderB, settings.borderA = 0, 0, 0, 1
    settings.borderTexture = borderKey
    settings.borderTextureOffset = 0
    settings.borderTextureOffsetY = 0
    settings.borderTextureShiftX = nil
    settings.borderTextureShiftY = nil
    settings.borderBehind = false
end

local function FallbackResourceBorder(settings)
    if type(settings) ~= "table" then return end
    settings.borderSize = settings.borderSize and math.max(settings.borderSize, 1) or 1
    settings.borderR, settings.borderG, settings.borderB, settings.borderA = 0, 0, 0, 1
    settings.borderTexture = "solid"
    settings.borderTextureOffset = 0
    settings.borderTextureOffsetY = 0
    settings.borderTextureShiftX = nil
    settings.borderTextureShiftY = nil
    settings.borderBehind = false
end

local function ApplyUnitRoundThin(settings, borderKey)
    if type(settings) ~= "table" then return end
    if addonTable.ApplyOakNativeCornerSettings(settings, "borderTexture") then
        return
    end
    settings.borderSize = settings.borderSize and math.max(settings.borderSize, 1) or 1
    settings.borderColor = { r = 0, g = 0, b = 0 }
    settings.borderAlpha = 1
    settings.borderTexture = borderKey
    settings.borderTextureOffset = 0
    settings.borderTextureOffsetY = 0
    settings.borderTextureShiftX = nil
    settings.borderTextureShiftY = nil
    settings.borderBehind = false
end

local function FallbackUnitBorder(settings)
    if type(settings) ~= "table" then return end
    settings.borderSize = settings.borderSize and math.max(settings.borderSize, 1) or 1
    settings.borderColor = settings.borderColor or { r = 0, g = 0, b = 0 }
    settings.borderAlpha = settings.borderAlpha or 1
    settings.borderTexture = "solid"
    settings.borderTextureOffset = 0
    settings.borderTextureOffsetY = 0
    settings.borderTextureShiftX = nil
    settings.borderTextureShiftY = nil
    settings.borderBehind = false
end

local function ApplyDamageMeterRoundThin(settings, borderKey)
    if type(settings) ~= "table" then return end
    if addonTable.HasOakNativeCorners() then
        settings.barCornerRadius = addonTable.GetOakCornerRadius()
        settings.windowCornerRadius = addonTable.GetOakCornerRadius()
        if not _G.EllesmereUI.RoundedStyleOK(settings.borderTexture) then settings.borderTexture = "solid" end
        if not _G.EllesmereUI.RoundedStyleOK(settings.windowBorderTexture) then settings.windowBorderTexture = "solid" end
        return
    end
    settings.borderSize = settings.borderSize and math.max(settings.borderSize, 1) or 1
    settings.borderR, settings.borderG, settings.borderB, settings.borderA = 0, 0, 0, 1
    settings.borderTexture = borderKey
    settings.borderTextureOffset = 0
    settings.borderTextureOffsetY = 0
    settings.borderTextureShiftX = nil
    settings.borderTextureShiftY = nil
end

local function FallbackDamageMeterBorder(settings)
    if type(settings) ~= "table" then return end
    if addonTable.HasOakNativeCorners() then
        settings.barCornerRadius, settings.windowCornerRadius = 0, 0
        if IsOakRoundThinBorderValue(settings.borderTexture) then settings.borderTexture = "solid" end
        return
    end
    settings.borderSize = 0
    settings.borderR, settings.borderG, settings.borderB, settings.borderA = 0, 0, 0, 1
    settings.borderTexture = "solid"
    settings.borderTextureOffset = 0
    settings.borderTextureOffsetY = 0
    settings.borderTextureShiftX = nil
    settings.borderTextureShiftY = nil
end

local function ApplyTrackingBarRoundThin(settings, borderKey)
    if type(settings) ~= "table" then return end
    if addonTable.HasOakNativeCorners() then
        settings.borderCornerRadius = addonTable.GetOakCornerRadius()
        if not _G.EllesmereUI.RoundedStyleOK(settings.borderTexture) then settings.borderTexture = "solid" end
        return
    end
    settings.borderSize = 1
    settings.borderR, settings.borderG, settings.borderB, settings.borderA = 0, 0, 0, 1
    settings.borderClassColor = false
    settings.borderTexture = borderKey
    settings.borderTextureOffset = 0
    settings.borderTextureOffsetY = 0
    settings.borderTextureShiftX = nil
    settings.borderTextureShiftY = nil
    settings.borderBehind = false
    settings.borderThickness = "thin"
end

local function FallbackTrackingBarBorder(settings)
    FallbackResourceBorder(settings)
    settings.borderClassColor = false
    settings.borderThickness = "thin"
end

local function ApplyNameplateRoundThin(settings, borderKey)
    if type(settings) ~= "table" then return end
    if addonTable.ApplyOakNativeCornerSettings(settings, "customBorderTexture") then
        settings.wrapBorderCastbar = false
        return
    end
    settings.customBorderEnabled = true
    settings.customBorderTexture = borderKey
    settings.customBorderSize = 1
    settings.customBorderColor = { r = 0, g = 0, b = 0 }
    settings.customBorderAlpha = 1
    settings.customBorderBehind = false
    settings.customBorderOffset = nil
    settings.customBorderOffsetY = nil
    settings.customBorderShiftX = nil
    settings.customBorderShiftY = nil
    settings.castBorderSize = 0
    settings.castBorderColor = { r = 0, g = 0, b = 0 }
end

local function FallbackNameplateBorder(settings)
    if type(settings) ~= "table" then return end
    if IsOakRoundThinBorderValue(settings.customBorderTexture) then
        settings.customBorderEnabled = true
        settings.showBorder = true
        settings.customBorderTexture = "shadow"
        settings.customBorderSize = 1
        settings.customBorderColor = { r = 0, g = 0, b = 0 }
        settings.customBorderAlpha = 1
        settings.customBorderBehind = true
        settings.customBorderOffset = nil
        settings.customBorderOffsetY = nil
        settings.customBorderShiftX = nil
        settings.customBorderShiftY = nil
    end
    settings.castBorderSize = settings.castBorderSize or 0
    settings.castBorderColor = settings.castBorderColor or { r = 0, g = 0, b = 0 }
end

local function RefreshEllesmereBorderTargets()
    if _G._EUF_ReloadFrames then pcall(_G._EUF_ReloadFrames) end
    if _G._ERB_Apply then pcall(_G._ERB_Apply) end
    if _G._ERF_RefreshAll then pcall(_G._ERF_RefreshAll) end

    local ERF = type(_G.EllesmereUIRaidFrames) == "table" and _G.EllesmereUIRaidFrames
    if ERF then
        if type(ERF.ReloadFrames) == "function" then
            pcall(ERF.ReloadFrames)
        elseif type(ERF.UpdateAllFrames) == "function" then
            pcall(ERF.UpdateAllFrames, ERF)
        end
    end
    RefreshEllesmereOptionsPage()
end

local function ApplyEllesmereRoundThinBorders(state, profileName, skipRefresh)
    local db = EnsureVisibilityDB()
    db.roundThinBorders = state == true

    local activeProfile = GetActiveEllesmereProfileName(profileName) or "__default"
    local profiles = type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.profiles
    local profile = activeProfile and profiles and profiles[activeProfile]
    if type(profile) ~= "table" then return end

    profile.addons = profile.addons or {}
    db.roundThinBorderBackups = db.roundThinBorderBackups or {}
    local allBackups = db.roundThinBorderBackups
    local profileBackup = allBackups[activeProfile]

    if state then
        if type(profileBackup) ~= "table" then
            profileBackup = {}
            allBackups[activeProfile] = profileBackup
        end
    end

    local borderKey = GetOakRoundThinBorderKey()

    local resourceBars = profile.addons.EllesmereUIResourceBars
    if type(resourceBars) == "table" then
        if state then profileBackup.resourcebars = profileBackup.resourcebars or {} end
        for _, key in ipairs(OAK_RESOURCE_BORDER_KEYS) do
            local settings = resourceBars[key]
            if type(settings) == "table" then
                if state then
                    if type(profileBackup.resourcebars[key]) ~= "table" then
                        profileBackup.resourcebars[key] = {}
                        SaveBorderFields(profileBackup.resourcebars[key], settings, OAK_RESOURCE_BORDER_FIELDS)
                    end
                    ApplyResourceRoundThin(settings, borderKey, true)
                else
                    RestoreBorderFieldsOrFallback(profileBackup and profileBackup.resourcebars and profileBackup.resourcebars[key], settings, OAK_RESOURCE_BORDER_FIELDS, FallbackResourceBorder)
                end
            end
        end
    end

    local liveResourceBars = type(_G._ERB_AceDB) == "table" and type(_G._ERB_AceDB.profile) == "table" and _G._ERB_AceDB.profile
    if type(liveResourceBars) == "table" and liveResourceBars ~= resourceBars then
        if state then profileBackup.resourcebarsLive = profileBackup.resourcebarsLive or {} end
        for _, key in ipairs(OAK_RESOURCE_BORDER_KEYS) do
            local settings = liveResourceBars[key]
            if type(settings) == "table" then
                if state then
                    if type(profileBackup.resourcebarsLive[key]) ~= "table" then
                        profileBackup.resourcebarsLive[key] = {}
                        SaveBorderFields(profileBackup.resourcebarsLive[key], settings, OAK_RESOURCE_BORDER_FIELDS)
                    end
                    ApplyResourceRoundThin(settings, borderKey, true)
                else
                    RestoreBorderFieldsOrFallback(profileBackup and profileBackup.resourcebarsLive and profileBackup.resourcebarsLive[key], settings, OAK_RESOURCE_BORDER_FIELDS, FallbackResourceBorder)
                end
            end
        end
    end

    local unitFrames = profile.addons.EllesmereUIUnitFrames
    if type(unitFrames) == "table" then
        if state then profileBackup.unitframes = profileBackup.unitframes or {} end
        for _, key in ipairs(OAK_UNIT_FRAME_KEYS) do
            local settings = unitFrames[key]
            if type(settings) == "table" then
                if state then
                    if type(profileBackup.unitframes[key]) ~= "table" then
                        profileBackup.unitframes[key] = {}
                        SaveBorderFields(profileBackup.unitframes[key], settings, OAK_UNIT_BORDER_FIELDS)
                    end
                    ApplyUnitRoundThin(settings, borderKey)
                else
                    RestoreBorderFieldsOrFallback(profileBackup and profileBackup.unitframes and profileBackup.unitframes[key], settings, OAK_UNIT_BORDER_FIELDS, FallbackUnitBorder)
                end
            end
        end
    end

    local unitFrameAddon = type(_G.EllesmereUIUnitFrames) == "table" and _G.EllesmereUIUnitFrames
    local liveUnitFrames = unitFrameAddon and type(unitFrameAddon.db) == "table" and type(unitFrameAddon.db.profile) == "table" and unitFrameAddon.db.profile
    if type(liveUnitFrames) == "table" and liveUnitFrames ~= unitFrames then
        if state then profileBackup.unitframesLive = profileBackup.unitframesLive or {} end
        for _, key in ipairs(OAK_UNIT_FRAME_KEYS) do
            local settings = liveUnitFrames[key]
            if type(settings) == "table" then
                if state then
                    if type(profileBackup.unitframesLive[key]) ~= "table" then
                        profileBackup.unitframesLive[key] = {}
                        SaveBorderFields(profileBackup.unitframesLive[key], settings, OAK_UNIT_BORDER_FIELDS)
                    end
                    ApplyUnitRoundThin(settings, borderKey)
                else
                    RestoreBorderFieldsOrFallback(profileBackup and profileBackup.unitframesLive and profileBackup.unitframesLive[key], settings, OAK_UNIT_BORDER_FIELDS, FallbackUnitBorder)
                end
            end
        end
    end

    local raidFrames = profile.addons.EllesmereUIRaidFrames
    if type(raidFrames) == "table" then
        if state then
            profileBackup.raidframes = profileBackup.raidframes or {}
            if type(profileBackup.raidframes.root) ~= "table" then
                profileBackup.raidframes.root = {}
                SaveBorderFields(profileBackup.raidframes.root, raidFrames, OAK_UNIT_BORDER_FIELDS)
            end
            addonTable.ApplyOakNativePartyCorners(raidFrames)
            ApplyUnitRoundThin(raidFrames, borderKey)
        else
            RestoreBorderFieldsOrFallback(profileBackup and profileBackup.raidframes and profileBackup.raidframes.root, raidFrames, OAK_UNIT_BORDER_FIELDS, FallbackUnitBorder)
        end
    end

    local raidFrameAddon = type(_G.EllesmereUIRaidFrames) == "table" and _G.EllesmereUIRaidFrames
    local liveRaidFrames = raidFrameAddon and type(raidFrameAddon.db) == "table" and type(raidFrameAddon.db.profile) == "table" and raidFrameAddon.db.profile
    if type(liveRaidFrames) == "table" and liveRaidFrames ~= raidFrames then
        if state then
            profileBackup.raidframesLive = profileBackup.raidframesLive or {}
            if type(profileBackup.raidframesLive.root) ~= "table" then
                profileBackup.raidframesLive.root = {}
                SaveBorderFields(profileBackup.raidframesLive.root, liveRaidFrames, OAK_UNIT_BORDER_FIELDS)
            end
            addonTable.ApplyOakNativePartyCorners(liveRaidFrames)
            ApplyUnitRoundThin(liveRaidFrames, borderKey)
        else
            RestoreBorderFieldsOrFallback(profileBackup and profileBackup.raidframesLive and profileBackup.raidframesLive.root, liveRaidFrames, OAK_UNIT_BORDER_FIELDS, FallbackUnitBorder)
        end
    end

    if not state and activeProfile then
        allBackups[activeProfile] = nil
    end

    if not skipRefresh then
        RefreshEllesmereBorderTargets()
    end
end

local function SetEllesmereRoundThinBorders(state)
    ApplyEllesmereRoundThinBorders(state)
end

local function GetEllesmereRoundThinBorders()
    return EnsureVisibilityDB().roundThinBorders == true
end

function addonTable.ApplyOakRoundThinBordersIfEnabled(profileName)
    local db = EnsureVisibilityDB()
    local enabled = db.roundThinBorders == true
    if db.roundThinBorders == nil and not profileName then return end
    ApplyEllesmereRoundThinBorders(enabled, profileName)
end

local function IsDamageMeterHeaderFrame(frame)
    if not frame or not frame._hdrBg or not frame.GetParent or not frame.GetChildren then return false end
    local parent = GetFrameParentSafe(frame)
    if not parent or not parent._bg then return false end
    local children = GetFrameChildrenSafe(frame)
    if not children then return false end
    for _, child in ipairs(children) do
        if child and child.IsObjectType and child:IsObjectType("Button") then
            return true
        end
    end
    return false
end

local function ForEachDamageMeterHeader(root, callback, depth)
    if not root or not root.GetChildren or (depth or 0) <= 0 then return end
    local children = GetFrameChildrenSafe(root)
    if not children then return end
    for _, child in ipairs(children) do
        if IsDamageMeterHeaderFrame(child) then
            callback(child)
        end
        ForEachDamageMeterHeader(child, callback, depth - 1)
    end
end

local function EnsureDamageMeterHeaderMaskTools()
    if addonTable.RegisterOakMedia then
        addonTable.RegisterOakMedia()
    elseif addonTable.RegisterOakFonts then
        addonTable.RegisterOakFonts()
    end
    if addonTable.RegisterOakRoundThinBorderRenderer then
        addonTable.RegisterOakRoundThinBorderRenderer()
    end
end

local function ApplyDamageMeterHeaderMasks(state)
    EnsureDamageMeterHeaderMaskTools()
    local root = _G.UIParent
    if not root then return end

    ForEachDamageMeterHeader(root, function(header)
        if state then
            if addonTable.ApplyOakRoundThinMaskOnly then
                addonTable.ApplyOakRoundThinMaskOnly(header, header._hdrBg, header)
            end
        elseif addonTable.RemoveOakRoundThinMaskOnly then
            addonTable.RemoveOakRoundThinMaskOnly(header)
        end
    end, 5)
end

local function ForEachDamageMeterWindow(callback)
    local root = _G.UIParent
    if not root then return end
    local seen = {}
    ForEachDamageMeterHeader(root, function(header)
        local window = GetFrameParentSafe(header)
        if window and not seen[window] then
            seen[window] = true
            callback(window)
        end
    end, 5)
end

local function ForEachDamageMeterChildFrame(root, callback, depth)
    if not root or not root.GetChildren or (depth or 0) <= 0 then return end
    local children = GetFrameChildrenSafe(root)
    if not children then return end
    for _, child in ipairs(children) do
        if child then
            callback(child)
            ForEachDamageMeterChildFrame(child, callback, depth - 1)
        end
    end
end

local function RemoveDamageMeterRoundThinArtifacts()
    ForEachDamageMeterWindow(function(window)
        if addonTable.RemoveOakRoundThinMaskOnly then
            pcall(addonTable.RemoveOakRoundThinMaskOnly, window)
        end
        ForEachDamageMeterChildFrame(window, function(frame)
            if addonTable.HideOakRoundThinBorderFrame
                and addonTable.HasOakRoundThinBorderFrame
                and addonTable.HasOakRoundThinBorderFrame(frame) then
                pcall(addonTable.HideOakRoundThinBorderFrame, frame)
            end
            if addonTable.RemoveOakRoundThinMaskOnly
                and addonTable.HasOakRoundThinMaskOnly
                and addonTable.HasOakRoundThinMaskOnly(frame) then
                pcall(addonTable.RemoveOakRoundThinMaskOnly, frame)
            end
        end, 6)
    end)
end

local ApplyStandaloneStatusBarRoundThin
local RemoveStandaloneStatusBarRoundThin

local function FindDamageMeterRowStatusBar(row)
    if not row or not row.IsObjectType or not row:IsObjectType("Button") then return nil end
    local children = GetFrameChildrenSafe(row)
    if not children then return nil end
    for _, child in ipairs(children) do
        if child and child.GetStatusBarTexture then
            return child
        end
    end
end

local function FindDamageMeterRowBackground(row)
    if not row or not row.GetRegions then return nil end
    local regions = { row:GetRegions() }
    for _, region in ipairs(regions) do
        if region and region.AddMaskTexture then
            return region
        end
    end
end

local function GetEllesmereDamageMeterModule()
    local EUI = type(_G.EllesmereUI) == "table" and _G.EllesmereUI
    local modules = EUI and EUI._ModuleNS
    return type(modules) == "table" and modules.EllesmereUIDamageMeters or nil
end

addonTable.RefreshOakDamageMeterWindows = function()
    local module = GetEllesmereDamageMeterModule()
    local windows = module and module._windows
    if type(windows) ~= "table" then return end

    for _, window in ipairs(windows) do
        if type(window) == "table" and type(window.Refresh) == "function" then
            -- EUI 9.3+ queues its own viewport repopulation and refreshes on
            -- show. Keep Oak's old hooks only for builds without that API;
            -- do not double-queue the modern row pool while EUI settles it.
            local hasNativeRepopulation = type(window.QueueRepopulate) == "function"
            if not hasNativeRepopulation and not window._oakDamageMeterRefreshHooked then
                window._oakDamageMeterRefreshHooked = true
                window._oakQueueDamageMeterRefresh = function()
                    if EnsureVisibilityDB().roundThinDamageMeters ~= true
                        or window._oakDamageMeterRefreshPending
                    then
                        return
                    end

                    window._oakDamageMeterRefreshPending = true
                    local function refresh()
                        window._oakDamageMeterRefreshPending = nil
                        if EnsureVisibilityDB().roundThinDamageMeters == true
                            and type(window.Refresh) == "function"
                        then
                            pcall(window.Refresh)
                        end
                    end
                    if _G.C_Timer and _G.C_Timer.After then
                        _G.C_Timer.After(0, refresh)
                    else
                        refresh()
                    end
                end

                local viewport = window.viewport
                if viewport and type(viewport.HookScript) == "function" then
                    pcall(viewport.HookScript, viewport, "OnSizeChanged", window._oakQueueDamageMeterRefresh)
                end
                local frame = window.frame
                if frame and type(frame.HookScript) == "function" then
                    pcall(frame.HookScript, frame, "OnShow", window._oakQueueDamageMeterRefresh)
                end
            end

            if not hasNativeRepopulation and window._oakQueueDamageMeterRefresh then
                window._oakQueueDamageMeterRefresh()
            end
            pcall(window.Refresh)
        end
    end
end

local function DamageMeterRowHasData(window, index, bar)
    -- EUI 9.3 keeps the active source on the pooled bar and exposes the
    -- current sorted list as cachedSources. Older builds used _barSources.
    -- OnShow runs before bar._src is assigned, so retain the window fallback.
    local source = bar and bar._src
    if not source then
        local sources = window and (window._barSources or window.cachedSources)
        source = sources and sources[index]
    end
    if not source then return false end

    -- Death entries are valid without a damage total. Other zero/nil totals
    -- are transient C_DamageMeter placeholders seen after a UI reload.
    if Enum and Enum.DamageMeterType and window.curDMType == Enum.DamageMeterType.Deaths then
        return true
    end
    local total = source.totalAmount
    if type(issecretvalue) == "function" and issecretvalue(total) then return true end
    return type(total) == "number" and total > 0
end

local function EnsureDamageMeterRowVisibilityHook(window, index, bar)
    local row = bar and bar.row
    if not row or type(row.HookScript) ~= "function" or row._oakDamageMeterVisibilityHooked then return end

    row._oakDamageMeterVisibilityHooked = true
    row:HookScript("OnShow", function(self)
        if EnsureVisibilityDB().roundThinDamageMeters ~= true then return end
        local currentWindow = bar._win or window
        if not DamageMeterRowHasData(currentWindow, index, bar) then
            self:Hide()
        end
    end)
end

local function ApplyDamageMeterLiveBarBorder(window, index, bar, state, hasNativeRepopulation)
    if not bar then return end
    if not hasNativeRepopulation then
        EnsureDamageMeterRowVisibilityHook(window, index, bar)
    end

    local row = bar.row
    local hasData = DamageMeterRowHasData(window, index, bar)
    if state and hasData and bar.fill then
        -- The native row mask includes the background, fill and nested icon.
        if row and addonTable.HasOakNativeCorners() and addonTable.RemoveOakRoundThinMaskOnly then
            addonTable.RemoveOakRoundThinMaskOnly(row)
        elseif row and bar._bg and addonTable.ApplyOakRoundThinMaskOnly then
            addonTable.ApplyOakRoundThinMaskOnly(row, bar._bg, row)
        end
        RemoveStandaloneStatusBarRoundThin(bar.fill)
    else
        if bar.fill then RemoveStandaloneStatusBarRoundThin(bar.fill) end
        if row and addonTable.RemoveOakRoundThinMaskOnly then
            addonTable.RemoveOakRoundThinMaskOnly(row)
        end
        if not hasNativeRepopulation and row and row.IsShown and row:IsShown() and not hasData then
            row:Hide()
        end
    end
end

local function ApplyDamageMeterLiveRowBorders(state)
    local module = GetEllesmereDamageMeterModule()
    local windows = module and module._windows
    if type(windows) == "table" then
        -- EUI exposes its live pool. Use it rather than walking every Button
        -- below a meter window, so blank API placeholders cannot leave a
        -- standalone OakUI border visible after the row has no data.
        for _, window in ipairs(windows) do
            local hasNativeRepopulation = type(window.QueueRepopulate) == "function"
            for index, bar in ipairs(window.rowPool or {}) do
                ApplyDamageMeterLiveBarBorder(window, index, bar, state, hasNativeRepopulation)
            end
            -- Pinned Player is made by the same EUI row factory but lives
            -- outside rowPool. Treat it identically so it lines up when EUI
            -- pins the local player above or below the scrolling rows.
            if window.stickyPlayer then
                ApplyDamageMeterLiveBarBorder(window, nil, window.stickyPlayer, state, hasNativeRepopulation)
            end
        end
        return
    end

    -- Compatibility fallback for older EUI builds that did not expose their
    -- meter row pool through the module namespace.
    ForEachDamageMeterWindow(function(window)
        ForEachDamageMeterChildFrame(window, function(frame)
            local statusbar = FindDamageMeterRowStatusBar(frame)
            if statusbar then
                if state then
                    ApplyStandaloneStatusBarRoundThin(statusbar, FindDamageMeterRowBackground(frame))
                else
                    RemoveStandaloneStatusBarRoundThin(statusbar)
                end
            end
        end, 4)
    end)
end

local function EnsureDamageMeterHeaderMaskHook()
    if type(_G._EDM_Apply) ~= "function" or _G._OAK_DMHeaderMaskHooked then return end
    local originalApply = _G._EDM_Apply
    _G._EDM_Apply = function(...)
        local results = { originalApply(...) }
        if EnsureVisibilityDB().roundThinDamageMeters == true and _G.C_Timer and _G.C_Timer.After then
            _G.C_Timer.After(0, function()
                if EnsureVisibilityDB().roundThinDamageMeters ~= true then return end
                ApplyDamageMeterHeaderMasks(true)
                ApplyDamageMeterLiveRowBorders(true)
                if addonTable.RefreshOakDamageMeterWindows then
                    addonTable.RefreshOakDamageMeterWindows()
                end
            end)
        end
        return unpack(results)
    end
    _G._OAK_DMHeaderMaskHooked = true
end

local function RefreshDamageMeterBorders()
    if addonTable.HasOakNativeCorners() then
        local modules = _G.EllesmereUI._ModuleNS
        local module = modules and modules.EllesmereUIDamageMeters
        if module then
            if module.ApplyBorder then module.ApplyBorder() end
            if module.ApplyWindowBorder then module.ApplyWindowBorder() end
        end
        RefreshEllesmereOptionsPage()
        return
    end
    EnsureDamageMeterHeaderMaskHook()
    if _G.EllesmereUI and type(_G.EllesmereUI.RefreshPage) == "function" then
        pcall(_G.EllesmereUI.RefreshPage, _G.EllesmereUI)
    end
    local enabled = EnsureVisibilityDB().roundThinDamageMeters == true
    ApplyDamageMeterHeaderMasks(enabled)
    ApplyDamageMeterLiveRowBorders(enabled)
    if enabled and addonTable.RefreshOakDamageMeterWindows then
        addonTable.RefreshOakDamageMeterWindows()
    end
    if not enabled then
        RemoveDamageMeterRoundThinArtifacts()
    end
    if _G.C_Timer and _G.C_Timer.After then
        _G.C_Timer.After(0, function()
            local delayedEnabled = EnsureVisibilityDB().roundThinDamageMeters == true
            ApplyDamageMeterHeaderMasks(delayedEnabled)
            ApplyDamageMeterLiveRowBorders(delayedEnabled)
            if delayedEnabled and addonTable.RefreshOakDamageMeterWindows then
                addonTable.RefreshOakDamageMeterWindows()
            end
            if not delayedEnabled then
                RemoveDamageMeterRoundThinArtifacts()
            end
        end)
        _G.C_Timer.After(0.5, function()
            if EnsureVisibilityDB().roundThinDamageMeters ~= true then return end
            ApplyDamageMeterHeaderMasks(true)
            ApplyDamageMeterLiveRowBorders(true)
            if addonTable.RefreshOakDamageMeterWindows then
                addonTable.RefreshOakDamageMeterWindows()
            end
        end)
    end
end

local function ApplyDamageMeterRoundThinBorders(state, profileName, skipRefresh)
    local db = EnsureVisibilityDB()
    db.roundThinDamageMeters = state == true

    local activeProfile = GetActiveEllesmereProfileName(profileName) or "__default"
    local profiles = type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.profiles
    local profile = activeProfile and profiles and profiles[activeProfile]
    if type(profile) ~= "table" then return end

    profile.addons = profile.addons or {}
    db.roundThinDamageMeterBackups = db.roundThinDamageMeterBackups or {}
    local allBackups = db.roundThinDamageMeterBackups
    local profileBackup = allBackups[activeProfile]

    if state and type(profileBackup) ~= "table" then
        profileBackup = {}
        allBackups[activeProfile] = profileBackup
    end

    local borderKey = GetOakRoundThinBorderKey()
    local damageMeters = profile.addons.EllesmereUIDamageMeters
    local damageSettings = type(damageMeters) == "table" and damageMeters.dm
    if type(damageSettings) == "table" then
        if state then
            if type(profileBackup.profile) ~= "table" then
                profileBackup.profile = {}
                SaveBorderFields(profileBackup.profile, damageSettings, OAK_DAMAGE_METER_BORDER_FIELDS)
            end
            ApplyDamageMeterRoundThin(damageSettings, borderKey)
        else
            FallbackDamageMeterBorder(damageSettings)
        end
    end

    local liveDB = type(_G._EDM_DB) == "table" and _G._EDM_DB
    local liveSettings = liveDB and type(liveDB.profile) == "table" and liveDB.profile.dm
    if type(liveSettings) == "table" and liveSettings ~= damageSettings then
        if state then
            if type(profileBackup.live) ~= "table" then
                profileBackup.live = {}
                SaveBorderFields(profileBackup.live, liveSettings, OAK_DAMAGE_METER_BORDER_FIELDS)
            end
            ApplyDamageMeterRoundThin(liveSettings, borderKey)
        else
            FallbackDamageMeterBorder(liveSettings)
        end
    end

    if not state and activeProfile then
        allBackups[activeProfile] = nil
    end

    if not skipRefresh then
        RefreshDamageMeterBorders()
    end
end

local function SetDamageMeterRoundThinBorders(state)
    ApplyDamageMeterRoundThinBorders(state)
end

local function GetDamageMeterRoundThinBorders()
    return EnsureVisibilityDB().roundThinDamageMeters == true
end

function addonTable.ApplyOakRoundThinDamageMetersIfEnabled(profileName)
    local db = EnsureVisibilityDB()
    local enabled = db.roundThinDamageMeters == true
    if db.roundThinDamageMeters == nil and not profileName then return end
    local activeProfile = GetActiveEllesmereProfileName(profileName)
    if enabled and activeProfile then
        db.roundThinDamageMeterBackups = db.roundThinDamageMeterBackups or {}
        db.roundThinDamageMeterBackups[activeProfile] = nil
    end
    ApplyDamageMeterRoundThinBorders(enabled, profileName)
end

local function RefreshEllesmereTrackingBars()
    local cdm = type(_G.EllesmereUICooldownManager) == "table" and _G.EllesmereUICooldownManager
    if cdm and type(cdm.BuildTrackedBuffBars) == "function" then
        pcall(cdm.BuildTrackedBuffBars)
    end
    if type(_G._ECME_Apply) == "function" then
        pcall(_G._ECME_Apply)
    elseif type(_G._ECME_ApplyVisibility) == "function" then
        pcall(_G._ECME_ApplyVisibility)
    end
    RefreshEllesmereOptionsPage()
end

local function ForEachTrackedBuffBarSpecStore(profileName, callback)
    local db = type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB
    local assignments = db and db.spellAssignments
    if type(assignments) ~= "table" then return end

    if type(assignments.specProfiles) == "table" then
        callback("legacy", assignments.specProfiles)
    end

    local activeProfile = GetActiveEllesmereProfileName(profileName)
    local profileStore = activeProfile
        and type(assignments.profiles) == "table"
        and assignments.profiles[activeProfile]
    if type(profileStore) == "table" and type(profileStore.specProfiles) == "table" then
        callback("profile", profileStore.specProfiles)
    end
end

local function ApplyTrackingBarRoundThinBorders(state, profileName, skipRefresh)
    local db = EnsureVisibilityDB()
    db.roundThinTrackingBars = state == true

    local activeProfile = GetActiveEllesmereProfileName(profileName) or "__default"
    db.roundThinTrackingBarBackups = db.roundThinTrackingBarBackups or {}
    local allBackups = db.roundThinTrackingBarBackups
    local profileBackup = allBackups[activeProfile]

    if state and type(profileBackup) ~= "table" then
        profileBackup = {}
        allBackups[activeProfile] = profileBackup
    end

    local borderKey = GetOakRoundThinBorderKey()
    ForEachTrackedBuffBarSpecStore(profileName, function(storeKey, specProfiles)
        if state then profileBackup[storeKey] = profileBackup[storeKey] or {} end
        for specKey, specData in pairs(specProfiles) do
            local bars = type(specData) == "table"
                and type(specData.trackedBuffBars) == "table"
                and specData.trackedBuffBars.bars
            if type(bars) == "table" then
                if state then profileBackup[storeKey][specKey] = profileBackup[storeKey][specKey] or {} end
                for index, settings in ipairs(bars) do
                    if type(settings) == "table" then
                        if state then
                            if type(profileBackup[storeKey][specKey][index]) ~= "table" then
                                profileBackup[storeKey][specKey][index] = {}
                                SaveBorderFields(profileBackup[storeKey][specKey][index], settings, OAK_TRACKING_BAR_BORDER_FIELDS)
                            end
                            ApplyTrackingBarRoundThin(settings, borderKey)
                        else
                            local backup = profileBackup
                                and profileBackup[storeKey]
                                and profileBackup[storeKey][specKey]
                                and profileBackup[storeKey][specKey][index]
                            RestoreBorderFieldsOrFallback(backup, settings, OAK_TRACKING_BAR_BORDER_FIELDS, FallbackTrackingBarBorder)
                        end
                    end
                end
            end
        end
    end)

    if not state then
        allBackups[activeProfile] = nil
    end

    if not skipRefresh then
        RefreshEllesmereTrackingBars()
    end
end

local function SetTrackingBarRoundThinBorders(state)
    ApplyTrackingBarRoundThinBorders(state)
end

local function GetTrackingBarRoundThinBorders()
    return EnsureVisibilityDB().roundThinTrackingBars == true
end

function addonTable.ApplyOakRoundThinTrackingBarsIfEnabled(profileName)
    local db = EnsureVisibilityDB()
    local enabled = db.roundThinTrackingBars == true
    if db.roundThinTrackingBars == nil and not profileName then return end
    local activeProfile = GetActiveEllesmereProfileName(profileName) or "__default"
    if enabled then
        db.roundThinTrackingBarBackups = db.roundThinTrackingBarBackups or {}
        db.roundThinTrackingBarBackups[activeProfile] = nil
    end
    ApplyTrackingBarRoundThinBorders(enabled, profileName)
end

local function HideFramePPBorders(frame)
    local PP = _G.EllesmereUI and _G.EllesmereUI.PP
    if not frame or not PP or type(PP.GetBorders) ~= "function" then return end
    local ppContainer = PP.GetBorders(frame)
    if not ppContainer then return end
    if type(PP.HideBorder) == "function" then
        pcall(PP.HideBorder, frame)
    end
    if ppContainer._top then ppContainer._top:SetAlpha(0) end
    if ppContainer._bottom then ppContainer._bottom:SetAlpha(0) end
    if ppContainer._left then ppContainer._left:SetAlpha(0) end
    if ppContainer._right then ppContainer._right:SetAlpha(0) end
end

local function FindFirstTextureRegion(frame)
    if not frame or not frame.GetRegions then return nil end
    local regions = { frame:GetRegions() }
    for _, region in ipairs(regions) do
        if region and region.AddMaskTexture then
            return region
        end
    end
end

ApplyStandaloneStatusBarRoundThin = function(statusbar, bgTexture)
    if not statusbar or not statusbar.GetStatusBarTexture then return false end
    EnsureOakRoundThinRenderer()
    if not addonTable.ApplyOakRoundThinBorderFrame then return false end

    HideFramePPBorders(statusbar)

    if addonTable.HasOakNativeCorners() then
        if addonTable.RemoveOakRoundThinCastTintInset then addonTable.RemoveOakRoundThinCastTintInset(statusbar) end
    elseif addonTable.ApplyOakRoundThinCastTintInset then
        addonTable.ApplyOakRoundThinCastTintInset(statusbar)
    end

    local borderFrame = statusbar._oakRoundThinStandaloneBorder
    if not borderFrame then
        borderFrame = CreateFrame("Frame", nil, statusbar)
        statusbar._oakRoundThinStandaloneBorder = borderFrame
    end
    borderFrame:ClearAllPoints()
    borderFrame:SetAllPoints(statusbar)
    borderFrame:SetFrameLevel((GetFrameLevelSafe(statusbar) or 0) + 8)
    borderFrame:EnableMouse(false)

    addonTable.ApplyOakRoundThinBorderFrame(borderFrame, 1, 0, 0, 0, 1, 0, 0, 0, 0, bgTexture)

    local auxParent = GetFrameParentSafe(bgTexture)
    if bgTexture and auxParent and auxParent ~= statusbar and addonTable.ApplyOakRoundThinMaskOnly then
        statusbar._oakRoundThinStandaloneMaskParent = auxParent
        addonTable.ApplyOakRoundThinMaskOnly(auxParent, bgTexture, auxParent)
    end
    return true
end

RemoveStandaloneStatusBarRoundThin = function(statusbar)
    if not statusbar then return end
    if statusbar._oakRoundThinStandaloneBorder and addonTable.HideOakRoundThinBorderFrame then
        addonTable.HideOakRoundThinBorderFrame(statusbar._oakRoundThinStandaloneBorder)
        statusbar._oakRoundThinStandaloneBorder:Hide()
    end
    if statusbar._oakRoundThinStandaloneMaskParent and addonTable.RemoveOakRoundThinMaskOnly then
        addonTable.RemoveOakRoundThinMaskOnly(statusbar._oakRoundThinStandaloneMaskParent)
    end
    if addonTable.RemoveOakRoundThinCastTintInset then
        addonTable.RemoveOakRoundThinCastTintInset(statusbar)
    end
    statusbar._oakRoundThinStandaloneMaskParent = nil
end

local function ForEachChildFrame(root, callback, depth)
    if not root or not root.GetChildren or (depth or 0) <= 0 then return end
    local children = GetFrameChildrenSafe(root)
    if not children then return end
    for _, child in ipairs(children) do
        if child then
            callback(child)
            ForEachChildFrame(child, callback, depth - 1)
        end
    end
end

local function ApplyEllesmereCastbarRoundThinLive(state)
    local root = _G.UIParent
    if not root then return end
    ForEachChildFrame(root, function(frame)
        local castbar = frame.Castbar
        if castbar and castbar.GetStatusBarTexture then
            local bg = FindFirstTextureRegion(GetFrameParentSafe(castbar))
            if state then
                ApplyStandaloneStatusBarRoundThin(castbar, bg)
            else
                RemoveStandaloneStatusBarRoundThin(castbar)
            end
        end
    end, 7)
end

local function EnsureEllesmereCastbarRoundThinHook()
    if type(_G._EUF_ReloadFrames) ~= "function" or _G._OAK_EUFCastbarRoundThinHooked then return end
    local originalReloadFrames = _G._EUF_ReloadFrames
    _G._EUF_ReloadFrames = function(...)
        local results = { originalReloadFrames(...) }
        if EnsureVisibilityDB().roundThinCastBars == true and _G.C_Timer and _G.C_Timer.After then
            _G.C_Timer.After(0, function()
                if EnsureVisibilityDB().roundThinCastBars ~= true then return end
                ApplyEllesmereCastbarRoundThinLive(true)
            end)
        end
        return unpack(results)
    end
    _G._OAK_EUFCastbarRoundThinHooked = true
end

local function RefreshEllesmereCastbarBorders()
    if addonTable.HasOakNativeCorners() then
        if type(_G._EUF_ReloadFrames) == "function" then _G._EUF_ReloadFrames() end
        return
    end
    EnsureEllesmereCastbarRoundThinHook()
    ApplyEllesmereCastbarRoundThinLive(EnsureVisibilityDB().roundThinCastBars == true)
    if _G.C_Timer and _G.C_Timer.After then
        _G.C_Timer.After(0, function()
            ApplyEllesmereCastbarRoundThinLive(EnsureVisibilityDB().roundThinCastBars == true)
        end)
    end
end

local function ApplyCastBarRoundThinBorders(state, profileName, skipRefresh)
    local db = EnsureVisibilityDB()
    db.roundThinCastBars = state == true

    local activeProfile = GetActiveEllesmereProfileName(profileName) or "__default"
    local profiles = type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.profiles
    local profile = activeProfile and profiles and profiles[activeProfile]
    local borderKey = GetOakRoundThinBorderKey()

    db.roundThinCastBarBackups = db.roundThinCastBarBackups or {}
    local allBackups = db.roundThinCastBarBackups
    local profileBackup = allBackups[activeProfile]
    if state and type(profileBackup) ~= "table" then
        profileBackup = {}
        allBackups[activeProfile] = profileBackup
    end

    local resourceBars = type(profile) == "table"
        and type(profile.addons) == "table"
        and profile.addons.EllesmereUIResourceBars
    local castSettings = type(resourceBars) == "table" and resourceBars.castBar
    if type(castSettings) == "table" then
        if state then
            if type(profileBackup.resourceCastBar) ~= "table" then
                profileBackup.resourceCastBar = {}
                SaveBorderFields(profileBackup.resourceCastBar, castSettings, OAK_RESOURCE_BORDER_FIELDS)
            end
            ApplyResourceRoundThin(castSettings, borderKey, true)
        else
            RestoreBorderFieldsOrFallback(profileBackup and profileBackup.resourceCastBar, castSettings, OAK_RESOURCE_BORDER_FIELDS, FallbackResourceBorder)
        end
    end

    local liveResourceBars = type(_G._ERB_AceDB) == "table" and type(_G._ERB_AceDB.profile) == "table" and _G._ERB_AceDB.profile
    local liveCastSettings = type(liveResourceBars) == "table" and liveResourceBars.castBar
    if type(liveCastSettings) == "table" and liveCastSettings ~= castSettings then
        if state then
            if type(profileBackup.liveResourceCastBar) ~= "table" then
                profileBackup.liveResourceCastBar = {}
                SaveBorderFields(profileBackup.liveResourceCastBar, liveCastSettings, OAK_RESOURCE_BORDER_FIELDS)
            end
            ApplyResourceRoundThin(liveCastSettings, borderKey, true)
        else
            RestoreBorderFieldsOrFallback(profileBackup and profileBackup.liveResourceCastBar, liveCastSettings, OAK_RESOURCE_BORDER_FIELDS, FallbackResourceBorder)
        end
    end

    if addonTable.HasOakNativeCorners() then
        local function ApplyUnitCastSettings(units)
            if type(units) ~= "table" then return end
            for _, key in ipairs(OAK_UNIT_FRAME_KEYS) do
                local settings = units[key]
                if type(settings) == "table" then
                    settings.castbarCornerRadius = state and addonTable.GetOakCornerRadius() or 0
                    if state and not _G.EllesmereUI.RoundedStyleOK(settings.castBorderStyle) then
                        settings.castBorderStyle = "solid"
                    end
                end
            end
        end
        ApplyUnitCastSettings(type(profile) == "table" and profile.addons and profile.addons.EllesmereUIUnitFrames)
        local unitAddon = _G.EllesmereUIUnitFrames
        ApplyUnitCastSettings(unitAddon and unitAddon.db and unitAddon.db.profile)
    end

    if not state and activeProfile then
        allBackups[activeProfile] = nil
    end

    if not skipRefresh then
        if type(_G._ERB_Apply) == "function" then pcall(_G._ERB_Apply) end
        RefreshEllesmereCastbarBorders()
        if not state then RefreshEllesmereBorderTargets() end
    end
end

local function SetCastBarRoundThinBorders(state)
    ApplyCastBarRoundThinBorders(state)
end

local function GetCastBarRoundThinBorders()
    return EnsureVisibilityDB().roundThinCastBars == true
end

function addonTable.ApplyOakRoundThinCastBarsIfEnabled(profileName)
    local db = EnsureVisibilityDB()
    local enabled = db.roundThinCastBars == true
    if db.roundThinCastBars == nil and not profileName then return end
    local activeProfile = GetActiveEllesmereProfileName(profileName) or "__default"
    if enabled and activeProfile then
        db.roundThinCastBarBackups = db.roundThinCastBarBackups or {}
        db.roundThinCastBarBackups[activeProfile] = nil
    end
    ApplyCastBarRoundThinBorders(enabled, profileName)
end

local function ApplyNameplateCastbarRoundThinToPlate(plate, state)
    if type(plate) ~= "table" then return end
    local castbar = plate.cast or plate.Castbar or plate.castbar
    if not castbar or not castbar.GetStatusBarTexture then return end
    if state then
        ApplyStandaloneStatusBarRoundThin(castbar, plate.castBG or plate.castBg or FindFirstTextureRegion(castbar))
    else
        RemoveStandaloneStatusBarRoundThin(castbar)
    end
end

local function ApplyNameplateHealthBackgroundRoundThinToPlate(plate, state)
    if type(plate) ~= "table" or not plate.health then return end

    local health = plate.health
    local squareBg = plate.healthBG or plate.healthBg or plate.HealthBG
    local roundedBg = health._oakRoundThinNameplateBackground

    if state then
        EnsureOakRoundThinRenderer()

        if roundedBg then roundedBg:Hide() end
        if squareBg and squareBg.Show then squareBg:Show() end
        if plate._oakRoundThinMaskedHealthBG
            and addonTable.HasOakRoundThinMaskOnly
            and addonTable.HasOakRoundThinMaskOnly(health) then return end

        local masked = squareBg and addonTable.ApplyOakRoundThinMaskOnly and addonTable.ApplyOakRoundThinMaskOnly(health, squareBg, health)
        if masked then
            plate._oakRoundThinMaskedHealthBG = true
            plate._oakRoundThinHiddenHealthBG = nil
        elseif squareBg and squareBg.Show then
            squareBg:Show()
            plate._oakRoundThinMaskedHealthBG = nil
            plate._oakRoundThinHiddenHealthBG = nil
        end
    else
        if addonTable.RemoveOakRoundThinMaskOnly then
            addonTable.RemoveOakRoundThinMaskOnly(health)
        end
        if roundedBg then roundedBg:Hide() end
        if (plate._oakRoundThinHiddenHealthBG or plate._oakRoundThinMaskedHealthBG) and squareBg and squareBg.Show then
            squareBg:Show()
        end
        plate._oakRoundThinHiddenHealthBG = nil
        plate._oakRoundThinMaskedHealthBG = nil
    end
end

local function ApplyNameplateRoundThinToPlate(plate, state)
    local native = addonTable.HasOakNativeCorners()
    ApplyNameplateHealthBackgroundRoundThinToPlate(plate, state and not native)
    if not native then ApplyNameplateCastbarRoundThinToPlate(plate, state) end
end

local function ApplyEllesmereNameplateRoundThinToUnit(unit, state)
    if not unit then return false end
    local ns = type(_G.EllesmereNameplates_NS) == "table" and _G.EllesmereNameplates_NS
    if not ns then return false end

    local plate = (type(ns.plates) == "table" and ns.plates[unit])
        or (type(ns.friendlyPlates) == "table" and ns.friendlyPlates[unit])
    if not plate and type(ns.friendlyPlates) == "table" then
        for _, candidate in pairs(ns.friendlyPlates) do
            if candidate and candidate.unit and UnitIsUnit and UnitIsUnit(candidate.unit, unit) then
                plate = candidate
                break
            end
        end
    end
    if not plate then return false end

    ApplyNameplateRoundThinToPlate(plate, state)
    return true
end

local function ApplyEllesmereNameplateRoundThinLive(state, skipSettingsRefresh)
    local ns = type(_G.EllesmereNameplates_NS) == "table" and _G.EllesmereNameplates_NS
    if not ns then return end

    if state == true and type(ns.db) == "table" and type(ns.db.profile) == "table" then
        ApplyNameplateRoundThin(ns.db.profile, GetOakRoundThinBorderKey())
    end

    if not skipSettingsRefresh and type(ns.RefreshAllSettings) == "function" then
        pcall(ns.RefreshAllSettings)
    elseif not skipSettingsRefresh and type(_G._ENP_RefreshAllSettings) == "function" then
        pcall(_G._ENP_RefreshAllSettings)
    elseif not skipSettingsRefresh then
        if type(ns.RefreshBorder) == "function" then pcall(ns.RefreshBorder) end
        if type(ns.RefreshBorderColor) == "function" then pcall(ns.RefreshBorderColor) end
    end

    for _, collection in ipairs({ ns.plates, ns.friendlyPlates }) do
        if type(collection) == "table" then
            for _, plate in pairs(collection) do
                ApplyNameplateRoundThinToPlate(plate, state)
            end
        end
    end
end

local function EnsureEllesmereNameplateRoundThinHook()
    local ns = type(_G.EllesmereNameplates_NS) == "table" and _G.EllesmereNameplates_NS
    if not ns or ns._oakRoundThinNameplateHooked then return end

    ns._oakRoundThinNameplateHooked = true

    local eventFrame = CreateFrame("Frame")
    eventFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_START")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_EMPOWER_START")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_STOP")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
    eventFrame:RegisterEvent("UNIT_SPELLCAST_EMPOWER_STOP")
    eventFrame:SetScript("OnEvent", function(_, event, unit)
        if EnsureVisibilityDB().roundThinNameplates ~= true then return end
        if unit and eventFrame._oakRoundThinUnits and eventFrame._oakRoundThinUnits[unit] then return end
        eventFrame._oakRoundThinUnits = eventFrame._oakRoundThinUnits or {}
        if unit then
            eventFrame._oakRoundThinUnits[unit] = true
        elseif eventFrame._oakRoundThinRefreshPending then
            return
        else
            eventFrame._oakRoundThinRefreshPending = true
        end

        if _G.C_Timer and _G.C_Timer.After then
            _G.C_Timer.After(0, function()
                if unit then
                    eventFrame._oakRoundThinUnits[unit] = nil
                    if not ApplyEllesmereNameplateRoundThinToUnit(unit, true) and event == "NAME_PLATE_UNIT_ADDED" then
                        ApplyEllesmereNameplateRoundThinLive(true, true)
                    end
                else
                    eventFrame._oakRoundThinRefreshPending = nil
                    ApplyEllesmereNameplateRoundThinLive(true, true)
                end
            end)
        else
            if unit then
                eventFrame._oakRoundThinUnits[unit] = nil
                if not ApplyEllesmereNameplateRoundThinToUnit(unit, true) and event == "NAME_PLATE_UNIT_ADDED" then
                    ApplyEllesmereNameplateRoundThinLive(true, true)
                end
            else
                eventFrame._oakRoundThinRefreshPending = nil
                ApplyEllesmereNameplateRoundThinLive(true, true)
            end
        end
    end)
    ns._oakRoundThinNameplateEventFrame = eventFrame
end

local function RefreshEllesmereNameplateBorders()
    EnsureEllesmereNameplateRoundThinHook()
    local enabled = EnsureVisibilityDB().roundThinNameplates == true
    ApplyEllesmereNameplateRoundThinLive(enabled)
    if _G.C_Timer and _G.C_Timer.After then
        _G.C_Timer.After(0, function()
            ApplyEllesmereNameplateRoundThinLive(EnsureVisibilityDB().roundThinNameplates == true, true)
        end)
    end
    RefreshEllesmereOptionsPage()
end

local function ApplyNameplateRoundThinBorders(state, profileName, skipRefresh)
    local db = EnsureVisibilityDB()
    db.roundThinNameplates = state == true

    local activeProfile = GetActiveEllesmereProfileName(profileName) or "__default"
    local profiles = type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.profiles
    local profile = activeProfile and profiles and profiles[activeProfile]
    local borderKey = GetOakRoundThinBorderKey()

    db.roundThinNameplateBackups = db.roundThinNameplateBackups or {}
    local allBackups = db.roundThinNameplateBackups
    local profileBackup = allBackups[activeProfile]
    if state and type(profileBackup) ~= "table" then
        profileBackup = {}
        allBackups[activeProfile] = profileBackup
    end

    local nameplates = type(profile) == "table"
        and type(profile.addons) == "table"
        and profile.addons.EllesmereUINameplates
    if type(nameplates) == "table" then
        if state then
            if type(profileBackup.profile) ~= "table" then
                profileBackup.profile = {}
                SaveBorderFields(profileBackup.profile, nameplates, OAK_NAMEPLATE_BORDER_FIELDS)
            end
            ApplyNameplateRoundThin(nameplates, borderKey)
        else
            RestoreBorderFieldsOrFallback(profileBackup and profileBackup.profile, nameplates, OAK_NAMEPLATE_BORDER_FIELDS, FallbackNameplateBorder, "customBorderTexture")
        end
    end

    local ns = type(_G.EllesmereNameplates_NS) == "table" and _G.EllesmereNameplates_NS
    local liveSettings = ns and type(ns.db) == "table" and type(ns.db.profile) == "table" and ns.db.profile
    if type(liveSettings) == "table" and liveSettings ~= nameplates then
        if state then
            if type(profileBackup.live) ~= "table" then
                profileBackup.live = {}
                SaveBorderFields(profileBackup.live, liveSettings, OAK_NAMEPLATE_BORDER_FIELDS)
            end
            ApplyNameplateRoundThin(liveSettings, borderKey)
        else
            RestoreBorderFieldsOrFallback(profileBackup and profileBackup.live, liveSettings, OAK_NAMEPLATE_BORDER_FIELDS, FallbackNameplateBorder, "customBorderTexture")
        end
    end

    if not state and activeProfile then
        allBackups[activeProfile] = nil
    end

    if not skipRefresh then
        RefreshEllesmereNameplateBorders()
    end
end

local function SetNameplateRoundThinBorders(state)
    ApplyNameplateRoundThinBorders(state)
end

local function GetNameplateRoundThinBorders()
    return EnsureVisibilityDB().roundThinNameplates == true
end

function addonTable.ApplyOakRoundThinNameplatesIfEnabled(profileName)
    local db = EnsureVisibilityDB()
    local enabled = db.roundThinNameplates == true
    if db.roundThinNameplates == nil and not profileName then return end
    ApplyNameplateRoundThinBorders(enabled, profileName)
end

local function ApplyBossFrameRoundThinBorders(state, profileName, skipRefresh)
    local db = EnsureVisibilityDB()
    db.roundThinBossFrames = state == true

    local activeProfile = GetActiveEllesmereProfileName(profileName)
    local profiles = type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.profiles
    local profile = activeProfile and profiles and profiles[activeProfile]
    if type(profile) ~= "table" then return end

    profile.addons = profile.addons or {}
    db.roundThinBossFrameBackups = db.roundThinBossFrameBackups or {}
    local allBackups = db.roundThinBossFrameBackups
    local profileBackup = allBackups[activeProfile]
    if state and type(profileBackup) ~= "table" then
        profileBackup = {}
        allBackups[activeProfile] = profileBackup
    end

    local borderKey = GetOakRoundThinBorderKey()
    local unitFrames = profile.addons.EllesmereUIUnitFrames
    local settings = type(unitFrames) == "table" and unitFrames.boss
    if type(settings) == "table" then
        if state then
            if type(profileBackup.profile) ~= "table" then
                profileBackup.profile = {}
                SaveBorderFields(profileBackup.profile, settings, OAK_UNIT_BORDER_FIELDS)
            end
            ApplyUnitRoundThin(settings, borderKey)
        else
            RestoreBorderFieldsOrFallback(profileBackup and profileBackup.profile, settings, OAK_UNIT_BORDER_FIELDS, FallbackUnitBorder)
        end
    end

    local unitFrameAddon = type(_G.EllesmereUIUnitFrames) == "table" and _G.EllesmereUIUnitFrames
    local liveUnitFrames = unitFrameAddon and type(unitFrameAddon.db) == "table" and type(unitFrameAddon.db.profile) == "table" and unitFrameAddon.db.profile
    local liveSettings = type(liveUnitFrames) == "table" and liveUnitFrames.boss
    if type(liveSettings) == "table" and liveSettings ~= settings then
        if state then
            if type(profileBackup.live) ~= "table" then
                profileBackup.live = {}
                SaveBorderFields(profileBackup.live, liveSettings, OAK_UNIT_BORDER_FIELDS)
            end
            ApplyUnitRoundThin(liveSettings, borderKey)
        else
            RestoreBorderFieldsOrFallback(profileBackup and profileBackup.live, liveSettings, OAK_UNIT_BORDER_FIELDS, FallbackUnitBorder)
        end
    end

    if not state and activeProfile then
        allBackups[activeProfile] = nil
    end

    if not skipRefresh then
        RefreshEllesmereBorderTargets()
    end
end

local function SetBossFrameRoundThinBorders(state)
    ApplyBossFrameRoundThinBorders(state)
end

local function GetBossFrameRoundThinBorders()
    return EnsureVisibilityDB().roundThinBossFrames == true
end

function addonTable.ApplyOakRoundThinBossFramesIfEnabled(profileName)
    local db = EnsureVisibilityDB()
    local enabled = db.roundThinBossFrames == true
    if db.roundThinBossFrames == nil and not profileName then return end
    ApplyBossFrameRoundThinBorders(enabled, profileName)
end

function addonTable.ApplyOakRoundedBorderPreferenceToProfile(profileName)
    if not profileName or profileName == "" then return end
    local db = EnsureVisibilityDB()
    local function HasBackup(key)
        local backups = db[key]
        local backup = type(backups) == "table" and (backups[profileName] or backups.__default)
        return type(backup) == "table" and next(backup) ~= nil
    end

    if db.roundThinBorders ~= nil or HasBackup("roundThinBorderBackups") then
        addonTable.ApplyOakRoundThinBordersIfEnabled(profileName)
    end
    if db.roundThinDamageMeters ~= nil or HasBackup("roundThinDamageMeterBackups") then
        addonTable.ApplyOakRoundThinDamageMetersIfEnabled(profileName)
    end
    if db.roundThinTrackingBars ~= nil or HasBackup("roundThinTrackingBarBackups") then
        addonTable.ApplyOakRoundThinTrackingBarsIfEnabled(profileName)
    end
    if db.roundThinCastBars ~= nil or HasBackup("roundThinCastBarBackups") then
        addonTable.ApplyOakRoundThinCastBarsIfEnabled(profileName)
    end
    if db.roundThinNameplates ~= nil or HasBackup("roundThinNameplateBackups") then
        addonTable.ApplyOakRoundThinNameplatesIfEnabled(profileName)
    end
    if db.roundThinBossFrames ~= nil or HasBackup("roundThinBossFrameBackups") then
        addonTable.ApplyOakRoundThinBossFramesIfEnabled(profileName)
    end
end

local function HideDBMSquareBorder(frame)
    local name = GetFrameNameSafe(frame)
    if type(name) ~= "string" then return end
    for _, suffix in ipairs({ "BarBorderTop", "BarBorderBottom", "BarBorderLeft", "BarBorderRight" }) do
        local texture = _G[name .. suffix]
        if texture and texture.Hide then texture:Hide() end
    end
end

local function ApplyDBMRoundThinBar(frame)
    local name = GetFrameNameSafe(frame)
    if type(name) ~= "string" or not name:match("^DBT_Bar_") then return false end
    local bar = _G[name .. "Bar"]
    if not bar or not bar.GetStatusBarTexture then return false end
    HideDBMSquareBorder(frame)
    return ApplyStandaloneStatusBarRoundThin(bar, _G[name .. "BarBackground"])
end

local function ApplyBigWigsRoundThinBar(frame)
    if not frame or not frame.candyBarBar or not frame.candyBarBar.GetStatusBarTexture then return false end
    if frame.candyBarBackdrop and frame.candyBarBackdrop.Hide then
        frame._oakRoundThinHiddenCandyBackdrop = true
        frame.candyBarBackdrop:Hide()
    end
    return ApplyStandaloneStatusBarRoundThin(frame.candyBarBar, frame.candyBarBackground)
end

local function RemoveBigWigsRoundThinBar(frame)
    if not frame then return end
    RemoveStandaloneStatusBarRoundThin(frame.candyBarBar)
    if frame._oakRoundThinHiddenCandyBackdrop and frame.candyBarBackdrop and frame.candyBarBackdrop.Show then
        frame.candyBarBackdrop:Show()
    end
    frame._oakRoundThinHiddenCandyBackdrop = nil
end

local function ApplyBossModRoundThinLive(state)
    local DBT = _G.DBT
    if type(DBT) == "table" and type(DBT.GetBarIterator) == "function" then
        local ok, iterator, tbl, key = pcall(DBT.GetBarIterator, DBT)
        if ok and iterator then
            while true do
                local barObj
                key, barObj = iterator(tbl, key)
                if key == nil then break end
                local dbmBar = key
                if type(dbmBar) == "table" and dbmBar.frame then
                    if state then
                        ApplyDBMRoundThinBar(dbmBar.frame)
                    else
                        local frameName = GetFrameNameSafe(dbmBar.frame)
                        RemoveStandaloneStatusBarRoundThin(type(frameName) == "string" and _G[frameName .. "Bar"] or nil)
                    end
                end
            end
        end
    end

    local root = _G.UIParent
    if not root then return end
    ForEachChildFrame(root, function(frame)
        local name = GetFrameNameSafe(frame)
        if type(name) == "string" and name:match("^DBT_Bar_") then
            local bar = _G[name .. "Bar"]
            if state then
                ApplyDBMRoundThinBar(frame)
            else
                RemoveStandaloneStatusBarRoundThin(bar)
            end
        elseif frame.candyBarBar then
            if state then
                ApplyBigWigsRoundThinBar(frame)
            else
                RemoveBigWigsRoundThinBar(frame)
            end
        end
    end, 7)
end

local function IsBossModRoundThinEnabled()
    if addonTable.IsForever then return false end
    return EnsureVisibilityDB().roundThinBossModBars == true
end

local bossModRoundThinRefreshSerial = 0

local function ScheduleBossModRoundThinRefresh()
    if _G.C_Timer and _G.C_Timer.After then
        bossModRoundThinRefreshSerial = bossModRoundThinRefreshSerial + 1
        local serial = bossModRoundThinRefreshSerial
        local function refreshIfCurrent()
            if serial ~= bossModRoundThinRefreshSerial then return end
            ApplyBossModRoundThinLive(IsBossModRoundThinEnabled())
        end
        _G.C_Timer.After(0, refreshIfCurrent)
        _G.C_Timer.After(0.2, refreshIfCurrent)
    else
        ApplyBossModRoundThinLive(IsBossModRoundThinEnabled())
    end
end

local BossModRoundThinMessageHandler = {}

local function HandleBigWigsRoundThinMessage(...)
    if not IsBossModRoundThinEnabled() then return end

    for index = 1, select("#", ...) do
        local value = select(index, ...)
        if type(value) == "table" and value.candyBarBar then
            if ApplyBigWigsRoundThinBar(value) then return end
        end
    end

    ScheduleBossModRoundThinRefresh()
end

local function EnsureBossModRoundThinHooks()
    local DBT = _G.DBT
    if type(DBT) == "table" and type(DBT.CreateBar) == "function" and not DBT._oakRoundThinCreateBarHooked then
        local originalCreateBar = DBT.CreateBar
        DBT.CreateBar = function(self, ...)
            local results = { originalCreateBar(self, ...) }
            if IsBossModRoundThinEnabled() and results[1] and results[1].frame then
                ApplyDBMRoundThinBar(results[1].frame)
            end
            return unpack(results)
        end
        DBT._oakRoundThinCreateBarHooked = true
    end
    if type(DBT) == "table" and type(DBT.ApplyStyle) == "function" and not DBT._oakRoundThinApplyStyleHooked then
        local originalApplyStyle = DBT.ApplyStyle
        DBT.ApplyStyle = function(self, ...)
            local results = { originalApplyStyle(self, ...) }
            if IsBossModRoundThinEnabled() then ScheduleBossModRoundThinRefresh() end
            return unpack(results)
        end
        DBT._oakRoundThinApplyStyleHooked = true
    end

    local messageBus = _G.BigWigsLoader
    if type(messageBus) == "table" and type(messageBus.RegisterMessage) == "function" and not BossModRoundThinMessageHandler._oakRegistered then
        local createdOK = pcall(messageBus.RegisterMessage, BossModRoundThinMessageHandler, "BigWigs_BarCreated", HandleBigWigsRoundThinMessage)
        local emphasizedOK = pcall(messageBus.RegisterMessage, BossModRoundThinMessageHandler, "BigWigs_BarEmphasized", HandleBigWigsRoundThinMessage)
        if createdOK and emphasizedOK then
            BossModRoundThinMessageHandler._oakRegistered = true
        end
    end
end

local function RefreshBossModRoundThinBorders()
    if addonTable.IsForever then return end
    EnsureBossModRoundThinHooks()
    ApplyBossModRoundThinLive(IsBossModRoundThinEnabled())
    if not IsBossModRoundThinEnabled() then
        local DBT = _G.DBT
        if type(DBT) == "table" and type(DBT.ApplyStyle) == "function" then
            pcall(DBT.ApplyStyle, DBT)
        end
    end
end

if not addonTable.IsForever then
    local BossModRoundThinLoadFrame = CreateFrame("Frame")
    BossModRoundThinLoadFrame:RegisterEvent("ADDON_LOADED")
    BossModRoundThinLoadFrame:SetScript("OnEvent", function(self, _, addonName)
        if addonName ~= "BigWigs_Plugins" then return end
        self:UnregisterEvent("ADDON_LOADED")
        if _G.C_Timer and _G.C_Timer.After then
            _G.C_Timer.After(0, RefreshBossModRoundThinBorders)
            _G.C_Timer.After(0.5, RefreshBossModRoundThinBorders)
        else
            RefreshBossModRoundThinBorders()
        end
    end)
end -- Retail boss-mod load watcher

local function SetBossModRoundThinBorders(state)
    if addonTable.IsForever then return end
    EnsureVisibilityDB().roundThinBossModBars = state == true
    RefreshBossModRoundThinBorders()
end

local function GetBossModRoundThinBorders()
    return EnsureVisibilityDB().roundThinBossModBars == true
end

function addonTable.ApplyOakRoundThinBossModBarsIfEnabled()
    if EnsureVisibilityDB().roundThinBossModBars ~= true then return end
    RefreshBossModRoundThinBorders()
end

local function IsBlizziRoundThinEnabled()
    if addonTable.IsForever then return false end
    return EnsureVisibilityDB().roundThinBlizziInterrupts == true
end

local function ApplyBlizziRoundThinBorderFrame(BIT, frame)
    if not BIT or not frame then return false end
    local UI = BIT.UI
    if addonTable.RegisterOakMedia then
        addonTable.RegisterOakMedia()
    elseif addonTable.RegisterOakFonts then
        addonTable.RegisterOakFonts()
    end
    if addonTable.RegisterOakRoundThinBorderRenderer then
        addonTable.RegisterOakRoundThinBorderRenderer()
    end

    local borderFrame = frame.borderOverlay
    if not borderFrame or not addonTable.ApplyOakRoundThinBorderFrame then return false end
    borderFrame:ClearAllPoints()
    borderFrame:SetAllPoints(frame)
    if borderFrame.SetBackdrop then borderFrame:SetBackdrop(nil) end

    local bitDB = BIT.db or {}
    addonTable.ApplyOakRoundThinBorderFrame(
        borderFrame,
        1,
        bitDB.borderColorR or 0,
        bitDB.borderColorG or 0,
        bitDB.borderColorB or 0,
        bitDB.borderColorA or 1,
        0, 0, 0, 0
    )

    if frame.iconBorderOverlay then
        if frame.iconBorderOverlay.SetBackdrop then frame.iconBorderOverlay:SetBackdrop(nil) end
        if addonTable.HideOakRoundThinBorderFrame then
            addonTable.HideOakRoundThinBorderFrame(frame.iconBorderOverlay)
        end
    end

    frame._effectiveBorderSize = 0
    if frame._iconS and UI and type(UI.ApplyBarContentInset) == "function" then
        UI:ApplyBarContentInset(frame)
    end
    return true
end

local function EnsureBlizziRoundThinHook()
    local BIT = _G.BIT
    if type(BIT) ~= "table" or type(BIT.UI) ~= "table" or type(BIT.UI.ApplyBorderToFrame) ~= "function" then return end
    local UI = BIT.UI
    if UI._oakRoundThinApplyBorderHooked then return end

    local originalApplyBorderToFrame = UI.ApplyBorderToFrame
    UI._oakRoundThinOriginalApplyBorderToFrame = originalApplyBorderToFrame
    UI.ApplyBorderToFrame = function(self, frame, ...)
        if IsBlizziRoundThinEnabled() then
            if ApplyBlizziRoundThinBorderFrame(BIT, frame) then
                return
            end
        end

        if frame and frame.borderOverlay and addonTable.HideOakRoundThinBorderFrame then
            addonTable.HideOakRoundThinBorderFrame(frame.borderOverlay)
        end
        return originalApplyBorderToFrame(self, frame, ...)
    end
    UI._oakRoundThinApplyBorderHooked = true
end

local function RefreshBlizziRoundThinBorders()
    if addonTable.IsForever then return end
    EnsureBlizziRoundThinHook()
    local BIT = _G.BIT
    if type(BIT) == "table" and type(BIT.UI) == "table" and type(BIT.UI.ApplyBorderToAll) == "function" then
        pcall(BIT.UI.ApplyBorderToAll, BIT.UI)
    end
end

local function SetBlizziRoundThinBorders(state)
    if addonTable.IsForever then return end
    EnsureVisibilityDB().roundThinBlizziInterrupts = state == true
    RefreshBlizziRoundThinBorders()
end

local function GetBlizziRoundThinBorders()
    return EnsureVisibilityDB().roundThinBlizziInterrupts == true
end

function addonTable.ApplyOakRoundThinBlizziInterruptsIfEnabled()
    if EnsureVisibilityDB().roundThinBlizziInterrupts ~= true then return end
    RefreshBlizziRoundThinBorders()
end

local function SetAllRoundedBorders(state)
    state = state == true
    SetEllesmereRoundThinBorders(state)
    SetCastBarRoundThinBorders(state)
    SetNameplateRoundThinBorders(state)
    SetBossFrameRoundThinBorders(state)
    SetTrackingBarRoundThinBorders(state)
    SetBossModRoundThinBorders(state)
    addonTable.SetOakInterruptCorners(state)
    SetDamageMeterRoundThinBorders(state)
    if addonTable.SetOakRoundThinDragonRidingBorders then
        addonTable.SetOakRoundThinDragonRidingBorders(state)
    end
end

local function GetAllRoundedBorders()
    return GetEllesmereRoundThinBorders()
        and GetCastBarRoundThinBorders()
        and GetNameplateRoundThinBorders()
        and GetBossFrameRoundThinBorders()
        and GetTrackingBarRoundThinBorders()
        and (addonTable.IsForever or GetBossModRoundThinBorders())
        and (addonTable.IsForever or addonTable.GetOakInterruptCorners())
        and GetDamageMeterRoundThinBorders()
        and addonTable.GetOakRoundThinDragonRidingBorders
        and (addonTable.IsForever or addonTable.GetOakRoundThinDragonRidingBorders())
end

local function RefreshEllesmereUnitFrameSettings()
    local ns = type(_G.EllesmereUIUnitFrames) == "table" and _G.EllesmereUIUnitFrames
    if ns and type(ns.UpdateFrameVisibility) == "function" then
        pcall(ns.UpdateFrameVisibility)
    end
    RefreshEllesmereOptionsPage()
end

local function SyncEllesmerePlayerFrameState()
    local db = EnsureVisibilityDB()
    if db.playerFrameHidden ~= nil then
        return db.playerFrameHidden == true
    end

    local playerHidden = GetEllesmereUnitHideNoTarget("player")
    local petHidden = GetEllesmereUnitHideNoTarget("pet")
    if playerHidden ~= nil or petHidden ~= nil then
        local enabled = playerHidden == true and petHidden == true
        db.playerFrameHidden = enabled
        return enabled
    end
    return false
end

local function SetEllesmerePlayerFrame(state)
    local db = EnsureVisibilityDB()
    db.playerFrameHidden = state == true
    db.petFrameHidden = state == true
    local unitFrames = GetEllesmereAddonProfile("EllesmereUIUnitFrames", true)
    if unitFrames then
        unitFrames.player = unitFrames.player or {}
        unitFrames.pet = unitFrames.pet or {}
        if state == true then
            SetEllesmereHideNoTargetOption(unitFrames.player, true)
            SetEllesmereHideNoTargetOption(unitFrames.pet, true)
        else
            SetEllesmereVisibilityAlways(unitFrames.player)
            SetEllesmereVisibilityAlways(unitFrames.pet)
        end
        RefreshEllesmereUnitFrameSettings()
    end
    if addonTable.RefreshVisibilityCheckboxes then
        addonTable.RefreshVisibilityCheckboxes()
    end
end

local function GetEllesmerePlayerFrame()
    return SyncEllesmerePlayerFrameState()
end

local function RefreshEllesmereActionBars()
    local EAB = type(_G.EllesmereUIActionBars) == "table" and _G.EllesmereUIActionBars
    if EAB then
        if type(EAB.RefreshRuntimeVisibility) == "function" then pcall(EAB.RefreshRuntimeVisibility, EAB) end
        if type(EAB.RefreshMouseover) == "function" then pcall(EAB.RefreshMouseover, EAB) end
        if type(EAB.ApplyCombatVisibility) == "function" then pcall(EAB.ApplyCombatVisibility, EAB) end
        if type(EAB.UpdateHousingVisibility) == "function" then pcall(EAB.UpdateHousingVisibility, EAB) end
    end
    RefreshEllesmereOptionsPage()
end

local function SetEllesmereActionBars(state)
    EnsureVisibilityDB().actionBarsHidden = state == true
    local actionBars = GetEllesmereAddonProfile("EllesmereUIActionBars", true)
    if not actionBars then return end

    actionBars.mouseoverShowAll = state == true
    actionBars.bars = actionBars.bars or {}
    local alwaysVisibleSpecialBars = {
        ExtraActionButton = true,
        QueueStatus = true,
    }
    for key, settings in pairs(actionBars.bars) do
        if type(settings) == "table" then
            if alwaysVisibleSpecialBars[key] then
                settings.barVisibility = "always"
                settings.mouseoverEnabled = false
                settings.alwaysHidden = false
                settings.combatHideEnabled = false
                settings.combatShowEnabled = false
                settings.mouseoverAlpha = settings._savedBarAlpha or settings.mouseoverAlpha or 1
            else
                local visibility = settings.barVisibility or "always"
                local isEnabled = settings.enabled ~= false and visibility ~= "never" and settings.alwaysHidden ~= true
                if isEnabled then
                    SetEllesmereHideNoTargetOption(settings, false)
                    if addonTable.IsForever then
                        addonTable.SetForeverActionBarVisibility(settings, state)
                    elseif state then
                        settings.barVisibility = "mouseover"
                        settings.mouseoverEnabled = true
                        settings.alwaysHidden = false
                        settings.combatHideEnabled = false
                        settings.combatShowEnabled = false
                        if settings._savedBarAlpha == nil then settings._savedBarAlpha = settings.mouseoverAlpha or 1 end
                        settings.mouseoverAlpha = 0
                    else
                        settings.barVisibility = "always"
                        settings.mouseoverEnabled = false
                        settings.mouseoverAlpha = settings._savedBarAlpha or 1
                    end
                elseif key == "PetBar" or key == "StanceBar" then
                    settings.alwaysHidden = true
                    settings.barVisibility = "never"
                    settings.mouseoverEnabled = false
                end
            end
        end
    end
    RefreshEllesmereActionBars()
    if addonTable.RefreshEllesmereSpecialActionBarVisibility then
        addonTable.RefreshEllesmereSpecialActionBarVisibility()
    end
end

local function GetEllesmereActionBars()
    local actionBars = GetEllesmereAddonProfile("EllesmereUIActionBars")
    local bars = actionBars and actionBars.bars
    if type(bars) == "table" then
        local found = false
        for key, settings in pairs(bars) do
            if type(settings) == "table"
                and key ~= "ExtraActionButton"
                and key ~= "QueueStatus" then
                local visibility = settings.barVisibility or "always"
                local isEnabled = settings.enabled ~= false and visibility ~= "never" and settings.alwaysHidden ~= true
                if isEnabled then
                    found = true
                    if visibility ~= "mouseover" then
                        EnsureVisibilityDB().actionBarsHidden = false
                        return false
                    end
                end
            end
        end
        if found then
            EnsureVisibilityDB().actionBarsHidden = true
            return true
        end
    end
    return EnsureVisibilityDB().actionBarsHidden == true
end

local function GetEllesmereChatAddon()
    if _G.EllesmereUI and _G.EllesmereUI.Lite and _G.EllesmereUI.Lite.GetAddon then
        local addon = _G.EllesmereUI.Lite.GetAddon("EllesmereUIChat", true)
        if addon then return addon end
    end
    return nil
end

local function RefreshEllesmereChat()
    local ECHAT = GetEllesmereChatAddon()
    if ECHAT then
        if type(ECHAT.ApplyBackground) == "function" then pcall(ECHAT.ApplyBackground) end
        if type(ECHAT.ApplyFonts) == "function" then pcall(ECHAT.ApplyFonts) end
        if type(ECHAT.RefreshVisibility) == "function" then pcall(ECHAT.RefreshVisibility) end
        if type(ECHAT.ResetIdleTimer) == "function" then pcall(ECHAT.ResetIdleTimer) end
    end
    RefreshEllesmereOptionsPage()
end

local function SetEllesmereChatBackground(state)
    local visibility = EnsureVisibilityDB()
    visibility.chatBackgroundHidden = state == true
    local chat = GetEllesmereAddonProfile("EllesmereUIChat", true)
    local config = chat and (chat.chat or {})
    if chat then
        chat.chat = config
    end

    local function ApplyChatBackgroundConfig(settings)
        if type(settings) ~= "table" then return false end
        settings.bgAlpha = state and 0 or 0.5
        settings.idleFadeStrength = state and 100 or 40
        return true
    end

    local changed = ApplyChatBackgroundConfig(config)
    local ECHAT = GetEllesmereChatAddon()
    if ECHAT and type(ECHAT.DB) == "function" then
        local ok, liveConfig = pcall(ECHAT.DB)
        if ok and type(liveConfig) == "table" and liveConfig ~= config then
            changed = ApplyChatBackgroundConfig(liveConfig) or changed
        end
    end

    if changed then
        RefreshEllesmereChat()
    end
end

local function GetEllesmereChatBackground()
    local visibility = EnsureVisibilityDB()
    if visibility.chatBackgroundHidden ~= nil then
        return visibility.chatBackgroundHidden == true
    end

    local chat = GetEllesmereAddonProfile("EllesmereUIChat")
    local config = chat and chat.chat
    if not config then
        local ECHAT = GetEllesmereChatAddon()
        if ECHAT and type(ECHAT.DB) == "function" then
            local ok, liveConfig = pcall(ECHAT.DB)
            if ok then config = liveConfig end
        end
    end
    if type(config) == "table" then
        local hidden = (config.bgAlpha or 0.5) <= 0.01
            and (config.idleFadeStrength or 40) >= 100
        visibility.chatBackgroundHidden = hidden
        return hidden
    end
    return false
end

local function RefreshEllesmereCDM()
    local cdm = type(_G.EllesmereUICooldownManager) == "table" and _G.EllesmereUICooldownManager
    if cdm and type(cdm.CDMApplyVisibility) == "function" then
        pcall(cdm.CDMApplyVisibility)
    elseif type(_G._ECME_ApplyVisibility) == "function" then
        pcall(_G._ECME_ApplyVisibility)
    end
    RefreshEllesmereOptionsPage()
end

local function GetEllesmereResourceBarsProfile()
    if type(_G._ERB_AceDB) == "table" and type(_G._ERB_AceDB.profile) == "table" then
        return _G._ERB_AceDB.profile
    end
    return GetEllesmereAddonProfile("EllesmereUIResourceBars")
end

local function RefreshEllesmereResourceBars()
    if type(_G._ERB_Apply) == "function" then
        pcall(_G._ERB_Apply)
    end
    RefreshEllesmereOptionsPage()
end

local function SetEllesmereResourceBarsVisibility(state)
    local profile = GetEllesmereResourceBarsProfile()
    if type(profile) ~= "table" then return end

    for _, key in ipairs({ "health", "primary", "secondary" }) do
        local settings = profile[key]
        if type(settings) == "table" then
            settings.visibility = "always"
            SetEllesmereHideNoTargetOption(settings, state)
        end
    end
    RefreshEllesmereResourceBars()
end

local function GetEllesmereResourceBarsVisibility()
    local profile = GetEllesmereResourceBarsProfile()
    if type(profile) ~= "table" then return nil end

    local found = false
    for _, key in ipairs({ "health", "primary", "secondary" }) do
        local settings = profile[key]
        if type(settings) == "table" then
            found = true
            if settings.visHideNoTarget ~= true then return false end
        end
    end
    if found then return true end
    return nil
end

local function SetEllesmereCDM(state)
    EnsureVisibilityDB().cdmFading = state == true
    if not addonTable.IsForever then
        local cdm = GetEllesmereAddonProfile("EllesmereUICooldownManager", true)
        local bars = cdm and cdm.cdmBars and cdm.cdmBars.bars
        if type(bars) == "table" then
            local wanted = { cooldowns = true, utility = true, buffs = true }
            for _, key in ipairs({ "cooldowns", "utility", "buffs" }) do
                if type(bars[key]) == "table" then
                    bars[key].barVisibility = "always"
                    SetEllesmereHideNoTargetOption(bars[key], state)
                end
            end
            for _, bar in ipairs(bars) do
                if type(bar) == "table" and wanted[bar.key] then
                    bar.barVisibility = "always"
                    SetEllesmereHideNoTargetOption(bar, state)
                end
            end
            RefreshEllesmereCDM()
        end
    end

    SetEllesmereResourceBarsVisibility(state)
end

local function GetEllesmereCDM()
    local resourceHidden = GetEllesmereResourceBarsVisibility()
    if addonTable.IsForever then
        if resourceHidden ~= nil then
            EnsureVisibilityDB().cdmFading = resourceHidden
            return resourceHidden
        end
        return EnsureVisibilityDB().cdmFading == true
    end
    local cdm = GetEllesmereAddonProfile("EllesmereUICooldownManager")
    local bars = cdm and cdm.cdmBars and cdm.cdmBars.bars
    if type(bars) == "table" then
        local seen = { cooldowns = false, utility = false, buffs = false }
        for _, key in ipairs({ "cooldowns", "utility", "buffs" }) do
            if type(bars[key]) == "table" then
                if bars[key].visHideNoTarget ~= true then
                    EnsureVisibilityDB().cdmFading = false
                    return false
                end
                seen[key] = true
            end
        end
        for _, bar in ipairs(bars) do
            if type(bar) == "table" and seen[bar.key] ~= nil then
                if bar.visHideNoTarget ~= true then
                    EnsureVisibilityDB().cdmFading = false
                    return false
                end
                seen[bar.key] = true
            end
        end
        for _, key in ipairs({ "cooldowns", "utility", "buffs" }) do
            if not seen[key] then
                EnsureVisibilityDB().cdmFading = false
                return false
            end
        end
        if resourceHidden == false then
            EnsureVisibilityDB().cdmFading = false
            return false
        end
        EnsureVisibilityDB().cdmFading = true
        return true
    end
    if resourceHidden ~= nil then
        EnsureVisibilityDB().cdmFading = resourceHidden
        return resourceHidden
    end
    return EnsureVisibilityDB().cdmFading == true
end

local function MigrateLegacyHealthVisibilityToEllesmere()
    local db = EnsureVisibilityDB()
    local enabled = db.smartPlayerPetVisibility == true or db.showPlayerWhenInjured == true
    if enabled then
        local unitFrames = GetEllesmereAddonProfile("EllesmereUIUnitFrames", true)
        local settings = unitFrames and unitFrames.player
        if type(settings) ~= "table" then return end

        settings.showWhenHealthMissing = true
        RefreshEllesmereUnitFrameSettings()
    end

    db.smartPlayerPetVisibility = nil
    db.showPlayerWhenInjured = nil
    db.foreverSmartPlayerVisibilityMatch = nil
end

local function SetEllesmereSmartPlayer(state)
    local unitFrames = GetEllesmereAddonProfile("EllesmereUIUnitFrames", true)
    if not unitFrames then return end
    unitFrames.player = unitFrames.player or {}
    unitFrames.player.showWhenHealthMissing = state == true
    RefreshEllesmereUnitFrameSettings()
end

local function GetEllesmereSmartPlayer()
    local unitFrames = GetEllesmereAddonProfile("EllesmereUIUnitFrames")
    local settings = unitFrames and unitFrames.player
    return type(settings) == "table" and settings.showWhenHealthMissing == true
end

local function GetEllesmerePlayerVisibilitySelection()
    local unitFrames = GetEllesmereAddonProfile("EllesmereUIUnitFrames")
    local settings = unitFrames and unitFrames.player
    local EUI = type(_G.EllesmereUI) == "table" and _G.EllesmereUI
    if type(settings) ~= "table" or not EUI or type(EUI.GetVisibilitySelection) ~= "function" then
        return nil
    end
    return EUI.GetVisibilitySelection(settings, "barVisibility", true)
end

local function SetEllesmerePlayerGroupVisibility(state)
    local db = EnsureVisibilityDB()
    db.showPlayerInParty = nil

    local unitFrames = GetEllesmereAddonProfile("EllesmereUIUnitFrames", true)
    if not unitFrames then return end
    unitFrames.player = unitFrames.player or {}

    local settings = unitFrames.player
    local EUI = type(_G.EllesmereUI) == "table" and _G.EllesmereUI
    if not EUI or type(EUI.GetVisibilitySelection) ~= "function"
        or type(EUI.SetVisibilitySelection) ~= "function" then
        return
    end

    local selection = EUI.GetVisibilitySelection(settings, "barVisibility", true)
    if state == true then
        -- Match EUI's own checklist behavior: group conditions combine with
        -- existing conditions, replace exclusive values, and clear their
        -- opposite Hide lanes.
        for key in pairs(selection) do
            if not (EUI.VIS_COMBINABLE_KEYS and EUI.VIS_COMBINABLE_KEYS[key]) then
                selection[key] = nil
            end
        end
        selection.in_raid = true
        selection.in_party = true
        selection.hide_in_raid = nil
        selection.hide_in_party = nil
    else
        selection.in_raid = nil
        selection.in_party = nil
        if not next(selection) then selection.always = true end
    end

    EUI.SetVisibilitySelection(settings, "barVisibility", selection)
    RefreshEllesmereUnitFrameSettings()
    if addonTable.RefreshVisibilityCheckboxes then
        addonTable.RefreshVisibilityCheckboxes()
    end
end

local function GetEllesmerePlayerGroupVisibility()
    local selection = GetEllesmerePlayerVisibilitySelection()
    return selection and selection.in_raid == true and selection.in_party == true or false
end

local function SetEllesmereChatLineFade(state)
    local db = EnsureVisibilityDB()
    db.chatLineFade = state == true
    if state == true then
        db.disableChatFade = false
    end
    if addonTable.RefreshEllesmereChatLineFade then
        addonTable.RefreshEllesmereChatLineFade()
    end
    RefreshEllesmereOptionsPage()
    if addonTable.RefreshVisibilityCheckboxes then
        addonTable.RefreshVisibilityCheckboxes()
    end
end

local function GetEllesmereChatLineFade()
    local db = EnsureVisibilityDB()
    return db.chatLineFade == true and db.disableChatFade ~= true
end

local function SetEllesmereDisableChatFade(state)
    local db = EnsureVisibilityDB()
    db.disableChatFade = state == true
    if state == true then
        db.chatLineFade = false
    end
    if addonTable.RefreshEllesmereChatLineFade then
        addonTable.RefreshEllesmereChatLineFade()
    end
    RefreshEllesmereOptionsPage()
    if addonTable.RefreshVisibilityCheckboxes then
        addonTable.RefreshVisibilityCheckboxes()
    end
end

local function GetEllesmereDisableChatFade()
    return EnsureVisibilityDB().disableChatFade == true
end

local function SetEllesmereTooltipAnchor(state)
    EnsureVisibilityDB().tooltipAnchor = false
    if addonTable.RefreshEllesmereTooltipAnchor then
        addonTable.RefreshEllesmereTooltipAnchor()
    end
end

local function GetEllesmereTooltipAnchor()
    return false
end

local function SetUnitframes(state)
    SetEllesmerePlayerFrame(state)
end

local function GetUnitframes()
    return GetEllesmerePlayerFrame()
end

local function SetMouseover(state)
    SetEllesmereActionBars(state)
end

local function GetMouseover()
    return GetEllesmereActionBars()
end

local function SetChatBackgroundHidden(state)
    SetEllesmereChatBackground(state)
end

local function GetChatBackgroundHidden()
    return GetEllesmereChatBackground()
end

local function SetCDMFading(state)
    SetEllesmereCDM(state)
end

local function GetCDMFading()
    return GetEllesmereCDM()
end

local function SetAllHidden(state)
    SetUnitframes(state)
    SetMouseover(state)
    SetChatBackgroundHidden(state)
    SetCDMFading(state)
    SetEllesmereSmartPlayer(state)
    SetEllesmerePlayerGroupVisibility(state)
    SetEllesmereChatLineFade(state)
    SetEllesmereTooltipAnchor(state)
    EnsureVisibilityDB().allHidden = state == true
end

local function GetAllHidden()
    local baseState = GetUnitframes() and GetMouseover() and GetChatBackgroundHidden() and GetCDMFading()
    return baseState and GetEllesmereSmartPlayer() and GetEllesmerePlayerGroupVisibility() and GetEllesmereChatLineFade() and GetEllesmereTooltipAnchor()
end

function addonTable.ApplyOakInstallerVisibilityTweaks(options)
    options = type(options) == "table" and options or {}
    if options.unitFrames ~= nil then SetUnitframes(options.unitFrames) end
    if options.actionBars ~= nil then SetMouseover(options.actionBars) end
    if options.chat ~= nil then SetChatBackgroundHidden(options.chat) end
    if options.cdm ~= nil then SetCDMFading(options.cdm) end
    if options.unitFrames == false then
        SetEllesmerePlayerGroupVisibility(false)
    elseif options.showPlayerInGroup ~= nil then
        SetEllesmerePlayerGroupVisibility(options.showPlayerInGroup)
    end
    if options.chatLineFade ~= nil then SetEllesmereChatLineFade(options.chatLineFade) end
    if options.disableChatFade ~= nil then SetEllesmereDisableChatFade(options.disableChatFade) end
end

function addonTable.ApplyOakInstallerRoundedBorders(options)
    options = type(options) == "table" and options or {}
    if options.all ~= nil then SetAllRoundedBorders(options.all) end
end

function addonTable.ApplyOakFirstInstallDefaults()
    SetEllesmereSmartPlayer(true)
    SetErrorMessagesHidden(true)
    SetWMarkerMouseoverFade(true)
    SetWMarkerFadedAlpha(WMARKER_DEFAULT_FADED_ALPHA)

    if addonTable.SetOakChatLineFadeDelay then
        addonTable.SetOakChatLineFadeDelay(10)
    end
    if addonTable.SetOakDBMHugeBarAnchoringEnabled then
        addonTable.SetOakDBMHugeBarAnchoringEnabled(true)
    end
    if addonTable.SetOakDragonRidingAnchoringEnabled then
        addonTable.SetOakDragonRidingAnchoringEnabled(true)
    end
    if addonTable.SetOakEllesmereMythicForcesEnabled then
        addonTable.SetOakEllesmereMythicForcesEnabled(true)
    end
    if addonTable.SetOakRoundThinChatBorders then
        addonTable.SetOakRoundThinChatBorders(false)
    end
end

function addonTable.ApplyOakVisibilityDefaults()
    SetAllHidden(true)
    if addonTable.IsForever then SetMouseover(false) end
    addonTable.ApplyOakFirstInstallDefaults()
    SetAllRoundedBorders(true)
end

-- ==========================================
-- BUILD THE UI PAGE
-- ==========================================
function addonTable.BuildVisibilityUI(parentFrame)
    local Title = parentFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    Title:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", 15, -16)
    Title:SetJustifyH("LEFT")
    Title:SetText(cWrap .. "Visibility/Tweaks|r")

    local Desc = parentFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    Desc:SetPoint("TOPLEFT", Title, "BOTTOMLEFT", 0, -6)
    Desc:SetPoint("TOPRIGHT", parentFrame, "TOPRIGHT", -15, -10)
    Desc:SetFontObject("GameFontHighlightSmall")
    Desc:SetJustifyH("LEFT")
    Desc:SetText("Tune OakUI's Ellesmere visibility and fade behavior.")

    local checkboxes = {}
    local function AddTooltip(frame, title, tooltip)
        if not tooltip or tooltip == "" then return end
        frame:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(title, 1, 0.82, 0, 1, true)
            GameTooltip:AddLine(tooltip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        frame:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end

    local function AddOption(text, updateFunc, getStateFunc, tooltip, x, y, width, requiresReload)
        local afterUpdate
        if requiresReload then
            afterUpdate = function()
                if addonTable.ShowReloadPrompt then
                    addonTable.ShowReloadPrompt("A UI reload is required to finish applying this Ellesmere visibility change.")
                end
            end
        end
        local cb, lbl = MakeVisibilityCheckbox(parentFrame, cWrap .. text .. "|r", updateFunc, getStateFunc, afterUpdate)
        cb:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", x, y)
        lbl:SetFontObject("GameFontHighlightSmall")
        lbl:SetWidth((width or 215) - 32)
        lbl:SetJustifyH("LEFT")
        if lbl.SetWordWrap then lbl:SetWordWrap(false) end
        AddTooltip(cb, text, tooltip)
        AddTooltip(lbl, text, tooltip)
        table.insert(checkboxes, cb)
        return cb
    end

    local function AddSlider(text, updateFunc, getValueFunc, tooltip, x, y, width, minValue, maxValue, valueStep, valueSuffix, displayScale)
        minValue = tonumber(minValue) or 0
        maxValue = tonumber(maxValue) or 1
        valueStep = tonumber(valueStep) or 0.05
        valueSuffix = valueSuffix or "%"
        displayScale = tonumber(displayScale) or 1
        local label = parentFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", x, y)
        label:SetText(cWrap .. text .. "|r")

        local valueLabel = parentFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        valueLabel:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", x + (width or 215) - 32, y)
        valueLabel:SetJustifyH("RIGHT")

        local slider = CreateFrame("Slider", nil, parentFrame, "OptionsSliderTemplate")
        slider:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", x, y - 18)
        slider:SetWidth(width or 215)
        slider:SetHeight(16)
        slider:SetMinMaxValues(minValue, maxValue)
        slider:SetValueStep(valueStep)
        slider:SetObeyStepOnDrag(true)
        slider:SetValue(getValueFunc())
        if slider.Low then slider.Low:SetText(tostring(math.floor(minValue * displayScale + 0.5)) .. valueSuffix) end
        if slider.High then slider.High:SetText(tostring(math.floor(maxValue * displayScale + 0.5)) .. valueSuffix) end
        if slider.Text then slider.Text:SetText("") end

        local function RefreshValueLabel(value)
            local displayValue = math.floor((value or minValue) * displayScale + 0.5)
            valueLabel:SetText(tostring(displayValue) .. valueSuffix)
        end

        slider:SetScript("OnValueChanged", function(self, value)
            RefreshValueLabel(value)
            updateFunc(value)
        end)
        RefreshValueLabel(getValueFunc())
        AddTooltip(slider, text, tooltip)
        AddTooltip(label, text, tooltip)
        return slider
    end

    local function AddSection(text, x, y, width)
        local section = parentFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        section:SetPoint("TOPLEFT", parentFrame, "TOPLEFT", x, y)
        section:SetWidth(width or 465)
        section:SetJustifyH("LEFT")
        section:SetText(cWrap .. text .. "|r")
        return section
    end

    local leftX, rightX = 15, 255
        local colWidth = 225
        local rowGap = -30
        local roundedRowGap = -26

        AddOption("Apply All", SetAllHidden, GetAllHidden, nil, 300, -23, 150, true)

        AddSection("Visibility", leftX, -78)
        AddOption("Hide Unit Frames", SetUnitframes, GetUnitframes, "Hides Player/Pet without a target. Smart Player controls EllesmereUI's native Player health reveal separately. Disabling this sets Player/Pet Visibility to Always. Requires a UI reload to finish applying.", leftX, -98, colWidth, true)
        AddOption("Hide Cooldown Manager", SetCDMFading, GetCDMFading, addonTable.IsForever
            and "Toggles Ellesmere's Resource Bars between Always and Hide without Target."
            or "Toggles Ellesmere's Cooldown Manager and Resource Bars Visibility Options between None and Hide without Target.", rightX, -98, colWidth)
        AddOption("Hide Action Bars", SetMouseover, GetMouseover, "Toggles Ellesmere's Action Bar Visibility between Always and Mouseover. Requires a UI reload to finish applying.", leftX, -98 + rowGap, colWidth, true)
        AddOption("Hide Chat", SetChatBackgroundHidden, GetChatBackgroundHidden, "Toggles Ellesmere's Chat Settings to make a transparent background and fade. Requires a UI reload to finish applying.", rightX, -98 + rowGap, colWidth, true)
        AddOption("Chat Line Fade", SetEllesmereChatLineFade, GetEllesmereChatLineFade, "Uses Blizzard's per-line fading to hide chat lines instead of Ellesmere's entire chat fade.", leftX, -98 + rowGap * 2, colWidth)
        AddSlider("Chat Line Fade Delay", addonTable.SetOakChatLineFadeDelay, addonTable.GetOakChatLineFadeDelay, "Controls how long each chat line stays visible before it begins fading. This adjusts EUI's active chat profile delay.", rightX, -158, colWidth, 1, 120, 1, "s")
        AddOption("Smart Player", SetEllesmereSmartPlayer, GetEllesmereSmartPlayer, "Directly toggles EllesmereUI Unit Frames > Player > Visibility > Show When Health Missing.", leftX, -198, colWidth)
        AddOption("Hide Error Messages", SetErrorMessagesHidden, GetErrorMessagesHidden, "Suppresses most red UI error text from UIErrorsFrame, useful for GSE macro spam. Important errors like full bags, full quest log, dead player/pet, and LFG boot/teleport messages still show.", rightX, -198, colWidth)
        AddOption("Disable Chat Fade", SetEllesmereDisableChatFade, GetEllesmereDisableChatFade, "Turns off OakUI chat line fade and sets Ellesmere's Idle Fade Strength to 0 so chat stays visible.", leftX, -228, colWidth)

        AddSection("Tweaks", leftX, -260)
        AddOption("Show Player In Group", SetEllesmerePlayerGroupVisibility, GetEllesmerePlayerGroupVisibility, "Toggles Ellesmere's Player Visibility conditions for In Raid Group and In Party without changing the other conditions or Match Mode.", leftX, -280, colWidth)
        if not addonTable.IsForever then
            AddOption("OakUI DBM Anchoring", addonTable.SetOakDBMHugeBarAnchoringEnabled, addonTable.GetOakDBMHugeBarAnchoringEnabled, "Keeps OakUI's DBM Large bars positioned above the target frame. Turn this off to customize DBM's own bar position without OakUI reapplying it.", rightX, -280, colWidth)
            AddOption("OakUI Dragon Riding Anchoring", addonTable.SetOakDragonRidingAnchoringEnabled, addonTable.GetOakDragonRidingAnchoringEnabled, "Keeps Dragon Riding attached to the Class Resource bar even if EUI misses the saved anchor. Turn this off to customize Dragon Riding's position through EUI.", leftX, -310, colWidth)
            local mplusForcesCheckbox = AddOption("M+ Enemy Forces", addonTable.SetOakEllesmereMythicForcesEnabled, addonTable.GetOakEllesmereMythicForcesEnabled, "OakUI-only: shows each enemy's Mythic+ forces percentage in OakUI's nameplate font to the right of the enemy cast bar. The default text size is 15; use the resize icon for Size and X/Y offset controls. It is active only inside an active Mythic+ key.", leftX, -340, colWidth)
            if addonTable.BuildOakEllesmereMythicForcesCog then
                addonTable.BuildOakEllesmereMythicForcesCog(parentFrame, mplusForcesCheckbox)
            end
        end
        if IsWMarkerAvailable() then
            AddOption("wMarker Mouseover Fade", SetWMarkerMouseoverFade, GetWMarkerMouseoverFade, "Fades wMarker when the mouse is away and restores its normal alpha when you move over it.", rightX, -310, colWidth)
            AddSlider("wMarker Faded Opacity", SetWMarkerFadedAlpha, GetWMarkerFadedAlpha, "Controls how visible wMarker remains while the mouse is away. 0% is invisible; 100% disables the visual fade.", rightX, -338, colWidth, 0, 1, 0.05, "%", 100)
        end
        AddSection("Rounded Borders", leftX, -364)
        AddOption("All Rounded Borders", SetAllRoundedBorders, GetAllRoundedBorders, "Toggles the rounded-border options used by OakUI default installs. Chat Windows and legacy Blizzi Interrupts remain separate opt-ins.", leftX, -386, colWidth)
        if not addonTable.IsForever then
            AddOption("Blizzi Interrupts", SetBlizziRoundThinBorders, GetBlizziRoundThinBorders, "Applies the OakUI round thin renderer to Blizzi Party Tools interrupt bars. Turning it off immediately falls back to Blizzi's own border settings.", rightX, -386, colWidth)
        end
        AddOption("EUI Frames/Bars", SetEllesmereRoundThinBorders, GetEllesmereRoundThinBorders, "Uses EUI native Corner Radius for Resource Bars, Unit Frames, and Raid/Party Frames. Solid, Glow, and Shadow styles are preserved.", leftX, -386 + roundedRowGap, colWidth)
        AddOption("Damage Meters", SetDamageMeterRoundThinBorders, GetDamageMeterRoundThinBorders, "Sets EUI native Corner Radius on Damage Meter rows and windows. Turning it off makes the corners square.", rightX, -386 + roundedRowGap, colWidth)
        AddOption("Cast Bars", SetCastBarRoundThinBorders, GetCastBarRoundThinBorders, "Sets EUI native Corner Radius on unit-frame and resource cast bars. Solid, Glow, and Shadow styles are preserved.", leftX, -386 + roundedRowGap * 2, colWidth)
        AddOption("Boss Frames", SetBossFrameRoundThinBorders, GetBossFrameRoundThinBorders, "Sets EUI native Corner Radius on boss frames without enabling the full EUI Frames/Bars option.", rightX, -386 + roundedRowGap * 2, colWidth)
        AddOption("Nameplates", SetNameplateRoundThinBorders, GetNameplateRoundThinBorders, "Uses EUI native Corner Radius for nameplates, including their cast bars on supported EUI versions. Disables Wrap Border Around Castbar while enabled.", leftX, -386 + roundedRowGap * 3, colWidth)
        if not addonTable.IsForever then
            AddOption("Boss Mods", SetBossModRoundThinBorders, GetBossModRoundThinBorders, "Applies removable OakUI very thin rounded borders to live DBM and BigWigs timer bars.", rightX, -386 + roundedRowGap * 3, colWidth)
        end
        AddOption("Tracking Bars", SetTrackingBarRoundThinBorders, GetTrackingBarRoundThinBorders, "Sets EUI native Corner Radius on Tracking Bars. Turning it off restores their previous border style and makes the corners square.", leftX, -386 + roundedRowGap * 4, colWidth)
        if not addonTable.IsForever then
            AddOption("Dragon Riding", addonTable.SetOakRoundThinDragonRidingBorders, addonTable.GetOakRoundThinDragonRidingBorders, "Applies the OakUI very thin rounded border to Ellesmere's Dragon Riding bar cluster. The border follows the bars when EUI rebuilds or reanchors them.", rightX, -386 + roundedRowGap * 4, colWidth)
        end
        AddOption("Chat Windows", addonTable.SetOakRoundThinChatBorders, addonTable.GetOakRoundThinChatBorders, "Opt-in: applies the OakUI very thin rounded border to Blizzard chat windows. This is independent of Hide Chat and is disabled by default. The change applies immediately.", leftX, -386 + roundedRowGap * 5, colWidth)
        if not addonTable.IsForever then
            AddOption("EUI Interrupts", addonTable.SetOakInterruptCorners, addonTable.GetOakInterruptCorners, "Uses EUI's native rounded renderer and OakUI's shared Corner Radius for Interrupt Tracker bars. Turning it off restores EUI's own borders.", rightX, -386 + roundedRowGap * 5, colWidth)
        end

        local radiusPreview = addonTable.CreateOakCornerPreview(parentFrame, rightX, -548, colWidth)
        AddSlider("Corner Radius", function(value)
            radiusPreview:UpdateRadius(value)
            addonTable.SetOakCornerRadius(value, true)
        end, addonTable.GetOakCornerRadius, "Sets the radius for all enabled rounded-border elements. 0 gives square corners. Requires a reload; small bars clamp to fit.", leftX, -548, colWidth, 0, 16, 1, "")

        parentFrame.UpdateVisibilityCheckboxes = function()
            for _, cb in ipairs(checkboxes) do cb:UpdateState() end
        end
        addonTable.RefreshVisibilityCheckboxes = function()
            if parentFrame:IsShown() then
                parentFrame:UpdateVisibilityCheckboxes()
            end
        end

        parentFrame:UpdateVisibilityCheckboxes()
    parentFrame:SetScript("OnShow", function(self)
        self:UpdateVisibilityCheckboxes()
    end)
end

-- Repair only OakUI imports, once per profile; later user choices stay intact.
local function MigrateForeverGamepadHiding()
    if not addonTable.IsForever then return end
    local euiDB = _G.EllesmereUIDB
    if type(euiDB) ~= "table" or type(euiDB.profiles) ~= "table" then return end
    local db = EnsureVisibilityDB()
    db.foreverGamepadHideFixed = db.foreverGamepadHideFixed or {}
    db.foreverExtraBarsFixed = db.foreverExtraBarsFixed or {}
    local roles = OakUI_DB.layoutTransform and OakUI_DB.layoutTransform.ellesmereProfileRoles or {}
    local dps = addonTable.GetOakSyncedRoleProfileName("dps")
    local heals = addonTable.GetOakSyncedRoleProfileName("heals")
    for name, profile in pairs(euiDB.profiles) do
        if (not db.foreverGamepadHideFixed[name] or not db.foreverExtraBarsFixed[name])
            and type(profile) == "table" and type(profile.addons) == "table"
            and (roles[name] or name == dps or name == heals
                or name == "OakUI Tank/DPS" or name == "OakUI Healer") then
            local changed = false
            local repairGamepad = not db.foreverGamepadHideFixed[name]
            if repairGamepad then
                changed = addonTable.ClearForeverImportedGamepadHiding(profile.addons)
            end
            if not db.foreverExtraBarsFixed[name] then
                changed = addonTable.RepairForeverExtraActionBars(profile.addons) or changed
            end
            if name == euiDB.activeProfile then
                local live = GetEllesmereResourceBarsProfile()
                if repairGamepad and live and live.castBar and live.castBar.gamepadHide == true then
                    live.castBar.gamepadHide = false
                    changed = true
                end
                if changed then
                    RefreshEllesmereActionBars()
                    RefreshEllesmereResourceBars()
                    RefreshEllesmereUnitFrameSettings()
                end
            end
            db.foreverGamepadHideFixed[name] = true
            db.foreverExtraBarsFixed[name] = true
        end
    end
end

local CleanupFrame = CreateFrame("Frame")
CleanupFrame:RegisterEvent("PLAYER_LOGIN")
CleanupFrame:SetScript("OnEvent", function(self)
    C_Timer.After(1, function()
        MigrateForeverGamepadHiding()
        MigrateLegacyHealthVisibilityToEllesmere()
        addonTable.ApplyOakInterruptCornersIfEnabled()
        if addonTable.ApplyOakDamageMeterRowLayout then
            pcall(addonTable.ApplyOakDamageMeterRowLayout)
        end
        if addonTable.ApplyOakRoundThinBordersIfEnabled then
            pcall(addonTable.ApplyOakRoundThinBordersIfEnabled)
        end
        if addonTable.ApplyOakRoundThinDamageMetersIfEnabled then
            pcall(addonTable.ApplyOakRoundThinDamageMetersIfEnabled)
        end
        if addonTable.ApplyOakRoundThinTrackingBarsIfEnabled then
            pcall(addonTable.ApplyOakRoundThinTrackingBarsIfEnabled)
        end
        if addonTable.ApplyOakRoundThinCastBarsIfEnabled then
            pcall(addonTable.ApplyOakRoundThinCastBarsIfEnabled)
        end
        if addonTable.ApplyOakRoundThinNameplatesIfEnabled then
            pcall(addonTable.ApplyOakRoundThinNameplatesIfEnabled)
        end
        if addonTable.ApplyOakEllesmereMythicForcesIfEnabled then
            pcall(addonTable.ApplyOakEllesmereMythicForcesIfEnabled)
        end
        if addonTable.ApplyOakRoundThinBossFramesIfEnabled then
            pcall(addonTable.ApplyOakRoundThinBossFramesIfEnabled)
        end
        if addonTable.ApplyOakRoundThinBossModBarsIfEnabled then
            pcall(addonTable.ApplyOakRoundThinBossModBarsIfEnabled)
        end
        if addonTable.ApplyOakRoundThinDragonRidingIfEnabled then
            pcall(addonTable.ApplyOakRoundThinDragonRidingIfEnabled)
        end
        if addonTable.ApplyOakRoundThinChatBordersIfEnabled then
            pcall(addonTable.ApplyOakRoundThinChatBordersIfEnabled)
        end
        local visibility = EnsureVisibilityDB()
        if visibility.chatBackgroundHidden ~= nil then
            pcall(SetChatBackgroundHidden, visibility.chatBackgroundHidden)
        end
        if addonTable.ApplyOakRoundThinBlizziInterruptsIfEnabled then
            pcall(addonTable.ApplyOakRoundThinBlizziInterruptsIfEnabled)
        end
        if addonTable.ApplyOakErrorMessageVisibility then
            pcall(addonTable.ApplyOakErrorMessageVisibility)
        end
    end)
    self:UnregisterEvent("PLAYER_LOGIN")
end)

if addonTable.IsForever then return end

WMarkerFadeWatcher = CreateFrame("Frame")
WMarkerFadeWatcher:RegisterEvent("ADDON_LOADED")
WMarkerFadeWatcher:RegisterEvent("PLAYER_LOGIN")
WMarkerFadeWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
WMarkerFadeWatcher:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" and loadedAddon ~= "wMarker" then return end
    ApplyWMarkerMouseoverFade()
end)
WMarkerFadeWatcher:SetScript("OnUpdate", function(self, elapsed)
    UpdateWMarkerFadeAnimations(elapsed)
    local wMarkerAce = _G.wMarkerAce
    local raidActive = wMarkerAce and wMarkerAce.raidMain and wMarkerAce.raidMain._oakWMarkerFadeStart
    local worldActive = wMarkerAce and wMarkerAce.worldMain and wMarkerAce.worldMain._oakWMarkerFadeStart
    if not raidActive and not worldActive then self:Hide() end
end)
WMarkerFadeWatcher:Hide()
