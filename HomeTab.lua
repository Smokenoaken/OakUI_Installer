local _, addonTable = ...
local Kit = addonTable.Kit
local WIDTH = Kit.CONTENT_WIDTH

-- ==========================================
-- HOME
-- ==========================================
local function GetSpecName()
    if addonTable.IsForever or type(GetSpecialization) ~= "function" then return nil end
    local index = GetSpecialization()
    local _, name = GetSpecializationInfo(index or 0)
    return name
end

local function DescribeScreen()
    local preset, detected = addonTable.GetOakRecommendedLayoutPreset()
    if not detected or not detected.width then return "Not detected, pick your size in the installer" end
    return detected.width .. "x" .. detected.height .. ", recommended scale " .. preset.scale
end

local function DescribeBossMods()
    local found = {}
    if addonTable.IsOakOptionalProfileReady("dbm") then found[#found + 1] = "DBM" end
    if addonTable.IsOakOptionalProfileReady("bigwigs") then found[#found + 1] = "BigWigs" end
    if #found == 0 then return "None found, which is fine" end
    return table.concat(found, " and ") .. " found, with an OakUI profile to match"
end

Kit.Page("home", function(page)
    local intro = Kit.Text(page, 17, "soft", "", 640)
    intro:SetPoint("TOPLEFT", 44, -112)

    local main = Kit.Button(page, "", true, function() addonTable.ShowPage(page.installed and "tweaks" or "install") end, 44)
    main:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -24)
    local second = Kit.Button(page, "", false, function() addonTable.ShowPage(page.installed and "install" or "alt") end, 44)
    second:SetPoint("LEFT", main, "RIGHT", 12, 0)

    local names = { "EllesmereUI", "Screen", "Chat", "Active profile" }
    if not addonTable.IsForever then names[5] = "Boss mods" end
    Kit.Text(page, 15, "goldText", "This character"):SetPoint("TOPLEFT", main, "BOTTOMLEFT", 0, -44)
    local rows = {}
    for index, name in ipairs(names) do
        rows[index] = Kit.Info(page, WIDTH, name)
        rows[index]:SetPoint("TOPLEFT", main, "BOTTOMLEFT", 0, -66 - (index - 1) * 42)
    end

    local version = "Version " .. (addonTable.Profiles.VERSION or "unknown")
    function page:Refresh()
        local state = addonTable.GetOakCharacterState()
        self.installed = state ~= nil and state.completed == true
        local className = UnitClass("player")
        local spec = GetSpecName()
        local ready = C_AddOns.IsAddOnLoaded("EllesmereUI")
        local active = ready and type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.activeProfile

        if self.installed then
            Kit.PageTitle(self, "OakUI is installed", version)
            intro:SetText("Change how it behaves under Tweaks. When a new OakUI version changes something, you can pick the parts you want under Update.")
            main:SetLabel("Adjust tweaks")
            second:SetLabel("Update or reinstall")
        else
            Kit.PageTitle(self, "Let's set up this character", version)
            intro:SetText("OakUI found a " .. (spec and spec .. " " or "") .. (className or "new character")
                .. ". The installer suggests a setup that fits, and you can change any of it.")
            main:SetLabel("Install OakUI")
            second:SetLabel("Copy from another character")
        end

        rows[1].value:SetText(ready and "Ready" or "Not loaded. OakUI needs it, so install or enable it first.")
        rows[2].value:SetText(DescribeScreen())
        rows[3].value:SetText(Kit.ChatChoiceName(addonTable.GetOakChatMode()))
        rows[4].value:SetText(active or "None yet")
        if rows[5] then rows[5].value:SetText(DescribeBossMods()) end
    end
end)

-- ==========================================
-- SET UP AN ALT
-- ==========================================
Kit.Page("alt", function(page)
    Kit.PageTitle(page, "Set up an alt", "Use the same setup as another character")
    local intro = Kit.Text(page, 15, "soft", "Your profiles are only selected, never imported again or overwritten.", 640)
    intro:SetPoint("TOPLEFT", 44, -92)

    local scroll = Kit.Scroll(page, WIDTH, 456)
    scroll:SetPoint("TOPLEFT", 44, -126)
    local list = scroll.child
    local listWidth = WIDTH - 20
    local empty = Kit.Text(list, 15, "soft", "No finished OakUI setup was found on this account. Use Install on one character first, then come back here.", listWidth)
    empty:SetPoint("TOPLEFT", 0, -8)

    local options, cards, picked, chatMode = {}, {}, nil, nil
    local chatTitle = Kit.Heading(list, 24, "Chat on this character")
    local chatNote = Kit.Text(list, 13, "soft", "Loot window and Loot tab replace this character's current chat windows.", listWidth)
    local chat = Kit.ChatChoice(list, function() return chatMode end, function(mode) chatMode = mode end)

    local notice = Kit.Notice(page, 500)
    notice:SetPoint("BOTTOMLEFT", 44, 22)
    local apply
    apply = Kit.Button(page, "Use this setup", true, function()
        local ok, message = addonTable.ApplyOakAltSetup(picked, { chatMode = chatMode })
        notice:SetMessage(message)
        if ok then addonTable.ShowReloadPrompt(message .. "\n\nReload to finish setting up this character.") end
    end)
    apply:SetPoint("BOTTOMRIGHT", -44, 26)

    local function RefreshCards()
        for index = 1, #options do cards[index]:Refresh() end
    end

    function page:Refresh()
        options = addonTable.GetOakAltSetupOptions()
        -- Finished characters are the clearest choice, so they go first.
        table.sort(options, function(a, b)
            if (a.detected == true) ~= (b.detected == true) then return b.detected == true end
            if a.time ~= b.time then return a.time > b.time end
            return a.label < b.label
        end)
        picked = options[1] and options[1].key
        chatMode = addonTable.GetOakChatMode()
        notice:SetMessage(nil)

        local y = 0
        for index, option in ipairs(options) do
            local card = cards[index]
            if not card then
                card = Kit.Card(list, listWidth, 92, "", "", function() return options[index] and options[index].key == picked end, function()
                    picked = options[index].key
                    RefreshCards()
                end)
                cards[index] = card
            end
            card.title:SetText(option.label)
            card.desc:SetText(option.summary)
            card:SetHeight(33 + card.title:GetStringHeight() + card.desc:GetStringHeight())
            card:SetPoint("TOPLEFT", 0, -y)
            card:Show()
            card:Refresh()
            y = y + card:GetHeight() + 10
        end
        for index = #options + 1, #cards do cards[index]:Hide() end

        local hasOptions = #options > 0
        empty:SetShown(not hasOptions)
        chatTitle:SetShown(hasOptions)
        chatNote:SetShown(hasOptions)
        chat:SetShown(hasOptions)
        apply:SetUsable(hasOptions)
        if hasOptions then
            chatTitle:SetPoint("TOPLEFT", 0, -y - 16)
            chatNote:SetPoint("TOPLEFT", 0, -y - 48)
            chat:SetPoint("TOPLEFT", 0, -y - 76)
            chat:Refresh()
            y = y + 76 + chat:GetHeight()
        end
        scroll:SetContentHeight(y)
    end
end)
