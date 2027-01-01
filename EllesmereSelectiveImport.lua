local _, addonTable = ...
local P = addonTable.Profiles

local ROLE_PROFILE_NAMES = {
    dps = "OakUI Tank/DPS",
    heals = "OakUI Healer",
}

-- Every part an update can touch, in the order the page lists them.
local PARTS = {
    { key = "EllesmereUIActionBars", label = "Action Bars" },
    { key = "EllesmereUINameplates", label = "Nameplates" },
    { key = "EllesmereUIUnitFrames", label = "Unit Frames" },
    { key = "EllesmereUICooldownManager", label = "Cooldown Manager" },
    { key = "EllesmereUIResourceBars", label = "Resource Bars" },
    { key = "EllesmereUIRaidFrames", label = "Raid Frames" },
    { key = "EllesmereUIAuraBuffReminders", label = "AuraBuff Reminders" },
    { key = "EllesmereUIQoL", label = "Quality of Life" },
    { key = "EllesmereUIDragonRiding", label = "Dragon Riding" },
    { key = "EllesmereUIBags", label = "Bags" },
    { key = "EllesmereUIFriends", label = "Friends List" },
    { key = "EllesmereUIMythicTimer", label = "Mythic+ Timer" },
    { key = "EllesmereUIQuestTracker", label = "Quest Tracker" },
    { key = "EllesmereUIMinimap", label = "Minimap" },
    { key = "EllesmereUIDamageMeters", label = "Damage Meters" },
    { key = "EllesmereUIChat", label = "Chat" },
    { key = "EllesmereUIDataBars", label = "DataBars" },
    { key = "EllesmereUIGroupFinder", label = "Group Finder" },
    { key = "EllesmereUIQuickdraw", label = "Quickdraw" },
    { key = "layout", label = "Positions" },
    { key = "look", label = "Fonts and accent color" },
}

local PARTS_BY_KEY = {}
for _, part in ipairs(PARTS) do PARTS_BY_KEY[part.key] = part end

-- What a player's own play leaves in a module. OakUI never ships these, and an
-- import puts the player's own back.
local PLAYER_RECORDS = {
    EllesmereUIMythicTimer = { "bestObjectiveSplits", "fastestRunSplits" },
    EllesmereUIAuraBuffReminders = { "lastUsedFlask", "lastUsedFood", "lastUsedWeaponEnchant", "talentReminders" },
    EllesmereUIDataBars = { "characters" },
    EllesmereUIQoL = { "chars" },
    EllesmereUIBags = {
        "bagItemOrder", "bagVisualOrder", "bagPinnedItems", "bagUserCategories", "bagCategoryOrder",
        "bagCategoryState", "bagDisabledCategories", "bagHiddenInAllItems", "bagCategoryBlock",
    },
}

local function DeepCopy(src, seen)
    if type(src) ~= "table" then return src end
    if seen and seen[src] then return seen[src] end
    seen = seen or {}
    local copy = {}
    seen[src] = copy
    for key, value in pairs(src) do
        if type(value) ~= "function" and type(value) ~= "userdata" then
            copy[DeepCopy(key, seen)] = DeepCopy(value, seen)
        end
    end
    return copy
end

local function TrimProfileString(profileString)
    return tostring(profileString or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function GetEncodedProfile(role)
    local isForever = addonTable.IsForever == true
    if role == "heals" then
        local healer = TrimProfileString(isForever and P.ELLESMERE_PROFILE_FOREVER_HEALS or P.ELLESMERE_PROFILE_HEALS)
        if healer ~= "" then return healer end
    end
    local encoded = TrimProfileString(isForever and P.ELLESMERE_PROFILE_FOREVER or P.ELLESMERE_PROFILE)
    if encoded ~= "" then return encoded end
    return TrimProfileString(P.ELLESMERE_PROFILE)
end

addonTable.GetOakEllesmereEncodedProfile = GetEncodedProfile

local function GetProfilesDB()
    return type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB
end

function addonTable.GetOakEllesmereRoleProfileName(role)
    role = role == "heals" and "heals" or "dps"
    return ROLE_PROFILE_NAMES[role]
end

-- ==========================================
-- PLAYER RECORDS
-- ==========================================
local savedRecords = {}

-- Reads the profile about to be replaced, or the active one a new profile is
-- made from. Also called before a profile is deleted to be installed again.
function addonTable.SaveOakPlayerRecords(profileName)
    if savedRecords[profileName] then return end
    local db = GetProfilesDB()
    local profile = db and db.profiles and (db.profiles[profileName] or db.profiles[db.activeProfile])
    local addons = type(profile) == "table" and profile.addons
    local saved = {}
    for folder, keys in pairs(PLAYER_RECORDS) do
        local module = type(addons) == "table" and addons[folder]
        if type(module) == "table" then
            saved[folder] = {}
            for _, key in ipairs(keys) do saved[folder][key] = DeepCopy(module[key]) end
        end
    end
    savedRecords[profileName] = saved
end

function addonTable.RestoreOakPlayerRecords(profileName)
    local db = GetProfilesDB()
    local profile = db and db.profiles and db.profiles[profileName]
    local addons = type(profile) == "table" and profile.addons
    for folder, records in pairs(savedRecords[profileName] or {}) do
        local module = type(addons) == "table" and addons[folder]
        if type(module) == "table" then
            for key, value in pairs(records) do module[key] = value end
        end
    end
    savedRecords[profileName] = nil
end

local function WithoutRecords(folder, module)
    local keys = PLAYER_RECORDS[folder]
    if not keys then return module end
    local copy = {}
    for key, value in pairs(module) do copy[key] = value end
    for _, key in ipairs(keys) do copy[key] = nil end
    return copy
end

-- text: a profile string OakUI shipped earlier. Without it, the one it ships now.
local function DecodeOakEllesmerePayload(role, text)
    if not _G.EllesmereUI or type(_G.EllesmereUI.DecodeImportString) ~= "function" then
        return nil, "EllesmereUI import APIs are unavailable."
    end

    local encoded = text or GetEncodedProfile(role)
    if encoded == "" then
        return nil, "OakUI's Ellesmere profile string is missing."
    end

    local payload, err = _G.EllesmereUI.DecodeImportString(encoded)
    if not payload then
        return nil, err or "Could not decode OakUI's Ellesmere profile string."
    end
    local addons = type(payload.data) == "table" and payload.data.addons
    for folder in pairs(PLAYER_RECORDS) do
        if type(addons) == "table" and addons[folder] then addons[folder] = WithoutRecords(folder, addons[folder]) end
    end
    if addonTable.ApplyForeverImportDefaults then
        addonTable.ApplyForeverImportDefaults(payload.data)
    end
    return payload
end

-- ==========================================
-- COMPARING SETTINGS
-- ==========================================
-- An update compares three versions of every setting: what OakUI shipped when
-- the player last installed or updated, what it ships now, and what the player
-- has. Each profile's record keeps the shipped text, which parts came from it,
-- and the places where the stored profile already differed right after it
-- (settled: OakUI's own screen size and corner adjustments, for example).
local function Same(first, second)
    if type(first) == "table" and next(first) == nil then first = nil end
    if type(second) == "table" and next(second) == nil then second = nil end
    if type(first) == "number" and type(second) == "number" then return math.abs(first - second) < 0.001 end
    if type(first) ~= "table" or type(second) ~= "table" then return first == second end
    for key, value in pairs(first) do
        if not Same(value, second[key]) then return false end
    end
    for key, value in pairs(second) do
        if first[key] == nil and not Same(nil, value) then return false end
    end
    return true
end

local function CountKeys(source)
    local count = 0
    for _ in pairs(source) do count = count + 1 end
    return count
end

-- Colors, positions and lists only make sense as one setting.
local function IsWhole(value)
    if type(value) ~= "table" then return false end
    if type(value.r) == "number" and type(value.g) == "number" and type(value.b) == "number" and CountKeys(value) <= 5 then return true end
    if type(value.x) == "number" and type(value.y) == "number" and (value.point or CountKeys(value) <= 4) then return true end
    if type(value.target) == "string" and value.side then return true end
    return value[1] ~= nil and type(value[1]) ~= "table"
end

local function IsGroup(value)
    return value == nil or type(value) == "table" and not IsWhole(value)
end

-- A list of bars or groups can only be compared piece by piece while every
-- version has the same number of them.
local function HasSameLength(new, live)
    return not new or not live or #new == #live
end

-- Calls visit(path, old, new, live) for each setting where live is not new.
-- Keys that start with an underscore are an addon's own notes, not settings.
local function Walk(old, new, live, path, visit)
    if (new ~= nil or live ~= nil) and IsGroup(new) and IsGroup(live) and HasSameLength(new, live) then
        local keys = {}
        for key in pairs(new or {}) do keys[key] = true end
        for key in pairs(live or {}) do keys[key] = true end
        for key in pairs(keys) do
            if type(key) ~= "string" or key:sub(1, 1) ~= "_" then
                local before
                if type(old) == "table" then before = old[key] end
                path[#path + 1] = key
                Walk(before, new and new[key], live and live[key], path, visit)
                path[#path] = nil
            end
        end
    elseif not Same(new, live) then
        visit(path, old, new, live)
    end
end

local function GetPathKey(folder, path)
    local key = folder
    for _, piece in ipairs(path) do key = key .. "\30" .. (type(piece) == "number" and "#" or "") .. tostring(piece) end
    return key
end

local function WithDefaults(folder, module)
    local copy = DeepCopy(module)
    local lite = _G.EllesmereUI.Lite
    for _, db in ipairs(lite and lite._dbRegistry or {}) do
        if db.folder == folder and db._profileDefaults then lite.DeepMergeDefaults(copy, db._profileDefaults) end
    end
    return copy
end

-- A module that is off has no defaults to fill in what its profile leaves out.
local function HasDefaults(folder)
    local lite = _G.EllesmereUI.Lite
    for _, db in ipairs(lite and lite._dbRegistry or {}) do
        if db.folder == folder and db._profileDefaults then return true end
    end
    return false
end

-- Tracking bar links belong to the spec being played, not to the profile.
local function GetLinks(links)
    local copy = {}
    for key, value in pairs(links or {}) do
        if not tostring(key):match("^TBBG?_") then copy[key] = value end
    end
    return copy
end

-- OakUI slides these sideways to fit the screen, also after an update, so a
-- different offset alone is not the player's change.
local FITTED_LINKS = { EDM_Win1 = true, RF_RaidFrames = true }

local function WithoutFit(link, element)
    if not FITTED_LINKS[element] or type(link) ~= "table" then return link end
    local copy = DeepCopy(link)
    copy.offsetX = nil
    return copy
end

-- Installing both roles with spec switching on used to save the Healer places of
-- the party and raid frames into the Tank/DPS profile. A Tank/DPS profile that
-- still has them did not get them from the player.
local healerLinks
local function IsHealerPlace(role, key, path, live)
    if role ~= "dps" or key ~= "layout" or path[1] ~= "anchors" or type(live) ~= "table" then return false end
    if path[2] ~= "RF_PartyFrames" and path[2] ~= "RF_RaidFrames" then return false end
    if not healerLinks then
        local healer = _G.EllesmereUI.DecodeImportString(GetEncodedProfile("heals"))
        healerLinks = healer and healer.data.unlockLayout and healer.data.unlockLayout.anchors or {}
    end
    local link = healerLinks[path[2]]
    return type(link) == "table" and link.target == live.target and link.side == live.side
        and math.abs((tonumber(link.offsetY) or 0) - (tonumber(live.offsetY) or 0)) <= 2
        and (FITTED_LINKS[path[2]] or math.abs((tonumber(link.offsetX) or 0) - (tonumber(live.offsetX) or 0)) <= 2) and true or false
end

local function GetShippedPart(data, key)
    if key == "layout" then
        local layout = data.unlockLayout or {}
        return { anchors = GetLinks(layout.anchors), widthMatch = GetLinks(layout.widthMatch), heightMatch = GetLinks(layout.heightMatch) }
    elseif key == "look" then
        return { fonts = data.fonts, euiAccent = data.euiAccent }
    end
    return data.addons[key] and WithDefaults(key, data.addons[key])
end

-- The tables a part is stored in. The active profile also has a working copy
-- of its positions and fonts outside the profile.
local function GetStoredPart(profileName, key)
    local db = GetProfilesDB()
    local profile = db.profiles[profileName]
    local isActive = db.activeProfile == profileName
    if key == "layout" then
        profile.unlockLayout = profile.unlockLayout or {}
        if not isActive then return { profile.unlockLayout } end
        db.unlockAnchors = db.unlockAnchors or {}
        db.unlockWidthMatch = db.unlockWidthMatch or {}
        db.unlockHeightMatch = db.unlockHeightMatch or {}
        return { { anchors = db.unlockAnchors, widthMatch = db.unlockWidthMatch, heightMatch = db.unlockHeightMatch }, profile.unlockLayout }
    elseif key == "look" then
        if isActive and db.fonts then return { { fonts = db.fonts, euiAccent = profile.euiAccent }, profile } end
        return { profile }
    end
    profile.addons = profile.addons or {}
    profile.addons[key] = profile.addons[key] or {}
    return { profile.addons[key] }
end

local function GetLivePart(profileName, key)
    local stored = GetStoredPart(profileName, key)[1]
    if key == "layout" then
        return { anchors = GetLinks(stored.anchors), widthMatch = GetLinks(stored.widthMatch), heightMatch = GetLinks(stored.heightMatch) }
    elseif key == "look" then
        return { fonts = stored.fonts, euiAccent = stored.euiAccent }
    end
    return WithDefaults(key, WithoutRecords(key, stored))
end

local function GetLiveSpells(profileName)
    local store = GetProfilesDB().spellAssignments
    local bucket = type(store) == "table" and type(store.profiles) == "table" and store.profiles[profileName]
    return type(bucket) == "table" and bucket.specProfiles or {}
end

local function Digest(value)
    local hash = 5381
    local function Add(text)
        for index = 1, #text do hash = (hash * 33 + text:byte(index)) % 4294967296 end
    end
    local function Walk(item)
        if type(item) ~= "table" then
            if type(item) == "number" then
                Add(string.format("n%.4f", item))
            elseif type(item) == "string" or type(item) == "boolean" then
                Add(type(item) .. tostring(item))
            end
            return
        end
        local keys = {}
        for key in pairs(item) do keys[#keys + 1] = key end
        table.sort(keys, function(a, b) return type(a) .. tostring(a) < type(b) .. tostring(b) end)
        Add("{")
        for _, key in ipairs(keys) do
            Add(type(key) .. tostring(key))
            Walk(item[key])
        end
        Add("}")
    end
    Walk(value)
    return hash
end

-- ==========================================
-- WHAT WAS INSTALLED
-- ==========================================
local function GetRecords()
    OakUI_DB.installed = OakUI_DB.installed or {}
    return OakUI_DB.installed
end

local function FindRole(profileName)
    for role in pairs(ROLE_PROFILE_NAMES) do
        if addonTable.GetOakSyncedRoleProfileName(role) == profileName then return role end
    end
    -- An OakUI profile that is not the last one installed.
    local known = OakUI_DB.layoutTransform and OakUI_DB.layoutTransform.ellesmereProfileRoles
    return known and known[profileName]
end
addonTable.FindOakProfileRole = FindRole

function addonTable.RecordOakImport(profileName, role)
    local record = { text = GetEncodedProfile(role), role = role, parts = {} }
    for _, part in ipairs(PARTS) do record.parts[part.key] = true end
    GetRecords()[profileName] = record
end

-- Notes where the stored profile already differs from what was shipped.
local function Settle(profileName, record, data)
    record.settled, record.spells = {}, {}
    for key in pairs(record.parts) do
        local shipped = GetShippedPart(data, key)
        if shipped then
            Walk(shipped, shipped, GetLivePart(profileName, key), {}, function(path, _, _, live)
                record.settled[GetPathKey(key, path)] = { DeepCopy(live) }
            end)
        end
    end
    for spec, spells in pairs(GetLiveSpells(profileName)) do record.spells[spec] = Digest(spells) end
end

-- ==========================================
-- PAST VERSIONS
-- ==========================================
-- Up to v2.7.16 OakUI kept no record. Profiles.lua holds what those versions
-- shipped, as differences going back from the strings it ships now, so each
-- part of a player's profile can be matched to the version it came from.
local REMOVED = "\1nil"
local PRACTICE_PROFILE = "OakUI Practice"

local function GoBack(target, difference)
    for key, value in pairs(difference) do
        if value == REMOVED then
            target[key] = nil
        elseif type(value) == "table" and type(target[key]) == "table" then
            GoBack(target[key], value)
        else
            target[key] = DeepCopy(value)
        end
    end
end

-- Returns a function that gives each older version and its data in turn, or nil
-- when the history was not made for the strings shipped now. The data changes
-- with every call, so copy what is kept.
local function OpenHistory(role)
    local text = P.PROFILE_HISTORY and P.PROFILE_HISTORY[addonTable.IsForever and "forever" or "retail"]
    local packed = text and _G.EllesmereUI.DecodeImportString(text)
    local history = packed and packed.data.history
    if not history or history.base[role] ~= Digest(GetEncodedProfile(role)) then return nil end
    local data, index = _G.EllesmereUI.DecodeImportString(GetEncodedProfile(role)).data, 0
    return function()
        index = index + 1
        local entry = history[role][index]
        if not entry then return nil end
        GoBack(data, entry.difference)
        if addonTable.ApplyForeverImportDefaults then addonTable.ApplyForeverImportDefaults(data) end
        return entry.version, data
    end
end

local function TakePart(target, data, key)
    if key == "layout" then
        target.unlockLayout = DeepCopy(data.unlockLayout)
    elseif key == "look" then
        target.fonts, target.euiAccent = DeepCopy(data.fonts), DeepCopy(data.euiAccent)
    else
        -- A version from before this part left it at EllesmereUI's defaults.
        target.addons[key] = DeepCopy(data.addons[key]) or {}
        if key == "EllesmereUICooldownManager" then target.cdmSpells = DeepCopy(data.cdmSpells) end
    end
end

-- What a matched profile was installed from, put together from its versions.
local function ReadVersions(role, versions)
    local NextVersion = OpenHistory(role)
    if not NextVersion then return nil end
    local data, missing = { addons = {} }, {}
    for key, version in pairs(versions) do missing[key] = version end
    for version, past in NextVersion do
        for key, wanted in pairs(missing) do
            if wanted == version then
                TakePart(data, past, key)
                missing[key] = nil
            end
        end
        if next(missing) == nil then return { data = data } end
    end
end

local function GetOldPayload(record)
    if record.versions then return ReadVersions(record.role, record.versions) end
    return DecodeOakEllesmerePayload(record.role, record.text)
end

local function Weigh(value)
    if type(value) ~= "table" then return 1 end
    local weight = 1
    for _, item in pairs(value) do weight = weight + Weigh(item) end
    return weight
end

-- OakUI moves these itself after an install, to fit the screen.
local function IsFittedPath(key, path)
    return key == "EllesmereUIRaidFrames" and path[1] == "extraFrames" and (path[2] == "freeRect" or path[2] == "freePos")
end

-- ChatLayout.lua moves profiles that came with the chat window's middle and no
-- size to the corner and size an install saves now. The height above the screen
-- edge follows the UI scale. Any other place or size is the player's own.
local function IsOakChatPlace(key, path, before, live)
    if key ~= "EllesmereUIChat" or path[1] ~= "chat" or path[2] ~= "chatPosition" and path[2] ~= "chatSize" then return false end
    if path[2] == "chatPosition" and (type(before) ~= "table" or before.point ~= "CENTER") or path[2] == "chatSize" and before ~= nil then return false end
    local place, size = live.chat.chatPosition, live.chat.chatSize
    return type(place) == "table" and type(size) == "table" and place.point == "BOTTOMLEFT" and place.relPoint == "BOTTOMLEFT"
        and math.abs(tonumber(place.x) or 99) < 1 and (tonumber(place.y) or 0) > 40 and tonumber(place.y) < 90
        and math.abs((tonumber(size.w) or 0) - 478) < 1 and math.abs((tonumber(size.h) or 0) - 149) < 1
end

local function IsOakTrackerPlace(key, path, live)
    return key == "EllesmereUIQuestTracker" and addonTable.IsOakQuestTrackerFit(path, live.questTracker)
end

local function ReadSetting(value, path)
    for _, piece in ipairs(path) do
        if type(value) ~= "table" then return nil end
        value = value[piece]
    end
    return value
end

-- Notes the places where OakUI or EllesmereUI fitted the install to the screen.
local function SettleFit(profileName, record, data)
    local fitted = DeepCopy(data)
    addonTable.FitOakProfile(fitted, record.role)
    record.settled = {}
    for key in pairs(record.parts) do
        local shipped = GetShippedPart(data, key)
        local expected = GetShippedPart(fitted, key)
        local current = GetLivePart(profileName, key)
        Walk(shipped, shipped, current, {}, function(path, _, before, live)
            local isFit = IsFittedPath(key, path) or IsOakChatPlace(key, path, before, current) or IsOakTrackerPlace(key, path, current) or Same(ReadSetting(expected, path), live)
            -- Sizes snap to whole pixels.
            if type(before) == "number" and type(live) == "number" and before > 50 and math.abs(before - live) < 1 then isFit = true end
            if isFit then record.settled[GetPathKey(key, path)] = { DeepCopy(live) } end
        end)
    end
end

-- Notes where OakUI put the extra tank frames after the raid frames moved.
local function SettleTankFrames(profileName, record, data)
    local key = "EllesmereUIRaidFrames"
    local shipped = GetShippedPart(data, key)
    for pathKey in pairs(record.settled) do
        if pathKey:find(key .. "\30extraFrames\30free[PR]") then record.settled[pathKey] = nil end
    end
    Walk(shipped, shipped, GetLivePart(profileName, key), {}, function(path, _, _, live)
        if IsFittedPath(key, path) then record.settled[GetPathKey(key, path)] = { DeepCopy(live) } end
    end)
    record.refit = nil
end

-- Works through one version a frame, then calls done. A part too far from every
-- version stays without a record, and is offered as a whole.
local function MatchVersions(profileName, role, done)
    local NextVersion = OpenHistory(role)
    if not NextVersion then return done() end
    local addons = GetProfilesDB().profiles[profileName].addons
    local live, best, limit = {}, {}, {}
    local liveSpells = GetLiveSpells(profileName)
    for _, part in ipairs(PARTS) do
        local key = part.key
        if key == "layout" or key == "look" or type(addons) == "table" and addons[key] then
            live[key] = GetLivePart(profileName, key)
            limit[key] = math.max(40, Weigh(live[key]) * 0.3)
        end
    end

    local function Finish()
        if not GetProfilesDB().profiles[profileName] then return done() end
        local record = { role = role, parts = {}, versions = {} }
        for key, match in pairs(best) do
            if match.cost <= limit[key] then record.parts[key], record.versions[key] = true, match.version end
        end
        local old = next(record.parts) and ReadVersions(role, record.versions)
        if not old then return done() end
        SettleFit(profileName, record, old.data)
        record.spells = {}
        for spec, spells in pairs(GetLiveSpells(profileName)) do
            record.spells[spec] = Same(spells, old.data.cdmSpells and old.data.cdmSpells[spec]) and Digest(spells) or 0
        end
        GetRecords()[profileName] = record
        done()
    end

    local function Step()
        local version, data = NextVersion()
        if not version then return Finish() end
        for key, current in pairs(live) do
            local cost = 0
            Walk(nil, GetShippedPart(data, key) or WithDefaults(key, {}), current, {}, function(path, _, past, mine)
                if key == "layout" and (past == nil or path[1] == "anchors" and Same(WithoutFit(past, path[2]), WithoutFit(mine, path[2]))) then return end
                cost = cost + math.max(Weigh(past), Weigh(mine))
            end)
            if key == "EllesmereUICooldownManager" then
                for spec, spells in pairs(liveSpells) do
                    if not Same(spells, data.cdmSpells and data.cdmSpells[spec]) then cost = cost + 1 end
                end
            end
            if not best[key] or cost < best[key].cost then best[key] = { cost = cost, version = version } end
        end
        C_Timer.After(0, Step)
    end
    Step()
end

-- The redesign's test builds only kept a digest of each part.
local function AdoptDigests(profileName)
    local digests = OakUI_DB.imports and OakUI_DB.imports[profileName]
    local role = digests and FindRole(profileName)
    if not role or GetRecords()[profileName] then return end
    local payload = DecodeOakEllesmerePayload(role)
    if not payload then return end
    local record = { text = GetEncodedProfile(role), role = role, parts = { layout = true, look = true } }
    local changed = {}
    for folder, entry in pairs(digests) do
        local shipped, stored = payload.data.addons[folder], GetProfilesDB().profiles[profileName].addons[folder]
        if shipped and Digest(shipped) == entry.shipped then
            record.parts[folder] = true
            changed[folder] = entry.stored and stored and Digest(WithoutRecords(folder, stored)) ~= entry.stored
        end
    end
    Settle(profileName, record, payload.data)
    for key in pairs(record.settled) do
        if changed[key:match("^[^\30]+")] then record.settled[key] = nil end
    end
    GetRecords()[profileName] = record
    OakUI_DB.imports[profileName] = nil
    if next(OakUI_DB.imports) == nil then OakUI_DB.imports = nil end
end

-- Matches every OakUI profile without a record, one after the other.
local isMatching, tried = true, {}
local function MatchUnrecorded(done)
    local names = { GetProfilesDB().activeProfile }
    for role in pairs(ROLE_PROFILE_NAMES) do names[#names + 1] = addonTable.GetOakSyncedRoleProfileName(role) end
    for _, profileName in ipairs(names) do
        local role = profileName ~= PRACTICE_PROFILE and FindRole(profileName)
        if role and GetProfilesDB().profiles[profileName] and not GetRecords()[profileName] and not tried[profileName] then
            tried[profileName] = true
            return MatchVersions(profileName, role, function()
                C_Timer.After(0, function() MatchUnrecorded(done) end)
            end)
        end
    end
    done()
end

-- Runs after login. EllesmereUI and OakUI adjust a new profile as they load,
-- so it is only read once they have settled.
function addonTable.CaptureOakImportBaseline()
    C_Timer.After(8, function()
        local db = GetProfilesDB()
        if not db or type(db.profiles) ~= "table" then return end
        for profileName in pairs(OakUI_DB.imports or {}) do
            if db.profiles[profileName] then AdoptDigests(profileName) end
        end
        for profileName, record in pairs(GetRecords()) do
            if not db.profiles[profileName] then
                GetRecords()[profileName] = nil
            elseif not record.settled then
                local payload = GetOldPayload(record)
                if payload then Settle(profileName, record, payload.data) end
            elseif record.refit then
                local payload = GetOldPayload(record)
                if payload then SettleTankFrames(profileName, record, payload.data) end
            end
        end
        MatchUnrecorded(function()
            isMatching = false
            addonTable.OfferOakUpdate()
        end)
    end)
end

-- ==========================================
-- PRACTICE UPDATE
-- ==========================================
-- /oakpractice copies the profile in use and pretends OakUI changed a few
-- settings, so the update list can be tried without a new release. With "old"
-- the copy holds what a past version shipped, and no record, like the profile
-- of a player who still has that version.
local PRACTICE_VERSION = addonTable.IsForever and "2.7.12" or "2.7.7"
local PRACTICE_UPDATE = {
    { "EllesmereUINameplates", { "castBarHeight" }, 16 },
    { "EllesmereUIChat", { "chat", "chatFontSize" }, 17 },
    { "EllesmereUIUnitFrames", { "target", "healthHeight" }, 48 },
    { "EllesmereUIMinimap", { "minimap", "mapSize" }, 220 },
}
-- Changes made for the player, so each kind of row shows up at once.
local PRACTICE_PLAYER = {
    { "EllesmereUIMinimap", { "minimap", "mapSize" }, 290 },
    { "EllesmereUIDamageMeters", { "dm", "hdrFontSize" }, 19 },
}
local PRACTICE_PLAYER_OLD = {
    { "EllesmereUIActionBars", { "bars", "MainBar", "borderCornerRadius" }, 3 },
    { "EllesmereUIDamageMeters", { "dm", "hdrFontSize" }, 19 },
}

local function Write(root, path, value)
    for index = 1, #path - 1 do
        if type(root[path[index]]) ~= "table" then root[path[index]] = {} end
        root = root[path[index]]
    end
    local key = path[#path]
    if type(root[key]) == "table" and type(value) == "table" then
        -- EllesmereUI may hold on to this table, so it is filled, not swapped.
        wipe(root[key])
        for name, item in pairs(value) do root[key][name] = DeepCopy(item) end
    else
        root[key] = DeepCopy(value)
    end
end

local function GetNewPayload(profileName, role)
    local payload, err = DecodeOakEllesmerePayload(role)
    if payload and profileName == PRACTICE_PROFILE and not OakUI_DB.practice.version then
        for _, change in ipairs(PRACTICE_UPDATE) do
            if payload.data.addons[change[1]] then Write(payload.data.addons[change[1]], change[2], change[3]) end
        end
    end
    return payload, err
end

function addonTable.GetOakPracticeProfile()
    local db, practice = GetProfilesDB(), OakUI_DB.practice
    return practice and db and db.profiles and db.profiles[PRACTICE_PROFILE] and PRACTICE_PROFILE or nil, practice and practice.role, practice and practice.version
end

-- Returns true, or false and why not.
-- With isOld, done runs once the copy is matched to a past version.
function addonTable.StartOakPractice(isOld, done)
    local db, EUI = GetProfilesDB(), _G.EllesmereUI
    if InCombatLockdown() then return false, "You are in combat. Leave combat, then try again." end
    if not db or type(db.profiles) ~= "table" or not EUI or type(EUI.SwitchProfile) ~= "function" then return false, "EllesmereUI is not loaded." end
    local source = db.activeProfile
    local role = source and FindRole(source)
    if not role or not db.profiles[source] then return false, "Switch to one of your OakUI profiles first. The practice copy is made from it." end
    if db.profiles[PRACTICE_PROFILE] then return false, "You already have a profile named " .. PRACTICE_PROFILE .. ". Rename it first." end
    local payload, err = DecodeOakEllesmerePayload(role)
    if not payload then return false, err end

    local past
    if isOld then
        local versions = {}
        for _, part in ipairs(PARTS) do versions[part.key] = PRACTICE_VERSION end
        past = ReadVersions(role, versions)
        if not past then return false, "This build of OakUI has no history of past versions." end
        addonTable.FitOakProfile(past.data, role)
    end

    local copy = DeepCopy(db.profiles[source])
    copy.fonts = DeepCopy(db.fonts) or copy.fonts
    copy.unlockLayout = copy.unlockLayout or {}
    copy.unlockLayout.anchors = DeepCopy(db.unlockAnchors) or copy.unlockLayout.anchors
    copy.unlockLayout.widthMatch = DeepCopy(db.unlockWidthMatch) or copy.unlockLayout.widthMatch
    copy.unlockLayout.heightMatch = DeepCopy(db.unlockHeightMatch) or copy.unlockLayout.heightMatch
    if past then
        copy.fonts, copy.euiAccent, copy.unlockLayout = past.data.fonts, past.data.euiAccent, past.data.unlockLayout
        for key, module in pairs(past.data.addons) do
            if key ~= "EllesmereUIBags" and copy.addons[key] and next(module) ~= nil then copy.addons[key] = WithDefaults(key, module) end
        end
    end
    db.profiles[PRACTICE_PROFILE] = copy
    if type(db.profileOrder) == "table" then table.insert(db.profileOrder, PRACTICE_PROFILE) end
    local spells = db.spellAssignments and db.spellAssignments.profiles
    if spells and spells[source] then spells[PRACTICE_PROFILE] = DeepCopy(spells[source]) end
    if spells and spells[PRACTICE_PROFILE] and past then spells[PRACTICE_PROFILE].specProfiles = DeepCopy(past.data.cdmSpells) or {} end

    OakUI_DB.practice = { role = role, previous = source, version = isOld and PRACTICE_VERSION or nil }
    EUI.SwitchProfile(PRACTICE_PROFILE)
    if not isOld then
        addonTable.RecordOakImport(PRACTICE_PROFILE, role)
        local record = GetRecords()[PRACTICE_PROFILE]
        -- EllesmereUI shares bag settings between every profile on its own.
        record.parts.EllesmereUIBags = nil
        Settle(PRACTICE_PROFILE, record, payload.data)
    end
    for _, change in ipairs(isOld and PRACTICE_PLAYER_OLD or PRACTICE_PLAYER) do
        if payload.data.addons[change[1]] then Write(GetStoredPart(PRACTICE_PROFILE, change[1])[1], change[2], change[3]) end
    end
    if type(EUI.RefreshAllAddons) == "function" then pcall(EUI.RefreshAllAddons) end
    if isOld then MatchVersions(PRACTICE_PROFILE, role, done) else done() end
    return true
end

function addonTable.EndOakPractice()
    local db, practice = GetProfilesDB(), OakUI_DB.practice
    if not practice then return false, "No practice update is running." end
    if InCombatLockdown() then return false, "You are in combat. Leave combat, then try again." end
    if db.profiles[PRACTICE_PROFILE] then
        if db.activeProfile == PRACTICE_PROFILE then
            if not db.profiles[practice.previous] then return false, "Switch to another profile in EllesmereUI first." end
            _G.EllesmereUI.SwitchProfile(practice.previous)
        end
        _G.EllesmereUI.DeleteProfile(PRACTICE_PROFILE)
    end
    GetRecords()[PRACTICE_PROFILE] = nil
    OakUI_DB.practice = nil
    if type(_G.EllesmereUI.RefreshAllAddons) == "function" then pcall(_G.EllesmereUI.RefreshAllAddons) end
    return true
end

-- ==========================================
-- FINDING UPDATES
-- ==========================================
-- EllesmereUI saves these for every bar but only reads them from bar 1.
local BAR_1_ONLY = {
    skipVisiblePagingBars = true, showPagingArrows = true, pagingArrowsRight = true, pagingArrowsWhilePaged = true,
    disableFormPaging = true, disableSkyridingPaging = true,
}

local function DoesNothing(key, path)
    return key == "EllesmereUIActionBars" and path[1] == "bars" and path[2] ~= "MainBar" and BAR_1_ONLY[path[#path]]
end

-- Returns the rows an update can offer, or nil and why not. Each row has part,
-- key and label, and one of:
--   path    one setting, with live, new, oak (OakUI changed it) and mine (the
--           player changed it)
--   spec    the cooldown spells of one spec
--   count   a whole part from before OakUI kept track, with its differences
-- EllesmereUI 10.2.9 moved the Friends List into Blizzard Skins+. What a profile
-- still holds for the old module is not used.
local function IsRetired(key)
    if key ~= "EllesmereUIFriends" then return false end
    return not HasDefaults(key)
end

-- The red, green and blue of a color are one row, and so is its opacity. Each
-- keeps the settings it stands for in row.pieces.
local function JoinColors(rows, first, shipped, live)
    local joined, colors = {}, {}
    for index = 1, first - 1 do joined[index] = rows[index] end
    for index = first, #rows do
        local row = rows[index]
        local path = row.path
        local last, base, channel = path[#path], nil, nil
        if type(last) == "string" then
            if #last == 1 then base, channel = "", last:match("[rgba]") else base, channel = last:match("^(.*[%l%d])([RGBA])$") end
        end
        local function ReadColor(source)
            local at, color = DeepCopy(path), {}
            for _, name in ipairs({ "r", "g", "b" }) do
                at[#at] = base == "" and name or base .. name:upper()
                color[name] = ReadSetting(source, at)
            end
            local isColor = type(color.r) == "number" and type(color.g) == "number" and type(color.b) == "number"
            return isColor and color or nil, next(color) == nil
        end
        local new = channel and ReadColor(shipped)
        local current, isUnset
        if new then current, isUnset = ReadColor(live) end
        local place = DeepCopy(path)
        place[#place] = base ~= "" and base or nil
        if not new or #place == 0 then
            joined[#joined + 1] = row
        elseif channel:lower() == "a" then
            joined[#joined + 1] = {
                part = row.part, key = row.key, path = place, live = row.live, new = row.new, oak = row.oak, mine = row.mine,
                isOpacity = true, pieces = { row },
            }
        elseif current or isUnset then
            local key = GetPathKey(row.part.key, place) .. "\30RGB"
            local color = colors[key]
            if not color then
                color = { part = row.part, key = key, path = place, live = current, new = new, oak = false, mine = false, isColor = true, pieces = {} }
                colors[key] = color
                joined[#joined + 1] = color
            end
            color.oak, color.mine = color.oak or row.oak, color.mine or row.mine
            table.insert(color.pieces, row)
        else
            joined[#joined + 1] = row
        end
    end
    return joined
end

function addonTable.GetOakUpdate(profileName, role)
    local new, err = GetNewPayload(profileName, role)
    if not new then return nil, err end
    local isPractice = profileName == PRACTICE_PROFILE
    local record = GetRecords()[profileName]
    local old
    if record then
        old = isPractice and OakUI_DB.practice.updated and new or GetOldPayload(record)
        if not old then record = nil end
    end
    local update = { profile = profileName, role = role, practice = isPractice, text = GetEncodedProfile(role), new = new, rows = {} }
    -- Still working out which version this profile came from.
    if not GetRecords()[profileName] and isMatching then
        update.matching = true
        return update
    end
    -- Just installed. Nothing can be new, and the profile is still settling.
    if record and not record.settled and record.text == update.text then
        update.settling = true
        return update
    end

    local settled = record and record.settled or {}
    for _, part in ipairs(PARTS) do
        local key = part.key
        local shipped = not (isPractice and key == "EllesmereUIBags") and not IsRetired(key) and GetShippedPart(new.data, key)
        if shipped then
            local live = GetLivePart(profileName, key)
            if record and record.parts[key] then
                local first = #update.rows + 1
                local isComplete = key == "layout" or key == "look" or HasDefaults(key)
                Walk(GetShippedPart(old.data, key), shipped, live, {}, function(path, before, after, current)
                    -- OakUI never set it, so there is no OakUI version to go back to.
                    -- The chat window's size is the exception, because its place depends on it.
                    if before == nil and after == nil and not (key == "EllesmereUIChat" and path[2] == "chatSize") or DoesNothing(key, path)
                        or IsOakTrackerPlace(key, path, live) then return end
                    local pathKey, raw = GetPathKey(key, path), current
                    local base = before
                    if settled[pathKey] then base = settled[pathKey][1] end
                    if key == "layout" and path[1] == "anchors" then
                        base, current = WithoutFit(base, path[2]), WithoutFit(current, path[2])
                    end
                    local oak, mine = not Same(before, after), not Same(base, current) and not IsOakChatPlace(key, path, before, live)
                    -- Left out because it is the default, not because the player changed it.
                    if raw == nil and not isComplete then mine = false end
                    if record.refit and IsFittedPath(key, path) then mine = false end
                    local isMisplaced = after ~= nil and IsHealerPlace(role, key, path, raw)
                    if isMisplaced then oak, mine = true, false end
                    if oak or mine then
                        update.rows[#update.rows + 1] = {
                            part = part, key = pathKey, path = DeepCopy(path), live = DeepCopy(raw), new = after, oak = oak, mine = mine,
                            misplaced = isMisplaced or nil,
                        }
                    end
                end)
                update.rows = JoinColors(update.rows, first, shipped, live)
            else
                local row = { part = part, key = key, count = 0, oak = true, mine = true, changes = {} }
                Walk(nil, shipped, live, {}, function(path, _, after, current)
                    if DoesNothing(key, path) or IsOakTrackerPlace(key, path, live) then return end
                    if key == "layout" and (after == nil
                        or path[1] == "anchors" and Same(WithoutFit(after, path[2]), WithoutFit(current, path[2]))) then return end
                    row.count = row.count + 1
                    row.changes[row.count] = { path = DeepCopy(path), live = DeepCopy(current), new = after }
                end)
                if row.count > 0 then update.rows[#update.rows + 1] = row end
            end
        end
    end
    if record and record.parts.EllesmereUICooldownManager then
        local live = GetLiveSpells(profileName)
        for spec, spells in pairs(new.data.cdmSpells or {}) do
            if not Same(old.data.cdmSpells and old.data.cdmSpells[spec], spells) then
                update.rows[#update.rows + 1] = {
                    part = PARTS_BY_KEY.EllesmereUICooldownManager, key = "spells\30" .. tostring(spec), spec = spec, oak = true,
                    mine = live[spec] ~= nil and record.spells ~= nil and record.spells[spec] ~= Digest(live[spec]),
                }
            end
        end
    end
    return update
end

-- ==========================================
-- APPLYING AN UPDATE
-- ==========================================
local function ApplyCornerPreferences(profileName)
    for _, name in ipairs({
        "ApplyOakRoundThinBordersIfEnabled", "ApplyOakRoundThinDamageMetersIfEnabled", "ApplyOakRoundThinTrackingBarsIfEnabled",
        "ApplyOakRoundThinCastBarsIfEnabled", "ApplyOakRoundThinNameplatesIfEnabled", "ApplyOakRoundThinBossFramesIfEnabled",
        "ApplyOakRoundedIconsIfChosen",
    }) do
        if addonTable[name] then pcall(addonTable[name], profileName) end
    end
end

-- Spells go through EllesmereUI's own import, which fits them to what this
-- character has learned. The payload holds nothing else.
local function ImportSpells(update, specs)
    local EUI, db = _G.EllesmereUI, GetProfilesDB()
    local profileName, previous = update.profile, db.activeProfile
    if previous ~= profileName then EUI.SwitchProfile(profileName) end
    if db.activeProfile ~= profileName then return false end
    local payload = {}
    for key, value in pairs(update.new) do payload[key] = value end
    payload.data = {
        addons = {}, cdmSpells = specs, windowSkinLook = db.profiles[profileName].windowSkinLook,
        partialImport = true, layoutExcluded = true, overridesExcluded = true,
    }
    local synced = addonTable.GetOakSyncMemberships(profileName)
    local ok, success = pcall(EUI.ImportProfile, payload, profileName)
    addonTable.RestoreOakSyncMemberships(profileName, synced)
    if previous ~= profileName and db.profiles[previous] then EUI.SwitchProfile(previous) end
    return ok and success
end

local function WriteSetting(profileName, key, path, value)
    for _, root in ipairs(GetStoredPart(profileName, key)) do Write(root, path, value) end
end

-- With sync on, EllesmereUI would copy the old values back from the other
-- role, so that one gets them too. Anything it holds differently is left alone.
local function WriteToSyncedRole(profileName, key, changes)
    local db = GetProfilesDB()
    local group = db.syncedModules and db.syncedModules[key]
    if type(group) ~= "table" or not group[profileName] then return end
    for name, member in pairs(group) do
        if member and name ~= profileName and FindRole(name) and db.profiles[name] then
            local live = GetLivePart(name, key)
            for _, change in ipairs(changes) do
                if Same(ReadSetting(live, change.path), change.live) then WriteSetting(name, key, change.path, change.new) end
            end
        end
    end
end

-- picked[row] is true for each row to take. Returns true, or false and why not.
function addonTable.ApplyOakUpdate(update, pickedRows)
    if InCombatLockdown() then return false, "You are in combat. Leave combat, then update." end
    local EUI, db = _G.EllesmereUI, GetProfilesDB()
    local profileName = update.profile
    if not db or not db.profiles[profileName] then return false, "This profile no longer exists." end
    if db.activeProfile == profileName and EUI.SpecOverrides_CloseEditSessions then EUI.SpecOverrides_CloseEditSessions() end
    if not update.practice and type(EUI.ProfileBackup_Take) == "function" then
        EUI.ProfileBackup_Take("import", nil, "profile", profileName)
    end

    local settings, picked = {}, {}
    for _, row in ipairs(update.rows) do
        for _, piece in ipairs(row.pieces or { row }) do
            settings[#settings + 1] = piece
            picked[piece] = pickedRows[row]
        end
    end

    local specs, hasSpecs, moved, refit = {}, false, false, nil
    for _, row in ipairs(settings) do
        if picked[row] and row.spec then specs[row.spec], hasSpecs = update.new.data.cdmSpells[row.spec], true end
    end
    if hasSpecs and not ImportSpells(update, specs) then return false, "EllesmereUI did not accept the cooldown spells. Nothing was changed." end

    for _, row in ipairs(settings) do
        if picked[row] and not row.spec then
            local changes = row.changes or { row }
            WriteToSyncedRole(profileName, row.part.key, changes)
            for _, change in ipairs(changes) do WriteSetting(profileName, row.part.key, change.path, change.new) end
            if row.misplaced and row.path[2] == "RF_RaidFrames" then
                -- The extra tank frames stand next to the raid frames and were placed from there.
                local extra = ReadSetting(update.new.data, { "addons", "EllesmereUIRaidFrames", "extraFrames" })
                for _, name in ipairs({ "freePos", "freeRect" }) do
                    if extra and extra[name] then WriteSetting(profileName, "EllesmereUIRaidFrames", { "extraFrames", name }, extra[name]) end
                end
                refit = true
            end
            if row.part.key == "layout" and row.path and row.path[1] == "anchors" and db.activeProfile == profileName
                and type(EUI.ReapplyOwnAnchor) == "function" then
                pcall(EUI.ReapplyOwnAnchor, row.path[2])
            end
            moved = moved or row.count ~= nil or row.part.key == "layout"
                or row.part.key == "EllesmereUIDamageMeters" and tostring(row.path[#row.path]):lower():find("width", 1, true) ~= nil
                or type(row.new) == "table" and row.new.x ~= nil
        end
    end
    -- Fits what was taken to this screen size, then puts back what was not.
    local function KeepTheRest()
        if not db.profiles[profileName] then return end
        for _, row in ipairs(settings) do
            if not picked[row] and row.path then WriteSetting(profileName, row.part.key, row.path, row.live) end
        end
    end
    if moved then
        -- Only this profile: the one in use may be another.
        local scope = db.activeProfile == profileName and db or { activeProfile = profileName, profiles = db.profiles }
        addonTable.ApplyOakEllesmereLayoutAdjustments(scope, profileName, not update.practice and update.role or nil)
        -- It measures the frames again a moment later, at 0.25 and 1.25 seconds.
        C_Timer.After(0.3, KeepTheRest)
        C_Timer.After(1.3, KeepTheRest)
    end
    ApplyCornerPreferences(profileName)
    KeepTheRest()

    local record = GetRecords()[profileName] or { parts = {} }
    local before, rows = record.settled or {}, {}
    for _, row in ipairs(settings) do
        rows[row.key] = row
        if row.count and picked[row] then record.parts[row.key] = true end
    end
    for _, part in ipairs(PARTS) do
        -- A part with no differences needs no row to be up to date.
        if not rows[part.key] and not (update.practice and part.key == "EllesmereUIBags") then record.parts[part.key] = true end
    end
    record.versions = nil
    -- OakUI moves the tank frames for another second. Where they end up is noted at the next login.
    record.refit = record.refit or refit
    record.text, record.role, record.settled, record.spells = update.text, update.role, {}, record.spells or {}
    for key in pairs(record.parts) do
        local shipped = GetShippedPart(update.new.data, key)
        if shipped then
            Walk(shipped, shipped, GetLivePart(profileName, key), {}, function(path, _, _, live)
                local pathKey = GetPathKey(key, path)
                local row = rows[pathKey]
                if row and picked[row] or rows[key] then
                    record.settled[pathKey] = { DeepCopy(live) }
                elseif before[pathKey] and not (row and row.oak) then
                    record.settled[pathKey] = before[pathKey]
                end
            end)
        end
    end
    for spec in pairs(specs) do record.spells[spec] = Digest(GetLiveSpells(profileName)[spec]) end
    GetRecords()[profileName] = record
    if update.practice then OakUI_DB.practice.updated = true end
    return true
end

-- ==========================================
-- FULL IMPORT
-- ==========================================
function addonTable.ApplyOakEllesmereProfileImportAll(profileName, role, quiet)
    local function Fail(message)
        if not quiet then print("|cffff0000[OakUI]|r " .. message) end
        return false
    end
    if not C_AddOns.IsAddOnLoaded("EllesmereUI") then return Fail("EllesmereUI must be loaded before importing an OakUI Ellesmere profile.") end
    if not _G.EllesmereUI or type(_G.EllesmereUI.ImportProfile) ~= "function" then return Fail("EllesmereUI import APIs are unavailable.") end

    role = role == "heals" and "heals" or "dps"
    profileName = profileName and profileName ~= "" and profileName or addonTable.GetOakEllesmereRoleProfileName(role)
    local payload, err = DecodeOakEllesmerePayload(role)
    if not payload then return Fail(tostring(err)) end

    local db = GetProfilesDB()
    addonTable.SaveOakPlayerRecords(profileName)
    local synced = addonTable.GetOakSyncMemberships(profileName)
    local ok, success, importErr = pcall(_G.EllesmereUI.ImportProfile, payload, profileName)
    addonTable.RestoreOakPlayerRecords(profileName)
    addonTable.RestoreOakSyncMemberships(profileName, synced)
    if not ok then return Fail("Ellesmere import failed: " .. tostring(success)) end
    if not success then return Fail("Ellesmere import failed: " .. tostring(importErr)) end

    addonTable.RegisterOakRoleProfileName(role, profileName)
    if db then
        addonTable.ApplyOakEllesmereUIScale(db)
        addonTable.ApplyOakEllesmereLayoutAdjustments(db, profileName, role)
    end
    ApplyCornerPreferences(profileName)
    addonTable.RecordOakImport(profileName, role)
    if not quiet then
        print("|cff17ee15[OakUI]|r Imported Ellesmere profile '" .. tostring(profileName) .. "' from OakUI's profile string.")
    end
    return true
end
