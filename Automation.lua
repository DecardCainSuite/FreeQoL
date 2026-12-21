-- Free QoL - automation (0.4.0). Every option is off by default. Hold Shift to do any of these yourself.
--   * Release in a battleground: RepopMe() a moment after death, when no self-resurrection or offer is waiting.
--   * DELETE typed: the "delete this rare item" box is filled with DELETE. The button is still yours to press.
--   * Skip cinematics: cancel a cinematic or movie as it starts (CinematicFrame_CancelCinematic, MovieFrame_StopMovie).
--   * Open containers: items listed by ID, and optionally any container that is not a bag, one at a time, out of
--     combat, with a pause between two.
-- Read before writing (no code copied): Polestar's QoL/Toggles.lua (release in battlegrounds: C_PvP.IsBattleground,
-- RepopMe, hardcore off, no self-resurrection), Leatrix Plus' delete-box handling (StaticPopup_FindVisible on the
-- DELETE_GOOD_ITEM dialogs), FojjiCore's RaidPacks (CINEMATIC_START and PLAY_MOVIE), FreeBags and ZygorGuides
-- (C_Container.UseContainerItem on a bag slot).
-- Not verified on Forever, so not done: a tutorial-cinematic test (no reliable flag); a combat check on RepopMe
-- (Polestar calls it on PLAYER_DEAD, in combat too, and no source says it is protected).

local ADDON, ns = ...

local CONTAINER_CLASS = (Enum and Enum.ItemClass and Enum.ItemClass.Container) or 1
local BAG_SUBCLASS = 0   -- the bag subclass of the container class: using a bag equips it, so never opened

-- ------------------------------------------------------------ pure helpers
-- may we release now? inBG, hardcore, selfRes (we have a self-resurrection), offered (someone offers a resurrection)
function ns.ShouldReleaseInBG(p, inBG, hardcore, selfRes, offered, shift)
    if not p.releaseInBG or shift then return false end
    if not inBG or hardcore or selfRes or offered then return false end
    return true
end

-- is this container item one we open?
function ns.ContainerWanted(p, itemID, classID, subclassID)
    if itemID and ns.ParseIDSet(p.openItemIDs)[itemID] then return true end
    return (p.openAllContainers and classID == CONTAINER_CLASS and subclassID ~= BAG_SUBCLASS) and true or false
end

-- ------------------------------------------------------------ release in battlegrounds
local function OnDeath()
    local p = ns.P()
    local inBG = C_PvP and C_PvP.IsBattleground and C_PvP.IsBattleground() and true or false
    local hardcore = C_GameRules and C_GameRules.IsHardcoreActive and C_GameRules.IsHardcoreActive() and true or false
    local own = C_DeathInfo and C_DeathInfo.GetSelfResurrectOptions and C_DeathInfo.GetSelfResurrectOptions()
    local selfRes = own and #own > 0 or false
    local offered = (ResurrectGetOfferer and ResurrectGetOfferer() ~= nil) or false
    if not ns.ShouldReleaseInBG(p, inBG, hardcore, selfRes, offered, IsShiftKeyDown() and true or false) then return end
    C_Timer.After(0.5, function()
        local offer = ResurrectGetOfferer and ResurrectGetOfferer()
        if RepopMe and UnitIsDeadOrGhost("player") and not offer then RepopMe() end
    end)
end

-- ------------------------------------------------------------ DELETE typed
local DELETE_DIALOGS = { DELETE_GOOD_ITEM = true, DELETE_GOOD_QUEST_ITEM = true }
local function OnPopup(which)
    if not (DELETE_DIALOGS[which] and ns.P().fillDelete) then return end
    C_Timer.After(0, function()
        if not StaticPopup_FindVisible then return end
        local dialog = StaticPopup_FindVisible(which)
        if dialog and dialog.editBox then dialog.editBox:SetText("DELETE") end
    end)
end

-- ------------------------------------------------------------ cinematics
local function SkipCinematic()
    if not ns.P().skipCinematics then return end
    if CinematicFrame_CancelCinematic then CinematicFrame_CancelCinematic() end
end
local function StopMovie()
    if not ns.P().skipCinematics or not MovieFrame then return end
    if MovieFrame_StopMovie then MovieFrame_StopMovie(MovieFrame) elseif MovieFrame.Hide then MovieFrame:Hide() end
end

-- ------------------------------------------------------------ containers
local busy = false
local opened = 0
local MAX_PER_RUN = 30

-- the first wanted container: bag, slot (or nil)
local function FindContainer()
    local p = ns.P()
    local CC = C_Container
    if not CC then return nil end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        for slot = 1, (CC.GetContainerNumSlots(bag) or 0) do
            local info = CC.GetContainerItemInfo(bag, slot)
            if info and info.itemID and not info.isLocked then
                local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(info.itemID)
                if ns.ContainerWanted(p, info.itemID, classID, subclassID) then return bag, slot end
            end
        end
    end
    return nil
end

local Step
Step = function()
    -- wait while in combat or while a window that takes the loot or a merchant is open
    if InCombatLockdown() or (MerchantFrame and MerchantFrame:IsShown()) or (LootFrame and LootFrame:IsShown()) then
        C_Timer.After(2, Step)
        return
    end
    local bag, slot = FindContainer()
    if not bag or opened >= MAX_PER_RUN or not ns.P().openContainers then
        busy, opened = false, 0
        return
    end
    opened = opened + 1
    C_Container.UseContainerItem(bag, slot)
    C_Timer.After(1.5, Step)
end

local function OnBags()
    if busy or not ns.P().openContainers or InCombatLockdown() then return end
    busy, opened = true, 0
    C_Timer.After(1, Step)
end

ns.Module("automation", function()
    ns.On("PLAYER_DEAD", OnDeath)
    ns.On("CINEMATIC_START", SkipCinematic)
    ns.On("PLAY_MOVIE", StopMovie)
    ns.On("BAG_UPDATE_DELAYED", OnBags)
    if hooksecurefunc and StaticPopup_Show then
        hooksecurefunc("StaticPopup_Show", OnPopup)
    end
end)
