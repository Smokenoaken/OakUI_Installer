local _, addonTable = ...
local Kit = addonTable.Kit
local WIDTH = Kit.CONTENT_WIDTH

local OPTIONAL_PROFILES = {
    { key = "dbm", name = "DBM", folder = "DBM-Core", injector = "DBM" },
    { key = "bigwigs", name = "BigWigs", folder = "BigWigs", injector = "BigWigs" },
    { key = "wmarker", name = "wMarker", folder = "wMarker", injector = "WMarker" },
}

function addonTable.IsOakOptionalProfileReady(key)
    if addonTable.IsForever then return false end
    for _, profile in ipairs(OPTIONAL_PROFILES) do
        if profile.key == key then
            local name, _, _, _, reason = C_AddOns.GetAddOnInfo(profile.folder)
            return name ~= nil and reason ~= "MISSING"
                and C_AddOns.GetAddOnEnableState(profile.folder, UnitName("player")) ~= 0
        end
    end
    return false
end

-- ==========================================
-- INSTALLING
-- ==========================================
local function Trim(text)
    return (tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function GetStoredProfile(name)
    local db = _G.EllesmereUIDB
    return type(db) == "table" and type(db.profiles) == "table" and type(db.profiles[name]) == "table" and db.profiles[name]
end

-- The profile an update can be worked out for: one OakUI installed for this
-- role, or the practice copy.
local function CanUpdate(state, role)
    local name = state.names[role]
    return state.roles[role] and GetStoredProfile(name) ~= false
        and (state.practice ~= nil or addonTable.FindOakProfileRole(name) == role)
end

-- Install updates what is already there. A profile with one of the chosen names
-- that OakUI did not install still goes through the full install, which warns
-- before it replaces anything.
local function IsUpdate(state)
    local found = false
    for _, role in ipairs({ "dps", "heals" }) do
        if CanUpdate(state, role) then
            found = true
        elseif state.roles[role] and GetStoredProfile(state.names[role]) then
            return false
        end
    end
    return found
end

local function PrintError(what, err)
    print("|cffff0000[OakUI]|r " .. what .. ": " .. tostring(err))
end

-- Returns why the install cannot start, or nil.
local function GetInstallProblem(state)
    if InCombatLockdown() then return "You are in combat. Leave combat, then install." end
    local EUI = _G.EllesmereUI
    if not C_AddOns.IsAddOnLoaded("EllesmereUI") or not EUI or type(EUI.ImportProfile) ~= "function" then
        return "EllesmereUI is not loaded. Install or enable it, reload, then come back."
    end
    for role, name in pairs(state.names) do
        if state.roles[role] then
            if name == "" then return "Give the profile a name. You can do that on the first step." end
            if name == "Default" then
                return "OakUI won't replace EllesmereUI's Default profile. Pick another name on the first step."
            end
        end
    end
    if state.roles.dps and state.roles.heals and state.names.dps == state.names.heals then
        return "The two profiles need different names. Change one on the first step."
    end
end

local function GetProfilesToReplace(state)
    local names = {}
    for _, role in ipairs({ "dps", "heals" }) do
        if state.roles[role] and GetStoredProfile(state.names[role]) then names[#names + 1] = state.names[role] end
    end
    return names
end

-- Returns true, or false and what went wrong.
local function ApplyInstall(state)
    local problem = GetInstallProblem(state)
    if problem then return false, problem end
    local Inj = addonTable.Injectors
    local syncRoles = addonTable.GetOakRoleSync()

    for _, name in ipairs(GetProfilesToReplace(state)) do
        if type(_G.EllesmereUI.DeleteProfile) ~= "function" then
            return false, "This EllesmereUI version can't replace a profile. Pick another name on the first step."
        end
        addonTable.SaveOakPlayerRecords(name)
        if type(_G.EllesmereUI.ProfileBackup_Take) == "function" then
            pcall(_G.EllesmereUI.ProfileBackup_Take, "import", nil, "profile", name)
        end
        local ok, err = pcall(_G.EllesmereUI.DeleteProfile, name)
        if not ok then return false, "EllesmereUI could not replace " .. name .. ": " .. tostring(err) end
    end

    addonTable.SetOakLayoutPreset(state.layoutKey)
    -- Set before the import, so the imported profiles get the right corners.
    addonTable.ApplyOakInstallerRoundedBorders({ all = state.rounded })

    local imported = {}
    for _, role in ipairs({ "dps", "heals" }) do
        if state.roles[role] then
            local ok, err = pcall(Inj.Ellesmere, state.names[role], role)
            if not ok then PrintError("Could not import " .. state.names[role], err) end
            imported[role] = ok and GetStoredProfile(state.names[role]) ~= false
        end
    end
    if not imported.dps and not imported.heals then
        return false, "EllesmereUI did not accept the profile. The reason is in your chat window."
    end

    local editModeReady = addonTable.ImportOakEditModeLayout(false)
    pcall(addonTable.ApplyOakFontPreset)
    for role in pairs(imported) do
        if imported[role] then addonTable.RegisterOakRoleProfileName(role, state.names[role]) end
    end

    local chatReady, chatProblem = addonTable.ApplyOakChatChoice(state.chatMode)
    if not chatReady then PrintError("Chat was not changed", chatProblem) end

    if state.switchWithSpec and imported.dps and imported.heals then
        addonTable.AssignOakEllesmereProfilesToSpecs(state.names.dps, state.names.heals)
    end
    addonTable.ApplyOakInstallerRoundedBorders({ all = state.rounded })

    for _, profile in ipairs(OPTIONAL_PROFILES) do
        if state.optional[profile.key] and addonTable.IsOakOptionalProfileReady(profile.key) then
            local name = imported.dps and state.names.dps or state.names.heals
            local ok, err = pcall(Inj[profile.injector], name, "dps")
            if not ok then PrintError("Could not install the " .. profile.name .. " profile", err) end
        end
    end

    local ok, err = pcall(addonTable.SetOakInstallActiveEllesmereProfile,
        state.names.dps, state.names.heals, imported.dps == true, imported.heals == true)
    if not ok then PrintError("Could not switch to the new profile", err) end

    -- These write to the active profile, so they come after the switch.
    local visibility = {
        unitFrames = state.hide.unit,
        actionBars = state.hide.bars,
        cdm = state.hide.cdm,
        chat = state.hide.chat,
        showPlayerInGroup = true,
        chatLineFade = state.hide.chat,
        disableChatFade = not state.hide.chat,
    }
    addonTable.ApplyOakInstallerVisibilityTweaks(visibility)
    ok, err = pcall(addonTable.ApplyOakFirstInstallDefaults)
    if not ok then PrintError("Could not apply the default tweaks", err) end
    -- Last, so the reload copies these choices to the other role too.
    if imported.dps and imported.heals then syncRoles = state.syncRoles end
    if syncRoles then addonTable.SetOakRoleSync(true) end
    if addonTable.IsForever and imported.dps and imported.heals then
        if state.followTalents then addonTable.SetOakHealSet(state.healSet) end
        addonTable.SetOakFollowTalents(state.followTalents)
    end

    addonTable.SetOakAutoAddSpells(state.autoAddSpells)

    addonTable.MarkInstallerComplete()
    addonTable.MarkInstallerVisibilityAfterReload(visibility)
    addonTable.MarkEllesmereCDMRepopulateAfterReload()
    addonTable.MarkOakChatGeometryAfterReload()
    addonTable.MarkTourAfterReload()
    return true, not editModeReady and "The Edit Mode layout could not be imported. After the reload, type /oaklayout to try it again." or nil
end

-- ==========================================
-- UPDATING WHAT IS ALREADY INSTALLED
-- ==========================================
local function IsHealer()
    if addonTable.IsForever or type(GetSpecialization) ~= "function" then return false end
    local index = GetSpecialization()
    return index ~= nil and GetSpecializationRole(index) == "HEALER"
end

-- Forever keeps its action bars up, so a new player can find them.
local function NewHidden()
    return { unit = true, bars = not addonTable.IsForever, cdm = true, chat = true }
end

local function GetUpdateTargets(state)
    local targets = {}
    for _, role in ipairs({ "dps", "heals" }) do
        if CanUpdate(state, role) then targets[#targets + 1] = { profile = state.names[role], role = role } end
    end
    return targets
end

local function GetNewRole(state)
    for _, role in ipairs({ "dps", "heals" }) do
        if state.roles[role] and not CanUpdate(state, role) then return role end
    end
end

local HIDE_ROWS = {
    { key = "bars", option = "actionBars", title = "Action bars" },
    { key = "unit", option = "unitFrames", title = "Player frame" },
    { key = "cdm", option = "cdm", title = "Cooldowns" },
    { key = "chat", option = "chat", title = "Chat background" },
}

local function HasOptionalProfile(key, name)
    if key == "dbm" then return type(_G.DBM_AllSavedOptions) == "table" and _G.DBM_AllSavedOptions[name] ~= nil end
    local db = key == "bigwigs" and _G.BigWigs3DB or key == "wmarker" and _G.wMarkerAceDB
    return type(db) == "table" and type(db.profiles) == "table" and db.profiles[name] ~= nil
end

-- What a new install sets besides the profile, as rows for the update list.
-- Only what differs from this character's setup is listed.
local SETUP_HELP = {
    ["Profile in use"] = "Switches this character to the OakUI profile. The one you use now stays in EllesmereUI.",
    ["Rounded corners"] = "Gives frames, bars, meters and icons the same rounded corners.",
    ["UI scale"] = "Sets the scale that OakUI's layout was made for at your resolution.",
    ["Blizzard Edit Mode layout"] = "Moves the pieces that still use Blizzard's Edit Mode to OakUI's places. You can switch back in Edit Mode.",
    ["Chat windows"] = "Sets up your chat windows like OakUI, with Loot in a window of its own. This replaces the chat windows of this character.",
    ["Auto add spells to action bars"] = "Stops WoW from putting new spells on your action bars by itself.",
}

local function GetSetupRows(state)
    local rows = {}
    local function Add(title, where, change, status, replaces, apply)
        local row = {
            setup = true, key = "setup:" .. title, part = { key = "setup", label = "Setup" },
            title = title, where = where, change = change, status = status, mine = replaces, apply = apply,
            help = SETUP_HELP[title] or where .. ".",
        }
        rows[#rows + 1] = row
        return row
    end

    local active = _G.EllesmereUIDB.activeProfile
    if active ~= state.names.dps and active ~= state.names.heals then
        local target = state.roles.dps and state.names.dps or state.names.heals
        if state.roles.dps and state.roles.heals and IsHealer() then target = state.names.heals end
        Add("Profile in use", "This character", active .. "  to  " .. target, "Your " .. active .. " profile is kept", false, function()
            addonTable.SetOakInstallActiveEllesmereProfile(state.names.dps, state.names.heals, state.roles.dps, state.roles.heals)
        end).ticked = true
    else
        -- These read and change the profile in use.
        local current, wanted = addonTable.GetOakInstallerVisibility(), NewHidden()
        for _, entry in ipairs(HIDE_ROWS) do
            if wanted[entry.key] and not current[entry.option] then
                Add(entry.title, "Hidden until needed", "Shown  to  Hidden", "Replaces your choice", true, function()
                    local options = { [entry.option] = true }
                    if entry.key == "unit" then options.showPlayerInGroup = true end
                    if entry.key == "chat" then options.chatLineFade, options.disableChatFade = true, false end
                    addonTable.ApplyOakInstallerVisibilityTweaks(options)
                    addonTable.MarkInstallerVisibilityAfterReload(addonTable.GetOakInstallerVisibility())
                end)
            end
        end
        if not addonTable.GetOakInstallerRoundedBorders() then
            Add("Rounded corners", "All frames, bars, meters and icons", "Not on all  to  All", "Replaces your choice", true, function()
                addonTable.ApplyOakInstallerRoundedBorders({ all = true })
            end)
        end
    end

    local preset, scale = addonTable.GetOakRecommendedLayoutPreset(), UIParent:GetScale()
    if preset and math.abs(preset.scale - scale) > 0.005 then
        Add("UI scale", "The size of everything on your screen", string.format("%.2f  to  %.2f", scale, preset.scale), "Replaces your scale", true, function()
            addonTable.SetOakLayoutPreset(preset.key)
            addonTable.ApplyOakEllesmereUIScale(_G.EllesmereUIDB)
        end)
    end

    local layout = addonTable.GetActiveEditModeLayoutName()
    if layout ~= "OakUI" then
        Add("Blizzard Edit Mode layout", "Places the pieces EllesmereUI doesn't replace", (layout or "Unknown") .. "  to  OakUI",
            "Your own layout is kept", false, function()
                if not addonTable.EnsureOakEditModeActive() and not addonTable.ImportOakEditModeLayout(false) then
                    PrintError("The Edit Mode layout was not changed", "type /oaklayout after the reload to try again")
                end
            end)
    end

    local chatMode = addonTable.GetOakChatMode()
    if chatMode ~= "window" then
        Add("Chat windows", "This character", Kit.ChatChoiceName(chatMode) .. "  to  " .. Kit.ChatChoiceName("window"),
            "Replaces your chat windows", true, function()
                local ok, problem = addonTable.ApplyOakChatChoice("window")
                if not ok then PrintError("Chat was not changed", problem) end
            end)
    end
    if addonTable.GetOakAutoAddSpells() then
        Add("Auto add spells to action bars", "WoW setting, this character", "On  to  Off", "Replaces your choice", true,
            function() addonTable.SetOakAutoAddSpells(false) end)
    end

    local name = state.roles.dps and state.names.dps or state.names.heals
    for _, profile in ipairs(OPTIONAL_PROFILES) do
        if addonTable.IsOakOptionalProfileReady(profile.key) then
            local exists = HasOptionalProfile(profile.key, name)
            Add(profile.name .. " profile", "Sets up " .. profile.name .. " to match OakUI", exists and "Put back OakUI's" or "New",
                exists and "Replaces your " .. profile.name .. " changes" or "Switches " .. profile.name .. " to it", exists, function()
                    local ok, err = pcall(addonTable.Injectors[profile.injector], name, "dps")
                    if not ok then PrintError("Could not install the " .. profile.name .. " profile", err) end
                end)
        end
    end
    return rows
end

-- Returns true, or false and what went wrong.
local function ApplyUpdate(state, picked)
    local problem = GetInstallProblem(state)
    if problem then return false, problem end
    local targets, newRole = GetUpdateTargets(state), GetNewRole(state)
    -- Practice only touches its own copy. The rest would reach the real setup.
    if state.practice then return addonTable.ApplyOakInstallUpdate(targets, picked) end

    if newRole then
        local previous = _G.EllesmereUIDB.activeProfile
        local ok, err = pcall(addonTable.Injectors.Ellesmere, state.names[newRole], newRole)
        if not ok then PrintError("Could not import " .. state.names[newRole], err) end
        if not ok or not GetStoredProfile(state.names[newRole]) then
            return false, "EllesmereUI did not accept the new profile. The reason is in your chat window."
        end
        addonTable.RegisterOakRoleProfileName(newRole, state.names[newRole])
        if _G.EllesmereUIDB.activeProfile ~= previous and GetStoredProfile(previous) then _G.EllesmereUI.SwitchProfile(previous) end
    end
    -- These go first: the update keeps every setting that is not ticked as it is
    -- by then, and the profile in use decides which one they change.
    for row in pairs(picked) do
        if row.setup and row.ticked then row.apply() end
    end
    for row in pairs(picked) do
        if row.setup and not row.ticked then row.apply() end
    end
    local ok, err = addonTable.ApplyOakInstallUpdate(targets, picked)
    if not ok then return false, err end

    if newRole then
        if state.syncRoles then addonTable.SetOakRoleSync(true, state.names[newRole == "dps" and "heals" or "dps"]) end
        if addonTable.IsForever then
            if state.followTalents then addonTable.SetOakHealSet(state.healSet) end
            addonTable.SetOakFollowTalents(state.followTalents)
        elseif state.switchWithSpec then
            addonTable.AssignOakEllesmereProfilesToSpecs(state.names.dps, state.names.heals)
        end
        addonTable.MarkEllesmereCDMRepopulateAfterReload()
    end
    addonTable.MarkInstallerComplete()
    return true
end

-- ==========================================
-- STEPS
-- ==========================================
local INSTALL_STEPS = { "Role", "Screen", "Look", "Chat", "Review" }
local UPDATE_STEPS = { "Role", "Update" }
local TITLES = {
    Role = "What do you play?", Screen = "Does this match your screen?", Look = "How much should stay on screen?",
    Chat = "How do you want your chat?", Review = "Ready to install", Update = "Choose what to update",
}

local function NewState()
    local healer = IsHealer()
    local preset = addonTable.GetOakRecommendedLayoutPreset()
    local roles, names = { dps = not healer, heals = healer }, {}
    local practice, practiceRole = addonTable.GetOakPracticeProfile()
    local installed = {}
    for _, role in ipairs({ "dps", "heals" }) do
        -- The profile in use wins over the one installed last.
        local active = _G.EllesmereUIDB and _G.EllesmereUIDB.activeProfile
        local name = active and addonTable.FindOakProfileRole(active) == role and active or addonTable.GetOakSyncedRoleProfileName(role)
        installed[role] = GetStoredProfile(name) ~= false
        names[role] = installed[role] and name or addonTable.GetOakEllesmereRoleProfileName(role)
    end
    if practice then
        roles = { dps = practiceRole == "dps", heals = practiceRole == "heals" }
        names[practiceRole] = practice
    elseif installed.dps or installed.heals then
        roles = installed
    end
    return {
        practice = practice,
        roles = roles,
        names = names,
        switchWithSpec = not addonTable.IsForever,
        -- With both installed, a reinstall leaves this as the player has it.
        syncRoles = not (installed.dps and installed.heals) or addonTable.GetOakRoleSync(),
        -- Forever only, and the player's choice.
        followTalents = addonTable.IsForever and addonTable.GetOakFollowTalents(),
        healSet = addonTable.IsForever and (addonTable.GetOakHealSet() or 2),
        layoutKey = preset and preset.key or "native",
        hide = NewHidden(),
        rounded = true,
        autoAddSpells = OakUI_DB.autoAddSpells == true,
        chatMode = "window",
        optional = { dbm = true, bigwigs = true, wmarker = true },
    }
end

local function DescribeRoles(state)
    local names = {}
    if state.roles.dps then names[#names + 1] = state.names.dps end
    if state.roles.heals then names[#names + 1] = state.names.heals end
    return table.concat(names, " and ")
end

local function BuildRoleStep(step, state)
    local cards = {}
    local nameRow, healRow, sync, switch, healChoice
    -- Forever has one more question to fit under the cards.
    local cardHeight = addonTable.IsForever and 58 or 68
    local cardStep = addonTable.IsForever and 63 or 78
    local nameY = -54 - 3 * cardStep
    local function Pick(dps, heals)
        return function()
            if state.practice then return end
            state.roles.dps, state.roles.heals = dps, heals
            step:Refresh()
        end
    end
    local function Is(dps, heals)
        return function() return state.roles.dps == dps and state.roles.heals == heals end
    end
    local healer = IsHealer()
    local function Recommend(text, matches)
        return matches and not addonTable.IsForever and text .. ". Matches your current spec." or text .. "."
    end
    cards[1] = Kit.Card(step, WIDTH, cardHeight, "Tank or DPS", Recommend("One profile for tanking and damage", not healer), Is(true, false), Pick(true, false))
    cards[2] = Kit.Card(step, WIDTH, cardHeight, "Healer", Recommend("One profile for healing", healer), Is(false, true), Pick(false, true))
    cards[3] = Kit.Card(step, WIDTH, cardHeight, "Both", "Installs the two profiles, so you can switch. Only the party and raid frames differ.", Is(true, true), Pick(true, true))
    for index, card in ipairs(cards) do card:SetPoint("TOPLEFT", 0, -46 - (index - 1) * cardStep) end

    local function NameInput(role, label)
        local row = CreateFrame("Frame", nil, step)
        row:SetSize(346, 62)
        local title = Kit.Text(row, 13, "muted", label)
        title:SetPoint("TOPLEFT")
        local input = Kit.Input(row, 346)
        input:SetPoint("TOPLEFT", 0, -20)
        input:SetMaxLetters(40)
        input:SetText(state.names[role])
        input:SetCursorPosition(0)
        input:SetScript("OnTextChanged", function(self)
            state.names[role] = Trim(self:GetText())
            if step.Refresh then step:Refresh() end
        end)
        return row
    end
    nameRow = NameInput("dps", "Tank and DPS profile name")
    healRow = NameInput("heals", "Healer profile name")
    sync = Kit.Toggle(step, WIDTH, "Keep both profiles the same", "A change in one is copied to the other, except party and raid frames, positions and sizes.",
        function() return state.syncRoles end, function(on) state.syncRoles = on end)
    sync:SetPoint("TOPLEFT", 0, nameY - 70)
    if addonTable.IsForever then
        switch = Kit.Toggle(step, WIDTH, "Switch with my talents", "Changes to the healer profile with your healing talents, and back again.",
            function() return state.followTalents end, function(on)
                state.followTalents = on
                step:Refresh()
            end)
        healChoice = Kit.HealChoice(step, WIDTH, function() return state.healSet end, function(key) state.healSet = key end)
        healChoice:SetPoint("TOPLEFT", switch, "BOTTOMLEFT", 0, -8)
    else
        switch = Kit.Toggle(step, WIDTH, "Switch with my spec", "Changes to the healer profile when you change to a healing spec, and back again.",
            function() return state.switchWithSpec end, function(on) state.switchWithSpec = on end)
    end
    switch:SetPoint("TOPLEFT", sync, "BOTTOMLEFT")
    local notice = Kit.Notice(step, WIDTH)
    notice:SetPoint("TOPLEFT", 0, nameY - 76)

    function step:Refresh()
        for _, card in ipairs(cards) do card:Refresh() end
        nameRow:SetShown(state.roles.dps and not state.practice)
        healRow:SetShown(state.roles.heals and not state.practice)
        nameRow:SetPoint("TOPLEFT", 0, nameY)
        healRow:SetPoint("TOPLEFT", state.roles.dps and 370 or 0, nameY)
        -- With both roles installed, these stay as the player has them now.
        local isUpdate, hasNew = IsUpdate(state), GetNewRole(state) ~= nil
        local both = state.roles.dps and state.roles.heals and (not isUpdate or hasNew)
        sync:SetShown(both)
        switch:SetShown(both)
        if state.practice then
            notice:SetMessage("This is the practice copy. Next shows what an update would change. Nothing here reaches your own profiles.")
        elseif isUpdate and not both then
            notice:SetMessage("You already have " .. DescribeRoles(state)
                .. ". Next shows what OakUI would change, and you pick what to take. For a separate copy, type a new name.")
        else
            notice:SetMessage(nil)
        end
        if healChoice then
            healChoice:SetShown(both and state.followTalents)
            healChoice:Refresh()
        end
    end
end

local function BuildScreenStep(step, state)
    local recommended, others, detected = addonTable.GetOakLayoutPresetGroups()
    local intro = Kit.Text(step, 15, "soft", detected and detected.width
        and "Your screen is " .. detected.width .. "x" .. detected.height .. ". A lower scale makes everything smaller."
        or "Your screen size could not be read, so pick it from the list.", WIDTH)
    intro:SetPoint("TOPLEFT", 0, -42)
    local scroll = Kit.Scroll(step, WIDTH, 360)
    scroll:SetPoint("TOPLEFT", 0, -76)

    local cards, showOthers = {}, not (detected and detected.width)
    local cardWidth = (WIDTH - 32) / 2
    local function AddCards(presets, isOther)
        for _, preset in ipairs(presets) do
            local card = Kit.Card(scroll.child, cardWidth, 68, preset.label, preset.desc,
                function() return state.layoutKey == preset.key end,
                function()
                    state.layoutKey = preset.key
                    step:Refresh()
                end)
            card.isOther = isOther
            cards[#cards + 1] = card
        end
    end
    AddCards(recommended, false)
    AddCards(others, true)
    local more = Kit.Button(scroll.child, "Show other screen sizes", false, function()
        showOthers = not showOthers
        step:Refresh()
    end)

    function step:Refresh()
        local count = 0
        for _, card in ipairs(cards) do
            local shown = not card.isOther or showOthers
            card:SetShown(shown)
            if shown then
                card:SetPoint("TOPLEFT", (count % 2) * (cardWidth + 12), -math.floor(count / 2) * 80)
                card:Refresh()
                count = count + 1
            end
        end
        local y = math.ceil(count / 2) * 80
        more:SetLabel(showOthers and "Show only my screen size" or "Show other screen sizes")
        more:SetPoint("TOPLEFT", 0, -y - 4)
        scroll:SetContentHeight(y + 52, true)
    end
end

local LOOKS = {
    { key = "bars", title = "Hide action bars", desc = "Move your mouse over them to show them" },
    { key = "unit", title = "Hide player frame", desc = "Returns with a target, in a group or when hurt" },
    { key = "cdm", title = "Hide cooldowns", desc = "Returns when you have a target" },
    { key = "chat", title = "Hide chat background", desc = "Leaves only the text, and lines fade away" },
}

-- A small drawing of the screen out of combat.
local function DrawScreenPreview(parent, state)
    local screen = Kit.Panel(parent, 346, 250, "243024", "edge")
    local pieces = {}
    local function Piece(point, x, y, width, height, color, key)
        local piece = CreateFrame("Frame", nil, screen)
        piece:SetSize(width, height)
        piece:SetPoint(point, x, y)
        piece.round = Kit.Shape(piece, "ARTWORK", "Fill", color)
        piece.square = piece:CreateTexture(nil, "ARTWORK")
        piece.square:SetColorTexture(Kit.RGB(color))
        piece.square:SetAllPoints()
        piece.key = key
        pieces[#pieces + 1] = piece
    end
    Piece("TOPRIGHT", -10, -10, 58, 58, "4d6343")
    Piece("TOPRIGHT", -10, -78, 58, 62, "3a4a35")
    Piece("BOTTOMRIGHT", -10, 10, 58, 74, "3a4a35")
    Piece("BOTTOMLEFT", 10, 10, 100, 66, "55694b", "chat")
    Piece("BOTTOMLEFT", 82, 112, 74, 22, "e8bd55", "unit")
    Piece("BOTTOM", 0, 82, 112, 22, "a7c47a", "cdm")
    Piece("BOTTOM", 0, 10, 112, 30, "c9cfbd", "bars")
    function screen:Refresh()
        for _, piece in ipairs(pieces) do
            piece:SetAlpha(piece.key and state.hide[piece.key] and 0.18 or 1)
            piece.round:SetShown(state.rounded)
            piece.square:SetShown(not state.rounded)
        end
    end
    return screen
end

local function BuildLookStep(step, state)
    local preview = DrawScreenPreview(step, state)
    preview:SetPoint("TOPRIGHT", 0, -50)
    local caption = Kit.Text(step, 13, "soft", "Your screen out of combat with no target. Faint pieces appear when you need them.", 346)
    caption:SetPoint("TOPLEFT", preview, "BOTTOMLEFT", 0, -10)

    local y = 46
    local function AddRow(title, desc, get, set)
        local row = Kit.Toggle(step, 340, title, desc, get, function(on)
            set(on)
            preview:Refresh()
        end)
        row:SetPoint("TOPLEFT", 0, -y)
        y = y + row:GetHeight()
    end
    for _, look in ipairs(LOOKS) do
        AddRow(look.title, look.desc, function() return state.hide[look.key] end, function(on) state.hide[look.key] = on end)
    end
    AddRow("Rounded corners", "On frames, bars and meters", function() return state.rounded end, function(on) state.rounded = on end)
    AddRow("Auto add spells to action bars", "WoW puts new spells on your bars as you learn them",
        function() return state.autoAddSpells end, function(on) state.autoAddSpells = on end)
    local note = Kit.Text(step, 13, "muted", "You can change all of this later under Tweaks.", 346)
    note:SetPoint("TOPLEFT", caption, "BOTTOMLEFT", 0, -14)

    function step:Refresh() preview:Refresh() end
end

local function BuildChatStep(step, state)
    local intro = Kit.Text(step, 15, "soft", "These pictures show the bottom left of your screen.", WIDTH)
    intro:SetPoint("TOPLEFT", 0, -42)
    local note = Kit.Notice(step, WIDTH)
    note:SetPoint("TOPLEFT", 0, -374)
    local chat
    local function ShowNote()
        note:SetMessage(state.chatMode ~= "default" and "This replaces the chat windows this character has now, including any you made yourself." or nil)
    end
    chat = Kit.ChatChoice(step, function() return state.chatMode end, function(mode)
        state.chatMode = mode
        ShowNote()
    end)
    chat:SetPoint("TOPLEFT", 0, -76)
    function step:Refresh()
        chat:Refresh()
        ShowNote()
    end
end

local function BuildUpdateStep(step, state)
    local intro = Kit.Text(step, 15, "soft", "", WIDTH)
    intro:SetPoint("TOPLEFT", 0, -42)
    local notice = Kit.Notice(step, WIDTH)
    notice:SetPoint("TOPLEFT", 0, -462)
    local list
    local update, problem
    local function Changed()
        local count, lost = list:CountPicked()
        notice:SetMessage(problem or lost > 0 and "This replaces your own version of " .. lost .. " ticked row" .. (lost == 1 and "." or "s.") or nil)
        step.onChange(count, GetNewRole(state) ~= nil)
    end
    list = addonTable.CreateOakUpdateList(step, 350, Changed)
    list.scroll:SetPoint("TOPLEFT", 0, -98)

    -- Returns whether the list is ready to be used.
    function step:Refresh(message)
        local err
        update, err = nil, GetInstallProblem(state)
        problem = message or err
        local text, isCurrent = "", false
        if not err then
            update, problem = addonTable.GetOakInstallUpdate(GetUpdateTargets(state))
            problem = message or problem
        end
        if update then
            text, isCurrent = addonTable.DescribeOakInstallUpdate(update, step:GetParent())
            if not update.matching then
                for _, row in ipairs(GetSetupRows(state)) do update.rows[#update.rows + 1] = row end
            end
            local newRole = GetNewRole(state)
            if state.practice then
                text = "Practice copy, so the other setup is listed but not changed. " .. text
            elseif newRole then
                text = state.names[newRole] .. " is new and gets installed. " .. text
            end
        end
        step.heading:SetText(isCurrent and not GetNewRole(state) and "You're up to date" or TITLES.Update)
        intro:SetText(text)
        list:SetRows(update)
        Changed()
        return update ~= nil and not update.matching
    end

    function step:GetPicked()
        local picked = {}
        for _, row in ipairs(list.rows) do
            if list.picked[row] then picked[row] = true end
        end
        return picked
    end
end

local function BuildReviewStep(step, state)
    local names = { "Profile", "Screen", "Hidden until needed", "Corners", "Chat" }
    local rows = {}
    for index, name in ipairs(names) do
        rows[index] = Kit.Info(step, WIDTH, name)
        rows[index]:SetPoint("TOPLEFT", 0, -40 - (index - 1) * 42)
    end
    local y = 40 + #names * 42
    for _, profile in ipairs(OPTIONAL_PROFILES) do
        if addonTable.IsOakOptionalProfileReady(profile.key) then
            local row = Kit.Toggle(step, WIDTH, profile.name .. " profile", "Also sets up " .. profile.name .. " to match OakUI.",
                function() return state.optional[profile.key] end, function(on) state.optional[profile.key] = on end)
            row:SetPoint("TOPLEFT", 0, -y)
            y = y + row:GetHeight()
        end
    end
    local notice = Kit.Notice(step, WIDTH)
    notice:SetPoint("TOPLEFT", 0, -y - 14)
    local choose = Kit.Button(step, "Choose what to update instead", false, function() step.onChooseUpdate() end, 38)
    choose:SetPoint("TOPLEFT", notice, "BOTTOMLEFT", 0, -10)

    function step:Refresh(problem)
        local preset = addonTable.GetOakLayoutPresetByKey(state.layoutKey)
        local hidden = {}
        for _, look in ipairs(LOOKS) do
            if state.hide[look.key] then hidden[#hidden + 1] = (look.title:gsub("^Hide ", "")) end
        end
        local hiddenText = #hidden > 0 and table.concat(hidden, ", ") or "nothing"
        rows[1].value:SetText(DescribeRoles(state)
            .. (state.followTalents and state.roles.dps and state.roles.heals and ", switching with your talents" or ""))
        rows[2].value:SetText(preset.label .. ", " .. preset.width .. "x" .. preset.height)
        rows[3].value:SetText(hiddenText:sub(1, 1):upper() .. hiddenText:sub(2))
        rows[4].value:SetText(state.rounded and "Rounded" or "Square")
        rows[5].value:SetText(Kit.ChatChoiceName(state.chatMode))

        problem = problem or GetInstallProblem(state)
        local replaced = GetProfilesToReplace(state)
        choose:SetShown(not problem and IsUpdate(state))
        if problem then
            notice:SetMessage(problem)
        elseif #replaced > 0 then
            notice:SetMessage("You already have " .. table.concat(replaced, " and ")
                .. ". Installing replaces it, including changes you made. To keep it, go back to Role and type a new name.")
        else
            notice:SetMessage(nil)
        end
        return #replaced > 0
    end
end

local BUILDERS = { Role = BuildRoleStep, Screen = BuildScreenStep, Look = BuildLookStep, Chat = BuildChatStep, Review = BuildReviewStep, Update = BuildUpdateStep }

StaticPopupDialogs["OAKUI_REPLACE"] = {
    text = "Replace %s?\n\nEverything you changed there is lost.",
    button1 = "Replace",
    button2 = "Cancel",
    OnAccept = function(_, install) install() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    showAlert = true,
    preferredIndex = 3,
}

Kit.Page("install", function(page)
    local state = NewState()
    local steps, bars, current = {}, {}, 1
    local flow = INSTALL_STEPS

    for index = 1, #INSTALL_STEPS do
        local bar = page:CreateTexture(nil, "ARTWORK")
        local label = Kit.Text(page, 13, "muted", "")
        label:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -6)
        bars[index] = { bar = bar, label = label }
    end
    local function ShowBars()
        local width = (WIDTH - 90 - 8 * (#flow - 1)) / #flow
        for index, entry in ipairs(bars) do
            local name = flow[index]
            entry.bar:SetShown(name ~= nil)
            entry.label:SetShown(name ~= nil)
            if name then
                entry.bar:SetSize(width, 4)
                entry.bar:SetPoint("TOPLEFT", 44 + (index - 1) * (width + 8), -28)
                entry.bar:SetColorTexture(Kit.RGB(index <= current and "gold" or "line"))
                entry.label:SetText(name)
                entry.label:SetTextColor(Kit.RGB(index == current and "goldText" or "muted"))
            end
        end
    end

    local back, next, startOver
    local done = CreateFrame("Frame", nil, page)
    done:SetPoint("TOPLEFT", 44, -130)
    done:SetSize(WIDTH, 300)
    done:Hide()
    Kit.Heading(done, 38, "One reload and you're done"):SetPoint("TOPLEFT")
    local doneText = Kit.Text(done, 17, "soft", "", 560)
    doneText:SetPoint("TOPLEFT", 0, -54)
    local doneMessage
    local reload = Kit.Button(done, "Reload UI", true, function() addonTable.ShowReloadPrompt(doneMessage) end, 52)
    reload:SetPoint("TOPLEFT", doneText, "BOTTOMLEFT", 0, -28)

    local ShowStep
    local function GetStep(name)
        if not steps[name] then
            local step = CreateFrame("Frame", nil, page)
            step:SetPoint("TOPLEFT", 44, -76)
            step:SetSize(WIDTH, 500)
            step.heading = Kit.Heading(step, 30, TITLES[name])
            step.heading:SetPoint("TOPLEFT")
            step.onChange = function(count, hasNew)
                next:SetLabel(hasNew and (count > 0 and "Install and update " .. count or "Install") or count > 0 and "Update " .. count .. " selected" or "Nothing selected")
                next:SetUsable(count > 0 or hasNew)
            end
            step.onChooseUpdate = function()
                state.startOver = false
                ShowStep(2)
            end
            BUILDERS[name](step, state)
            steps[name] = step
        end
        return steps[name]
    end

    function ShowStep(index, problem)
        if index == 1 then state.startOver = false end
        flow = index > 1 and not state.startOver and IsUpdate(state) and UPDATE_STEPS or INSTALL_STEPS
        -- The steps ahead depend on what is picked on the first one.
        if index == 1 and IsUpdate(state) then flow = UPDATE_STEPS end
        current = math.min(index, #flow)
        ShowBars()
        local step = GetStep(flow[current])
        for _, other in pairs(steps) do other:SetShown(other == step) end
        done:Hide()
        back:Show()
        next:Show()
        next:SetUsable(true)
        startOver:Hide()
        if flow[current] == "Update" then
            local isReady = step:Refresh(problem)
            startOver:SetShown(not state.practice)
            if not isReady then next:SetUsable(false) end
            return
        end
        local replaces = step:Refresh(problem)
        next:SetLabel(current < #flow and "Next" or replaces and "Replace and install" or "Install")
    end

    local function Finish(text, message)
        doneMessage = message
        for _, step in pairs(steps) do step:Hide() end
        back:Hide()
        next:Hide()
        startOver:Hide()
        doneText:SetText(text)
        done:Show()
        C_Timer.After(1.5, function() addonTable.ShowReloadPrompt(message) end)
    end

    local function RunUpdate()
        local ok, problem = ApplyUpdate(state, steps.Update:GetPicked())
        if not ok then
            ShowStep(current, problem)
            return
        end
        Finish(state.practice and "The practice copy is updated. After the reload, type /oakpractice to delete it and go back to your own profile."
            or "Your picks are saved, and everything you left unticked stays as it was.",
            state.practice and "The practice update is applied. Reload to see it." or "OakUI is updated. Reload to finish.")
    end

    local function RunInstall()
        local ok, message = ApplyInstall(state)
        if not ok then
            ShowStep(#flow, message)
            return
        end
        Finish("Your profile, layout and chat choice are saved. "
            .. (message or "After the reload, a short tour shows you where everything went."), "OakUI is installed. Reload to finish.")
    end

    back = Kit.Button(page, "Back", false, function()
        if current > 1 then ShowStep(current - 1) else addonTable.ShowPage("home") end
    end)
    back:SetPoint("BOTTOMLEFT", 44, 24)
    startOver = Kit.Button(page, "Reinstall from scratch", false, function()
        state.startOver = true
        ShowStep(2)
    end)
    startOver:SetPoint("LEFT", back, "RIGHT", 10, 0)
    next = Kit.Button(page, "Next", true, function()
        if flow[current] == "Update" then
            RunUpdate()
            return
        elseif current == 1 or current < #flow then
            ShowStep(current + 1)
            return
        end
        local problem, replaced = GetInstallProblem(state), GetProfilesToReplace(state)
        if problem or #replaced == 0 then
            RunInstall()
            return
        end
        local popup = StaticPopup_Show("OAKUI_REPLACE", table.concat(replaced, " and "), nil, RunInstall)
        if popup then
            popup:SetFrameStrata("TOOLTIP")
            popup:Raise()
        end
    end)
    next:SetPoint("BOTTOMRIGHT", -44, 24)

    function page:Refresh()
        -- Practice started or ended since the last time.
        if state.practice ~= addonTable.GetOakPracticeProfile() then
            for _, step in pairs(steps) do step:Hide() end
            steps, state = {}, NewState()
            ShowStep(1)
        elseif not done:IsShown() then
            ShowStep(current)
        end
    end
end)
