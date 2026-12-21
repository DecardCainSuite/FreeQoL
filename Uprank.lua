-- Free QoL - spell ranks: when you (or your pet) learn a higher rank of a spell, every lower rank of that spell on
-- the action bars is replaced by the new one, and one chat line says so.
--
-- How it was built: EllesmereUI's ForeverEssentials "Uprank" code was read to understand the game's API and the
-- traps (no code copied):
--   * the highest rank of each spell is remembered per character (and per pet), and only a spell whose highest rank
--     CHANGED is swapped: a lower rank you placed on purpose stays (the first check of a character swaps everything);
--   * at login the spellbook is not ready: the SPELLS_CHANGED that follows reads it;
--   * placing an action needs no combat and an empty cursor: both are waited for;
--   * events only mark what to read; one check runs on the next frame.

local ADDON, ns = ...

local PLAYER, PET, SB      -- set at login (the game's tables)
local MAX_SLOT = 180

local learned = {}                         -- spell IDs learned since the last check
local pending = { player = {}, pet = {} }  -- spell names to swap
local wantPlayer, wantPet, firstScan = false, false, false
local playerTop, petTop, petSlots, counts = {}, {}, {}, {}
local runner

local function Plain(v, kind) if not ns.IsSecret(v) and type(v) == (kind or "number") then return v end end

-- ------------------------------------------------------------ reading the spellbooks
local function ReadPlayerTop()
    wipe(playerTop)
    if not (SB and SB.GetNumSpellBookSkillLines) then return playerTop end
    for line = 1, (SB.GetNumSpellBookSkillLines() or 0) do
        local li = SB.GetSpellBookSkillLineInfo(line)
        if li and not li.offSpecID then
            for slot = li.itemIndexOffset + 1, li.itemIndexOffset + li.numSpellBookItems do
                if SB.GetSpellBookItemType(slot, PLAYER) == Enum.SpellBookItemType.Spell
                   and not SB.IsSpellBookItemPassive(slot, PLAYER)
                   and not (SB.IsSpellBookItemLowRank and SB.IsSpellBookItemLowRank(slot, PLAYER)) then
                    local info = SB.GetSpellBookItemInfo(slot, PLAYER)
                    if info and info.spellID and info.name then playerTop[info.name] = info.spellID end
                end
            end
        end
    end
    return playerTop
end

local function ReadPetTop()
    wipe(petTop); wipe(petSlots)
    local n = SB and SB.HasPetSpells and SB.HasPetSpells()
    if not n or n == 0 then return false end
    for slot = 1, n do
        local info = SB.GetSpellBookItemInfo(slot, PET)
        if info and info.spellID and info.name and not info.isPassive then
            petSlots[info.spellID] = slot
            if not (SB.IsSpellBookItemLowRank and SB.IsSpellBookItemLowRank(slot, PET)) then petTop[info.name] = info.spellID end
        end
    end
    return true
end

local function PetKey()
    local family, name = Plain(UnitCreatureFamily("pet"), "string"), Plain(UnitName("pet"), "string")
    if name == UNKNOWNOBJECT then return end
    return family and name and (family .. ":" .. name)
end

-- per-character memory of the highest ranks: FreeQoLDB.account.ranks[char] = { player = {}, pets = {} }
local function Known()
    local db = ns.GetDB()
    db.account = db.account or {}
    db.account.ranks = db.account.ranks or {}
    local LFP = LibStub("LibFreeProfiles-1.0", true)
    local key = (LFP and LFP.CharKey and LFP.CharKey()) or (LFP and LFP.FullName and LFP.FullName()) or UnitName("player") or "?"
    local k = db.account.ranks[key] or { player = {}, pets = {} }
    db.account.ranks[key] = k
    return k
end

-- pure: names whose highest rank differs from the remembered one go into `into`; memory updated
function ns.RankDiff(now, was, into)
    for name, id in pairs(now) do
        if was[name] ~= id then into[name] = true; was[name] = id end
    end
end

-- ------------------------------------------------------------ swapping
local function Report()
    if not ns.P().uprankReport then return end
    for id, n in pairs(counts) do
        local link = (C_Spell.GetSpellLink and C_Spell.GetSpellLink(id)) or C_Spell.GetSpellName(id) or "?"
        local rank = C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
        ns.Print(string.format("%s%s now on %d action slot%s.", link, (rank and rank ~= "") and (" (" .. rank .. ")") or "", n, n > 1 and "s" or ""))
    end
end

local function SwapSlot(action, hasPlayer, hasPet)
    local kind, id = GetActionInfo(action)
    id = kind == "spell" and Plain(id)
    local name = id and C_Spell.GetSpellName(id)
    if not name then return end
    local petNew = hasPet and pending.pet[name] and petTop[name]
    local playerNew = hasPlayer and pending.player[name] and playerTop[name]
    if petNew and petNew ~= id and not SB.IsSpellKnown(id) then
        SB.PickupSpellBookItem(petSlots[petNew], PET); PlaceAction(action); ClearCursor()
        counts[petNew] = (counts[petNew] or 0) + 1
    elseif playerNew and playerNew ~= id and SB.IsSpellKnown(id) then
        C_Spell.PickupSpell(playerNew); PlaceAction(action); ClearCursor()
        counts[playerNew] = (counts[playerNew] or 0) + 1
    end
end

local function SwapPending()
    local hasPlayer = next(pending.player) ~= nil
    local hasPet = next(pending.pet) ~= nil and ReadPetTop()
    if hasPlayer then ReadPlayerTop() end
    wipe(counts)
    for action = 1, MAX_SLOT do SwapSlot(action, hasPlayer, hasPet) end
    wipe(pending.player); wipe(pending.pet)
    Report()
end

local waitCursor = false
local function Flush()
    if not (next(pending.player) or next(pending.pet)) then return end
    if InCombatLockdown() then ns.afterCombat = true; return end
    if GetCursorInfo() then waitCursor = true; return end
    waitCursor = false
    ns.Safe("uprank swap", SwapPending)
end

-- ------------------------------------------------------------ the check (next frame)
local function ProbeLearned(known)
    for id in pairs(learned) do
        local name = C_Spell.GetSpellName(id)
        local slot, bank = SB.FindSpellBookSlotForSpell(id)
        if not (name and slot) then return false end
        if bank == PLAYER and not SB.IsSpellBookItemPassive(slot, PLAYER)
           and not (SB.IsSpellBookItemLowRank and SB.IsSpellBookItemLowRank(slot, PLAYER)) and known.player[name] ~= id then
            known.player[name] = id
            pending.player[name] = true
        end
    end
    return true
end

local function Check()
    runner:Hide()
    local P = ns.P()
    if not P.uprank then wipe(learned); wantPlayer, wantPet = false, false; return end
    local known = Known()
    if next(learned) then
        if not wantPlayer and not ProbeLearned(known) then wantPlayer = true end
        wipe(learned)
    end
    if wantPlayer then ns.RankDiff(ReadPlayerTop(), known.player, pending.player) end
    if wantPet and P.uprankPet then
        local key = PetKey()
        if key and ReadPetTop() then
            known.pets[key] = known.pets[key] or {}
            ns.RankDiff(petTop, known.pets[key], pending.pet)
        end
    end
    wantPlayer, wantPet = false, false
    Flush()
end
local function Queue() runner:Show() end

function ns.UprankNow()
    wantPlayer, wantPet = true, true
    Queue()
    ns.Print("checking your bars for old spell ranks.")
end

ns.Module("uprank", function()
    SB = C_SpellBook
    PLAYER = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or "spell"
    PET = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet or "pet"
    if not (SB and C_Spell and GetActionInfo and PlaceAction) then return end
    runner = CreateFrame("Frame"); runner:Hide()
    runner:SetScript("OnUpdate", function() ns.Safe("uprank check", Check) end)
    firstScan = true       -- the SPELLS_CHANGED after login reads the whole spellbook
    ns.On("LEARNED_SPELL_IN_SKILL_LINE", function(_, id) id = Plain(id); if id then learned[id] = true; Queue() end end)
    ns.On("SPELLS_CHANGED", function()
        if firstScan then firstScan = false; wantPlayer = true end
        wantPet = true; Queue()
    end)
    -- (audit, unreleased): a talent or spec change does not always send SPELLS_CHANGED first: the same check runs on
    -- these events too. ns.On registers each name with pcall, so an event unknown on this client is just skipped.
    for _, e in ipairs({ "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "CHARACTER_POINTS_CHANGED" }) do
        ns.On(e, function() wantPlayer = true; wantPet = true; Queue() end)
    end
    ns.On("UNIT_PET", function(_, unit) if unit == "player" then wantPet = true; Queue() end end)
    ns.On("PET_BAR_UPDATE", function() wantPet = true; Queue() end)
    ns.On("CURSOR_CHANGED", function() if waitCursor then Flush() end end)
    ns.On("PLAYER_REGEN_ENABLED", function() if ns.afterCombat then ns.afterCombat = nil; Flush() end end)
end)
