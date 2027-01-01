local _, addonTable = ...
local Kit = addonTable.Kit
local WIDTH = Kit.CONTENT_WIDTH
local ROW_WIDTH = WIDTH - 20

-- ==========================================
-- TWEAKS
-- ==========================================
-- The chat setup is picked first and applied with its own button, because it
-- replaces this character's chat windows.
local function CreateChatSection(parent, onApplied)
    local section = CreateFrame("Frame", nil, parent)
    section:SetSize(ROW_WIDTH, 400)
    Kit.Rule(section, "BOTTOM")
    local title = Kit.Text(section, 15, "text", "Chat windows")
    title:SetPoint("TOPLEFT", 4, -10)
    Kit.Tag(section, "oak"):SetPoint("LEFT", title, "RIGHT", 10, 0)

    local mode
    local notice = Kit.Notice(section, 480)
    notice:SetPoint("BOTTOMLEFT", 0, 16)
    local apply
    local function RefreshApply(problem)
        local changed = mode ~= addonTable.GetOakChatMode()
        apply:SetUsable(changed or mode ~= "default")
        apply:SetLabel(changed and "Apply" or "Apply again")
        notice:SetMessage(problem or changed and "Applying this replaces the chat windows this character has now." or nil)
    end
    local chat = Kit.ChatChoice(section, function() return mode end, function(picked)
        mode = picked
        RefreshApply()
    end)
    chat:SetPoint("TOPLEFT", 0, -42)
    apply = Kit.Button(section, "Apply", true, function()
        local ok, problem = addonTable.ApplyOakChatChoice(mode)
        RefreshApply(not ok and problem or nil)
        if ok then onApplied() end
    end)
    apply:SetPoint("BOTTOMRIGHT", 0, 18)

    function section:Refresh()
        mode = addonTable.GetOakChatMode()
        chat:Refresh()
        RefreshApply()
    end
    section:Refresh()
    return section
end

local function CreateCornerSection(parent)
    local section = CreateFrame("Frame", nil, parent)
    section:SetSize(ROW_WIDTH, 68)
    Kit.Rule(section, "BOTTOM")
    local label = Kit.Text(section, 13, "soft", "Preview of the radius above")
    label:SetPoint("LEFT", 4, 0)
    local preview = addonTable.CreateOakCornerPreview(section, 264, 40)
    preview:SetPoint("RIGHT", -4, 0)
    function section:Refresh() preview:Refresh() end
    section:Refresh()
    return section
end

local HEAL_HELP = {
    "Swap talents the way you normally do. OakUI changes the profile for you.",
    "If you are in combat, it waits until you leave it.",
    "Every character has its own answer. Warriors, rogues, mages, warlocks and hunters start on I don't heal.",
    "If you switch to a profile of your own in EllesmereUI, OakUI leaves it alone.",
}

local function CreateHealSection(parent)
    local section = CreateFrame("Frame", nil, parent)
    section:SetSize(ROW_WIDTH, 222)
    Kit.Rule(section, "BOTTOM")
    local choice
    local result = Kit.Text(section, 15, "goldText", "", ROW_WIDTH - 8)
    result:SetPoint("TOPLEFT", 4, -92)
    choice = Kit.HealChoice(section, ROW_WIDTH, addonTable.GetOakHealSet, function(key)
        addonTable.SetOakHealSet(key)
        section:Refresh()
    end)
    choice:SetPoint("TOPLEFT", 0, -12)
    Kit.Text(section, 13, "soft", table.concat(HEAL_HELP, "\n"), ROW_WIDTH - 8):SetPoint("TOPLEFT", 4, -120)
    function section:Refresh()
        choice:Refresh()
        result:SetText(addonTable.GetOakFollowTalents() and Kit.DescribeHealSet(addonTable.GetOakHealSet())
            or "Off. You switch profiles yourself in EllesmereUI.")
    end
    return section
end

Kit.Page("tweaks", function(page)
    Kit.PageTitle(page, "Tweaks", "Change how OakUI behaves")
    local search = Kit.Input(page, 230, "Search, like bars or chat")
    search:SetPoint("TOPRIGHT", -44, -88)

    local legend = {
        { "oak", "Only OakUI can do this" },
        { "eui", "Changes EllesmereUI's own setting" },
        { "both", "Both have a version" },
    }
    local previous
    for index, entry in ipairs(legend) do
        local tag = Kit.Tag(page, entry[1])
        if previous then tag:SetPoint("LEFT", previous, "RIGHT", 16, 0) else tag:SetPoint("TOPLEFT", 44, -138) end
        local text = Kit.Text(page, 13, "muted", entry[2])
        text:SetPoint("LEFT", tag, "RIGHT", 7, 0)
        previous = text
    end

    local tabNames = { "Visibility", "Chat", "Borders" }
    if not addonTable.IsForever then tabNames[4] = "Dungeons" end
    if addonTable.CanSyncOakRoles() then tabNames[#tabNames + 1] = "Profiles" end
    local tab, tabs = tabNames[1], {}
    local scroll = Kit.Scroll(page, WIDTH, 484)
    scroll:SetPoint("TOPLEFT", 44, -172)
    local nothing = Kit.Text(page, 15, "soft", "Nothing matches. Try a shorter word, like chat or border.")
    nothing:SetPoint("TOPLEFT", 48, -188)

    local reloadBar = CreateFrame("Frame", nil, page)
    reloadBar:SetSize(WIDTH, 54)
    reloadBar:SetPoint("BOTTOMLEFT", 44, 14)
    Kit.Shape(reloadBar, "BACKGROUND", "Flat", "warn")
    Kit.Text(reloadBar, 14, "warnText", "Some changes need a reload. Make them all first, then reload once."):SetPoint("LEFT", 16, 0)
    Kit.Button(reloadBar, "Reload UI", true, function() addonTable.ShowReloadPrompt("Reload to finish applying your tweaks.") end, 38)
        :SetPoint("RIGHT", -8, 0)
    reloadBar:Hide()

    local rows, visible = {}, {}
    local function NeedsReload()
        reloadBar:Show()
        scroll:SetHeight(430)
        scroll:SetContentHeight(scroll.child:GetHeight(), true)
    end

    local function CreateRow(tweak)
        if tweak.kind == "chat" then return CreateChatSection(scroll.child, NeedsReload) end
        if tweak.kind == "healset" then return CreateHealSection(scroll.child) end
        if tweak.kind == "corners" then return CreateCornerSection(scroll.child) end
        local function Set(value)
            tweak.set(value)
            if tweak.reload then NeedsReload() end
            page:RefreshValues()
        end
        if tweak.step then
            return Kit.Slider(scroll.child, ROW_WIDTH, tweak.title, tweak.desc, tweak.low, tweak.high, tweak.step,
                tweak.format, tweak.get, Set, tweak.tag)
        end
        return Kit.Toggle(scroll.child, ROW_WIDTH, tweak.title, tweak.desc, tweak.get, Set, tweak.tag)
    end

    function page:RefreshValues()
        -- The chat section holds a pick that is not applied yet, so it is left.
        for _, tweak in ipairs(visible) do
            if tweak.kind ~= "chat" then rows[tweak]:Refresh() end
        end
    end

    local function ShowRows()
        local query = search:GetText():lower():gsub("^%s+", ""):gsub("%s+$", "")
        for _, row in pairs(rows) do row:Hide() end
        visible = {}
        local y = 0
        for _, tweak in ipairs(addonTable.GetOakTweaks()) do
            local matches = query == "" and tweak.tab == tab
                or query ~= "" and (tweak.tab .. " " .. tweak.title .. " " .. tweak.desc):lower():find(query, 1, true) ~= nil
            if matches then
                local row = rows[tweak] or CreateRow(tweak)
                rows[tweak] = row
                row:SetPoint("TOPLEFT", 0, -y)
                row:Show()
                row:Refresh()
                visible[#visible + 1] = tweak
                y = y + row:GetHeight()
            end
        end
        scroll:SetContentHeight(y)
        nothing:SetShown(#visible == 0)
        for name, button in pairs(tabs) do
            local picked = query == "" and name == tab
            Kit.Tint(button.label, picked and "goldText" or "soft")
            button.line:SetShown(picked)
        end
    end

    local x = 44
    for _, name in ipairs(tabNames) do
        local button = CreateFrame("Button", nil, page)
        button.label = Kit.Text(button, 15, "soft", name)
        button.label:SetPoint("CENTER")
        button:SetSize(math.ceil(button.label:GetStringWidth()) + 24, 40)
        button:SetPoint("TOPLEFT", x, -84)
        x = x + button:GetWidth() + 2
        button.line = Kit.Shape(button, "ARTWORK", "Flat", "gold")
        button.line:ClearAllPoints()
        button.line:SetHeight(2)
        button.line:SetPoint("BOTTOMLEFT")
        button.line:SetPoint("BOTTOMRIGHT")
        button:SetScript("OnClick", function()
            tab = name
            if search:GetText() ~= "" then search:SetText("") end
            ShowRows()
        end)
        tabs[name] = button
    end

    function search:OnChange() ShowRows() end
    if not addonTable.IsForever then
        -- The nameplate example is only for placing the text.
        page:SetScript("OnHide", function()
            if addonTable.GetOakEllesmereMythicForcesPreview() then addonTable.SetOakEllesmereMythicForcesPreview(false) end
        end)
    end
    page.Refresh = ShowRows
end)
