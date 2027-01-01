local _, addonTable = ...
local P = addonTable.Profiles
local Kit = addonTable.Kit
local WIDTH = Kit.CONTENT_WIDTH
local ROW_WIDTH = WIDTH - 20
local LONG_LIST = 40

local ROLES = {
    { key = "dps", label = "Tank/DPS" },
    { key = "heals", label = "Healer" },
}

local function HasProfile(name)
    local db = _G.EllesmereUIDB
    return type(db) == "table" and type(db.profiles) == "table" and type(db.profiles[name]) == "table"
end

local function Plural(count, word)
    return count .. " " .. word .. (count == 1 and "" or "s")
end

-- ==========================================
-- NAMES AND VALUES
-- ==========================================
local WORDS = { bg = "background", btn = "button", btns = "buttons", cd = "cooldown", hdr = "header", pct = "percent", dm = "damage meter" }

local function Humanize(key)
    if type(key) == "number" then return "number " .. key end
    local text = key:gsub("_", " "):gsub("(%l)(%u)", "%1 %2"):gsub("(%a)(%d)", "%1 %2"):lower()
    return (text:gsub("%a+", WORDS):gsub("^%l", string.upper))
end

local PLACES = {
    MainBar = "Bar 1", StanceBar = "Stance bar", PetBar = "Pet bar", MicroBar = "Micro menu", BagBar = "Bag bar",
    XPBar = "XP bar", RepBar = "Reputation bar", FavorBar = "Favor bar",
}

-- The setting's name in EllesmereUI, and whether only this setting has it.
local usedLabels = {}
local function GetLabel(row)
    local folder, key = row.part.key, row.path and row.path[#row.path]
    local labels = addonTable.SETTING_LABELS[folder]
    local label = labels and labels[key]
    if not label then return nil end
    if not usedLabels[folder] then
        local used = {}
        for _, text in pairs(labels) do used[text] = (used[text] or 0) + 1 end
        usedLabels[folder] = used
    end
    return label, usedLabels[folder][label] == 1
end

-- The setting's name, and where it is found.
local function DescribeRow(row)
    if row.spec then
        local _, spec, class
        if type(GetSpecializationInfoByID) == "function" then _, spec, _, _, _, _, class = GetSpecializationInfoByID(row.spec) end
        return "Cooldown spells" .. (spec and ", " .. spec .. " " .. (class or "") or " " .. row.spec), row.part.label
    elseif row.count then
        return "Everything in " .. row.part.label, Plural(row.count, "setting") .. (row.count == 1 and " differs" or " differ") .. " from OakUI"
    end
    if row.part.key == "layout" then
        local elements = _G.EllesmereUI._unlockRegisteredElements
        local element = type(elements) == "table" and elements[row.path[2]]
        return type(element) == "table" and type(element.label) == "string" and element.label or Humanize(row.path[2]),
            row.path[1] == "anchors" and "Position" or row.path[1] == "widthMatch" and "Width matched to another piece" or "Height matched to another piece"
    end
    local name = P.SETTING_NAMES[row.part.key .. "." .. table.concat(row.path, ".")]
    if name then return name, row.part.label end
    local where = {}
    for index = 1, #row.path - 1 do
        -- "Bars, Bar 2" says the same thing twice.
        if not (row.path[index] == "bars" and type(row.path[index + 1]) == "string") then
            where[#where + 1] = PLACES[row.path[index]] or Humanize(row.path[index])
        end
    end
    local label, isUnique = GetLabel(row)
    local title = isUnique and label or Humanize(row.path[#row.path])
    if row.isColor and not title:lower():find("color", 1, true) then title = title .. " color" end
    if row.isOpacity then title = title:gsub(" [cC]olor$", "") .. " opacity" end
    return title, row.part.label .. (#where > 0 and ", " .. table.concat(where, ", ") or "")
end

local function DescribeOpacity(value)
    return string.format("%d%%", value * 100 + 0.5)
end

local function DescribeValue(value, isFull, isOpacity)
    if value == nil then return "Not set" end
    if isOpacity and type(value) == "number" then return DescribeOpacity(value) end
    if type(value) == "boolean" then return value and "On" or "Off" end
    if type(value) == "number" then return (string.format("%.2f", value):gsub("%.?0+$", "")) end
    if type(value) == "table" then
        if value.r and value.g and value.b then
            local r, g, b = value.r * 255 + 0.5, value.g * 255 + 0.5, value.b * 255 + 0.5
            local swatch = string.format("|TInterface\\Buttons\\WHITE8x8:14:28:0:0:8:8:0:8:0:8:%d:%d:%d|t", r, g, b)
            if not isFull then return swatch end
            return string.format("%s RGB %d, %d, %d", swatch, r, g, b) .. (type(value.a) == "number" and ", " .. DescribeOpacity(value.a) .. " opacity" or "")
        end
        return value.x and value.y and "Position" or "List"
    end
    value = tostring(value):gsub("|", "")
    return not isFull and #value > 20 and value:sub(1, 19) .. "..." or value
end

local function DescribeChange(row)
    if row.spec or row.count then return "" end
    if row.part.key == "layout" then return "Moved" end
    local live, new = DescribeValue(row.live, false, row.isOpacity), DescribeValue(row.new, false, row.isOpacity)
    if live == new and type(row.live) == "table" and type(row.new) == "table" and type(row.live.a) == "number" and type(row.new.a) == "number" then
        return "Opacity " .. DescribeOpacity(row.live.a) .. "  to  " .. DescribeOpacity(row.new.a)
    end
    if live == new then return live == "Position" and "Moved" or "Changed" end
    return live .. "  to  " .. new
end

-- ==========================================
-- EXPLAINING A ROW
-- ==========================================
local function GetHelp(row)
    if row.setup then return row.help end
    if row.spec then return "Which spells the Cooldown Manager shows for this specialization, and in what order." end
    if row.count then return "OakUI can't tell which of these you changed yourself. Ticking this replaces all of them with OakUI's." end
    if row.misplaced then
        return "Where these frames sit on your screen. An earlier OakUI install gave your Tank/DPS profile the Healer places by mistake. This puts them back."
    end
    if row.part.key == "layout" then
        return row.path[1] == "anchors" and "Where this piece sits on your screen." or "Keeps this piece the same size as another one."
    end
    if row.isOpacity then return "How solid this color is, also called alpha. 100% is solid and 0% can't be seen." end
    local key = row.path[#row.path]
    local help = addonTable.SETTING_HELP[row.part.key]
    if help and help[key] then return help[key] end
    if type(key) == "string" then
        for _, entry in ipairs(addonTable.SETTING_HELP_PATTERNS) do
            if key:find(entry[1]) then return entry[2] end
        end
    end
    if row.isColor then return "Its color." end
    return "OakUI has no explanation for this one yet." .. (GetLabel(row) and " You can search for its name in EllesmereUI." or "")
end

-- places holds the other rows of a folded row.
local function ShowTooltip(line, row, places)
    local tip = GameTooltip
    tip:SetOwner(line, "ANCHOR_RIGHT")
    tip:SetText(row.title, Kit.RGB("goldText"))
    local help = GetHelp(row)
    if help then tip:AddLine(help, 1, 1, 1, true) end
    if row.path and row.part.key ~= "layout" then
        local label = GetLabel(row)
        if label then tip:AddLine("In EllesmereUI: " .. row.part.label .. ", " .. label, 0.75, 0.75, 0.75, true) end
        local live, new = DescribeValue(row.live, true, row.isOpacity), DescribeValue(row.new, true, row.isOpacity)
        if live ~= new then
            tip:AddLine(" ")
            tip:AddDoubleLine("You have", live, 0.75, 0.75, 0.75, 1, 1, 1)
            tip:AddDoubleLine("OakUI", new, 0.75, 0.75, 0.75, 1, 1, 1)
        end
    elseif row.setup then
        tip:AddLine(row.change, 0.75, 0.75, 0.75, true)
    end
    if places then
        tip:AddLine(" ")
        for index = 1, math.min(#places, 12) do tip:AddLine(places[index].where, 0.75, 0.75, 0.75) end
        if #places > 12 then tip:AddLine("and " .. #places - 12 .. " more", 0.75, 0.75, 0.75) end
    end
    tip:Show()
end

-- What each section of the list is, and a longer explanation for its tooltip.
local SECTIONS = {
    new = {
        title = "What OakUI changed",
        note = "Only the ticked ones are updated.",
        help = "OakUI has a different version of these settings now. Ticked ones get OakUI's version when you click Update. Untick any you want to leave as they are.",
    },
    clashes = {
        title = "Changed by OakUI and by you",
        note = "These start unticked, so you keep yours.",
        help = "You changed these settings, and OakUI has a new version of them too. Tick one to replace yours with OakUI's.",
    },
    setup = {
        title = "Other OakUI setup",
        note = "Choices outside your profile. Only the ticked ones change.",
        help = "Things like chat windows, rounded corners and boss mod profiles. They are not part of your EllesmereUI profile, so OakUI leaves them alone unless they are ticked.",
    },
    whole = {
        title = "Parts OakUI can't compare",
        note = "Ticking one replaces everything in it.",
        help = "OakUI doesn't know which version these parts came from, so it can't tell which settings in them are yours. Ticking one replaces all of it, including your own changes.",
    },
    yours = {
        title = "Settings you customized",
        note = "These stay as they are. Open the list to switch any back to OakUI's version.",
        help = "These settings in your profile are different from OakUI's, and OakUI didn't change them in this update. You don't have to do anything to keep them. If you want OakUI's version of one, open the list, tick it and click Update.",
    },
}
local PART_HELP = "OakUI has a different version of these settings now. Use Select all or Clear all, or open the list to pick one by one."

local function ShowSectionTooltip(line)
    GameTooltip:SetOwner(line, "ANCHOR_RIGHT")
    GameTooltip:SetText(line.name, Kit.RGB("goldText"))
    GameTooltip:AddLine(line.help, 1, 1, 1, true)
    GameTooltip:AddLine("Click to " .. (line.isClosed and "open" or "close") .. " the list.", 0.75, 0.75, 0.75, true)
    GameTooltip:Show()
end

-- ==========================================
-- APPLYING
-- ==========================================
-- The tweaks that live inside a part are put back after all of it is replaced.
local function GetTweaksToKeep(wholeParts)
    local current, keep = addonTable.GetOakInstallerVisibility(), {}
    if wholeParts.EllesmereUIUnitFrames then
        keep.unitFrames, keep.showPlayerInGroup = current.unitFrames, current.showPlayerInGroup
    end
    if wholeParts.EllesmereUIActionBars then keep.actionBars = current.actionBars end
    if wholeParts.EllesmereUICooldownManager or wholeParts.EllesmereUIResourceBars then keep.cdm = current.cdm end
    if wholeParts.EllesmereUIChat then
        keep.chat = current.chat
        if current.chatLineFade then keep.chatLineFade = true end
        if current.disableChatFade then keep.disableChatFade = true end
    end
    return keep
end

-- Returns true, or false and why not.
local function ApplyRows(update, picked)
    local wholeParts, hasSpells = {}, false
    for _, row in ipairs(update.rows) do
        if picked[row] and row.count then wholeParts[row.part.key] = true end
        if picked[row] and row.spec then hasSpells = true end
    end
    local isActive = _G.EllesmereUIDB.activeProfile == update.profile
    local keep = isActive and next(wholeParts) and GetTweaksToKeep(wholeParts)
    local ok, problem = addonTable.ApplyOakUpdate(update, picked)
    if not ok then return false, problem end
    if keep then
        addonTable.ApplyOakInstallerVisibilityTweaks(keep)
        addonTable.MarkInstallerVisibilityAfterReload(keep)
    end
    if addonTable.IsForever and isActive and hasSpells then addonTable.MarkEllesmereCDMRepopulateAfterReload() end
    return true
end

local function Apply(update, picked)
    local ok, problem = ApplyRows(update, picked)
    if not ok then return false, problem end
    addonTable.ShowReloadPrompt(update.practice and "The practice update is applied. Reload to see it." or "OakUI is updated. Reload to finish.")
    return true
end

-- Everything OakUI changed. The player's other changes are not part of it.
local function PickAll(update)
    local picked = {}
    for _, row in ipairs(update.rows) do picked[row] = row.oak or nil end
    return picked
end

local function CountRows(update)
    local new, clashes, yours, untracked = 0, 0, 0, 0
    for _, row in ipairs(update.rows) do
        if row.setup then
            -- Not part of a profile. Install lists these too.
        elseif row.count then
            untracked = untracked + 1
        elseif row.oak then
            new = new + 1
            if row.mine then clashes = clashes + 1 end
        else
            yours = yours + 1
        end
    end
    return new, clashes, yours, untracked
end

-- Bar 2 comes before bar 10.
local function GetSortKey(row)
    return (row.key:gsub("MainBar", "Bar1"):gsub("%d+", function(digits) return string.format("%06d", tonumber(digits)) end))
end

-- Names every row. The ones that need a decision go first.
local function DescribeRows(rows)
    for _, row in ipairs(rows) do
        row.title, row.where = DescribeRow(row)
        row.change = DescribeChange(row)
        row.sortKey = GetSortKey(row)
    end
    table.sort(rows, function(a, b)
        if (a.oak and a.mine) ~= (b.oak and b.mine) then return (a.oak and a.mine) == true end
        if a.part.label ~= b.part.label then return a.part.label < b.part.label end
        if a.title ~= b.title then return a.title < b.title end
        return a.sortKey < b.sortKey
    end)
end

local function DescribeUpdate(new, clashes, yours, untracked)
    if untracked > 0 then
        return "OakUI doesn't know which settings you changed in the parts listed as a whole, so those start unticked. Updating one replaces everything in it."
    elseif new == 0 then
        return "You have everything from OakUI " .. P.VERSION .. "." .. (yours > 0 and " The settings you customized are below, in case you want OakUI's version of one back." or "")
    end
    return "OakUI changed " .. Plural(new, "setting") .. ". "
        .. (clashes > 0 and "You had changed " .. clashes .. " of them yourself, so " .. (clashes == 1 and "that one starts" or "those start") .. " unticked."
            or "You had not changed any of them yourself.")
end

-- ==========================================
-- UPDATING FROM INSTALL
-- ==========================================
local WAIT_TEXT = "OakUI is comparing your setup with its past versions. This takes a few seconds."
-- Pages that show it fill in by themselves once the comparison is done.
local waiting = {}
local SETTLE_TEXT = "This profile was just installed, so it is up to date. Reload, and OakUI starts noting what you change yourself."

-- targets lists the profiles to compare, each with profile and role. A change
-- that reads the same in both roles is one row. Returns what an update has, or
-- nil and why not.
function addonTable.GetOakInstallUpdate(targets)
    local combined, seen = { rows = {}, updates = {} }, {}
    for _, target in ipairs(targets) do
        local update, problem = addonTable.GetOakUpdate(target.profile, target.role)
        if not update then return nil, problem end
        combined.updates[#combined.updates + 1] = update
        combined.matching = combined.matching or update.matching
        combined.settling = combined.settling or update.settling
        combined.practice = update.practice
        DescribeRows(update.rows)
        for _, row in ipairs(update.rows) do
            local look = table.concat({ row.key, row.title, row.change, tostring(row.oak), tostring(row.mine), tostring(row.count) }, "\30")
            local merged = seen[look]
            if not merged then
                merged = { sources = {} }
                for field, value in pairs(row) do merged[field] = value end
                seen[look] = merged
                combined.rows[#combined.rows + 1] = merged
            end
            merged.sources[update.profile] = row.key
            merged.role = target.role
        end
    end
    if #targets > 1 then
        for _, row in ipairs(combined.rows) do
            local count = 0
            for _ in pairs(row.sources) do count = count + 1 end
            if count == 1 then row.where = (row.role == "heals" and "Healer" or "Tank/DPS") .. ", " .. row.where end
        end
    end
    return combined
end

-- Takes the picked rows in each profile. The profiles are compared again first,
-- because Install may have changed something since the list was shown.
function addonTable.ApplyOakInstallUpdate(targets, picked)
    for _, target in ipairs(targets) do
        local wanted = {}
        for row in pairs(picked) do
            local key = row.sources and row.sources[target.profile]
            if key then wanted[key] = true end
        end
        if next(wanted) then
            local update, problem = addonTable.GetOakUpdate(target.profile, target.role)
            if not update then return false, problem end
            local rows = {}
            for _, row in ipairs(update.rows) do rows[row] = wanted[row.key] end
            local ok, err = ApplyRows(update, rows)
            if not ok then return false, err end
        end
    end
    return true
end

-- What to say above the list, and whether OakUI has nothing new.
function addonTable.DescribeOakInstallUpdate(update, page)
    if update.matching then
        waiting[page] = true
        return WAIT_TEXT
    elseif update.settling then
        return SETTLE_TEXT, true
    end
    local new, clashes, yours, untracked = CountRows(update)
    return DescribeUpdate(new, clashes, yours, untracked), new + untracked == 0
end

-- ==========================================
-- PROMPT AFTER AN UPDATE
-- ==========================================
local offered
StaticPopupDialogs["OAKUI_UPDATE"] = {
    text = "%s",
    button1 = "Choose",
    button2 = "Later",
    button3 = "Apply All",
    OnAccept = function() addonTable.OpenInstaller("update") end,
    OnAlt = function()
        local ok, problem = Apply(offered, PickAll(offered))
        if not ok then print("|cffff0000[OakUI]|r " .. problem) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function ShowPrompt(update)
    local new, clashes, _, untracked = CountRows(update)
    if new + untracked == 0 then return end
    local text
    if untracked > 0 then
        text = (update.practice and "Practice: " or "") .. "OakUI " .. P.VERSION .. " is here. In "
            .. (new > 0 and "some parts of your setup" or "your setup") .. " it can't tell which settings you changed yourself, so those are listed as whole parts."
            .. "\n\nChoose lets you pick what to replace."
    else
        text = (update.practice and "Practice: " or "") .. "OakUI changed " .. Plural(new, "setting") .. " in your "
            .. (update.role == "heals" and "Healer" or "Tank/DPS") .. " setup."
        if clashes > 0 then text = text .. " You had changed " .. clashes .. " of them yourself." end
        text = text .. "\n\nChoose lets you pick. Apply All takes "
            .. (clashes > 0 and "all of them, including " .. (clashes == 1 and "that one." or "those.") or "all of them.")
    end
    offered = update
    -- Apply All would replace changes that can't be listed.
    StaticPopupDialogs.OAKUI_UPDATE.button3 = untracked == 0 and "Apply All" or nil
    local popup = StaticPopup_Show("OAKUI_UPDATE", text)
    if popup then
        popup:SetFrameStrata("TOOLTIP")
        popup:Raise()
    end
end

-- Once for each new set of profiles, for the profile in use.
function addonTable.OfferOakUpdate()
    for page in pairs(waiting) do
        waiting[page] = nil
        if page:IsVisible() then page:Refresh() end
    end
    local db = _G.EllesmereUIDB
    for _, role in ipairs(ROLES) do
        local name = addonTable.GetOakSyncedRoleProfileName(role.key)
        if db.activeProfile == name and HasProfile(name) then
            OakUI_DB.offeredUpdates = OakUI_DB.offeredUpdates or {}
            local stamp = P.VERSION .. ":" .. #addonTable.GetOakEllesmereEncodedProfile(role.key)
            if OakUI_DB.offeredUpdates[name] == stamp or InCombatLockdown() then return end
            local update = addonTable.GetOakUpdate(name, role.key)
            if not update then return end
            OakUI_DB.offeredUpdates[name] = stamp
            ShowPrompt(update)
            return
        end
    end
end

SLASH_OAKPRACTICE1 = "/oakpractice"
SlashCmdList["OAKPRACTICE"] = function(message)
    if OakUI_DB.practice then
        local ok, problem = addonTable.EndOakPractice()
        print("|cff17ee15[OakUI]|r " .. (ok and "The practice profile is deleted and you are back on your own. Type /reload to finish." or problem))
        return
    end
    local ok, problem = addonTable.StartOakPractice(message:lower():find("old", 1, true) ~= nil, function()
        local name, role, version = addonTable.GetOakPracticeProfile()
        print("|cff17ee15[OakUI]|r You are on a practice copy named " .. name .. (version and ", set up like OakUI " .. version or "")
            .. ". Your own profiles are not touched. Type /oakpractice again to delete it.")
        local update = addonTable.GetOakUpdate(name, role)
        if update then ShowPrompt(update) end
    end)
    if not ok then print("|cffff0000[OakUI]|r " .. tostring(problem)) end
end

-- ==========================================
-- THE LIST
-- ==========================================
-- Used by Update and by Install. list.picked[row] is true for each ticked row.
function addonTable.CreateOakUpdateList(parent, height, onChange)
    local scroll = Kit.Scroll(parent, WIDTH, height)
    local list = { scroll = scroll, rows = {}, picked = {} }
    local picked, closed, opened, lines = list.picked, {}, {}, {}

    local function CreateBox(parent)
        local box = CreateFrame("Button", nil, parent)
        box:SetSize(18, 18)
        Kit.Rule(box, "TOP", "outline")
        Kit.Rule(box, "BOTTOM", "outline")
        for _, side in ipairs({ "LEFT", "RIGHT" }) do
            local edge = box:CreateTexture(nil, "ARTWORK")
            edge:SetColorTexture(Kit.RGB("outline"))
            edge:SetWidth(1)
            edge:SetPoint("TOP" .. side)
            edge:SetPoint("BOTTOM" .. side)
        end
        box.tick = box:CreateTexture(nil, "OVERLAY")
        box.tick:SetColorTexture(Kit.RGB("gold"))
        box.tick:SetPoint("TOPLEFT", 3, -3)
        box.tick:SetPoint("BOTTOMRIGHT", -3, 3)
        return box
    end

    -- Shows that a line opens. The whole line takes the click.
    local function CreateToggle(line)
        local toggle = CreateFrame("Frame", nil, line)
        toggle.fill = Kit.Shape(toggle, "BACKGROUND", "Fill", "window")
        Kit.Shape(toggle, "BORDER", "Line", "outline")
        toggle.label = Kit.Text(toggle, 13, "text", "")
        toggle.label:SetPoint("LEFT", 12, 0)
        toggle.arrow = toggle:CreateTexture(nil, "OVERLAY")
        toggle.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
        toggle.arrow:SetSize(14, 14)
        toggle.arrow:SetPoint("RIGHT", -8, 0)
        function toggle:Set(text, isOpen)
            self.label:SetText(text)
            self.arrow:SetRotation(isOpen and -math.pi / 2 or 0)
            self:SetSize(math.ceil(self.label:GetStringWidth()) + 40, 24)
            self:Show()
        end
        return toggle
    end

    -- A long list starts with one closed group for each part.
    local grouped
    local ShowLines
    local function CreateLine()
        local line = CreateFrame("Button", nil, scroll.child)
        line:SetWidth(ROW_WIDTH)
        Kit.Rule(line, "BOTTOM")
        line.box = CreateBox(line)
        line.title = Kit.Text(line, 15, "text", "", 330)
        line.title:SetWordWrap(false)
        line.where = Kit.Text(line, 13, "muted", "", 330)
        line.where:SetWordWrap(false)
        line.change = Kit.Text(line, 15, "text", "")
        line.status = Kit.Text(line, 13, "muted", "")
        line.toggle = CreateToggle(line)
        local function ToggleAll()
            local pick = not line.allPicked or nil
            for _, row in ipairs(line.rows) do picked[row] = pick end
            ShowLines(true)
            onChange()
        end
        line.selectAll = Kit.Button(line, "", false, ToggleAll, 24)
        line.selectAll:SetPoint("RIGHT", line.toggle, "LEFT", -6, 0)
        -- Only the box of a folded row is a button of its own. A setting's box belongs to its line.
        line.box:SetScript("OnClick", ToggleAll)
        line:SetScript("OnEnter", function(self)
            self.title:SetTextColor(Kit.RGB("goldText"))
            Kit.Tint(self.toggle.fill, "hover")
            if self.section then ShowSectionTooltip(self) else ShowTooltip(self, self.row, self.fold and self.rows) end
        end)
        line:SetScript("OnLeave", function(self)
            self.title:SetTextColor(Kit.RGB(self.section and "goldText" or "text"))
            Kit.Tint(self.toggle.fill, "window")
            GameTooltip:Hide()
        end)
        line:SetScript("OnClick", function(self)
            if self.section then
                closed[self.section] = not closed[self.section]
                ShowLines(true)
                return
            elseif self.fold then
                opened[self.fold] = not opened[self.fold]
                ShowLines(true)
                return
            end
            picked[self.row] = not picked[self.row] or nil
            self.box.tick:SetShown(picked[self.row] == true)
            if grouped or self.isFolded then ShowLines(true) end
            onChange()
        end)
        return line
    end

    local function GetStatus(row)
        if row.setup then return row.status, row.mine and "goldText" or "muted" end
        if row.count then return "May include your changes", "soft" end
        if row.oak then
            if row.mine then return "You changed this", "goldText" end
            return "New from OakUI", "muted"
        end
        return row.live == nil and "Not in your profile" or "Customized by you", "muted"
    end

    function ShowLines(keepPosition)
        local used, y = 0, 0
        local function NextLine(height)
            used = used + 1
            local line = lines[used] or CreateLine()
            lines[used] = line
            line:SetHeight(height)
            line:SetPoint("TOPLEFT", 0, -y)
            line:Show()
            y = y + height
            return line
        end
        local function AddSection(key, rows, part)
            if #rows == 0 then return end
            local about = SECTIONS[key]
            local head = NextLine(about and 60 or 44)
            head.name, head.help, head.isClosed = part or about.title, about and about.help or PART_HELP, closed[key]
            head.section, head.row, head.fold, head.isFolded = key, nil, nil, nil
            local ticked = 0
            for _, row in ipairs(rows) do ticked = ticked + (picked[row] and 1 or 0) end
            head.rows, head.allPicked = rows, ticked == #rows
            head.box:Hide()
            head.selectAll:SetLabel(head.allPicked and "Clear all" or "Select all")
            head.selectAll:Show()
            head.title:ClearAllPoints()
            head.title:SetWidth(490)
            if about then
                head.title:SetPoint("TOPLEFT", 4, -11)
            else
                head.title:SetPoint("LEFT", 4, 0)
            end
            head.title:SetText(head.name .. " (" .. (ticked > 0 and ticked .. " of " or "") .. #rows .. (ticked > 0 and " selected)" or ")"))
            head.title:SetTextColor(Kit.RGB("goldText"))
            head.where:SetWidth(490)
            head.where:SetPoint("TOPLEFT", 4, -33)
            head.where:SetText(about and about.note or "")
            head.change:SetText("")
            head.status:SetText("")
            head.toggle:ClearAllPoints()
            head.toggle:SetPoint("RIGHT", -4, 0)
            head.toggle:Set(closed[key] and "Show" or "Hide", not closed[key])
            if closed[key] then return end
            local function AddRow(row, indent, height)
                local line = NextLine(height or 54)
                line.toggle:Hide()
                line.selectAll:Hide()
                line.section, line.row, line.rows, line.fold, line.isFolded = nil, row, nil, nil, indent > 0
                line.box:Show()
                line.box:SetPoint("LEFT", 2 + indent, 0)
                line.box:EnableMouse(false)
                line.box.tick:SetAlpha(1)
                line.box.tick:SetShown(picked[row] == true)
                line.title:ClearAllPoints()
                line.title:SetWidth(330)
                line.title:SetPoint("TOPLEFT", 34 + indent, -9)
                line.title:SetText(row.title)
                line.title:SetTextColor(Kit.RGB("text"))
                line.where:SetWidth(330)
                line.where:SetPoint("TOPLEFT", 34 + indent, -30)
                line.where:SetText(row.where)
                line.change:SetPoint("TOPRIGHT", -4, -9)
                line.change:SetText(row.change)
                line.status:ClearAllPoints()
                line.status:SetPoint("TOPRIGHT", -4, row.change == "" and -19 or -30)
                local status, color = GetStatus(row)
                line.status:SetText(status)
                line.status:SetTextColor(Kit.RGB(color))
                return line
            end

            -- The same change in several places is one row that opens.
            local folds, order = {}, {}
            for _, row in ipairs(rows) do
                local look = row
                if row.path and row.part.key ~= "layout" then
                    look = table.concat({ key, row.part.key, row.title, row.change, tostring(row.path[#row.path]), tostring(row.oak), tostring(row.mine) }, "\30")
                end
                if not folds[look] then
                    folds[look] = {}
                    order[#order + 1] = look
                end
                table.insert(folds[look], row)
            end
            for _, look in ipairs(order) do
                local same = folds[look]
                if #same == 1 then
                    AddRow(same[1], 0)
                else
                    local line, count = AddRow(same[1], 0, 60), 0
                    for _, row in ipairs(same) do count = count + (picked[row] and 1 or 0) end
                    line.fold, line.rows, line.allPicked = look, same, count == #same
                    line.box:EnableMouse(true)
                    line.box.tick:SetShown(count > 0)
                    line.box.tick:SetAlpha(count == #same and 1 or 0.4)
                    line.where:SetText(same[1].part.label .. ", in " .. #same .. " places" .. (same[1].oak and same[1].mine and ", changed by you" or ""))
                    line.status:SetText("")
                    line.toggle:ClearAllPoints()
                    line.toggle:SetPoint("TOPRIGHT", -4, same[1].change == "" and -18 or -29)
                    line.toggle:Set(opened[look] and "Hide" or "Show all " .. #same, opened[look])
                    if opened[look] then
                        for _, row in ipairs(same) do AddRow(row, 24) end
                    end
                end
            end
        end

        local new, yours, whole, setup = {}, {}, {}, {}
        for _, row in ipairs(list.rows) do
            local section = row.setup and setup or row.count and whole or row.oak and new or yours
            section[#section + 1] = row
        end
        if grouped then
            local clashes, parts, order = {}, {}, {}
            for _, row in ipairs(new) do
                local label = row.part.label
                if row.mine then
                    clashes[#clashes + 1] = row
                else
                    if not parts[label] then
                        parts[label] = {}
                        order[#order + 1] = label
                    end
                    table.insert(parts[label], row)
                end
            end
            AddSection("clashes", clashes)
            for _, label in ipairs(order) do AddSection("part:" .. label, parts[label], label) end
        else
            AddSection("new", new)
        end
        AddSection("setup", setup)
        AddSection("whole", whole)
        AddSection("yours", yours)
        for index = used + 1, #lines do lines[index]:Hide() end
        scroll:SetContentHeight(y, keepPosition)
    end

    function list:SetRows(update)
        self.rows = update and update.rows or {}
        wipe(picked)
        wipe(closed)
        wipe(opened)
        local new, untracked = 0, 0
        if update then
            local _
            new, _, _, untracked = CountRows(update)
        end
        closed.yours = new + untracked > 0
        grouped = new > LONG_LIST
        for _, row in ipairs(self.rows) do
            if row.setup and row.ticked or row.oak and not row.mine then picked[row] = true end
            if grouped and not row.setup then closed["part:" .. row.part.label] = true end
        end
        ShowLines()
    end

    function list:CountPicked()
        local count, lost = 0, 0
        for _, row in ipairs(self.rows) do
            if picked[row] then
                count = count + 1
                if row.mine then lost = lost + 1 end
            end
        end
        return count, lost
    end
    return list
end

local function AddTooltip(button, describe)
    button:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.label:GetText(), Kit.RGB("goldText"))
        for _, text in ipairs({ describe() }) do GameTooltip:AddLine(text, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    button:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- ==========================================
-- UPDATE PAGE
-- ==========================================
Kit.Page("update", function(page)
    Kit.PageTitle(page, "Update")
    local intro = Kit.Text(page, 15, "soft", "", 640)
    intro:SetPoint("TOPLEFT", 44, -82)

    local role, update
    local roleButtons = {}
    for index, entry in ipairs(ROLES) do
        local button = Kit.Card(page, 200, 46, entry.label, "", function() return role == entry.key end, function()
            role = entry.key
            page:Refresh()
        end)
        button:SetPoint("TOPLEFT", 44 + (index - 1) * 212, -132)
        roleButtons[entry.key] = button
    end

    local list
    local notice = Kit.Notice(page, 380)
    notice:SetPoint("BOTTOMLEFT", 44, 22)
    local apply

    local function RefreshFooter()
        local count, lost = list:CountPicked()
        apply:SetLabel(count == 0 and "Nothing selected" or "Update " .. count .. " selected")
        apply:SetUsable(count > 0)
        notice:SetMessage(lost > 0 and "This replaces your own version of " .. Plural(lost, "ticked row") .. "." or nil)
    end

    list = addonTable.CreateOakUpdateList(page, 366, RefreshFooter)

    local function Run(rows)
        local ok, problem = Apply(update, rows)
        if not ok then
            notice:SetMessage(problem)
            return
        end
        page:Refresh()
    end
    apply = Kit.Button(page, "", true, function() Run(list.picked) end)
    apply:SetPoint("BOTTOMRIGHT", -44, 26)
    AddTooltip(apply, function()
        local place = update and update.practice and "the practice copy" or "your " .. (role == "heals" and "Healer" or "Tank/DPS") .. " profile"
        return "Changes only the ticked rows, in " .. place .. "."
    end)

    function page:Refresh()
        local available, message = {}, nil
        for _, entry in ipairs(ROLES) do
            available[entry.key] = HasProfile(addonTable.GetOakSyncedRoleProfileName(entry.key))
        end
        local practice, practiceRole = addonTable.GetOakPracticeProfile()
        if not role or not available[role] then
            local active = type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.activeProfile
            role = available.dps and "dps" or available.heals and "heals" or nil
            if available.heals and active == addonTable.GetOakSyncedRoleProfileName("heals") then role = "heals" end
        end

        update = nil
        if not practice and not role then
            message = "There is no OakUI profile to update yet. Use Install first."
        else
            local found, err = addonTable.GetOakUpdate(practice or addonTable.GetOakSyncedRoleProfileName(role), practice and practiceRole or role)
            if found then update = found else message = tostring(err) end
        end
        if update then
            DescribeRows(update.rows)
            local new, clashes, yours, untracked = CountRows(update)
            if update.matching then
                message = WAIT_TEXT
                waiting[page] = true
            elseif update.settling then
                message = SETTLE_TEXT
            else
                message = DescribeUpdate(new, clashes, yours, untracked)
            end
            if update.practice then message = "Practice copy. Type /oakpractice to delete it. " .. message end
        end
        intro:SetText(message)

        local hasRoles = not practice and available.dps and available.heals or false
        for _, button in pairs(roleButtons) do
            button:SetShown(hasRoles)
            button:Refresh()
        end
        list.scroll:SetPoint("TOPLEFT", 44, hasRoles and -190 or -136)
        list.scroll:SetHeight(hasRoles and 366 or 420)
        list:SetRows(update)
        RefreshFooter()
    end
end)
