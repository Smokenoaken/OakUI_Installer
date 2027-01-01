local addonName, addonTable = ...

local BASE_WIDTH = 2560
local BASE_HEIGHT = 1440
local BASE_UI_SCALE = 0.64

local PRESETS = {
    { key = "native", label = "OakUI Native", desc = "2560x1440 at 0.64.", width = 2560, height = 1440, scale = 0.64 },
    { key = "1080p", label = "1080p OakUI 0.64", desc = "1920x1080 at 0.64.", width = 1920, height = 1080, scale = 0.64 },
    { key = "1080p_0711", label = "1080p Pixel Perfect 0.711", desc = "1920x1080 at 0.711.", width = 1920, height = 1080, scale = 0.711 },
    { key = "1080p_compact", label = "1080p Compact 0.533", desc = "1920x1080 at 0.533.", width = 1920, height = 1080, scale = 0.533 },
    { key = "uw2560_oak", label = "2560x1080 Ultrawide 0.64", desc = "2560x1080 at 0.64.", width = 2560, height = 1080, scale = 0.64 },
    { key = "1440p_pp", label = "1440p Pixel Perfect", desc = "2560x1440 at 0.533.", width = 2560, height = 1440, scale = 0.533 },
    { key = "uw3440_oak", label = "3440 Ultrawide 0.64", desc = "3440x1440 at 0.64.", width = 3440, height = 1440, scale = 0.64 },
    { key = "uw3440_pp", label = "3440 Ultrawide Pixel Perfect 0.533", desc = "3440x1440 at 0.533.", width = 3440, height = 1440, scale = 0.533 },
    { key = "4k_064", label = "4K OakUI 0.64", desc = "3840x2160 at 0.64.", width = 3840, height = 2160, scale = 0.64 },
    { key = "4k_0533", label = "4K OakUI 0.533", desc = "3840x2160 at 0.533.", width = 3840, height = 2160, scale = 0.533 },
    { key = "4k", label = "4K Pixel Perfect 0.356", desc = "3840x2160 at 0.356.", width = 3840, height = 2160, scale = 0.356 },
    { key = "uw_oak", label = "5120 Super Ultrawide 0.64", desc = "5120x1440 at 0.64.", width = 5120, height = 1440, scale = 0.64 },
    { key = "uw_pp", label = "5120 Super Ultrawide Pixel Perfect 0.533", desc = "5120x1440 at 0.533.", width = 5120, height = 1440, scale = 0.533 },
}

local PRESET_BY_KEY = {}
for _, preset in ipairs(PRESETS) do
    PRESET_BY_KEY[preset.key] = preset
end
PRESET_BY_KEY["1080p_oak"] = PRESET_BY_KEY["1080p"]

local activePresetKey = "native"
local UI_BASE_HEIGHT = 768
local DAMAGE_METER_HALF_WIDTH = 127.5
local EDGE_MARGIN = 0
local EDGE_MARGIN_BY_PRESET = {
    ["1080p"] = 0,
    ["1080p_0711"] = 0,
}
local RAID_FRAME_KEY = "RF_RaidFrames"
local DRAGON_RIDING_KEY = "EDR_Cluster"
local DRAGON_RIDING_TARGET_KEY = "ERB_ClassResource"
local RAID_FRAME_CLAMP_PRESETS = {
    ["1080p"] = true,
    ["1080p_oak"] = true,
    ["1080p_0711"] = true,
    ["1080p_compact"] = true,
    ["uw2560_oak"] = true,
}
local EXTRA_FRAMES_CONTAINER_NAME = "ERFExtraFramesContainer"
local EXTRA_FRAMES_GAP = 5
local DEFAULT_MINIMAP_SIZE = 253
local QUEST_TRACKER_KEY = "EQT_Tracker"
local QUEST_TRACKER_WIDTH = 290
local QUEST_TRACKER_MIN_HEIGHT = 150
local QUEST_TRACKER_MAX_HEIGHT = 1200
local QUEST_TRACKER_GAP_BELOW_MINIMAP = 2
local QUEST_TRACKER_GAP_ABOVE_METERS = 6
local QUEST_TRACKER_RETRY_DELAY = 2
local QUEST_TRACKER_MAX_TRIES = 10
local BOTTOM_BAR_HEIGHT = 25
local QUEUE_STATUS_CORNER_INSET = 22
local DBM_HUGE_TARGET_AURA_CLEARANCE = 22
local DBM_HUGE_BAR_TARGET_GAP = 16
local DBM_HUGE_SCALE_GAP_NUDGE_MAX = 3
local DBM_HUGE_VISUAL_WIDTH_INSET = 4
local DBM_HUGE_VISUAL_X_NUDGE = -3
local DAMAGE_METER_VISIBLE_ROWS = {
    [1] = 5, -- Overall Damage Done
    [2] = 5, -- Damage Done
    [3] = 3, -- Healing Done
}
local DAMAGE_METER_ROW_LAYOUT_VERSION = 2

local function EnsureDB()
    if not OakUI_DB then OakUI_DB = {} end
    OakUI_DB.layoutTransform = OakUI_DB.layoutTransform or {}
    return OakUI_DB.layoutTransform
end

local function GetActiveEllesmereProfileName()
    local EUI = _G.EllesmereUI
    if EUI and type(EUI.GetActiveProfileName) == "function" then
        local ok, profileName = pcall(EUI.GetActiveProfileName)
        if ok then return profileName end
    end
    return type(_G.EllesmereUIDB) == "table" and (_G.EllesmereUIDB.activeProfile or _G.EllesmereUIDB.profile)
end

local function DefaultRoleProfileName(role)
    if addonTable.GetOakEllesmereRoleProfileName then
        return addonTable.GetOakEllesmereRoleProfileName(role)
    end
    return role == "heals" and "OakUI Healer" or "OakUI Tank/DPS"
end

local function RememberProfileRole(profileName, role)
    if not profileName or (role ~= "dps" and role ~= "heals") then return end
    local db = EnsureDB()
    db.ellesmereProfileRoles = db.ellesmereProfileRoles or {}
    db.ellesmereProfileRoles[profileName] = role
end

local function GetProfileRole(profileName)
    if not profileName then return nil end
    local roles = OakUI_DB and OakUI_DB.layoutTransform and OakUI_DB.layoutTransform.ellesmereProfileRoles
    if type(roles) == "table" and roles[profileName] then return roles[profileName] end
    if profileName == DefaultRoleProfileName("heals") then return "heals" end
    if profileName == DefaultRoleProfileName("dps") then return "dps" end
end

local function IsTankDPSProfile(profileName, role)
    if role == "dps" then return true end
    if role == "heals" then return false end
    return GetProfileRole(profileName) == "dps"
end

local function IsActiveEllesmereProfile(profileName)
    if not profileName or profileName == "" then return true end
    return GetActiveEllesmereProfileName() == profileName
end

local function EnsureEllesmereMovementAlertProfile()
    local getter = _G._EUI_MovementAlert_DB
    if type(getter) == "function" then
        local ok, movementDB = pcall(getter)
        if ok and type(movementDB) == "table" and type(movementDB.profile) == "table" then
            if type(movementDB.profile.movementAlert) ~= "table" then
                movementDB.profile.movementAlert = {}
            end
            return true
        end
    end

    local euiDB = _G.EllesmereUIDB
    local profileName = GetActiveEllesmereProfileName()
    local profile = type(euiDB) == "table"
        and type(euiDB.profiles) == "table"
        and profileName
        and euiDB.profiles[profileName]
    if type(profile) ~= "table" then return false end

    profile.addons = profile.addons or {}
    profile.addons.EllesmereUIQoL = profile.addons.EllesmereUIQoL or {}
    if type(profile.addons.EllesmereUIQoL.movementAlert) ~= "table" then
        profile.addons.EllesmereUIQoL.movementAlert = {}
    end
    return true
end

local function GetPreset(key)
    return PRESET_BY_KEY[key or activePresetKey] or PRESET_BY_KEY.native
end

local function GetCurrentUIScale()
    local dbScale = type(_G.EllesmereUIDB) == "table" and tonumber(_G.EllesmereUIDB.ppUIScale)
    if dbScale and dbScale > 0 then return dbScale end

    if UIParent and type(UIParent.GetScale) == "function" then
        local ok, scale = pcall(UIParent.GetScale, UIParent)
        scale = ok and tonumber(scale)
        if scale and scale > 0 then return scale end
    end

    if type(GetCVar) == "function" then
        local scale = tonumber(GetCVar("uiScale"))
        if scale and scale > 0 then return scale end
    end

    return BASE_UI_SCALE
end

local function GetCVarValue(name)
    if C_CVar and type(C_CVar.GetCVar) == "function" then
        local ok, value = pcall(C_CVar.GetCVar, name)
        if ok and value and value ~= "" then return value end
    end
    if type(GetCVar) == "function" then
        local ok, value = pcall(GetCVar, name)
        if ok and value and value ~= "" then return value end
    end
end

local function ParseResolutionText(value)
    if type(value) ~= "string" then return nil, nil end
    local width, height = value:match("(%d+)%s*[xX]%s*(%d+)")
    width, height = tonumber(width), tonumber(height)
    if width and width > 0 and height and height > 0 then
        return width, height
    end
end

local function GetIndexedScreenResolution()
    if type(GetCurrentResolution) ~= "function" or type(GetScreenResolutions) ~= "function" then
        return nil, nil
    end

    local okIndex, index = pcall(GetCurrentResolution)
    index = okIndex and tonumber(index)
    if not index or index <= 0 then return nil, nil end

    local resolutions = { pcall(GetScreenResolutions) }
    if not resolutions[1] then return nil, nil end

    local resolution = resolutions[index + 1]
    return ParseResolutionText(resolution)
end

local function GetCurrentPhysicalResolution()
    local width, height
    if type(GetPhysicalScreenSize) == "function" then
        local ok, physW, physH = pcall(GetPhysicalScreenSize)
        if ok then
            width, height = tonumber(physW), tonumber(physH)
        end
    end

    if width and width > 0 and height and height > 0 then
        return math.floor(width + 0.5), math.floor(height + 0.5)
    end

    for _, cvarName in ipairs({ "gxResolution", "gxFullscreenResolution" }) do
        local width, height = ParseResolutionText(GetCVarValue(cvarName))
        if width and height then
            return math.floor(width + 0.5), math.floor(height + 0.5)
        end
    end

    local indexedWidth, indexedHeight = GetIndexedScreenResolution()
    if indexedWidth and indexedHeight then
        return math.floor(indexedWidth + 0.5), math.floor(indexedHeight + 0.5)
    end

    local windowedWidth, windowedHeight = ParseResolutionText(GetCVarValue("gxWindowedResolution"))
    if windowedWidth and windowedHeight then
        return math.floor(windowedWidth + 0.5), math.floor(windowedHeight + 0.5)
    end

    if type(GetScreenWidth) == "function" and type(GetScreenHeight) == "function" then
        width, height = tonumber(GetScreenWidth()), tonumber(GetScreenHeight())
    end

    if not width or width <= 0 or not height or height <= 0 then
        return nil, nil
    end

    return math.floor(width + 0.5), math.floor(height + 0.5)
end

local function ResolutionScore(preset, width, height)
    if not width or not height then return math.huge end
    local presetWidth = tonumber(preset and preset.width) or BASE_WIDTH
    local presetHeight = tonumber(preset and preset.height) or BASE_HEIGHT
    local aspect = width / height
    local presetAspect = presetWidth / presetHeight
    local aspectScore = math.abs(aspect - presetAspect) * 10000
    local heightScore = math.abs(height - presetHeight)
    local widthScore = math.abs(width - presetWidth) * 0.25
    return aspectScore + heightScore + widthScore
end

local function DetectRecommendedPreset()
    local width, height = GetCurrentPhysicalResolution()
    if not width or not height then
        return GetPreset("native"), { width = nil, height = nil, scale = GetCurrentUIScale() }
    end

    local userScale = GetCurrentUIScale()
    local bestPreset, bestResolutionScore, bestScaleScore
    for _, preset in ipairs(PRESETS) do
        local resolutionScore = ResolutionScore(preset, width, height)
        local scaleScore = math.abs(userScale - (tonumber(preset.scale) or BASE_UI_SCALE))
        if not bestPreset
            or resolutionScore < bestResolutionScore - 0.001
            or (math.abs(resolutionScore - bestResolutionScore) <= 0.001 and scaleScore < bestScaleScore)
        then
            bestPreset = preset
            bestResolutionScore = resolutionScore
            bestScaleScore = scaleScore
        end
    end

    return bestPreset or GetPreset("native"), { width = width, height = height, scale = userScale }
end

local function SameResolution(preset, width, height)
    return type(preset) == "table"
        and tonumber(preset.width) == tonumber(width)
        and tonumber(preset.height) == tonumber(height)
end

function addonTable.GetOakRecommendedLayoutPreset()
    return DetectRecommendedPreset()
end

function addonTable.GetOakLayoutPresetGroups()
    local recommended, detected = DetectRecommendedPreset()
    local recommendedGroup = {}
    local alternatives = {}
    for _, preset in ipairs(PRESETS) do
        if detected and detected.width and detected.height and SameResolution(preset, detected.width, detected.height) then
            recommendedGroup[#recommendedGroup + 1] = preset
        elseif recommended and SameResolution(preset, recommended.width, recommended.height) then
            recommendedGroup[#recommendedGroup + 1] = preset
        else
            alternatives[#alternatives + 1] = preset
        end
    end
    if #recommendedGroup == 0 and recommended then
        recommendedGroup[1] = recommended
    end
    return recommendedGroup, alternatives, detected, recommended
end

-- Set while an install is under way. Only an install may set the UI scale;
-- updating a part keeps the scale the player has now.
local installSetsScale

local function StoreLayoutPreset(preset)
    activePresetKey = preset.key
    local db = EnsureDB()
    db.preset = preset.key
    db.width = preset.width
    db.height = preset.height
    db.scale = preset.scale
    return preset
end

function addonTable.SetOakLayoutPreset(key)
    installSetsScale = true
    EnsureDB().fit = nil
    return StoreLayoutPreset(GetPreset(key))
end

function addonTable.GetOakLayoutPresetByKey(key)
    return GetPreset(key)
end

function addonTable.GetOakLayoutPreset()
    local db = OakUI_DB and OakUI_DB.layoutTransform
    return GetPreset((db and db.preset) or activePresetKey)
end

-- The screen is always 768 / scale units high, and as wide as its shape makes it.
local function UiCoordWidth(preset)
    local width, height = GetCurrentPhysicalResolution()
    if not width or not height then
        width = tonumber(preset and preset.width) or BASE_WIDTH
        height = tonumber(preset and preset.height) or BASE_HEIGHT
    end
    local scale = tonumber(preset and preset.scale) or BASE_UI_SCALE
    if scale <= 0 then scale = BASE_UI_SCALE end
    return UI_BASE_HEIGHT / scale * width / height
end

local function LayoutSizeScaleForPreset(preset)
    local scale = tonumber(preset and preset.scale) or BASE_UI_SCALE
    if scale <= 0 then scale = BASE_UI_SCALE end
    return BASE_UI_SCALE / scale
end

local function ComputeDamageMeterOffsetX(preset)
    preset = preset or addonTable.GetOakLayoutPreset()
    return UiCoordWidth(preset) / 2 - DAMAGE_METER_HALF_WIDTH
end

local ComputeDamageMeterHeightForRows

local function EdgeMarginForPreset(preset)
    preset = preset or addonTable.GetOakLayoutPreset()
    local presetMargin = preset and EDGE_MARGIN_BY_PRESET[preset.key]
    if presetMargin ~= nil then return presetMargin end
    return EDGE_MARGIN
end

local function PatchMinimapPosition(profile)
    local margin = EdgeMarginForPreset()
    local minimap = profile
        and profile.addons
        and profile.addons.EllesmereUIMinimap
        and profile.addons.EllesmereUIMinimap.minimap
    if type(minimap) ~= "table" then return false end

    minimap.position = {
        point = "TOPRIGHT",
        relPoint = "TOPRIGHT",
        x = -margin,
        y = -margin,
    }
    return true
end

local function GetProfileMinimapSize(profile)
    local minimap = profile
        and profile.addons
        and profile.addons.EllesmereUIMinimap
        and profile.addons.EllesmereUIMinimap.minimap
    return tonumber(type(minimap) == "table" and minimap.mapSize) or DEFAULT_MINIMAP_SIZE
end

local function PatchQueueStatusPosition(profile, preset)
    local actionBars = profile
        and profile.addons
        and profile.addons.EllesmereUIActionBars
    if type(actionBars) ~= "table" then return false end

    local margin = EdgeMarginForPreset(preset)
    local mapSize = GetProfileMinimapSize(profile)
    actionBars.barPositions = actionBars.barPositions or {}
    actionBars.barPositions.QueueStatus = {
        point = "CENTER",
        relPoint = "TOPRIGHT",
        x = -(margin + QUEUE_STATUS_CORNER_INSET),
        y = -(margin + mapSize - QUEUE_STATUS_CORNER_INSET),
    }
    return true
end

function addonTable.ScaleOakLayoutLength(value)
    local preset = addonTable.GetOakLayoutPreset()
    local scaled = (tonumber(value) or 0) * LayoutSizeScaleForPreset(preset)
    return math.floor(scaled + 0.5)
end

local function ComputeDBMHugeBarGap(preset)
    local scaleFactor = LayoutSizeScaleForPreset(preset)
    local nudge = 0
    if scaleFactor > 1 then
        nudge = math.min(DBM_HUGE_SCALE_GAP_NUDGE_MAX, math.floor(((scaleFactor - 1) * 15) + 0.5))
    end
    return DBM_HUGE_BAR_TARGET_GAP - nudge
end

local function GetDamageMeterModuleNamespace()
    local EUI = _G.EllesmereUI
    return EUI and EUI._ModuleNS and EUI._ModuleNS.EllesmereUIDamageMeters
end

local function GetDamageMeterSettings(profile)
    return profile
        and profile.addons
        and profile.addons.EllesmereUIDamageMeters
        and profile.addons.EllesmereUIDamageMeters.dm
end

local function ComputeDamageMeterChromeHeight(dm)
    local headerHeight = tonumber(dm and dm.hdrHeight) or 22
    local inset = 0
    local moduleNS = GetDamageMeterModuleNamespace()

    if dm and dm.useClassicStyle == true then
        inset = tonumber(moduleNS and moduleNS.DM_CLASSIC_INSET) or 5
    elseif addonTable.IsForever and dm and dm.useBlizzardStyle == true and dm.useForeverStyle == true then
        local foreverStyle = moduleNS and moduleNS.DM_FV
        local railScale = tonumber(foreverStyle and foreverStyle.hdrRail) or 0.25
        headerHeight = headerHeight + math.floor((headerHeight * railScale) + 0.5)
        inset = tonumber(foreverStyle and foreverStyle.inset) or 3
    end

    return headerHeight + (inset * 2)
end

local function ComputeDamageMeterRowStride(dm)
    local barHeight = tonumber(dm and dm.barHeight) or 22
    local barSpacing = tonumber(dm and dm.barSpacing) or 2
    local moduleNS = GetDamageMeterModuleNamespace()
    if moduleNS and type(moduleNS._RowMetrics) == "function" then
        local ok, _, _, stride = pcall(moduleNS._RowMetrics, barHeight, barSpacing)
        if ok and tonumber(stride) and stride > 0 then return stride end
    end
    return barHeight + barSpacing
end

ComputeDamageMeterHeightForRows = function(dm, rows, preset)
    rows = tonumber(rows) or 0
    local height = ComputeDamageMeterChromeHeight(dm) + (rows * ComputeDamageMeterRowStride(dm))
    return math.ceil(height - 0.001)
end

local function PatchDamageMeterRowHeights(dm, preset)
    local changed = false
    for index, rows in pairs(DAMAGE_METER_VISIBLE_ROWS) do
        local window = dm.windows[index]
        if type(window) == "table" then
            local targetHeight = ComputeDamageMeterHeightForRows(dm, rows, preset)
            if not tonumber(window.height) or math.abs(window.height - targetHeight) > 0.5 then
                window.height = targetHeight
                changed = true
            end
        end
    end
    return changed
end

local function PatchDamageMeterWindowSizes(profile, preset)
    local dm = GetDamageMeterSettings(profile)
    if type(dm) ~= "table" or type(dm.windows) ~= "table" then return false end

    local targetSizeScale = LayoutSizeScaleForPreset(preset)
    local targetWidth = math.floor((GetProfileMinimapSize(profile) or DEFAULT_MINIMAP_SIZE) + 0.5)
    local changed = false

    for _, window in ipairs(dm.windows) do
        if type(window) == "table" then
            if not tonumber(window.width) or math.abs(window.width - targetWidth) > 0.5 then
                window.width = targetWidth
                changed = true
            end
        end
    end
    dm._oakLayoutSizeScale = targetSizeScale

    changed = PatchDamageMeterRowHeights(dm, preset) or changed
    if dm._oakDamageMeterRowsVersion ~= DAMAGE_METER_ROW_LAYOUT_VERSION then
        dm._oakDamageMeterRowsVersion = DAMAGE_METER_ROW_LAYOUT_VERSION
        changed = true
    end

    return changed
end

-- ==========================================
-- QUEST TRACKER
-- ==========================================
local function ClampQuestTrackerHeight(height)
    return math.floor(math.max(QUEST_TRACKER_MIN_HEIGHT, math.min(QUEST_TRACKER_MAX_HEIGHT, height)))
end

-- How far below the top of the screen the quest list starts, and how tall it may
-- grow: from the minimap down to the top damage meter. Uses what was last
-- measured on this screen, and until then works it out from the profile.
local function GetQuestTrackerFit(profile, preset)
    local scale = tonumber(preset and preset.scale) or BASE_UI_SCALE
    local uiHeight = installSetsScale and UI_BASE_HEIGHT / scale or UIParent:GetHeight()
    local mapSize = GetProfileMinimapSize(profile)
    local fit = EnsureDB().questTracker
    if fit and math.abs(fit.uiHeight - uiHeight) < 1 and fit.mapSize == mapSize then return fit.top, fit.height end

    local top = EdgeMarginForPreset(preset) + mapSize + QUEST_TRACKER_GAP_BELOW_MINIMAP
    local bottom = BOTTOM_BAR_HEIGHT
    local dm = GetDamageMeterSettings(profile)
    for _, window in ipairs(type(dm) == "table" and type(dm.windows) == "table" and dm.windows or {}) do
        bottom = bottom + (tonumber(window.height) or 0)
    end
    return top, ClampQuestTrackerHeight(uiHeight - top - bottom - QUEST_TRACKER_GAP_ABOVE_METERS)
end

-- Unlock Mode never saves a place from this corner, so one that is there is OakUI's.
local function IsOakQuestTrackerPosition(pos)
    return type(pos) == "table" and pos.point == "TOPRIGHT" and pos.relPoint == "TOPRIGHT" and tonumber(pos.x) == 0
end

-- EUI takes a place from Blizzard's tracker when a profile has none, and sets
-- customDock once the player moves the list. OakUI's Forever profiles used to
-- carry one fixed place.
local function IsQuestTrackerUnplaced(quests)
    local pos = quests.customPos
    if type(pos) ~= "table" then return true end
    if pos.point ~= "TOPLEFT" or pos.relPoint ~= "BOTTOMLEFT" then return false end
    if addonTable.IsForever then return pos.x == 1854 and pos.y == 958 end
    -- A taken place is in whole units.
    return quests.customDock ~= true and pos.x == math.floor(pos.x) and pos.y == math.floor(pos.y)
end

-- Unlock Mode can save the spot OakUI chose in its own form, without a move.
local function IsSameQuestTrackerSpot(quests)
    local pos, fit = quests.customPos, EnsureDB().questTracker
    if not fit or quests._oakHeight == nil or type(pos) ~= "table" or pos.point ~= "TOPLEFT" or pos.relPoint ~= "BOTTOMLEFT" then return false end
    local right = (tonumber(pos.x) or 0) + (tonumber(quests.customWidth) or 0)
    return math.abs(right - UIParent:GetWidth()) < 1.5 and math.abs((tonumber(pos.y) or 0) - (fit.uiHeight - fit.top)) < 1.5
end

local function IsQuestTrackerLinked(profile)
    local function Has(anchors) return type(anchors) == "table" and anchors[QUEST_TRACKER_KEY] ~= nil end
    if Has(profile.unlockLayout and profile.unlockLayout.anchors) then return true end
    local db = _G.EllesmereUIDB
    local active = type(db) == "table" and type(db.profiles) == "table" and db.profiles[GetActiveEllesmereProfileName()]
    return active == profile and Has(db.unlockAnchors)
end

local function PatchQuestTracker(profile, preset)
    local module = profile.addons and profile.addons.EllesmereUIQuestTracker
    local quests = type(module) == "table" and module.questTracker
    if type(quests) ~= "table" or quests.customGrowUp == true or IsQuestTrackerLinked(profile) then return false end
    local isOurs = IsOakQuestTrackerPosition(quests.customPos)
    if not isOurs and not IsQuestTrackerUnplaced(quests) and not IsSameQuestTrackerSpot(quests) then return false end

    local top, height = GetQuestTrackerFit(profile, preset)
    local changed = false
    if not isOurs or math.abs((tonumber(quests.customPos.y) or 0) + top) >= 0.5 then
        quests.customPos = { point = "TOPRIGHT", relPoint = "TOPRIGHT", x = 0, y = -top }
        changed = true
    end
    -- A height the player picked since stays.
    if quests._oakHeight == nil or quests.customMaxHeight == quests._oakHeight then
        changed = changed or quests.customMaxHeight ~= height
        quests.customMaxHeight, quests._oakHeight = height, height
    end
    -- Keeps Blizzard's scenario and delve steps on the list, in the Edit Mode layout too.
    if not addonTable.IsForever and quests.customDock ~= true then
        quests.customDock = true
        changed = true
    end
    return changed
end

-- Whether a quest list setting is only what OakUI fitted to this screen.
function addonTable.IsOakQuestTrackerFit(path, quests)
    if path[1] ~= "questTracker" or type(quests) ~= "table" then return false end
    if path[2] == "customPos" then return IsOakQuestTrackerPosition(quests.customPos) end
    return path[2] == "customMaxHeight" and quests._oakHeight ~= nil and quests.customMaxHeight == quests._oakHeight
end

function addonTable.ApplyOakDamageMeterRowLayout(db)
    db = db or _G.EllesmereUIDB
    if type(db) ~= "table" or type(db.profiles) ~= "table" then return false end

    local preset = addonTable.GetOakLayoutPreset()
    local activeName = db.activeProfile or db.profile or GetActiveEllesmereProfileName()
    local changed = false
    local activeChanged = false

    for profileName, profile in pairs(db.profiles) do
        local dm = GetDamageMeterSettings(profile)
        if type(dm) == "table" and type(dm.windows) == "table"
            and (dm._oakLayoutSizeScale ~= nil or GetProfileRole(profileName) ~= nil)
            and dm._oakDamageMeterRowsVersion ~= DAMAGE_METER_ROW_LAYOUT_VERSION then
            local profileChanged = PatchDamageMeterRowHeights(dm, preset)
            dm._oakDamageMeterRowsVersion = DAMAGE_METER_ROW_LAYOUT_VERSION
            changed = true
            if profileChanged and profileName == activeName then activeChanged = true end
        end
    end

    if activeChanged then
        local liveDB = _G._EDM_DB
        local liveDM = liveDB and liveDB.profile and liveDB.profile.dm
        if type(liveDM) == "table" and type(liveDM.windows) == "table" then
            PatchDamageMeterRowHeights(liveDM, preset)
        end

        local moduleNS = GetDamageMeterModuleNamespace()
        if moduleNS and type(moduleNS.ApplyDMSize) == "function" then
            pcall(moduleNS.ApplyDMSize)
        elseif type(_G._EDM_Apply) == "function" then
            pcall(_G._EDM_Apply)
        end
    end

    return changed
end

local function PatchDamageMeterAnchor(anchors, preset, offsetX)
    if type(anchors) ~= "table" then return false end
    local anchor = anchors.EDM_Win1
    if type(anchor) ~= "table" then return false end

    anchor.target = "EDB_2"
    anchor.side = "TOP"
    anchor.offsetX = tonumber(offsetX) or ComputeDamageMeterOffsetX(preset)
    anchor.offsetY = 0
    return true
end

local function IsOakDragonRidingAnchoringEnabled()
    if addonTable.IsForever then return false end
    local visibility = OakUI_DB and OakUI_DB.visibility
    return not (type(visibility) == "table" and visibility.dragonRidingAnchoring == false)
end

local ScheduleOakDragonRidingLiveAnchor
local EnsureOakDragonRidingHooks

local function PatchDragonRidingAnchor(anchors)
    if addonTable.IsForever then return false end
    if not IsOakDragonRidingAnchoringEnabled() then return false end
    if type(anchors) ~= "table" then return false end
    local anchor = anchors[DRAGON_RIDING_KEY]
    local changed = false
    if type(anchor) ~= "table" then
        anchor = {}
        anchors[DRAGON_RIDING_KEY] = anchor
        changed = true
    end

    if anchor.target ~= DRAGON_RIDING_TARGET_KEY then anchor.target = DRAGON_RIDING_TARGET_KEY; changed = true end
    if anchor.side ~= "TOP" then anchor.side = "TOP"; changed = true end
    if tonumber(anchor.offsetX) ~= 0 then anchor.offsetX = 0; changed = true end
    if tonumber(anchor.offsetY) ~= 0 then anchor.offsetY = 0; changed = true end
    return changed
end

local function PatchDragonRidingWidthMatch(widthMatch)
    if addonTable.IsForever then return false end
    if not IsOakDragonRidingAnchoringEnabled() then return false end
    if type(widthMatch) ~= "table" then return false end
    if widthMatch[DRAGON_RIDING_KEY] == DRAGON_RIDING_TARGET_KEY then return false end
    widthMatch[DRAGON_RIDING_KEY] = DRAGON_RIDING_TARGET_KEY
    return true
end

local function PatchDragonRidingLayer(layer)
    if addonTable.IsForever then return false end
    if not IsOakDragonRidingAnchoringEnabled() then return false end
    if type(layer) ~= "table" then return false end
    layer.anchors = layer.anchors or {}
    layer.widthMatch = layer.widthMatch or {}
    local changed = PatchDragonRidingAnchor(layer.anchors)
    changed = PatchDragonRidingWidthMatch(layer.widthMatch) or changed
    return changed
end

local function PatchDragonRidingProfile(profile)
    if addonTable.IsForever then return false end
    if not IsOakDragonRidingAnchoringEnabled() then return false end
    if type(profile) ~= "table" then return false end

    profile.unlockLayout = profile.unlockLayout or {}
    local changed = PatchDragonRidingLayer(profile.unlockLayout)

    local dragonRiding = profile.addons
        and profile.addons.EllesmereUIDragonRiding
    if type(dragonRiding) == "table" and dragonRiding.unlockPos ~= nil then
        dragonRiding.unlockPos = nil
        changed = true
    end

    return changed
end

local function ClearDragonRidingModuleUnlockPos(profileName)
    if addonTable.IsForever then return false end
    if not IsOakDragonRidingAnchoringEnabled() then return false end
    local db = _G.EllesmereUIDragonRidingDB
    local profiles = type(db) == "table" and db.profiles
    if not profileName or type(profiles) ~= "table" or type(profiles[profileName]) ~= "table" then
        return false
    end

    if profiles[profileName].unlockPos == nil then return false end
    profiles[profileName].unlockPos = nil
    return true
end

local function PatchRaidFrameAnchorOffset(anchors, deltaX)
    deltaX = tonumber(deltaX)
    if type(anchors) ~= "table" or not deltaX or math.abs(deltaX) < 0.5 then return false end

    local anchor = anchors[RAID_FRAME_KEY]
    if type(anchor) ~= "table" then return false end

    anchor.offsetX = (tonumber(anchor.offsetX) or 0) + deltaX
    return true
end

local function PatchTankDPSExtraFrames(profile)
    local raidFrames = profile
        and profile.addons
        and profile.addons.EllesmereUIRaidFrames
    if type(raidFrames) ~= "table" then return false end

    raidFrames.extraFrames = raidFrames.extraFrames or {}
    local extra = raidFrames.extraFrames
    local changed = false
    if extra.position ~= "free" then extra.position = "free"; changed = true end
    if extra.growDirection ~= "UP" then extra.growDirection = "UP"; changed = true end
    if extra.wrapDirection ~= "RIGHT" then extra.wrapDirection = "RIGHT"; changed = true end
    if extra.freeHorizontal ~= false then extra.freeHorizontal = false; changed = true end
    return changed
end

local DAMAGE_METER_ELEM_KEYS = {
    EDM_Win1 = true,
    EDM_Win2 = true,
    EDM_Win3 = true,
}

local function ClearDamageMeterElementPositions(layer)
    if type(layer) ~= "table" or type(layer.elems) ~= "table" then return false end

    local changed = false
    for key in pairs(DAMAGE_METER_ELEM_KEYS) do
        if layer.elems[key] ~= nil then
            layer.elems[key] = nil
            changed = true
        end
    end
    return changed
end

local function PatchUnlockLayerLayout(layer, preset, offsetX)
    if type(layer) ~= "table" then return false end
    local changed = PatchDamageMeterAnchor(layer.anchors, preset, offsetX)
    changed = PatchDragonRidingLayer(layer) or changed
    changed = ClearDamageMeterElementPositions(layer) or changed
    return changed
end

local function PatchUnlockOverrideStore(store, preset, offsetX)
    if type(store) ~= "table" then return false end

    local changed = PatchUnlockLayerLayout(store.baselineLayout, preset, offsetX)
    if type(store.layouts) == "table" then
        for _, layer in pairs(store.layouts) do
            changed = PatchUnlockLayerLayout(layer, preset, offsetX) or changed
        end
    end
    return changed
end

local function PatchUnlockLayerRaidFrameOffset(layer, deltaX)
    if type(layer) ~= "table" then return false end
    return PatchRaidFrameAnchorOffset(layer.anchors, deltaX)
end

local function PatchUnlockOverrideStoreRaidFrameOffset(store, deltaX)
    if type(store) ~= "table" then return false end

    local changed = PatchUnlockLayerRaidFrameOffset(store.baselineLayout, deltaX)
    if type(store.layouts) == "table" then
        for _, layer in pairs(store.layouts) do
            changed = PatchUnlockLayerRaidFrameOffset(layer, deltaX) or changed
        end
    end
    return changed
end

local function PatchProfileRaidFrameOffset(profile, deltaX)
    if type(profile) ~= "table" then return false end

    local changed = PatchRaidFrameAnchorOffset(profile.unlockLayout and profile.unlockLayout.anchors, deltaX)
    changed = PatchUnlockOverrideStoreRaidFrameOffset(profile.specUnlockOverrides, deltaX) or changed
    changed = PatchUnlockOverrideStoreRaidFrameOffset(profile.condUnlockOverrides, deltaX) or changed
    return changed
end

local function PatchProfileLayout(profile, preset, offsetX)
    if type(profile) ~= "table" then return false end
    local changed = PatchMinimapPosition(profile)
    changed = PatchQueueStatusPosition(profile, preset) or changed
    changed = PatchDamageMeterWindowSizes(profile, preset) or changed
    changed = PatchQuestTracker(profile, preset) or changed
    changed = PatchDragonRidingProfile(profile) or changed
    changed = PatchDamageMeterAnchor(profile.unlockLayout and profile.unlockLayout.anchors, preset, offsetX) or changed
    changed = PatchUnlockOverrideStore(profile.specUnlockOverrides, preset, offsetX) or changed
    changed = PatchUnlockOverrideStore(profile.condUnlockOverrides, preset, offsetX) or changed
    return changed
end

local function ResolveUnlockFrame(key)
    local EUI = _G.EllesmereUI
    local registry = EUI and EUI._unlockRegisteredElements
    local elem = registry and registry[key]
    if not elem then return nil end
    if type(elem.getFrame) == "function" then
        local ok, frame = pcall(elem.getFrame, key)
        if ok then return frame end
    end
    return elem.frame
end

local function ApplyOakDragonRidingLiveAnchor()
    if not IsOakDragonRidingAnchoringEnabled() then return false end
    if InCombatLockdown and InCombatLockdown() then return false end

    local dragonRiding = ResolveUnlockFrame(DRAGON_RIDING_KEY)
    local classResource = ResolveUnlockFrame(DRAGON_RIDING_TARGET_KEY)
    if not (dragonRiding and classResource
        and dragonRiding.GetPoint and dragonRiding.ClearAllPoints
        and dragonRiding.SetPoint) then
        return false
    end

    -- EUI's TOP side means the child's bottom edge meets the target's top
    -- edge. Apply that relationship directly after EUI rebuilds the frame;
    -- this keeps the live frame in sync even when EUI misses the saved link.
    local point, relativeTo, relativePoint, offsetX, offsetY = dragonRiding:GetPoint(1)
    if point == "BOTTOM" and relativeTo == classResource and relativePoint == "TOP"
        and (tonumber(offsetX) or 0) == 0 and (tonumber(offsetY) or 0) == 0 then
        return false
    end

    dragonRiding:ClearAllPoints()
    dragonRiding:SetPoint("BOTTOM", classResource, "TOP", 0, 0)
    return true
end

local dragonRidingHooked = {}
local dragonRidingScheduled = {}

ScheduleOakDragonRidingLiveAnchor = function(delay)
    if not IsOakDragonRidingAnchoringEnabled() then return false end

    local key = tostring(delay or 0)
    if dragonRidingScheduled[key] then return true end
    dragonRidingScheduled[key] = true

    local function Apply()
        dragonRidingScheduled[key] = nil
        ApplyOakDragonRidingLiveAnchor()
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(delay or 0, Apply)
    else
        Apply()
    end
    return true
end

local function HookOakDragonRidingFunction(tbl, name)
    if dragonRidingHooked[name] or type(tbl) ~= "table"
        or type(tbl[name]) ~= "function" or type(hooksecurefunc) ~= "function" then
        return
    end

    hooksecurefunc(tbl, name, function()
        ScheduleOakDragonRidingLiveAnchor(0.05)
    end)
    dragonRidingHooked[name] = true
end

local function HookOakDragonRidingGlobal(name)
    if dragonRidingHooked[name] or type(_G[name]) ~= "function" or type(hooksecurefunc) ~= "function" then
        return
    end

    hooksecurefunc(name, function()
        ScheduleOakDragonRidingLiveAnchor(0.05)
    end)
    dragonRidingHooked[name] = true
end

EnsureOakDragonRidingHooks = function()
    if addonTable.IsForever then return end
    local EUI = _G.EllesmereUI
    HookOakDragonRidingFunction(EUI, "RefreshAllAddons")
    HookOakDragonRidingFunction(EUI, "ReapplyAllUnlockAnchors")
    HookOakDragonRidingFunction(EUI, "ReapplyAllUnlockAnchorsForced")
    HookOakDragonRidingFunction(EUI, "ApplyAllWidthHeightMatches")
    HookOakDragonRidingGlobal("_EDR_Rebuild")
    HookOakDragonRidingGlobal("_ERB_Apply")
end

local function ResolveDBMHugeBarTargetFrame()
    return ResolveUnlockFrame("target")
        or _G.EllesmereUIUnitFrames_Target
        or _G.TargetFrame
end

local SnapLayoutCoord

local function GetFrameRectInUIParent(frame)
    if not (frame and UIParent and frame.GetLeft and frame.GetRight and frame.GetTop and frame.GetEffectiveScale) then
        return nil
    end
    local left, right, top = frame:GetLeft(), frame:GetRight(), frame:GetTop()
    if not (left and right and top) then return nil end

    local uiScale = UIParent:GetEffectiveScale()
    local frameScale = frame:GetEffectiveScale()
    return {
        left = left * frameScale / uiScale,
        right = right * frameScale / uiScale,
        top = top * frameScale / uiScale,
        width = (right - left) * frameScale / uiScale,
    }
end

local function GetDBMHugeIconWidth(options)
    if type(options) ~= "table" or options.IconLeft == false then return 0 end

    if options.IconLocked == false then
        return 20
    end

    return tonumber(options.HugeHeight) or 20
end

local function GetDBMHugeRightIconWidth(options)
    if type(options) ~= "table" or options.IconRight ~= true then return 0 end

    if options.IconLocked == false then
        return 20
    end

    return tonumber(options.HugeHeight) or 20
end

local function ComputeDBMHugeBarWidth(options, rect)
    local width = tonumber(rect and rect.width)
    if not width or width <= 0 then return nil end

    local hugeScale = tonumber(options and options.HugeScale) or 1
    if hugeScale <= 0 then hugeScale = 1 end

    local barWidth = ((width - DBM_HUGE_VISUAL_WIDTH_INSET) / hugeScale)
        - GetDBMHugeIconWidth(options)
        - GetDBMHugeRightIconWidth(options)
    return SnapLayoutCoord(math.max(1, barWidth))
end

local function ComputeDBMHugeBarCenterOffset(options)
    local hugeScale = tonumber(options and options.HugeScale) or 1
    if hugeScale <= 0 then hugeScale = 1 end

    return ((GetDBMHugeIconWidth(options) - GetDBMHugeRightIconWidth(options)) * hugeScale) / 2
end

local function IsOakDBMHugeBarAnchoringEnabled()
    if addonTable.IsForever then return false end
    local visibility = OakUI_DB and OakUI_DB.visibility
    return not (type(visibility) == "table" and visibility.dbmAnchoring == false)
end

function addonTable.GetOakDBMHugeBarAnchoringEnabled()
    return IsOakDBMHugeBarAnchoringEnabled()
end

function addonTable.SetOakDBMHugeBarAnchoringEnabled(enabled)
    if addonTable.IsForever then return end
    OakUI_DB = OakUI_DB or {}
    OakUI_DB.visibility = OakUI_DB.visibility or {}
    OakUI_DB.visibility.dbmAnchoring = enabled == true

    if enabled and addonTable.ScheduleOakDBMHugeBarsToTarget then
        addonTable.ScheduleOakDBMHugeBarsToTarget()
    end
end

function addonTable.GetOakDragonRidingAnchoringEnabled()
    return IsOakDragonRidingAnchoringEnabled()
end

function addonTable.SetOakDragonRidingAnchoringEnabled(enabled)
    if addonTable.IsForever then return end
    OakUI_DB = OakUI_DB or {}
    OakUI_DB.visibility = OakUI_DB.visibility or {}
    OakUI_DB.visibility.dragonRidingAnchoring = enabled == true

    local EUI = _G.EllesmereUI
    if enabled then
        EnsureOakDragonRidingHooks()
        if type(_G.EllesmereUIDB) == "table" and addonTable.ApplyOakEllesmereLayoutAdjustments then
            pcall(addonTable.ApplyOakEllesmereLayoutAdjustments, _G.EllesmereUIDB, GetActiveEllesmereProfileName())
        else
            ScheduleOakDragonRidingLiveAnchor(0)
            ScheduleOakDragonRidingLiveAnchor(0.25)
        end
    elseif not enabled and EUI then
        if type(EUI.ReapplyOwnAnchor) == "function" then
            pcall(EUI.ReapplyOwnAnchor, DRAGON_RIDING_KEY)
        elseif type(EUI.ReapplyAllUnlockAnchors) == "function" then
            pcall(EUI.ReapplyAllUnlockAnchors)
        end
    end
end

SnapLayoutCoord = function(value)
    local EUI = _G.EllesmereUI
    if EUI and EUI.PP and type(EUI.PP.Scale) == "function" then
        local ok, snapped = pcall(EUI.PP.Scale, value)
        if ok and snapped then return snapped end
    end
    if EUI and EUI.PP and type(EUI.PP.Snap) == "function" then
        local ok, snapped = pcall(EUI.PP.Snap, value)
        if ok and snapped then return snapped end
    end
    return math.floor((tonumber(value) or 0) + 0.5)
end

function addonTable.ApplyOakDBMHugeBarsToTarget(profileName)
    if not IsOakDBMHugeBarAnchoringEnabled() then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if not UIParent then return false end

    local target = ResolveDBMHugeBarTargetFrame()
    local rect = GetFrameRectInUIParent(target)
    if not rect then return false end

    local dbtProfileName = profileName or _G.DBM_UsedProfile or "Default"
    local options = type(_G.DBT_AllPersistentOptions) == "table" and _G.DBT_AllPersistentOptions[dbtProfileName]
    local DBT = _G.DBT
    if type(options) ~= "table" and DBT and type(DBT.Options) == "table" then
        options = DBT.Options
        dbtProfileName = _G.DBM_UsedProfile or dbtProfileName
    end
    if type(options) ~= "table" then return false end

    local uiWidth = UIParent:GetWidth() or BASE_WIDTH
    local auraClearance = addonTable.ScaleOakLayoutLength and addonTable.ScaleOakLayoutLength(DBM_HUGE_TARGET_AURA_CLEARANCE) or DBM_HUGE_TARGET_AURA_CLEARANCE
    local gap = ComputeDBMHugeBarGap(addonTable.GetOakLayoutPreset())
    local width = ComputeDBMHugeBarWidth(options, rect)
    local x = SnapLayoutCoord(((rect.left + rect.right) / 2) - (uiWidth / 2) + ComputeDBMHugeBarCenterOffset(options) + DBM_HUGE_VISUAL_X_NUDGE)
    local y = SnapLayoutCoord(rect.top + auraClearance + gap)
    local changed = options.HugeTimerPoint ~= "BOTTOM"
        or math.abs((tonumber(options.HugeTimerX) or 0) - x) > 0.5
        or math.abs((tonumber(options.HugeTimerY) or 0) - y) > 0.5
        or (width and math.abs((tonumber(options.HugeWidth) or 0) - width) > 0.5)
        or options.ExpandUpwardsLarge ~= true

    options.HugeTimerPoint = "BOTTOM"
    options.HugeTimerX = x
    options.HugeTimerY = y
    if width then
        options.HugeWidth = width
    end
    options.ExpandUpwardsLarge = true

    if DBT and type(DBT.Options) == "table" and (_G.DBM_UsedProfile == dbtProfileName or not _G.DBM_UsedProfile) then
        DBT.Options.HugeTimerPoint = options.HugeTimerPoint
        DBT.Options.HugeTimerX = options.HugeTimerX
        DBT.Options.HugeTimerY = options.HugeTimerY
        if width then
            DBT.Options.HugeWidth = width
        end
        DBT.Options.ExpandUpwardsLarge = options.ExpandUpwardsLarge
        if type(DBT.Rearrange) == "function" then
            pcall(DBT.Rearrange, DBT)
        end
    elseif changed and DBT and type(DBT.ApplyProfile) == "function" and _G.DBM_UsedProfile == dbtProfileName then
        pcall(DBT.ApplyProfile, DBT, dbtProfileName, true)
    end
    return changed
end

local dbmHugeHooked = {}
local dbmHugeScheduled = {}

local function ScheduleDBMHugeBars(profileName, delay)
    local key = tostring(delay or 0)
    if dbmHugeScheduled[key] then return end
    dbmHugeScheduled[key] = true
    local function Apply()
        dbmHugeScheduled[key] = nil
        addonTable.ApplyOakDBMHugeBarsToTarget(profileName)
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(delay or 0, Apply)
    else
        Apply()
    end
end

local function HookDBMHugeEUIFunction(tbl, name)
    if dbmHugeHooked[name] or type(tbl) ~= "table" or type(tbl[name]) ~= "function" or type(hooksecurefunc) ~= "function" then
        return
    end
    hooksecurefunc(tbl, name, function()
        ScheduleDBMHugeBars(nil, 0.05)
    end)
    dbmHugeHooked[name] = true
end

local function EnsureDBMHugeHooks()
    local EUI = _G.EllesmereUI
    HookDBMHugeEUIFunction(EUI, "RefreshAllAddons")
    HookDBMHugeEUIFunction(EUI, "ReapplyAllUnlockAnchors")
    HookDBMHugeEUIFunction(EUI, "ReapplyAllUnlockAnchorsForced")
    if not dbmHugeHooked._EUF_ReloadFrames and type(_G._EUF_ReloadFrames) == "function" and type(hooksecurefunc) == "function" then
        hooksecurefunc("_EUF_ReloadFrames", function()
            ScheduleDBMHugeBars(nil, 0.05)
        end)
        dbmHugeHooked._EUF_ReloadFrames = true
    end
end

function addonTable.ScheduleOakDBMHugeBarsToTarget(profileName)
    if not IsOakDBMHugeBarAnchoringEnabled() then return false end
    EnsureDBMHugeHooks()
    ScheduleDBMHugeBars(profileName, 0)
    ScheduleDBMHugeBars(profileName, 0.25)
    ScheduleDBMHugeBars(profileName, 1)
end

-- Left, right, top and bottom of an element in UIParent units.
local function GetElementRect(key, frame)
    local registry = _G.EllesmereUI and _G.EllesmereUI._unlockRegisteredElements
    local elem = registry and registry[key]
    if elem and type(elem.isHidden) == "function" then
        local ok, hidden = pcall(elem.isHidden, key)
        if ok and hidden then return end
    end
    frame = ResolveUnlockFrame(key) or frame
    if not (frame and frame.GetRect) then return end
    local left, bottom, width, height = frame:GetRect()
    if not (left and bottom and width and height) then return end
    local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return left * scale, (left + width) * scale, (bottom + height) * scale, bottom * scale
end

-- Measures the minimap and the damage meters where they really are. Anything
-- that is not in the quest list's column is ignored. The second result is false
-- while a meter has no place yet: EUI builds them one a frame after the login.
local function MeasureQuestTrackerFit(profile)
    local uiWidth, uiHeight = UIParent:GetWidth(), UIParent:GetHeight()
    local column = uiWidth - QUEST_TRACKER_WIDTH
    local top = 0
    local _, right, _, mapBottom = GetElementRect("EBS_Minimap", _G.Minimap)
    if right and right > column and mapBottom > uiHeight / 2 then top = uiHeight - mapBottom end
    top = top + QUEST_TRACKER_GAP_BELOW_MINIMAP

    local bottom, isComplete = 0, true
    local function StopAbove(key)
        local _, elementRight, elementTop = GetElementRect(key)
        if elementRight and elementRight > column and elementTop <= uiHeight - top - QUEST_TRACKER_MIN_HEIGHT then
            bottom = math.max(bottom, elementTop)
        end
        return elementRight ~= nil
    end
    StopAbove("EDB_2")
    if C_AddOns.IsAddOnLoaded("EllesmereUIDamageMeters") then
        local dm = GetDamageMeterSettings(profile)
        for index = 1, math.max(1, type(dm) == "table" and tonumber(dm.windowCount) or 1) do
            isComplete = StopAbove("EDM_Win" .. index) and isComplete
        end
    end
    return {
        uiHeight = uiHeight,
        mapSize = GetProfileMinimapSize(profile),
        top = math.floor(top + 0.5),
        height = ClampQuestTrackerHeight(uiHeight - top - bottom - QUEST_TRACKER_GAP_ABOVE_METERS),
    }, isComplete
end

-- Places the quest list on the profile in use and on every OakUI profile. One
-- the player moved or linked in Unlock Mode is left alone. Without a measured
-- fit it is worked out from the profile.
local function PlaceQuestTracker(db, activeName, active, fit)
    local preset = addonTable.GetOakLayoutPreset()
    EnsureDB().questTracker = fit
    for name, profile in pairs(db.profiles) do
        if type(profile) == "table" and (name == activeName or GetProfileRole(name)) then PatchQuestTracker(profile, preset) end
    end

    local module = _G.EllesmereUI._ModuleNS and _G.EllesmereUI._ModuleNS.EllesmereUIQuestTracker
    local stored = active.addons and active.addons.EllesmereUIQuestTracker and active.addons.EllesmereUIQuestTracker.questTracker
    local live = _G._EQT_DB and _G._EQT_DB.profile and _G._EQT_DB.profile.questTracker
    if not (stored and live and module and module.EQT and module.EQT.SyncPosition) then return end
    if live ~= stored then
        for _, key in ipairs({ "customPos", "customMaxHeight", "customDock", "_oakHeight" }) do live[key] = stored[key] end
    end
    if IsOakQuestTrackerPosition(live.customPos) then pcall(module.EQT.SyncPosition) end
end

-- Measures until two looks in a row agree, because after a long loading screen
-- the meters may not exist yet, or may still be on their way to their place.
local questTrackerFitNumber = 0
local function FitQuestTracker()
    questTrackerFitNumber = questTrackerFitNumber + 1
    local number, tries, previous = questTrackerFitNumber, 0, nil
    local function Try()
        if number ~= questTrackerFitNumber then return end
        tries = tries + 1
        local db = _G.EllesmereUIDB
        local activeName = GetActiveEllesmereProfileName()
        local active = type(db) == "table" and type(db.profiles) == "table" and db.profiles[activeName]
        if type(active) == "table" and not InCombatLockdown() and not _G.EllesmereUI._unlockActive then
            local fit, isComplete = MeasureQuestTrackerFit(active)
            if isComplete then
                PlaceQuestTracker(db, activeName, active, fit)
                if previous and previous.top == fit.top and previous.height == fit.height then return end
                previous = fit
            elseif tries == QUEST_TRACKER_MAX_TRIES then
                PlaceQuestTracker(db, activeName, active)
            end
        end
        if tries < QUEST_TRACKER_MAX_TRIES then C_Timer.After(QUEST_TRACKER_RETRY_DELAY, Try) end
    end
    Try()
end

local function ComputeLiveDamageMeterOffset()
    if not UIParent then return nil end
    local child = ResolveUnlockFrame("EDM_Win1")
    local target = ResolveUnlockFrame("EDB_2")
    if not (child and target and child.GetLeft and target.GetLeft) then return nil end
    if not (child:GetLeft() and target:GetLeft()) then return nil end

    local uiScale = UIParent:GetEffectiveScale()
    local childScale = child:GetEffectiveScale()
    local targetScale = target:GetEffectiveScale()
    local targetLeft = (target:GetLeft() or 0) * targetScale / uiScale
    local targetRight = (target:GetRight() or 0) * targetScale / uiScale
    local targetCenterX = (targetLeft + targetRight) / 2
    local childWidth = (child:GetWidth() or 0) * childScale / uiScale
    local desiredCenterX = (UIParent:GetWidth() or 0) - EdgeMarginForPreset() - (childWidth / 2)
    return desiredCenterX - targetCenterX
end

local function RefreshEllesmereLayout()
    EnsureEllesmereMovementAlertProfile()
    if _G._EMM_ApplyMinimap then pcall(_G._EMM_ApplyMinimap) end
    if _G._ERF_RefreshAll then pcall(_G._ERF_RefreshAll) end
    local EUI = _G.EllesmereUI
    if _G._EAB_Apply then pcall(_G._EAB_Apply) end
    if _G._EDM_Apply then pcall(_G._EDM_Apply) end
    if _G._EDR_Rebuild then pcall(_G._EDR_Rebuild) end
    if EUI and type(EUI.SpecOverrides_ApplyUnlock) == "function" then
        pcall(EUI.SpecOverrides_ApplyUnlock, nil, true)
    end
    if EUI and type(EUI.ApplyAllWidthHeightMatches) == "function" then
        pcall(EUI.ApplyAllWidthHeightMatches)
    end
    if EUI and EUI.ReapplyOwnAnchor then
        pcall(EUI.ReapplyOwnAnchor, "EDM_Win1")
        pcall(EUI.ReapplyOwnAnchor, DRAGON_RIDING_KEY)
        pcall(EUI.ReapplyOwnAnchor, RAID_FRAME_KEY)
    elseif EUI and EUI.ReapplyAllUnlockAnchors then
        pcall(EUI.ReapplyAllUnlockAnchors)
    end
    EnsureOakDragonRidingHooks()
    ApplyOakDragonRidingLiveAnchor()
    ScheduleOakDragonRidingLiveAnchor(0.05)
end

local function RefreshEllesmereRaidFramesOnly()
    EnsureEllesmereMovementAlertProfile()
    if _G._ERF_RefreshAll then pcall(_G._ERF_RefreshAll) end
end

local function ApplyInstallExtraFramesPosition(profileName, role)
    EnsureEllesmereMovementAlertProfile()
    profileName = profileName or GetActiveEllesmereProfileName()
    if not IsTankDPSProfile(profileName, role) then return false end
    if not IsActiveEllesmereProfile(profileName) then return false end
    if InCombatLockdown and InCombatLockdown() then return false end

    local raidFrame = ResolveUnlockFrame(RAID_FRAME_KEY)
    if not (raidFrame and raidFrame.GetRight and raidFrame.GetBottom) then return false end
    local raidRight = raidFrame:GetRight()
    local raidBottom = raidFrame:GetBottom()
    if not (raidRight and raidBottom and UIParent and UIParent.GetCenter) then return false end

    local profiles = type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.profiles
    local activeProfile = profileName and profiles and profiles[profileName]
    local raidFrames = activeProfile
        and activeProfile.addons
        and activeProfile.addons.EllesmereUIRaidFrames
    if type(raidFrames) ~= "table" then return false end

    local extra = raidFrames.extraFrames
    if type(extra) ~= "table" then return false end
    local uiCenterX, uiCenterY = UIParent:GetCenter()
    if not (uiCenterX and uiCenterY) then return false end

    local uiScale = UIParent:GetEffectiveScale()
    local raidScale = raidFrame:GetEffectiveScale()
    local left = (raidRight * raidScale / uiScale) + EXTRA_FRAMES_GAP - uiCenterX
    local bottom = (raidBottom * raidScale / uiScale) - uiCenterY
    local extraFrame = _G[EXTRA_FRAMES_CONTAINER_NAME]
    local previousRect = type(extra.freeRect) == "table" and extra.freeRect or nil
    local width = extraFrame and extraFrame.GetWidth and extraFrame:GetWidth() or nil
    local height = extraFrame and extraFrame.GetHeight and extraFrame:GetHeight() or nil
    if not width or width <= 0 then
        width = previousRect and previousRect.right and previousRect.left and (previousRect.right - previousRect.left) or 0
    end
    if not height or height <= 0 then
        height = previousRect and previousRect.top and previousRect.bottom and (previousRect.top - previousRect.bottom) or 0
    end

    extra.position = "free"
    extra.growDirection = "UP"
    extra.wrapDirection = "RIGHT"
    extra.freeHorizontal = false
    extra.freePos = {
        x = left + (width / 2),
        y = bottom + (height / 2),
    }
    extra.freeRect = {
        left = left,
        right = left + width,
        bottom = bottom,
        top = bottom + height,
    }

    if extraFrame and extraFrame.ClearAllPoints and extraFrame.SetPoint then
        extraFrame:ClearAllPoints()
        extraFrame:SetPoint("BOTTOMLEFT", UIParent, "CENTER", left, bottom)
    end
    return true
end

local function ScheduleInstallExtraFramesPosition(profileName, role)
    ApplyInstallExtraFramesPosition(profileName, role)
    if not (C_Timer and C_Timer.After) then
        return
    end
    C_Timer.After(0, function() ApplyInstallExtraFramesPosition(profileName, role) end)
    C_Timer.After(0.25, function() ApplyInstallExtraFramesPosition(profileName, role) end)
    C_Timer.After(1, function() ApplyInstallExtraFramesPosition(profileName, role) end)
end

local function ApplyLiveDamageMeterOffset(db, profileName, preset)
    if InCombatLockdown and InCombatLockdown() then return false end
    local offsetX = ComputeLiveDamageMeterOffset()
    if not offsetX then return false end

    if type(db) == "table" then
        PatchDamageMeterAnchor(db.unlockAnchors, preset, offsetX)
        PatchDamageMeterAnchor(db.unlockLayout and db.unlockLayout.anchors, preset, offsetX)
        if profileName and db.profiles and db.profiles[profileName] then
            PatchProfileLayout(db.profiles[profileName], preset, offsetX)
        end
        local activeName = db.activeProfile or db.profile
        if activeName and db.profiles and db.profiles[activeName] then
            PatchProfileLayout(db.profiles[activeName], preset, offsetX)
        end
    end
    RefreshEllesmereLayout()
    return true
end

function addonTable.ApplyOakDamageMeterPlacementAfterReload()
    local db = _G.EllesmereUIDB
    local anchors = db and db.unlockAnchors
    -- Only finish an installed Oak meter stack, never create one for other profiles.
    local anchor = anchors and anchors.EDM_Win1
    if not anchor or anchor.target ~= "EDB_2" or anchor.side ~= "TOP" then
        FitQuestTracker()
        return true
    end
    if InCombatLockdown and InCombatLockdown() then return false end
    local name = GetActiveEllesmereProfileName()
    local offsetX = ComputeLiveDamageMeterOffset()
    if not offsetX then return false end
    local preset = addonTable.GetOakLayoutPreset()
    PatchDamageMeterAnchor(anchors, preset, offsetX)
    PatchDamageMeterAnchor(db.unlockLayout and db.unlockLayout.anchors, preset, offsetX)
    local profile = db.profiles and db.profiles[name]
    if profile then
        PatchDamageMeterAnchor(profile.unlockLayout and profile.unlockLayout.anchors, preset, offsetX)
        local function PatchStore(store)
            if type(store) ~= "table" then return end
            local function PatchLayer(layer)
                if type(layer) ~= "table" then return end
                PatchDamageMeterAnchor(layer.anchors, preset, offsetX)
                ClearDamageMeterElementPositions(layer)
            end
            PatchLayer(store.baselineLayout)
            for _, layer in pairs(store.layouts or {}) do PatchLayer(layer) end
        end
        PatchStore(profile.specUnlockOverrides)
        PatchStore(profile.condUnlockOverrides)
    end
    local EUI = _G.EllesmereUI
    if not (EUI and type(EUI.ReapplyOwnAnchor) == "function") then return false end
    for index = 1, 3 do EUI.ReapplyOwnAnchor("EDM_Win" .. index) end
    FitQuestTracker()
    return true
end

local function ComputeLiveRaidFrameOffsetDelta(preset)
    preset = preset or addonTable.GetOakLayoutPreset()
    if not (preset and RAID_FRAME_CLAMP_PRESETS[preset.key]) then return nil end
    if not UIParent then return nil end

    local frame = ResolveUnlockFrame(RAID_FRAME_KEY)
    if not (frame and frame.GetLeft and frame.GetRight) then return nil end
    if not (frame:GetLeft() and frame:GetRight()) then return nil end

    local uiScale = UIParent:GetEffectiveScale()
    local frameScale = frame:GetEffectiveScale()
    local left = (frame:GetLeft() or 0) * frameScale / uiScale
    local right = (frame:GetRight() or 0) * frameScale / uiScale
    local uiWidth = UIParent:GetWidth() or 0
    local margin = EdgeMarginForPreset(preset)

    if left < margin then
        return margin - left
    elseif right > uiWidth - margin then
        return (uiWidth - margin) - right
    end
end

local function ApplyLiveRaidFrameClamp(db, profileName, preset)
    local deltaX = ComputeLiveRaidFrameOffsetDelta(preset)
    if not deltaX or math.abs(deltaX) < 0.5 then return false end

    local changed = false
    if type(db) == "table" then
        changed = PatchRaidFrameAnchorOffset(db.unlockAnchors, deltaX) or changed
        changed = PatchRaidFrameAnchorOffset(db.unlockLayout and db.unlockLayout.anchors, deltaX) or changed
        local activeName = db.activeProfile or db.profile
        if activeName and db.profiles and db.profiles[activeName] then
            changed = PatchProfileRaidFrameOffset(db.profiles[activeName], deltaX) or changed
        elseif profileName and db.profiles and db.profiles[profileName] then
            changed = PatchProfileRaidFrameOffset(db.profiles[profileName], deltaX) or changed
        end
    end
    if changed then RefreshEllesmereLayout() end
    return changed
end

local function ApplyLiveLayoutCorrections(db, profileName, preset, role)
    if not IsActiveEllesmereProfile(profileName) then return false end
    local changed = ApplyLiveDamageMeterOffset(db, profileName, preset)
    changed = ApplyLiveRaidFrameClamp(db, profileName, preset) or changed
    return changed
end

local function ScheduleLiveDamageMeterOffset(db, profileName, preset, role)
    ApplyLiveLayoutCorrections(db, profileName, preset, role)
    if not (C_Timer and C_Timer.After) then return end
    C_Timer.After(0.25, function() ApplyLiveLayoutCorrections(db, profileName, preset, role) end)
    C_Timer.After(1.25, function() ApplyLiveLayoutCorrections(db, profileName, preset, role) end)
end

local function NumberPattern()
    return "%-?%d+%.?%d*"
end

local function PatternInt(value)
    value = tonumber(value) or 0
    if value < 0 then return "%-" .. tostring(math.abs(value)) end
    return tostring(value)
end

local function FormatCoord(value)
    return string.format("%.1f", tonumber(value) or 0)
end

local function ReplaceEditModeRecord(layoutString, systemID, systemIndex, point, relPoint, relativeTo, x, y)
    if type(layoutString) ~= "string" or layoutString == "" then return layoutString end
    local prefix = " "
    local num = NumberPattern()
    local pattern = "(%s)" .. tostring(systemID) .. "%s+" .. PatternInt(systemIndex)
        .. "%s+([%-]?%d+)%s+[%-]?%d+%s+[%-]?%d+%s+%S+%s+" .. num .. "%s+" .. num
    local replacement = function(space, enabled)
        return table.concat({
            space,
            tostring(systemID),
            tostring(systemIndex),
            tostring(enabled),
            tostring(point),
            tostring(relPoint),
            tostring(relativeTo),
            FormatCoord(x),
            FormatCoord(y),
        }, " ")
    end
    local adjusted = (prefix .. layoutString):gsub(pattern, replacement, 1)
    return adjusted:sub(2)
end

local function GetActiveProfile()
    local db = _G.EllesmereUIDB
    return type(db) == "table" and type(db.profiles) == "table" and db.profiles[GetActiveEllesmereProfileName()] or nil
end

function addonTable.ApplyOakEditModeLayoutAdjustmentsString(layoutString)
    local preset = addonTable.GetOakLayoutPreset()
    local margin = EdgeMarginForPreset(preset)
    local top = GetQuestTrackerFit(GetActiveProfile(), preset)
    layoutString = ReplaceEditModeRecord(layoutString, 6, 0, 0, 0, "UIParent", margin, -margin)
    layoutString = ReplaceEditModeRecord(layoutString, 6, 1, 0, 6, "BuffFrame", 0, -4)
    layoutString = ReplaceEditModeRecord(layoutString, 12, -1, 2, 2, "UIParent", 0, -top)
    return layoutString
end

local function GetObjectiveTrackerHeightSetting()
    local enum = Enum and Enum.EditModeObjectiveTrackerSetting
    if type(enum) ~= "table" then return nil end
    return enum.Height or enum.FrameHeight or enum.TrackerHeight or enum.MaxHeight or enum.MaximumHeight
end

local function UpsertEditModeSetting(settings, settingID, value)
    if not settingID or type(settings) ~= "table" then return false end
    for _, settingInfo in ipairs(settings) do
        if settingInfo.setting == settingID then
            if settingInfo.value ~= value then
                settingInfo.value = value
                return true
            end
            return false
        end
    end
    settings[#settings + 1] = { setting = settingID, value = value }
    return true
end

function addonTable.ApplyOakEditModeLayoutAdjustmentsInfo(layoutInfo)
    if type(layoutInfo) ~= "table" or type(layoutInfo.systems) ~= "table" then return false end

    local preset = addonTable.GetOakLayoutPreset()
    local _, height = GetQuestTrackerFit(GetActiveProfile(), preset)
    -- Edit Mode counts its height in steps of 10 from 400.
    local heightValue = math.floor((math.max(400, math.min(1000, height)) - 400) / 10)
    local objectiveSystem = Enum and Enum.EditModeSystem and Enum.EditModeSystem.ObjectiveTracker or 12
    local heightSetting = GetObjectiveTrackerHeightSetting()
    local changed = false

    for _, sysInfo in ipairs(layoutInfo.systems) do
        if sysInfo.system == objectiveSystem and sysInfo.systemIndex == -1 then
            sysInfo.settings = sysInfo.settings or {}
            changed = UpsertEditModeSetting(sysInfo.settings, heightSetting, heightValue) or changed
            break
        end
    end

    return changed
end

function addonTable.ApplyOakEllesmereUIScale(db)
    if type(db) ~= "table" then return end
    local preset = addonTable.GetOakLayoutPreset()
    if type(preset) ~= "table" then return end

    if not installSetsScale then
        -- The profile string carries Oak's own scale, so put the player's back.
        local current = UIParent and tonumber(UIParent:GetScale())
        if current and current > 0 then db.ppUIScale = current end
        return
    end

    db.ppUIScale = preset.scale
    db.ppUIScaleAuto = false
    if UIParent and type(UIParent.SetScale) == "function" and not (InCombatLockdown and InCombatLockdown()) then
        pcall(UIParent.SetScale, UIParent, preset.scale)
    end
    if _G.EllesmereUI and _G.EllesmereUI.PP and type(_G.EllesmereUI.PP.UpdateMult) == "function" then
        pcall(_G.EllesmereUI.PP.UpdateMult)
    end
end

-- Gives a loose copy of a profile the sizes and places an install would.
function addonTable.FitOakProfile(profile, role)
    local preset = addonTable.GetOakLayoutPreset()
    PatchProfileLayout(profile, preset, ComputeDamageMeterOffsetX(preset))
    if role == "dps" then PatchTankDPSExtraFrames(profile) end
end

function addonTable.ApplyOakEllesmereLayoutAdjustments(db, profileName, role)
    local preset = addonTable.GetOakLayoutPreset()
    if type(db) ~= "table" then return false end
    if role == "dps" or role == "heals" then RememberProfileRole(profileName, role) end

    local offsetX = ComputeDamageMeterOffsetX(preset)
    local changed = false
    local extraChanged = false
    EnsureOakDragonRidingHooks()
    if profileName and db.profiles and db.profiles[profileName] then
        changed = PatchProfileLayout(db.profiles[profileName], preset, offsetX) or changed
        changed = ClearDragonRidingModuleUnlockPos(profileName) or changed
        if IsTankDPSProfile(profileName, role) then
            extraChanged = PatchTankDPSExtraFrames(db.profiles[profileName]) or extraChanged
        end
    end

    local activeName = db.activeProfile or db.profile
    if activeName and db.profiles and db.profiles[activeName] then
        changed = PatchProfileLayout(db.profiles[activeName], preset, offsetX) or changed
        changed = ClearDragonRidingModuleUnlockPos(activeName) or changed
        if IsTankDPSProfile(activeName, GetProfileRole(activeName)) then
            extraChanged = PatchTankDPSExtraFrames(db.profiles[activeName]) or extraChanged
        end
    end

    changed = PatchDamageMeterAnchor(db.unlockAnchors, preset, offsetX) or changed
    changed = PatchDamageMeterAnchor(db.unlockLayout and db.unlockLayout.anchors, preset, offsetX) or changed
    db.unlockAnchors = db.unlockAnchors or {}
    db.unlockWidthMatch = db.unlockWidthMatch or {}
    changed = PatchDragonRidingAnchor(db.unlockAnchors) or changed
    changed = PatchDragonRidingWidthMatch(db.unlockWidthMatch) or changed
    changed = PatchDragonRidingLayer(db.unlockLayout) or changed

    if changed then
        RefreshEllesmereLayout()
        ScheduleLiveDamageMeterOffset(db, profileName, preset, role)
        -- After the last look at the meters, and after an update put back what was not picked.
        C_Timer.After(1.4, FitQuestTracker)
    elseif extraChanged then
        RefreshEllesmereRaidFramesOnly()
    end
    if IsTankDPSProfile(profileName, role) then ScheduleInstallExtraFramesPosition(profileName, role) end
    if IsOakDragonRidingAnchoringEnabled() then
        ScheduleOakDragonRidingLiveAnchor(0)
        ScheduleOakDragonRidingLiveAnchor(0.25)
        ScheduleOakDragonRidingLiveAnchor(1)
    end
    return changed or extraChanged
end

-- ==========================================
-- FITTING A CHANGED SCREEN
-- ==========================================
local SCREEN_SETTLE_DELAY = 2

-- Up to v2.7.16 the estimate left the meters off the edge on any screen but
-- 1440p at 0.64. Only the profile in use was corrected after the reload.
local function OldDamageMeterEstimate(preset)
    return 939.1666666666666 + (preset.width / preset.scale - BASE_WIDTH / BASE_UI_SCALE) / 2
end

local function ForEachMeterAnchor(db, visit)
    local function Visit(anchors)
        local anchor = type(anchors) == "table" and anchors.EDM_Win1
        if type(anchor) == "table" and anchor.target == "EDB_2" and anchor.side == "TOP" then visit(anchor) end
    end
    local function VisitStore(store)
        if type(store) ~= "table" then return end
        Visit(store.baselineLayout and store.baselineLayout.anchors)
        for _, layer in pairs(type(store.layouts) == "table" and store.layouts or {}) do Visit(layer.anchors) end
    end

    Visit(db.unlockAnchors)
    Visit(db.unlockLayout and db.unlockLayout.anchors)
    for name, profile in pairs(type(db.profiles) == "table" and db.profiles or {}) do
        if GetProfileRole(name) and type(profile) == "table" then
            Visit(profile.unlockLayout and profile.unlockLayout.anchors)
            VisitStore(profile.specUnlockOverrides)
            VisitStore(profile.condUnlockOverrides)
        end
    end
end

-- Moves the meters to the edge of this screen, on every OakUI profile. Meters
-- the player placed are left alone. Returns how many were, or would be, moved.
local function FitDamageMeters(oldWidth, dryRun)
    local db = _G.EllesmereUIDB
    local right = ComputeLiveDamageMeterOffset()
    if type(db) ~= "table" or not right then return 0 end

    local oldRight = oldWidth and right - (UIParent:GetWidth() - oldWidth) / 2
    local oldEstimate = OldDamageMeterEstimate(addonTable.GetOakLayoutPreset())
    local moved = 0
    ForEachMeterAnchor(db, function(anchor)
        local current = tonumber(anchor.offsetX)
        if not current or math.abs(tonumber(anchor.offsetY) or 0) > 0.5 or math.abs(current - right) < 1 then return end
        if math.abs(current - oldEstimate) < 1 or oldRight and math.abs(current - oldRight) < 3 then
            moved = moved + 1
            if not dryRun then anchor.offsetX = right end
        end
    end)
    if moved > 0 and not dryRun and _G.EllesmereUI and type(_G.EllesmereUI.ReapplyOwnAnchor) == "function" then
        for index = 1, 3 do pcall(_G.EllesmereUI.ReapplyOwnAnchor, "EDM_Win" .. index) end
    end
    return moved
end

local function RaidFramesOffScreen()
    local delta = ComputeLiveRaidFrameOffsetDelta((DetectRecommendedPreset()))
    return delta ~= nil and math.abs(delta) >= 0.5
end

local function DescribeCurrentScreen()
    local width, height = GetCurrentPhysicalResolution()
    local scale = UIParent:GetScale()
    return {
        key = string.format("%dx%d at scale %.3f", width or 0, height or 0, scale),
        uiWidth = UIParent:GetWidth(),
    }
end

local function RefitToScreen()
    if InCombatLockdown() then
        print("|cff17ee15[OakUI]|r Leave combat, then reload to be asked again.")
        return
    end
    local fit = EnsureDB().fit
    FitDamageMeters(fit and fit.uiWidth)
    local preset = StoreLayoutPreset((DetectRecommendedPreset()))
    ApplyLiveRaidFrameClamp(_G.EllesmereUIDB, GetActiveEllesmereProfileName(), preset)
    FitQuestTracker()
    EnsureDB().fit = DescribeCurrentScreen()
end

StaticPopupDialogs["OAKUI_REFIT"] = {
    text = "Your screen is now %s.\n\nMove OakUI's damage meters, raid frames and quest tracker to fit it? Your UI scale and anything you placed yourself stay as they are.",
    button1 = "Refit",
    button2 = "Not now",
    OnAccept = RefitToScreen,
    OnCancel = function(_, _, reason)
        local fit = EnsureDB().fit
        if reason == "clicked" and fit then fit.declined = DescribeCurrentScreen().key end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local screenWatcher = CreateFrame("Frame")

local function CheckScreen()
    if InCombatLockdown() then
        screenWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    local state = addonTable.GetOakCharacterState()
    if not state or state.completed ~= true or state.pendingChatGeometry
        or not GetProfileRole(GetActiveEllesmereProfileName()) then
        return
    end

    local db, now = EnsureDB(), DescribeCurrentScreen()
    local fit = db.fit
    if not fit or math.abs(fit.uiWidth - now.uiWidth) < 1 then
        now.declined = fit and fit.declined
        db.fit = now
        -- Same screen as before, so this only repairs the old estimate.
        FitDamageMeters()
        FitQuestTracker()
        return
    end
    if fit.declined == now.key then return end
    if FitDamageMeters(fit.uiWidth, true) == 0 and not RaidFramesOffScreen() then
        StoreLayoutPreset((DetectRecommendedPreset()))
        FitQuestTracker()
        db.fit = now
        return
    end
    StaticPopup_Show("OAKUI_REFIT", now.key)
end

-- Waits until a dragged scale slider or window edge has come to rest.
local checkNumber = 0
local function QueueScreenCheck(delay)
    checkNumber = checkNumber + 1
    local number = checkNumber
    C_Timer.After(delay, function()
        if number == checkNumber then CheckScreen() end
    end)
end

screenWatcher:RegisterEvent("PLAYER_LOGIN")
screenWatcher:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if event == "PLAYER_LOGIN" then
        -- EUI's scale slider fires no scale event, but it does resize this.
        self:SetAllPoints(UIParent)
        self:SetScript("OnSizeChanged", function() QueueScreenCheck(SCREEN_SETTLE_DELAY) end)
        QueueScreenCheck(6)
    else
        QueueScreenCheck(SCREEN_SETTLE_DELAY)
    end
end)

if addonTable.IsForever then return end

local OakDragonRidingAnchorEvents = CreateFrame("Frame")
OakDragonRidingAnchorEvents:RegisterEvent("ADDON_LOADED")
OakDragonRidingAnchorEvents:RegisterEvent("PLAYER_LOGIN")
OakDragonRidingAnchorEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
OakDragonRidingAnchorEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
OakDragonRidingAnchorEvents:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" and type(loadedAddon) == "string"
        and not loadedAddon:match("^EllesmereUI") then
        return
    end

    EnsureOakDragonRidingHooks()
    if IsOakDragonRidingAnchoringEnabled() then
        ScheduleOakDragonRidingLiveAnchor(0)
        ScheduleOakDragonRidingLiveAnchor(0.25)
        ScheduleOakDragonRidingLiveAnchor(1)
    end
end)
