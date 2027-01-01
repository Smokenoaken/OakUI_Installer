local addonName, addonTable = ...

local syncFrame
local ellesmereHooked = false

local function TrimProfileName(profileName)
    return tostring(profileName or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function GetProfileSyncDB()
    OakUI_DB = OakUI_DB or {}
    OakUI_DB.profileSync = OakUI_DB.profileSync or {}
    OakUI_DB.profileSync.ellesmereRoleProfiles = OakUI_DB.profileSync.ellesmereRoleProfiles or {}
    return OakUI_DB.profileSync
end

local function GetDefaultRoleProfileName(role)
    if addonTable.GetOakEllesmereRoleProfileName then
        return addonTable.GetOakEllesmereRoleProfileName(role)
    end
    return role == "heals" and "OakUI Healer" or "OakUI Tank/DPS"
end

local function GetOakRoleProfileName(role)
    role = role == "heals" and "heals" or "dps"
    local syncDB = OakUI_DB and OakUI_DB.profileSync
    local roleProfiles = syncDB and syncDB.ellesmereRoleProfiles
    local profileName = roleProfiles and TrimProfileName(roleProfiles[role]) or ""
    local default = GetDefaultRoleProfileName(role)
    local db = _G.EllesmereUIDB
    local profiles = type(db) == "table" and db.profiles
    if type(profiles) == "table" and not profiles[profileName] then
        -- The one installed last was deleted or renamed, so use one that is there.
        local known = OakUI_DB and OakUI_DB.layoutTransform and OakUI_DB.layoutTransform.ellesmereProfileRoles
        if profiles[db.activeProfile] and known and known[db.activeProfile] == role then return db.activeProfile end
        if profiles[default] then return default end
    end
    return profileName ~= "" and profileName or default
end

function addonTable.RegisterOakRoleProfileName(role, profileName)
    role = role == "heals" and "heals" or role == "dps" and "dps" or nil
    profileName = TrimProfileName(profileName)
    if not role or profileName == "" then return false end

    local syncDB = GetProfileSyncDB()
    syncDB.ellesmereRoleProfiles[role] = profileName
    return true
end

function addonTable.GetOakSyncedRoleProfileName(role)
    return GetOakRoleProfileName(role)
end

-- ==========================================
-- KEEPING THE TWO ROLES THE SAME
-- ==========================================
-- Uses EllesmereUI's own module sync. Party and raid frames stay separate, and
-- EllesmereUI itself never syncs positions, sizes or Cooldown Manager spells.
local function GetRoleSyncContext()
    local EUI, db = _G.EllesmereUI, _G.EllesmereUIDB
    if type(EUI) ~= "table" or type(EUI._ADDON_DB_MAP) ~= "table" or type(EUI.SyncModuleFromProfile) ~= "function" then return end
    if type(db) ~= "table" or type(db.profiles) ~= "table" then return end
    local dps, heals = GetOakRoleProfileName("dps"), GetOakRoleProfileName("heals")
    if dps == heals or not db.profiles[dps] or not db.profiles[heals] then return end
    return EUI, db, dps, heals
end

-- A module has one sync group. One the player shares with other profiles is
-- left alone, or OakUI's settings would spread to those.
local function IsSharedGroup(db, group, dps, heals)
    if type(group) ~= "table" then return false end
    local others = 0
    for name, member in pairs(group) do
        if member and name ~= dps and name ~= heals and db.profiles[name] then others = others + 1 end
    end
    return others > 1 or others == 1 and (group[dps] or group[heals]) and true or false
end

local function ForEachRoleSyncModule(callback)
    local EUI, db, dps, heals = GetRoleSyncContext()
    if not EUI then return false end
    db.syncedModules = db.syncedModules or {}
    for _, entry in ipairs(EUI._ADDON_DB_MAP) do
        local group = db.syncedModules[entry.folder]
        if entry.folder ~= "EllesmereUIRaidFrames" and not IsSharedGroup(db, group, dps, heals) then
            callback(entry.folder, type(group) == "table" and group or {}, EUI, db, dps, heals)
        end
    end
    return true
end

function addonTable.CanSyncOakRoles()
    return GetRoleSyncContext() ~= nil
end

-- Bags does not count: EllesmereUI syncs it by itself for new profiles.
function addonTable.GetOakRoleSync()
    local synced = false
    ForEachRoleSyncModule(function(folder, group, _, _, dps, heals)
        if folder ~= "EllesmereUIBags" and group[dps] and group[heals] then synced = true end
    end)
    return synced
end

-- source: the profile whose settings the other role takes now. Without it they
-- are only grouped, and the active profile is copied at the next reload.
function addonTable.SetOakRoleSync(enabled, source)
    return ForEachRoleSyncModule(function(folder, group, EUI, db, dps, heals)
        if not enabled then
            if group[dps] and group[heals] then db.syncedModules[folder] = nil end
            return
        end
        if group[dps] and group[heals] then return end
        local targets = { [dps] = true, [heals] = true }
        if source and type(EUI.ProfileBackup_TakeSync) == "function" then
            EUI.ProfileBackup_TakeSync(folder, { source == dps and heals or dps })
        end
        db.syncedModules[folder] = targets
        if source then EUI.SyncModuleFromProfile(folder, source, targets) end
    end)
end

-- The profile in use is the one the player has been changing.
function addonTable.SetOakRoleSyncFromTweaks(enabled)
    local _, db, dps, heals = GetRoleSyncContext()
    if not db then return end
    addonTable.SetOakRoleSync(enabled, db.activeProfile == heals and heals or dps)
end

-- EllesmereUI takes an imported profile out of every sync group.
function addonTable.GetOakSyncMemberships(profileName)
    local db, folders = _G.EllesmereUIDB, {}
    for folder, group in pairs(type(db) == "table" and db.syncedModules or {}) do
        if type(group) == "table" and group[profileName] then folders[#folders + 1] = folder end
    end
    return folders
end

function addonTable.RestoreOakSyncMemberships(profileName, folders)
    local db = _G.EllesmereUIDB
    for _, folder in ipairs(folders) do
        local group = type(db) == "table" and db.syncedModules and db.syncedModules[folder]
        if type(group) == "table" then group[profileName] = true end
    end
end

-- ==========================================
-- SWITCHING WITH TALENTS (FOREVER)
-- ==========================================
-- Forever has one EllesmereUI spec per class, so EllesmereUI can't pick a
-- profile for the second set of talents. Each character has its own answer:
-- 1 or 2 is the set that heals, "always" both, "never" none, nil not asked.
if addonTable.IsForever then
    local NO_HEALS = { WARRIOR = true, ROGUE = true, MAGE = true, WARLOCK = true, HUNTER = true }
    local waiting = false

    local function GetHealSets()
        local syncDB = GetProfileSyncDB()
        syncDB.healSets = syncDB.healSets or {}
        return syncDB.healSets
    end

    function addonTable.GetOakFollowTalents()
        return GetProfileSyncDB().followTalents == true
    end

    function addonTable.GetOakHealSet()
        local choice = GetHealSets()[UnitGUID("player")]
        if choice == nil and NO_HEALS[select(2, UnitClass("player"))] then return "never" end
        return choice
    end

    function addonTable.ApplyOakFollowTalents()
        local EUI, db, choice = _G.EllesmereUI, _G.EllesmereUIDB, addonTable.GetOakHealSet()
        if not addonTable.GetOakFollowTalents() or choice == nil then return end
        if type(EUI) ~= "table" or type(EUI.SwitchProfile) ~= "function" or type(db) ~= "table" or type(db.profiles) ~= "table" then return end
        if InCombatLockdown() then
            waiting = true
            return
        end
        waiting = false
        local heals = choice == "always" or choice == C_SpecializationInfo.GetActiveSpecGroup()
        local target = GetOakRoleProfileName(heals and "heals" or "dps")
        -- A profile the player made and switched to is left alone.
        if db.activeProfile ~= GetOakRoleProfileName(heals and "dps" or "heals") or not db.profiles[target] then return end
        EUI.SwitchProfile(target)
        EUI.RefreshAllAddons()
    end

    function addonTable.SetOakHealSet(choice)
        GetHealSets()[UnitGUID("player")] = choice
        addonTable.ApplyOakFollowTalents()
    end

    function addonTable.SetOakFollowTalents(enabled)
        GetProfileSyncDB().followTalents = enabled == true
        addonTable.ApplyOakFollowTalents()
    end

    local talentFrame = CreateFrame("Frame")
    talentFrame:RegisterEvent("PLAYER_LOGIN")
    talentFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    talentFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
    talentFrame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" and not waiting then return end
        C_Timer.After(event == "PLAYER_LOGIN" and 1 or 0, addonTable.ApplyOakFollowTalents)
        if event == "PLAYER_LOGIN" and addonTable.GetOakFollowTalents() and addonTable.GetOakHealSet() == nil then
            C_Timer.After(6, function()
                print("|cff17ee15[OakUI]|r Which talents does this character heal with? Pick it under /oak, Tweaks, Profiles, so OakUI can switch your profile.")
            end)
        end
    end)
end

local function IsAddonLoaded(folder)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        return C_AddOns.IsAddOnLoaded(folder)
    end
    return IsAddOnLoaded and IsAddOnLoaded(folder)
end

local function GetEllesmereActiveProfile()
    local EUI = _G.EllesmereUI
    if EUI and type(EUI.GetActiveProfileName) == "function" then
        local ok, profileName = pcall(EUI.GetActiveProfileName)
        if ok then return profileName end
    end
    return type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.activeProfile or nil
end

local function SyncFromEllesmere(profileName)
    if GetEllesmereActiveProfile() ~= profileName then return end

    if addonTable.ApplyOakRoundedBorderPreferenceToProfile then
        pcall(addonTable.ApplyOakRoundedBorderPreferenceToProfile, profileName)
    end
end

local function TryHookEllesmere()
    if ellesmereHooked or not hooksecurefunc or not IsAddonLoaded("EllesmereUI") then return end

    local EUI = _G.EllesmereUI
    if not EUI or type(EUI.SwitchProfile) ~= "function" then return end

    local ok = pcall(hooksecurefunc, EUI, "SwitchProfile", function(profileName)
        SyncFromEllesmere(profileName)
        if addonTable.QueueEllesmereChatLineFadeRefresh then
            addonTable.QueueEllesmereChatLineFadeRefresh()
        end
    end)
    ellesmereHooked = ok == true
end

local function TryInstallProfileSyncHooks()
    TryHookEllesmere()

    if ellesmereHooked and syncFrame then
        syncFrame:UnregisterEvent("ADDON_LOADED")
        syncFrame:UnregisterEvent("PLAYER_LOGIN")
    end
end

local function SyncCurrentEllesmereProfile()
    local profileName = GetEllesmereActiveProfile()
    if profileName then
        SyncFromEllesmere(profileName)
    end
end

syncFrame = CreateFrame("Frame")
syncFrame:RegisterEvent("ADDON_LOADED")
syncFrame:RegisterEvent("PLAYER_LOGIN")
syncFrame:SetScript("OnEvent", function(self, event, loadedAddon)
    if event == "ADDON_LOADED"
        and loadedAddon ~= addonName
        and loadedAddon ~= "EllesmereUI"
    then
        return
    end

    TryInstallProfileSyncHooks()

    if event == "ADDON_LOADED" and loadedAddon == "EllesmereUI" then
        SyncCurrentEllesmereProfile()
    end

    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        SyncCurrentEllesmereProfile()
        if C_Timer and C_Timer.After then
            C_Timer.After(0.25, function()
                TryInstallProfileSyncHooks()
                SyncCurrentEllesmereProfile()
            end)
            C_Timer.After(1, function()
                TryInstallProfileSyncHooks()
                SyncCurrentEllesmereProfile()
            end)
            C_Timer.After(3, function()
                TryInstallProfileSyncHooks()
                SyncCurrentEllesmereProfile()
                if syncFrame and not ellesmereHooked then
                    syncFrame:UnregisterEvent("ADDON_LOADED")
                end
            end)
        end
    end
end)
