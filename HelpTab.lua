local _, addonTable = ...
local P = addonTable.Profiles
local Kit = addonTable.Kit
local WIDTH = Kit.CONTENT_WIDTH

local COMMANDS = {
    { "/oak", "Opens or closes this window" },
    { "/unlock", "Moves and resizes pieces with EllesmereUI" },
    { "/oakcdm", "Fills your cooldown bars for this character" },
    { "/oaklayout", "Puts the OakUI Edit Mode layout back" },
}

local LINKS = {
    { "Discord", "https://discord.gg/FRGUFaEEVd" },
    { "YouTube", "https://www.youtube.com/oakensoul" },
    { "Twitch", "https://www.twitch.tv/oakensoul" },
    { "Patreon", "https://www.patreon.com/Oakensoul" },
    { "Ko-fi", "https://ko-fi.com/oakensoul" },
}

local function AddButtonRow(page, y, entries, height)
    local previous
    for _, entry in ipairs(entries) do
        local button = Kit.Button(page, entry[1], false, entry[2], height)
        if previous then button:SetPoint("LEFT", previous, "RIGHT", 10, 0) else button:SetPoint("TOPLEFT", 44, y) end
        previous = button
    end
end

-- ==========================================
-- HELP
-- ==========================================
Kit.Page("help", function(page)
    Kit.PageTitle(page, "Help")
    local tour = Kit.Panel(page, WIDTH, 84)
    tour:SetPoint("TOPLEFT", 44, -94)
    Kit.Heading(tour, 22, "New to OakUI?"):SetPoint("TOPLEFT", 20, -18)
    Kit.Text(tour, 15, "soft", "The tour shows you where everything is, in a few short steps."):SetPoint("TOPLEFT", 20, -48)
    Kit.Button(tour, "Start the tour", true, function() addonTable.StartTour() end):SetPoint("RIGHT", -20, 0)

    for index, command in ipairs(COMMANDS) do
        local row = Kit.Info(page, WIDTH, command[1], 150)
        row.title:SetTextColor(Kit.RGB("gold"))
        row.value:SetText(command[2])
        row:SetPoint("TOPLEFT", 44, -196 - (index - 1) * 42)
    end

    AddButtonRow(page, -394, {
        { "What's new", function() addonTable.ShowPage("changelog") end },
        { "Copy profile text", function() addonTable.ShowPage("raw") end },
        { "Supporters", function() addonTable.ShowPage("supporters") end },
    })
    Kit.Text(page, 13, "muted", "Find Oakensoul online. Each button gives you a link to copy."):SetPoint("TOPLEFT", 44, -470)
    local links = {}
    for index, link in ipairs(LINKS) do
        links[index] = { link[1], function() addonTable.ShowCopyBox(link[2], "Press Ctrl+C to copy the " .. link[1] .. " link:") end }
    end
    AddButtonRow(page, -494, links)
end)

-- ==========================================
-- SUPPORTERS
-- ==========================================
local TOP_SUPPORTERS = { Mandos = true }

Kit.Page("supporters", function(page)
    Kit.PageTitle(page, "Supporters")
    Kit.Text(page, 15, "soft", "Thank you to everyone who supports OakUI on Patreon."):SetPoint("TOPLEFT", 44, -82)
    local scroll = Kit.Scroll(page, WIDTH, 440)
    scroll:SetPoint("TOPLEFT", 44, -122)

    local y = 0
    for _, name in ipairs(P.PATREONS or {}) do
        if TOP_SUPPORTERS[name] then
            Kit.Heading(scroll.child, 24, name):SetPoint("TOPLEFT", 0, -y)
            y = y + 40
        end
    end
    local column = 0
    for _, name in ipairs(P.PATREONS or {}) do
        if not TOP_SUPPORTERS[name] then
            local label = Kit.Text(scroll.child, 14, "text", name, 220)
            label:SetWordWrap(false)
            label:SetPoint("TOPLEFT", column * 232, -y)
            column = (column + 1) % 3
            if column == 0 then y = y + 24 end
        end
    end
    scroll:SetContentHeight(y + 24)
    AddButtonRow(page, -592, {
        { "Back to Help", function() addonTable.ShowPage("help") end },
        { "Support on Patreon", function() addonTable.ShowCopyBox(LINKS[4][2], "Press Ctrl+C to copy the Patreon link:") end },
    })
end, "help")
