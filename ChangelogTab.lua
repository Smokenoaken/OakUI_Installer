local _, addonTable = ...
local P = addonTable.Profiles
local Kit = addonTable.Kit
local WIDTH = Kit.CONTENT_WIDTH

Kit.Page("changelog", function(page)
    Kit.PageTitle(page, "What's new", "Changes in each version")
    local scroll = Kit.Scroll(page, WIDTH, 506)
    scroll:SetPoint("TOPLEFT", 44, -100)
    local list = scroll.child

    local y = 0
    for _, entry in ipairs(P.CHANGELOG or {}) do
        local title = Kit.Text(list, 17, "goldText", entry.version or "")
        title:SetPoint("TOPLEFT", 0, -y)
        local date = Kit.Text(list, 13, "muted", entry.date or "")
        date:SetPoint("LEFT", title, "RIGHT", 12, 0)
        y = y + 28
        for _, note in ipairs(entry.notes or {}) do
            local bullet = Kit.Text(list, 14, "gold", "\226\128\162")
            bullet:SetPoint("TOPLEFT", 4, -y)
            local text = Kit.Text(list, 14, "text", note, WIDTH - 48)
            text:SetPoint("TOPLEFT", 20, -y)
            y = y + text:GetStringHeight() + 7
        end
        y = y + 18
    end
    scroll:SetContentHeight(y)
    Kit.Button(page, "Back to Help", false, function() addonTable.ShowPage("help") end):SetPoint("BOTTOMLEFT", 44, 24)
end, "help")
