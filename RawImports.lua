local _, addonTable = ...
local P = addonTable.Profiles
local Kit = addonTable.Kit
local WIDTH = Kit.CONTENT_WIDTH

-- Profile texts to paste by hand, for when the installer cannot be used.
local function GetTexts()
    local texts = {
        { "Edit Mode layout", "Paste it in Edit Mode: open the layout list, then Import.", addonTable.Injectors.GetEditMode() },
    }
    -- Forever profiles hold spell lists for each character, so they only go
    -- through the installer.
    if addonTable.IsForever then return texts end
    texts[2] = { "EllesmereUI, Tank and DPS", "Paste it in EllesmereUI's profile import.", P.ELLESMERE_PROFILE }
    texts[3] = { "EllesmereUI, Healer", "Paste it in EllesmereUI's profile import.", P.ELLESMERE_PROFILE_HEALS }
    texts[4] = { "DBM", "Paste it in DBM's profile settings.", P.DBM_PROFILE }
    texts[5] = { "BigWigs", "Paste it in BigWigs' profile settings.", P.BIGWIGS_PROFILE }
    return texts
end

Kit.Page("raw", function(page)
    Kit.PageTitle(page, "Copy profile text")
    Kit.Text(page, 15, "soft", "Only needed when the installer can't import something for you.", 640):SetPoint("TOPLEFT", 44, -82)
    for index, entry in ipairs(GetTexts()) do
        local row = CreateFrame("Frame", nil, page)
        row:SetSize(WIDTH, 66)
        row:SetPoint("TOPLEFT", 44, -118 - (index - 1) * 66)
        Kit.Rule(row, "BOTTOM")
        Kit.Text(row, 15, "text", entry[1]):SetPoint("TOPLEFT", 0, -12)
        Kit.Text(row, 13, "soft", entry[2]):SetPoint("TOPLEFT", 0, -36)
        Kit.Button(row, "Copy", false, function()
            addonTable.ShowCopyBox(entry[3], entry[1] .. ". Press Ctrl+C to copy:")
        end, 38):SetPoint("RIGHT")
    end
    Kit.Button(page, "Back to Help", false, function() addonTable.ShowPage("help") end):SetPoint("BOTTOMLEFT", 44, 24)
end, "help")
