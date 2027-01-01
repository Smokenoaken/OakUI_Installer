local _, addonTable = ...

-- ==========================================
-- OAKUI CHAT SETUP
-- ==========================================
-- Each character picks one of three setups:
--   "window"   General and Trade tabs, with Loot in its own window above them
--   "tab"      General, Loot and Trade as tabs in one window
--   "default"  WoW's own chat windows, left alone
--
-- FCF_* functions are never hooked here. A hook on any of them taints the chat
-- dock, which breaks whisper windows and tab menus. The Loot window is checked
-- after the events that can move it instead, and only moved when it is off.
local OAK_LOOT_GROUPS = {
    "COMBAT_XP_GAIN", "COMBAT_HONOR_GAIN", "COMBAT_FACTION_CHANGE", "SKILL",
    "LOOT", "CURRENCY", "MONEY", "COMBAT_MISC_INFO", "SYSTEM", "PET_BATTLE_INFO",
    "PING", "ACHIEVEMENT", "GUILD_ACHIEVEMENT"
}

local OAK_PLAYER_MESSAGE_GROUPS = {
    "SAY", "EMOTE", "YELL", "GUILD", "OFFICER", "GUILD_ACHIEVEMENT",
    "ACHIEVEMENT", "BN_WHISPER", "WHISPER", "PARTY", "PARTY_LEADER",
    "RAID", "RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT",
    "INSTANCE_CHAT_LEADER", "VOICE_TEXT",
}

local OAK_GENERAL_PLAYER_GROUPS = {
    "SAY", "EMOTE", "YELL", "GUILD", "OFFICER", "WHISPER", "PARTY",
    "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
    "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER",
}

local OAK_LOOT_PLAYER_GROUPS = {
    "GUILD_ACHIEVEMENT", "ACHIEVEMENT", "BN_WHISPER",
}

local OAK_TRADE_PLAYER_GROUPS = {
    "WHISPER",
}

local OAK_CHAT_BASE_UI_SCALE = 0.64
local OAK_LOOT_HEIGHT = 180
local OAK_GENERAL_WIDTH = 520
local OAK_GENERAL_HEIGHT = 180
local OAK_EDITBOX_BELOW_FRAME_OFFSET = 8
local OAK_EDITBOX_HEIGHT = 23
local OAK_LOOT_GAP_WITH_INPUT = OAK_EDITBOX_BELOW_FRAME_OFFSET + OAK_EDITBOX_HEIGHT + 5
-- General's tab strip (24), its panel edge (3) and the Loot panel edge (6).
local OAK_LOOT_GAP = 33
local OAK_LOOT_LEFT_INSET_PP = 1
local OAK_GENERAL_BOTTOM_GAP_PP = 15
local OAK_GENERAL_BOTTOM_GAP_NATIVE = 19

local function ScaleLayoutLength(value)
    if addonTable.ScaleOakLayoutLength then
        return addonTable.ScaleOakLayoutLength(value)
    end
    return value
end

local function GetLayoutScale()
    local preset = addonTable.GetOakLayoutPreset and addonTable.GetOakLayoutPreset()
    local scale = tonumber(preset and preset.scale)
    if (not scale or scale <= 0) and UIParent and UIParent.GetScale then
        local ok, uiScale = pcall(UIParent.GetScale, UIParent)
        scale = ok and tonumber(uiScale)
    end
    if not scale or scale <= 0 then
        scale = OAK_CHAT_BASE_UI_SCALE
    end
    return scale
end

local function ScalePhysicalPixels(value)
    local scale = GetLayoutScale()
    return (tonumber(value) or 0) / scale
end

local function InterpolateByLayoutScale(pixelPerfectValue, nativeValue)
    local scale = GetLayoutScale()
    local range = OAK_CHAT_BASE_UI_SCALE - 0.533
    local t = 0
    if range > 0 then
        t = (scale - 0.533) / range
    end
    if t < 0 then t = 0 elseif t > 1 then t = 1 end

    return pixelPerfectValue + ((nativeValue - pixelPerfectValue) * t)
end

local function BaseClearAllPoints(frame)
    if not frame then return end
    local fn = frame.ClearAllPointsBase or frame.ClearAllPoints
    if fn then pcall(fn, frame) end
end

local function BaseSetPoint(frame, ...)
    if not frame then return end
    local fn = frame.SetPointBase or frame.SetPoint
    if fn then pcall(fn, frame, ...) end
end

local function BaseSetSize(frame, width, height)
    if not frame then return end
    local fn = frame.SetSizeBase or frame.SetSize
    if fn then pcall(fn, frame, width, height) end
end

local function SaveChatWindowPosition(frame)
    if not frame then return end
    if type(FCF_SavePositionAndDimensions) == "function" then
        pcall(FCF_SavePositionAndDimensions, frame)
    end
end

local function SaveChatWindowPresentation(frame, numID, shown, locked)
    if not frame or not numID then
        return
    end

    if type(SetChatWindowShown) == "function" then
        pcall(SetChatWindowShown, numID, shown and true or false)
    end
    if type(SetChatWindowLocked) == "function" then
        pcall(SetChatWindowLocked, numID, locked and true or false)
    end
    if type(SetChatWindowUninteractable) == "function" then
        pcall(SetChatWindowUninteractable, numID, false)
    end
    if type(FCF_SetLocked) == "function" then
        pcall(FCF_SetLocked, frame, locked and true or false)
    end
end

local function SaveChatWindowFont(frame, numID, size)
    if not frame or not numID then
        return
    end
    if type(SetChatWindowSize) == "function" then
        pcall(SetChatWindowSize, numID, size)
    end
    if type(FCF_SetChatWindowFontSize) == "function" then
        pcall(FCF_SetChatWindowFontSize, nil, frame, size)
    end
end

local function CaptureFrameGeometry(frame)
    if not frame or not frame.GetLeft or not frame.GetBottom or not frame.GetSize then
        return
    end

    local left, bottom = frame:GetLeft(), frame:GetBottom()
    local width, height = frame:GetSize()
    if not left or not bottom or not width or not height then
        return
    end

    return {
        left = left,
        bottom = bottom,
        width = width,
        height = height,
    }
end

local function RestoreFrameGeometry(frame, geometry)
    if not frame or not geometry then
        return
    end

    local EUI = _G.EllesmereUI
    local moduleNS = EUI and EUI._ModuleNS and EUI._ModuleNS.EllesmereUIChat
    local chat = moduleNS and moduleNS.ECHAT
    local liveDB = _G._ECHAT_DB
    local config = liveDB and liveDB.profile and liveDB.profile.chat
    if frame == ChatFrame1 and config and chat and type(chat.ApplyChatPosition) == "function" then
        -- EUI owns the main frame's position; keep its guard and saved profile in sync.
        local function SaveGeometry(target)
            target.chatPosition = {
                point = "BOTTOMLEFT", relPoint = "BOTTOMLEFT",
                x = geometry.left, y = geometry.bottom,
            }
            target.chatSize = { w = geometry.width, h = geometry.height }
            target._chatPosOwnership = 1
        end
        SaveGeometry(config)
        local db = _G.EllesmereUIDB
        local name = EUI.GetActiveProfileName and EUI.GetActiveProfileName()
            or (db and (db.activeProfile or db.profile))
        local profile = db and db.profiles and db.profiles[name]
        local saved = profile and profile.addons and profile.addons.EllesmereUIChat
        if saved and type(saved.chat) == "table" then SaveGeometry(saved.chat) end
        chat.ApplyChatPosition()
        if type(moduleNS.EMChatSync) == "function" then moduleNS.EMChatSync() end
        return
    end

    BaseClearAllPoints(frame)
    BaseSetPoint(frame, "BOTTOMLEFT", UIParent, "BOTTOMLEFT", geometry.left, geometry.bottom)
    BaseSetSize(frame, geometry.width, geometry.height)
end

local function GetGeneralChatBottom()
    local bottomGap = InterpolateByLayoutScale(OAK_GENERAL_BOTTOM_GAP_PP, OAK_GENERAL_BOTTOM_GAP_NATIVE)
    return ScalePhysicalPixels(bottomGap) + OAK_EDITBOX_BELOW_FRAME_OFFSET + OAK_EDITBOX_HEIGHT
end

local function BuildGeneralChatGeometry(existing)
    local width = existing and existing.width
    local height = existing and existing.height

    if not width or width < 260 or width > 900 then
        width = ScaleLayoutLength(OAK_GENERAL_WIDTH)
    end
    if not height or height < 100 or height > 420 then
        height = ScaleLayoutLength(OAK_GENERAL_HEIGHT)
    end

    return {
        left = 0,
        bottom = GetGeneralChatBottom(),
        width = width,
        height = height,
    }
end

local function GetEllesmereChat()
    local EUI = _G.EllesmereUI
    local module = EUI and EUI._ModuleNS and EUI._ModuleNS.EllesmereUIChat
    return module and module.ECHAT, module, EUI
end

-- EUI's own look keeps an input strip under every chat window. Its Blizzard and
-- Forever looks draw that strip as part of the frame art, so those are left as
-- they are.
local function CanCloseLootInputStrip()
    local chat, module, EUI = GetEllesmereChat()
    return chat and EUI and type(EUI._chatCFD) == "function"
        and type(chat.ApplyInputPosition) == "function"
        and type(module.ChatStock) == "function" and not module.ChatStock()
        and type(module.ChatForever) == "function" and not module.ChatForever()
        or false
end

local function NearlyEqual(a, b)
    return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.5
end

-- Blizzard treats an exact left edge as the right-hand button side, so Loot
-- sits one physical pixel in from General.
local function GetLootSlot(generalFrame)
    return ScalePhysicalPixels(OAK_LOOT_LEFT_INSET_PP),
        CanCloseLootInputStrip() and OAK_LOOT_GAP or OAK_LOOT_GAP_WITH_INPUT,
        generalFrame:GetWidth(), ScaleLayoutLength(OAK_LOOT_HEIGHT)
end

local function GetScreenShare(place)
    local screenWidth, screenHeight = UIParent:GetSize()
    local function Share(offset, free)
        if free <= 0 then return 0 end
        return math.max(0, math.min(1, offset / free))
    end
    return Share(place.left, screenWidth - place.width), Share(place.bottom, screenHeight - place.height)
end

local function PlaceLootFrame(lootFrame, generalFrame)
    local relativeTo, relativePoint = generalFrame, "TOPLEFT"
    local left, bottom, width, height = GetLootSlot(generalFrame)
    local state = addonTable.GetOakCharacterState()
    local own = state and state.lootPlace
    if own then
        -- The player moved it. The place is kept as a share of the free space,
        -- so it holds on another resolution or UI scale.
        local screenWidth, screenHeight = UIParent:GetSize()
        if not own.x then own.x, own.y = GetScreenShare(own) end
        relativeTo, relativePoint = UIParent, "BOTTOMLEFT"
        width, height = math.min(own.width, screenWidth), math.min(own.height, screenHeight)
        left, bottom = own.x * (screenWidth - width), own.y * (screenHeight - height)
    end
    if not width then return end

    if lootFrame:GetNumPoints() == 1 then
        local point, currentTo, currentPoint, x, y = lootFrame:GetPoint(1)
        if point == "BOTTOMLEFT" and currentTo == relativeTo and currentPoint == relativePoint
            and NearlyEqual(x, left) and NearlyEqual(y, bottom)
            and NearlyEqual(lootFrame:GetWidth(), width) and NearlyEqual(lootFrame:GetHeight(), height) then
            return
        end
    end

    -- Anchored to General unless moved, so Loot follows it when EUI or Edit
    -- Mode moves it.
    BaseClearAllPoints(lootFrame)
    BaseSetPoint(lootFrame, "BOTTOMLEFT", relativeTo, relativePoint, left, bottom)
    BaseSetSize(lootFrame, width, height)
end

-- Loot is a fixed window, so it has no minimize button. The button's own alpha
-- and mouse state are never changed by Blizzard, so setting them is enough.
local function DisableLootMinimizeButton(frame)
    local buttonFrame = frame.buttonFrame or _G[frame:GetName() .. "ButtonFrame"]
    local button = buttonFrame and buttonFrame.minimizeButton
        or _G[frame:GetName() .. "ButtonFrameMinimizeButton"]
    if button then
        button:SetAlpha(0)
        button:EnableMouse(false)
    end
end

local function ForceTransparency(frame, numID)
    if frame then
        FCF_SetWindowColor(frame, 0, 0, 0)
        FCF_SetWindowAlpha(frame, 0)
    end
    -- FIX: Pass explicit numeric ID to avoid API errors
    if numID and type(numID) == "number" then
        SetChatWindowColor(numID, 0, 0, 0)
        SetChatWindowAlpha(numID, 0)
    end
end

local function SaveDockedChatWindow(frame, numID, locked)
    if not frame or not numID then
        return
    end

    SaveChatWindowPresentation(frame, numID, true, locked ~= false)
    SaveChatWindowFont(frame, numID, 14)
    ForceTransparency(frame, numID)
end

local function GetNextDockIndex()
    if GENERAL_CHAT_DOCK and type(FCFDock_GetChatFrames) == "function" then
        local ok, frames = pcall(FCFDock_GetChatFrames, GENERAL_CHAT_DOCK)
        if ok and type(frames) == "table" then
            return #frames + 1
        end
    end
    return 3
end

local function DockChatFrame(frame)
    if not frame or type(FCF_DockFrame) ~= "function" then
        return false
    end

    -- Remove stale server-backed dock metadata before assigning the frame to
    -- Blizzard's current dock list. FCF_DockFrame then persists a numeric slot.
    if type(FCF_UnDockFrame) == "function" then
        pcall(FCF_UnDockFrame, frame)
    end

    local ok = pcall(FCF_DockFrame, frame, GetNextDockIndex())
    return ok and frame.isDocked and true or false
end

local function SaveChatDock()
    if type(FCF_SaveDock) == "function" then
        pcall(FCF_SaveDock)
    end
end

local function SelectDockedChatWindow(frame)
    if frame and type(FCF_SelectDockFrame) == "function" then
        pcall(FCF_SelectDockFrame, frame)
    end
end

local function SyncChatFrameGroups(frame, groupsToAdd, groupsToRemove)
    if not frame then
        return
    end

    if groupsToRemove then
        for _, group in ipairs(groupsToRemove) do
            ChatFrame_RemoveMessageGroup(frame, group)
        end
    end

    if groupsToAdd then
        for _, group in ipairs(groupsToAdd) do
            ChatFrame_AddMessageGroup(frame, group)
        end
    end
end

local function ApplyChatFrameGroups(frame, groupsToAdd)
    SyncChatFrameGroups(frame, groupsToAdd, OAK_PLAYER_MESSAGE_GROUPS)
end

local function GetChatFrameID(frame)
    if not frame then
        return nil
    end

    if frame.GetID then
        local id = frame:GetID()
        if type(id) == "number" and id > 0 then
            return id
        end
    end

    if frame.GetName then
        local name = frame:GetName()
        if name then
            return tonumber(name:match("^ChatFrame(%d+)$"))
        end
    end
end

local function FindChatWindowByName(...)
    for i = 1, NUM_CHAT_WINDOWS do
        local name = GetChatWindowInfo(i)
        for j = 1, select("#", ...) do
            if name == select(j, ...) then
                return _G["ChatFrame"..i], i
            end
        end
    end
end

local function FindLootWindow()
    return FindChatWindowByName(LOOT or "Loot", "Loot")
end

-- ==========================================
-- CHAT MODE
-- ==========================================
local CHAT_MODES = { window = true, tab = true, default = true }

-- Characters set up before the choice existed have no saved mode. Those with a
-- separate Loot window keep it; everyone else's chat is left alone.
function addonTable.GetOakChatMode()
    local state = addonTable.GetOakCharacterState()
    if state and CHAT_MODES[state.chatMode] then return state.chatMode end
    if state and state.completed == true then
        local lootFrame = FindLootWindow()
        if lootFrame and not lootFrame.isDocked then return "window" end
        if lootFrame then return "tab" end
    end
    return "default"
end

-- Blizzard's "classic" chat style sends everything typed through the main
-- window, so the Loot window never opens an input box of its own.
local function ApplyInputStyle(mode)
    local state = addonTable.GetOakCharacterState(true)
    local current = GetCVar("chatStyle")
    if mode == "window" then
        if current ~= "classic" then
            state.chatStyleBefore = current
            SetCVar("chatStyle", "classic")
        end
    elseif state.chatStyleBefore then
        if current == "classic" then SetCVar("chatStyle", state.chatStyleBefore) end
        state.chatStyleBefore = nil
    end
end

local function CloseLootInputStrip()
    if addonTable.GetOakChatMode() ~= "window" or not CanCloseLootInputStrip() then return end
    local lootFrame = FindLootWindow()
    if not lootFrame or lootFrame.isDocked then return end
    local chat, _, EUI = GetEllesmereChat()
    local data = EUI._chatCFD(lootFrame)
    local insets = data and data._bgIns
    if not insets then return end
    insets.b = -6
    if data.inputDiv then data.inputDiv:SetAlpha(0) end
    if chat.PositionChatPanel then chat.PositionChatPanel(lootFrame) end
    if chat.EngineLayoutWindow then chat.EngineLayoutWindow(lootFrame) end
end

local inputStripHooked
local function HideLootInput(lootFrame)
    ApplyInputStyle("window")
    local editBox = lootFrame.editBox or _G[lootFrame:GetName() .. "EditBox"]
    if editBox then
        -- One that was already open stays hidden until the next reload closes it.
        editBox:SetAlpha(0)
        editBox:EnableMouse(false)
    end
    if not inputStripHooked and CanCloseLootInputStrip() then
        inputStripHooked = true
        -- EUI's own function, not one of Blizzard's.
        hooksecurefunc((GetEllesmereChat()), "ApplyInputPosition", CloseLootInputStrip)
    end
    CloseLootInputStrip()
end

-- Match the Loot tab to the fade of the main tab strip.
local function SyncLootTabAlpha(lootFrame)
    local tab = _G[lootFrame:GetName() .. "Tab"]
    if not tab or lootFrame:IsMouseOver() or tab:IsMouseOver() then return end
    local dock = _G.GeneralDockManager or ChatFrame1
    tab:SetAlpha(dock:GetAlpha())
end

-- Remembers where the player dropped or resized the Loot window. Putting it
-- back next to General gives the place back to OakUI.
local function RememberLootPlace(lootFrame)
    if addonTable.GetOakChatMode() ~= "window" or lootFrame ~= FindLootWindow() or lootFrame.isDocked then return end
    local place = CaptureFrameGeometry(lootFrame)
    local generalLeft, generalTop = ChatFrame1:GetLeft(), ChatFrame1:GetTop()
    if not place or not generalLeft or not generalTop then return end

    local left, bottom, width, height = GetLootSlot(ChatFrame1)
    local function Near(a, b) return math.abs(a - b) < 4 end
    local inSlot = Near(place.left, generalLeft + left) and Near(place.bottom, generalTop + bottom)
        and Near(place.width, width) and Near(place.height, height)
    local own
    if not inSlot then
        own = { width = place.width, height = place.height }
        own.x, own.y = GetScreenShare(place)
    end
    addonTable.GetOakCharacterState(true).lootPlace = own
end

-- Same per-window hook EUI uses. Every drag and resize ends with this call;
-- Blizzard putting a window back does not.
local watchedLootFrame
local function WatchLootMoves(lootFrame)
    if watchedLootFrame == lootFrame then return end
    watchedLootFrame = lootFrame
    hooksecurefunc(lootFrame, "StopMovingOrSizing", function(frame)
        C_Timer.After(0, function()
            -- EUI also calls it when a drag starts.
            if not IsMouseButtonDown("LeftButton") then RememberLootPlace(frame) end
        end)
    end)
end

local function KeepLootWindowInPlace()
    if addonTable.GetOakChatMode() ~= "window" then return end
    local lootFrame = FindLootWindow()
    if not lootFrame or lootFrame.isDocked or not ChatFrame1 then return end

    if lootFrame.minimized and type(FCF_MaximizeFrame) == "function" then
        pcall(FCF_MaximizeFrame, lootFrame)
    end
    WatchLootMoves(lootFrame)
    PlaceLootFrame(lootFrame, ChatFrame1)
    DisableLootMinimizeButton(lootFrame)
    HideLootInput(lootFrame)
    SyncLootTabAlpha(lootFrame)
end

local function AddUniqueChannel(channelNames, channelName)
    if not channelName or channelName == "" then
        return
    end

    for _, existingName in ipairs(channelNames) do
        if existingName == channelName then
            return
        end
    end

    table.insert(channelNames, channelName)
end

local function GetChannelShortcut(channelID)
    if C_ChatInfo and type(C_ChatInfo.GetChannelShortcutForChannelID) == "function" then
        return C_ChatInfo.GetChannelShortcutForChannelID(channelID)
    end
end

local function GetTradeChannelNames()
    local channelNames = {}
    AddUniqueChannel(channelNames, GetChannelShortcut(2) or TRADE or "Trade")
    AddUniqueChannel(channelNames, GetChannelShortcut(42) or GetChannelShortcut(45) or SERVICES or "Services")
    return channelNames
end

local function AddChatChannel(frame, channelName)
    if not frame or not channelName then
        return
    end

    if frame.AddChannel then
        frame:AddChannel(channelName)
    elseif ChatFrame_AddChannel then
        ChatFrame_AddChannel(frame, channelName)
    end
end

local function RemoveChatChannel(frame, channelName)
    if not frame or not channelName then
        return
    end

    if frame.RemoveChannel then
        frame:RemoveChannel(channelName)
    elseif ChatFrame_RemoveChannel then
        ChatFrame_RemoveChannel(frame, channelName)
    end
end

local function RouteChannelsToFrame(targetFrame, channelsToRoute, ...)
    local otherFrameCount = select("#", ...)

    for _, channelName in ipairs(channelsToRoute) do
        AddChatChannel(targetFrame, channelName)

        for i = 1, otherFrameCount do
            RemoveChatChannel(select(i, ...), channelName)
        end
    end
end

local function FindOrOpenWindow(name, fallbackName)
    local frame, id = FindChatWindowByName(name, fallbackName)
    if not frame and type(FCF_OpenNewWindow) == "function" then
        frame, id = FCF_OpenNewWindow(name)
        if not frame then
            frame, id = FindChatWindowByName(name, fallbackName)
        end
        id = id or GetChatFrameID(frame)
    end
    if not frame or not id then return end

    FCF_SetWindowName(frame, name)
    SetChatWindowName(id, name)
    frame:Show()
    return frame, id
end

local function PlaceGeneral()
    RestoreFrameGeometry(ChatFrame1, BuildGeneralChatGeometry(CaptureFrameGeometry(ChatFrame1)))
end

local function BuildOakChatWindows(mode)
    -- Keep the size chosen before the reset.
    local geometry = BuildGeneralChatGeometry(CaptureFrameGeometry(ChatFrame1))
    FCF_ResetChatWindows()

    -- 1. General
    local general = ChatFrame1
    FCF_SetWindowName(general, GENERAL or "General")
    RestoreFrameGeometry(general, geometry)
    SaveChatWindowPresentation(general, 1, true, true)
    SaveChatWindowFont(general, 1, 14)
    ForceTransparency(general, 1)
    SaveChatWindowPosition(general)
    SyncChatFrameGroups(general, nil, OAK_LOOT_GROUPS)
    ApplyChatFrameGroups(general, OAK_GENERAL_PLAYER_GROUPS)

    -- 2. Loot, as its own window or as a tab
    local loot, lootID = FindOrOpenWindow(LOOT or "Loot", "Loot")
    if not loot then return false, "The Loot chat window could not be created." end
    if mode == "window" then
        FCF_UnDockFrame(loot)
        loot:SetUserPlaced(true)
        loot:Show()
        PlaceLootFrame(loot, general)
        SaveChatWindowPresentation(loot, lootID, true, true)
        SaveChatWindowFont(loot, lootID, 14)
        ForceTransparency(loot, lootID)
        SaveChatWindowPosition(loot)
    else
        if not DockChatFrame(loot) then return false, "The Loot tab could not be added to the chat window." end
        SaveDockedChatWindow(loot, lootID, true)
    end
    SyncChatFrameGroups(loot, OAK_LOOT_GROUPS, nil)
    ApplyChatFrameGroups(loot, OAK_LOOT_PLAYER_GROUPS)

    -- 3. Trade tab
    local trade, tradeID = FindOrOpenWindow(TRADE or "Trade", "Trade")
    if not trade or not DockChatFrame(trade) then
        return false, "The Trade tab could not be added to the chat window."
    end
    SaveDockedChatWindow(trade, tradeID, true)
    SyncChatFrameGroups(trade, { "CHANNEL" }, OAK_LOOT_GROUPS)
    ApplyChatFrameGroups(trade, OAK_TRADE_PLAYER_GROUPS)
    RouteChannelsToFrame(trade, GetTradeChannelNames(), general, loot)

    if type(FCF_DockUpdate) == "function" then FCF_DockUpdate() end
    SaveChatDock()
    SelectDockedChatWindow(general)
    return true
end

-- Applies one of the three setups. Returns true, or false and a reason. The
-- caller asks for the reload that finishes it.
function addonTable.ApplyOakChatChoice(mode)
    if not CHAT_MODES[mode] then return false, "Unknown chat setup." end
    if InCombatLockdown() then return false, "Leave combat before changing the chat setup." end
    if not ChatFrame1 then return false, "Chat is still loading. Try again in a moment." end

    local state = addonTable.GetOakCharacterState(true)
    local hadOakChat = addonTable.GetOakChatMode() ~= "default"
    state.lootPlace = nil

    if mode == "default" then
        if hadOakChat then
            local ok, err = pcall(FCF_ResetChatWindows)
            if not ok then return false, tostring(err) end
        end
    else
        local ok, result, reason = pcall(BuildOakChatWindows, mode)
        if not ok then return false, tostring(result) end
        if not result then return false, reason end
    end

    state.chatMode = mode
    ApplyInputStyle(mode)
    KeepLootWindowInPlace()
    addonTable.MarkOakChatGeometryAfterReload()
    return true
end

-- Runs once after the reload that follows an install, when Edit Mode is done.
function addonTable.ApplyOakChatWindowGeometry()
    if InCombatLockdown() then return false end
    local mode = addonTable.GetOakChatMode()
    if mode == "default" then return true end
    if not ChatFrame1 then return false end

    PlaceGeneral()
    SaveChatWindowPosition(ChatFrame1)
    if mode == "window" then
        local lootFrame = FindLootWindow()
        if not lootFrame then return false end
        KeepLootWindowInPlace()
        SaveChatWindowPosition(lootFrame)
    end
    return true
end

-- ==========================================
-- OLDER PROFILES WITHOUT A CHAT SIZE
-- ==========================================
-- Older OakUI profiles place the middle of the chat window and leave its size
-- to the Edit Mode layout. A specialization on one of Blizzard's layouts then
-- gets a smaller window, away from the screen edge. These get the corner and
-- size an install saves now. Any other saved place is the player's own.
local OLD_CHAT_X, OLD_CHAT_Y = -827.67, -467
local OAK_CHAT_WIDTH, OAK_CHAT_HEIGHT = 478, 149
local BLIZZARD_CHAT_WIDTH, BLIZZARD_CHAT_HEIGHT = 430, 170

local function HasOldChatPlace(chat)
    local place = type(chat) == "table" and not chat.chatSize and chat.chatPosition
    return type(place) == "table" and place.point == "CENTER" and (place.relPoint or "CENTER") == "CENTER"
        and math.abs((tonumber(place.x) or 0) - OLD_CHAT_X) < 1.5
        and math.abs((tonumber(place.y) or 0) - OLD_CHAT_Y) < 1.5
end

local function UpgradeOldChatPlaces()
    local state = addonTable.GetOakCharacterState()
    local live = type(_G._ECHAT_DB) == "table" and _G._ECHAT_DB.profile
    if InCombatLockdown() or not state or state.pendingChatGeometry or not ChatFrame1 or type(live) ~= "table"
        or addonTable.GetOakChatMode() == "default" then
        return
    end

    local geometry = {
        left = 0, bottom = GetGeneralChatBottom(),
        width = OAK_CHAT_WIDTH, height = OAK_CHAT_HEIGHT,
    }
    if HasOldChatPlace(live.chat) then
        -- A size set in Edit Mode is kept; Blizzard's default is not.
        local width, height = ChatFrame1:GetSize()
        if not (NearlyEqual(width, BLIZZARD_CHAT_WIDTH) and NearlyEqual(height, BLIZZARD_CHAT_HEIGHT)) then
            geometry.width, geometry.height = width, height
        end
        RestoreFrameGeometry(ChatFrame1, geometry)
        KeepLootWindowInPlace()
    end

    local db = _G.EllesmereUIDB
    for _, role in ipairs({ "dps", "heals" }) do
        local profile = db and db.profiles and db.profiles[addonTable.GetOakSyncedRoleProfileName(role)]
        local saved = profile and profile.addons and profile.addons.EllesmereUIChat
        if saved and HasOldChatPlace(saved.chat) then
            saved.chat.chatPosition = {
                point = "BOTTOMLEFT", relPoint = "BOTTOMLEFT", x = geometry.left, y = geometry.bottom,
            }
            saved.chat.chatSize = { w = geometry.width, h = geometry.height }
        end
    end
end

-- ==========================================
-- KEEPING LOOT IN PLACE
-- ==========================================
local checkQueued
local function CheckLootWindow()
    -- Never pull the window out of the player's hand.
    if IsMouseButtonDown("LeftButton") then
        C_Timer.After(0.5, CheckLootWindow)
        return
    end
    checkQueued = nil
    KeepLootWindowInPlace()
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "UPDATE_CHAT_WINDOWS", "UPDATE_FLOATING_CHAT_WINDOWS",
    "EDIT_MODE_LAYOUTS_UPDATED", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED", "PLAYER_REGEN_ENABLED",
}) do
    events:RegisterEvent(event)
end
local function QueueLootCheck()
    if checkQueued then return end
    checkQueued = true
    -- Next frame, once Blizzard has finished its own chat pass.
    C_Timer.After(0, CheckLootWindow)
end
events:SetScript("OnEvent", function(_, event, isLogin, isReload)
    QueueLootCheck()
    -- Late enough for EUI to have taken over the chat window's place.
    if event == "PLAYER_ENTERING_WORLD" and (isLogin or isReload) then C_Timer.After(5, UpgradeOldChatPlaces) end
end)
-- EUI's scale slider fires no scale event, but it does resize the screen frame.
events:SetAllPoints(UIParent)
events:SetScript("OnSizeChanged", QueueLootCheck)
