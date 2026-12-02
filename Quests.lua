-- Free QoL - quests and resurrection.
--   * Best reward: the quest reward choice that sells for the most (price x count) gets a gold coin badge, in the quest
--     window and the quest log. Read in EllesmereUI's QuestRewards (no code copied): post-hooks on QuestInfo_Display
--     and QuestInfo_ShowRewards, the choice buttons of QuestInfoFrame.rewardsFrame, and a wait on
--     GET_ITEM_INFO_RECEIVED when an item is not known yet.
--   * Quest automation (off by default): accept quests, hand in completed ones, pick them in gossip / greeting windows.
--     Hold Shift (Leatrix Plus' "override key" idea) to do it yourself. A reward with several choices is never picked.
--   * Accept resurrection (off by default): accepts a resurrection out of combat after 1 second; not from a player in a
--     battleground (the game's own spirit healer flow is left alone).

local ADDON, ns = ...

-- ------------------------------------------------------------ best reward (pure part)
-- list of { value = sellPrice * count or nil (unknown) } -> index of the best, any unknown
function ns.BestReward(list)
    local best, bestValue, missing = nil, 0, false
    for i, r in ipairs(list) do
        if r.value == nil then missing = true
        elseif r.value > bestValue then best, bestValue = i, r.value end
    end
    return best, missing
end

local badges = setmetatable({}, { __mode = "k" })
local active
local waiter

local function Badge(button)
    local b = badges[button]
    if not b then
        b = CreateFrame("Frame", nil, button)
        b:SetSize(20, 20)
        b:SetPoint("TOPRIGHT", button, "TOPRIGHT", 2, 4)
        b:SetFrameLevel(button:GetFrameLevel() + 5)
        b.t = b:CreateTexture(nil, "OVERLAY")
        b.t:SetAllPoints()
        b.t:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
        badges[button] = b
    end
    return b
end

local function ChoiceItem(button)
    local i = button:GetID()
    if QuestInfoFrame.questLog then
        local _, _, count, _, _, itemID = GetQuestLogChoiceInfo(i)
        return GetQuestLogItemLink("choice", i) or itemID, count or 1
    end
    local _, _, count, _, _, itemID = GetQuestItemInfo("choice", i)
    return GetQuestItemLink("choice", i) or itemID, count or 1
end

local function UpdateBest()
    if active then active:Hide(); active = nil end
    if not ns.P().bestReward then return end
    local rewards = QuestInfoFrame and QuestInfoFrame.rewardsFrame
    if not (rewards and rewards:IsShown() and rewards.RewardButtons) then return end
    local buttons, list = {}, {}
    for _, button in ipairs(rewards.RewardButtons) do
        if button:IsShown() and button.type == "choice" and button.objectType == "item" then
            local item, count = ChoiceItem(button)
            local price = item and select(11, C_Item.GetItemInfo(item))
            buttons[#buttons + 1] = button
            list[#list + 1] = { value = price and price * count or nil }
        end
    end
    if #buttons < 2 then return end
    local best, missing = ns.BestReward(list)
    if missing then waiter:RegisterEvent("GET_ITEM_INFO_RECEIVED") end
    if best then active = Badge(buttons[best]); active:Show() end
end

-- ------------------------------------------------------------ automation
local function Skip() return IsShiftKeyDown() or not ns.P().autoQuests end

local function OnDetail()
    if Skip() then return end
    if QuestGetAutoAccept and QuestGetAutoAccept() then return end   -- the game already accepted it
    AcceptQuest()
end
local function OnProgress()
    if Skip() then return end
    if IsQuestCompletable() then CompleteQuest() end
end
local function OnComplete()
    if Skip() then return end
    local n = GetNumQuestChoices()
    if n <= 1 then GetQuestReward(n == 1 and 1 or nil) end    -- several choices: the player picks
end
local function OnGossip()
    if Skip() or not C_GossipInfo then return end
    for _, q in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
        if q.isComplete then C_GossipInfo.SelectActiveQuest(q.questID) return end
    end
    local avail = C_GossipInfo.GetAvailableQuests() or {}
    if avail[1] then C_GossipInfo.SelectAvailableQuest(avail[1].questID) end
end
local function OnGreeting()
    if Skip() then return end
    for i = 1, (GetNumActiveQuests() or 0) do
        local _, complete = GetActiveTitle(i)
        if complete then SelectActiveQuest(i) return end
    end
    if (GetNumAvailableQuests() or 0) > 0 then SelectAvailableQuest(1) end
end

-- ------------------------------------------------------------ resurrection
local function OnResurrect(_, who)
    if not ns.P().autoResurrect or InCombatLockdown() then return end
    local _, kind = IsInInstance()
    if kind == "pvp" then return end
    C_Timer.After(1, function()
        if UnitIsDeadOrGhost("player") and not InCombatLockdown() and AcceptResurrect then
            AcceptResurrect()
            if StaticPopup_Hide then StaticPopup_Hide("RESURRECT") StaticPopup_Hide("RESURRECT_NO_SICKNESS") StaticPopup_Hide("RESURRECT_NO_TIMER") end
            local name = ns.Str(who)
            ns.Print("resurrection accepted" .. (name and (" (" .. name .. ")") or "") .. ".")
        end
    end)
end

ns.Module("quests", function()
    waiter = CreateFrame("Frame")
    waiter:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); ns.Safe("best reward", UpdateBest) end)
    if QuestInfo_Display then hooksecurefunc("QuestInfo_Display", function() ns.Safe("best reward", UpdateBest) end) end
    if QuestInfo_ShowRewards then hooksecurefunc("QuestInfo_ShowRewards", function() ns.Safe("best reward", UpdateBest) end) end
    ns.On("QUEST_DETAIL", OnDetail)
    ns.On("QUEST_PROGRESS", OnProgress)
    ns.On("QUEST_COMPLETE", OnComplete)
    ns.On("GOSSIP_SHOW", OnGossip)
    ns.On("QUEST_GREETING", OnGreeting)
    ns.On("RESURRECT_REQUEST", OnResurrect)
end)
