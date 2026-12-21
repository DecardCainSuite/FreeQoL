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

-- 0.4.0: quest list. questListMode "deny" = never these quest IDs, "allow" = only these; "off" = no list.
-- Pure: may the automation act on questID? (nil = unknown: allowed unless the list is "allow")
function ns.QuestAllowed(p, questID)
    local mode = p.questListMode
    if mode == "deny" then return not (questID and ns.ParseIDSet(p.questIDs)[questID]) end
    if mode == "allow" then return questID ~= nil and ns.ParseIDSet(p.questIDs)[questID] == true end
    return true
end
local function CurrentQuest() return GetQuestID and GetQuestID() or nil end

local function OnDetail()
    if Skip() or not ns.QuestAllowed(ns.P(), CurrentQuest()) then return end
    if QuestGetAutoAccept and QuestGetAutoAccept() then return end   -- the game already accepted it
    AcceptQuest()
end
local function OnProgress()
    if Skip() or not ns.QuestAllowed(ns.P(), CurrentQuest()) then return end
    if IsQuestCompletable() then CompleteQuest() end
end
local function OnComplete()
    if Skip() or not ns.QuestAllowed(ns.P(), CurrentQuest()) then return end
    local n = GetNumQuestChoices()
    if n <= 1 then GetQuestReward(n == 1 and 1 or nil) end    -- several choices: the player picks
end
local function OnGossip()
    if Skip() or not C_GossipInfo then return end
    local p = ns.P()
    for _, q in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
        if q.isComplete and ns.QuestAllowed(p, q.questID) then C_GossipInfo.SelectActiveQuest(q.questID) return end
    end
    for _, q in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
        if ns.QuestAllowed(p, q.questID) then C_GossipInfo.SelectAvailableQuest(q.questID) return end
    end
end
local function OnGreeting()
    -- the greeting window gives no quest IDs: with a list in use, it is left to the player
    if Skip() or ns.P().questListMode ~= "off" then return end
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

-- ------------------------------------------------------------ sharing (0.4.0, off by default)
-- Read in Polestar (Compat.ShareQuest) and ForeverDungeonJournal (ShareQuestByID): the quest is selected, then
-- QuestLogPushQuest sends it to the group. Checked first with C_QuestLog.IsPushableQuest; never in combat (Questie:
-- QuestLogPushQuest is blocked in combat). Each quest is shared once per session.
local shared = {}
local function OnAccepted(_, a, b)
    local q = type(b) == "number" and b or a
    if type(q) ~= "number" or shared[q] or not ns.P().shareQuests then return end
    if not (IsInGroup() and (GetNumGroupMembers() or 0) > 1) then return end
    C_Timer.After(1, function()
        if InCombatLockdown() or not IsInGroup() or shared[q] then return end
        local C = C_QuestLog
        if not (C and C.IsPushableQuest) then return end
        local ok, pushable = pcall(C.IsPushableQuest, q)
        if not (ok and pushable) then return end
        shared[q] = true
        if C.SetSelectedQuest then pcall(C.SetSelectedQuest, q) end
        if QuestLogPushQuest then pcall(QuestLogPushQuest) end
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
    ns.On("QUEST_ACCEPTED", OnAccepted)
end)
