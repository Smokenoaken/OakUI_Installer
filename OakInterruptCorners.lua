local addonName, addonTable = ...

local hooked = false
local rows = setmetatable({}, { __mode = "k" })

function addonTable.GetOakInterruptCorners()
    local db = _G.OakUI_DB and _G.OakUI_DB.visibility
    return db and db.roundThinEUIInterrupts == true or false
end

local function StyleRow(fs, _, _, surface)
    if surface ~= "mythicTimer" or not addonTable.GetOakInterruptCorners() then return end
    local textFrame = fs:GetParent()
    local bar = textFrame and textFrame:GetParent()
    local row = bar and bar:GetParent()
    -- Only completed kick rows, including EUI's pooled cooldown layers.
    if not row or row.name ~= fs or row.sb ~= bar or row.textFrame ~= textFrame
        or not row.dur or not row.iconFrame or not row.icon or not row.bg or not row.marker then return end
    if row:IsForbidden() or row:IsProtected() then return end

    local E = _G.EllesmereUI
    local opts = rows[row]
    if not opts then
        local border = CreateFrame("Frame", nil, row)
        border:SetAllPoints(row)
        opts = { roots = {}, textures = {}, border = border, style = "solid" }
        rows[row] = opts
    end
    -- EUI rounds game icons by corner: a plain mask would blank them.
    if E.RoundedIcon then
        E.RoundedIcon(row.icon, row.iconFrame:GetPoint(1) == "TOPRIGHT" and 10 or 5)
    end
    opts.textures[1] = row.bg
    opts.textures[2] = row.icon
    opts.textures[3] = bar:GetStatusBarTexture()
    opts.textures[4] = row.cover
    -- Never traverse or alter the secret-driven parent clip and gate.
    opts.border:SetFrameLevel(bar:GetFrameLevel())
    E.PP.HideBorder(row)
    E.ApplyBorderStyle(opts.border, 1, 0, 0, 0, 1, "solid")
    E.RoundCorners(row, addonTable.GetOakCornerRadius(), opts)
    opts.border:Show()
end

function addonTable.ApplyOakInterruptCornersIfEnabled()
    if not addonTable.GetOakInterruptCorners() or not addonTable.HasOakNativeCorners() then return end
    local E = _G.EllesmereUI
    local ns = E._ModuleNS and E._ModuleNS.EllesmereUIMythicTimer
    -- EUI 10.2 moved these texts to the font family pass.
    local fontPass = E.ApplyModuleFontFamily and "ApplyModuleFontFamily" or "ApplyModuleFont"
    if not ns or type(ns.KTB_Refresh) ~= "function" or type(E[fontPass]) ~= "function"
        or type(E.ApplyBorderStyle) ~= "function" or not E.PP or not E.PP.HideBorder then return end
    if not hooked then
        -- EUI calls this after styling each row, also when pooled rows are reused.
        hooksecurefunc(E, fontPass, StyleRow)
        hooked = true
    end
    ns.KTB_Refresh()
end

function addonTable.SetOakInterruptCorners(state)
    _G.OakUI_DB = _G.OakUI_DB or {}
    _G.OakUI_DB.visibility = _G.OakUI_DB.visibility or {}
    _G.OakUI_DB.visibility.roundThinEUIInterrupts = state == true
    if state then
        addonTable.ApplyOakInterruptCornersIfEnabled()
        return
    end
    local E = _G.EllesmereUI
    local db = _G._EMT_AceDB
    local cfg = db and db.profile and db.profile.kickTracker
    for row, opts in pairs(rows) do
        E.RoundCorners(row, 0)
        opts.border:Hide()
        if row.border and cfg and (cfg.barBorderSize or 0) > 0 then E.PP.ShowBorder(row) end
    end
end

-- Threat meter (Forever). EUI has no corner setting for it, so its rows and
-- window are rounded after its own style pass, the way EUI rounds Damage Meters.
local threatHooked, windowQueued = false, false
local threatRows = setmetatable({}, { __mode = "k" })
local threatWindows = setmetatable({}, { __mode = "k" })
local threatOpts = {}

function addonTable.GetOakThreatMeterCorners()
    local db = _G.OakUI_DB and _G.OakUI_DB.visibility
    return db and db.roundThreatMeter == true or false
end

local function GetThreatMeter()
    local E = _G.EllesmereUI
    local module = E and E._ModuleNS and E._ModuleNS.EllesmereUIForeverEssentials
    local meter = module and module.ThreatMeter
    if meter and type(meter.Look) == "table" and type(meter.Look.RowStyled) == "function"
        and type(meter.LayoutHeaderButtons) == "function" and type(meter.ApplyStyle) == "function" then
        return meter
    end
end

-- Stock looks keep their own art, and some border styles cannot be round.
local function ThreatRadius(size, style)
    local meter = GetThreatMeter()
    if not addonTable.GetOakThreatMeterCorners() or not meter or meter.Look.stock then return 0 end
    if size > 0 and not _G.EllesmereUI.RoundedStyleOK(style) then return 0 end
    return addonTable.GetOakCornerRadius()
end

local function RoundThreat(rounded, frame, radius, border, rect, style, iconCorners)
    local E = _G.EllesmereUI
    if radius <= 0 then
        if rounded[frame] then E.RoundCorners(frame, 0) end
        rounded[frame] = false
        return
    end
    threatOpts.border, threatOpts.rect = border, rect
    threatOpts.style, threatOpts.iconCorners = style, iconCorners
    E.RoundCorners(frame, radius, threatOpts)
    rounded[frame] = true
end

local function RoundThreatWindow(surface)
    local dm = surface._style
    if not dm then return end
    local size = tonumber(dm.windowBorderSize) or 0
    local style = size > 0 and dm.windowBorderTexture or "solid"
    local radius = ThreatRadius(size, style)
    if size > 0 and dm.windowBorderIncludeHeader == false then radius = 0 end
    local border = size > 0 and surface.border or nil
    -- Row icons only ever meet the window's two bottom corners.
    RoundThreat(threatWindows, surface, radius, border, border, style, 12)
end

-- The window's border is drawn after the header, and its rows after that.
local function QueueThreatWindows()
    if windowQueued then return end
    windowQueued = true
    C_Timer.After(0, function()
        windowQueued = false
        for surface in pairs(threatWindows) do RoundThreatWindow(surface) end
    end)
end

local function OnThreatHeader(surface)
    if threatWindows[surface] == nil then
        if not addonTable.GetOakThreatMeterCorners() then return end
        threatWindows[surface] = false
    end
    QueueThreatWindows()
end

local function OnThreatRow(row, dm)
    if not addonTable.GetOakThreatMeterCorners() and not threatRows[row] then return end
    local E = _G.EllesmereUI
    local size = not dm.barSeparatorsOn and tonumber(dm.borderSize) or 0
    local style = size > 0 and dm.borderTexture or "solid"
    local radius = ThreatRadius(size, style)
    if dm.barSeparatorsOn then radius = 0 end
    radius = math.min(radius, math.floor((dm.barHeight - 1) / 2))
    if E.RoundedIcon then
        E.RoundedIcon(row.classIcon, 5)
        E.RoundedIcon(row.petIcon, 5)
    end
    RoundThreat(threatRows, row, radius, size > 0 and row.border or nil, nil, style)
    QueueThreatWindows()
end

function addonTable.ApplyOakThreatMeterCorners()
    if not addonTable.IsForever or not addonTable.HasOakNativeCorners() then return end
    local meter = GetThreatMeter()
    if not meter then return end
    -- Setups from before this option start out matching their damage meters.
    local db = _G.OakUI_DB and _G.OakUI_DB.visibility
    if db and db.roundThreatMeter == nil and db.roundThinDamageMeters == true then db.roundThreatMeter = true end
    if not threatHooked then
        if not addonTable.GetOakThreatMeterCorners() then return end
        hooksecurefunc(meter.Look, "RowStyled", OnThreatRow)
        hooksecurefunc(meter, "LayoutHeaderButtons", OnThreatHeader)
        threatHooked = true
    end
    meter.ApplyStyle()
end

function addonTable.SetOakThreatMeterCorners(state)
    _G.OakUI_DB = _G.OakUI_DB or {}
    _G.OakUI_DB.visibility = _G.OakUI_DB.visibility or {}
    _G.OakUI_DB.visibility.roundThreatMeter = state == true
    addonTable.ApplyOakThreatMeterCorners()
end
