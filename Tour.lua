local _, addonTable = ...
local Kit = addonTable.Kit

-- ==========================================
-- FIRST-RUN TOUR
-- ==========================================
-- Points at the real pieces on screen. Clicks outside the card go through to
-- the game, and the tour steps aside during combat.
local CARD_WIDTH = 400
local PADDING = 8

local overlay, card, shades, ring
local steps, index, onDone

local function IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

-- A frame's box in the overlay's own units, or nil when it has none.
local function GetBox(frame)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then return nil end
    local left, bottom, width, height = frame:GetRect()
    if IsSecret(left) or IsSecret(width) or not left or not width or width < 10 or height < 4 then return nil end
    local scale = frame:GetEffectiveScale() / overlay:GetEffectiveScale()
    return { left = left * scale, bottom = bottom * scale, right = (left + width) * scale, top = (bottom + height) * scale }
end

local function Join(first, second)
    if not first or not second then return first or second end
    return {
        left = math.min(first.left, second.left), bottom = math.min(first.bottom, second.bottom),
        right = math.max(first.right, second.right), top = math.max(first.top, second.top),
    }
end

local function GetLootFrame()
    for windowIndex = 1, NUM_CHAT_WINDOWS or 10 do
        local name = GetChatWindowInfo(windowIndex)
        if name == (LOOT or "Loot") or name == "Loot" then return _G["ChatFrame" .. windowIndex] end
    end
end

local CHAT_TEXT = {
    window = { "Chat and loot are apart", "Loot has its own window above your chat. Everything you type goes in the main window below it." },
    tab = { "Chat has three tabs", "General, Loot and Trade share one window. Click a tab to switch." },
    default = { "Chat is as you left it", "OakUI did not change your chat windows. You can pick another setup under Tweaks, Chat." },
}

local function BuildSteps()
    local hidden = addonTable.GetOakInstallerVisibility()
    local list = {}
    if hidden.actionBars then
        list[#list + 1] = {
            title = "Your action bars are here",
            text = "They stay hidden until your mouse is over this spot. To keep them visible, turn off Hide action bars under Tweaks.",
            box = function() return GetBox(_G.EABBar_MainBar) end,
        }
    end
    if hidden.unitFrames then
        list[#list + 1] = {
            title = "Your health comes and goes",
            text = "Your own frame appears when you have a target, lose health or join a group. The rest of the time it stays out of the way.",
            box = function() return GetBox(_G.EllesmereUIUnitFrames_Player) end,
        }
    end
    local mode = addonTable.GetOakChatMode()
    list[#list + 1] = {
        title = CHAT_TEXT[mode][1],
        text = CHAT_TEXT[mode][2] .. (hidden.chatLineFade and " Old lines fade away. Scroll up to read them again." or ""),
        box = function() return Join(GetBox(ChatFrame1), mode == "window" and GetBox(GetLootFrame())) end,
    }
    if C_AddOns.IsAddOnLoaded("EllesmereUICooldownManager") then
        list[#list + 1] = {
            title = "Fill your cooldown bars",
            text = "This adds the abilities for your current spec. You can do it any time by typing /oakcdm.",
            box = function() return GetBox(_G.ECME_CDMBar_cooldowns) end,
            action = "Fill them now",
            onAction = function()
                if not addonTable.RepopulateActiveEllesmereCDMFromBlizzard() then return end
                -- Asked here, so the prompt after the tour is not needed.
                local state = addonTable.GetOakCharacterState()
                if state then
                    state.pendingEllesmereCDMRepopulate = nil
                    state.pendingEllesmereCDMRepopulateTime = nil
                end
            end,
        }
    end
    if addonTable.IsForever and addonTable.GetOakFollowTalents() and addonTable.CanSyncOakRoles() then
        list[#list + 1] = {
            title = "Your profile follows your talents",
            text = Kit.DescribeHealSet(addonTable.GetOakHealSet())
                .. " Swap talents as usual and OakUI does the rest, once you are out of combat. Each character has its own answer under Tweaks, Profiles.",
            box = function() return nil end,
        }
    end
    list[#list + 1] = {
        title = "Make it yours",
        text = "Type /unlock to move or resize anything. Type /oak to open OakUI for tweaks, updates and setting up an alt.",
        box = function() return nil end,
    }
    return list
end

local function PlaceShade(shade, left, bottom, right, top)
    shade:ClearAllPoints()
    shade:SetShown(right > left and top > bottom)
    shade:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", left, bottom)
    shade:SetSize(math.max(1, right - left), math.max(1, top - bottom))
end

local function PlaceCard(box, width, height)
    card:ClearAllPoints()
    if not box then
        card:SetPoint("CENTER", overlay, "CENTER", 0, 40)
        return
    end
    local cardHeight = card:GetHeight()
    local x = math.max(20, math.min(width - CARD_WIDTH - 20, (box.left + box.right - CARD_WIDTH) / 2))
    local y
    if box.top + 20 + cardHeight < height then
        y = box.top + 20
    elseif box.bottom - 20 - cardHeight > 0 then
        y = box.bottom - 20 - cardHeight
    else
        y = (height - cardHeight) / 2
        x = box.right + CARD_WIDTH + 40 < width and box.right + 20 or math.max(20, box.left - CARD_WIDTH - 20)
    end
    card:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", x, y)
end

local function ShowStep()
    local step = steps[index]
    card.count:SetText(index .. " of " .. #steps)
    card.title:SetText(step.title)
    card.text:SetText(step.text)
    card.action:SetShown(step.action ~= nil)
    if step.action then card.action:SetLabel(step.action) end
    card.back:SetShown(index > 1)
    card.next:SetLabel(index == #steps and "Finish" or "Next")
    card:SetHeight(150 + card.title:GetStringHeight() + card.text:GetStringHeight() + (step.action and 56 or 0))

    local width, height = overlay:GetSize()
    local box = step.box()
    if box then
        box.left, box.bottom = math.max(0, box.left - PADDING), math.max(0, box.bottom - PADDING)
        box.right, box.top = math.min(width, box.right + PADDING), math.min(height, box.top + PADDING)
        PlaceShade(shades[1], 0, box.top, width, height)
        PlaceShade(shades[2], 0, 0, width, box.bottom)
        PlaceShade(shades[3], 0, box.bottom, box.left, box.top)
        PlaceShade(shades[4], box.right, box.bottom, width, box.top)
        ring:ClearAllPoints()
        ring:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", box.left, box.bottom)
        ring:SetSize(box.right - box.left, box.top - box.bottom)
    else
        PlaceShade(shades[1], 0, 0, width, height)
        for shadeIndex = 2, 4 do shades[shadeIndex]:Hide() end
    end
    ring:SetShown(box ~= nil)
    PlaceCard(box, width, height)
end

local function EndTour()
    steps = nil
    overlay:Hide()
    OakUI_DB.tourSeen = true
    local state = addonTable.GetOakCharacterState()
    if state then state.pendingTour = nil end
    local done = onDone
    onDone = nil
    if done then done() end
end

local function CreateOverlay()
    overlay = CreateFrame("Frame", nil, UIParent)
    overlay:SetAllPoints(UIParent)
    overlay:SetFrameStrata("FULLSCREEN")
    overlay:EnableMouse(false)
    overlay:Hide()
    shades = {}
    for shadeIndex = 1, 4 do
        shades[shadeIndex] = overlay:CreateTexture(nil, "BACKGROUND")
        shades[shadeIndex]:SetColorTexture(0.03, 0.04, 0.03, 0.72)
    end
    ring = CreateFrame("Frame", nil, overlay)
    Kit.Shape(ring, "OVERLAY", "Line2", "gold")

    card = Kit.Panel(overlay, CARD_WIDTH, 200, "window", "outline")
    card:EnableMouse(true)
    Kit.Header(card, 40, 50, 400)
    card.content = CreateFrame("Frame", nil, card)
    card.content:SetAllPoints()
    card.content:SetFrameLevel(card:GetFrameLevel() + 4)
    card.count = Kit.Text(card.content, 13, "soft", "")
    card.count:SetPoint("TOPLEFT", 24, -14)
    card.title = Kit.Heading(card.content, 26, "", CARD_WIDTH - 48)
    card.title:SetPoint("TOPLEFT", 24, -56)
    card.text = Kit.Text(card.content, 15, "soft", "", CARD_WIDTH - 48)
    card.text:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -10)
    card.action = Kit.Button(card.content, "", false, function() steps[index].onAction() end)
    card.action:SetPoint("TOPLEFT", card.text, "BOTTOMLEFT", 0, -12)
    Kit.Button(card.content, "Skip tour", false, EndTour):SetPoint("BOTTOMLEFT", 24, 18)
    card.next = Kit.Button(card.content, "Next", true, function()
        if index == #steps then
            EndTour()
        else
            index = index + 1
            ShowStep()
        end
    end)
    card.next:SetPoint("BOTTOMRIGHT", -24, 18)
    card.back = Kit.Button(card.content, "Back", false, function()
        index = index - 1
        ShowStep()
    end)
    card.back:SetPoint("RIGHT", card.next, "LEFT", -10, 0)

    overlay:RegisterEvent("PLAYER_REGEN_DISABLED")
    overlay:RegisterEvent("PLAYER_REGEN_ENABLED")
    overlay:SetScript("OnEvent", function(self, event)
        if not steps then return end
        if event == "PLAYER_REGEN_DISABLED" then
            self:Hide()
        else
            self:Show()
            ShowStep()
        end
    end)
end

-- finished runs when the tour ends, however it ends.
function addonTable.StartTour(finished)
    if not overlay then CreateOverlay() end
    addonTable.CloseInstaller()
    onDone = finished
    steps, index = BuildSteps(), 1
    if InCombatLockdown() then return end
    overlay:Show()
    ShowStep()
end
