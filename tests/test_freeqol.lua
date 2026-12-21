local ns = NS
local pass, fail = 0, 0
local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end

-- fake spellbook: Fireball r1 (id 133) r2 (143); Frost Nova (122)
Enum = { SpellBookSpellBank = { Player = 0, Pet = 1 }, SpellBookItemType = { Spell = 1 } }
BOOK = { { id = 133, name = "Fireball", low = true }, { id = 143, name = "Fireball" }, { id = 122, name = "Frost Nova" } }
C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOK } end,
    GetSpellBookItemType = function() return 1 end,
    IsSpellBookItemPassive = function() return false end,
    IsSpellBookItemLowRank = function(slot) return BOOK[slot].low end,
    GetSpellBookItemInfo = function(slot) return { spellID = BOOK[slot].id, name = BOOK[slot].name } end,
    HasPetSpells = function() return 0 end,
    IsSpellKnown = function(id) return true end,
    FindSpellBookSlotForSpell = function(id) for i, b in ipairs(BOOK) do if b.id == id then return i, 0 end end end,
}
NAMES = { [133] = "Fireball", [143] = "Fireball", [122] = "Frost Nova", [145] = "Fireball" }
C_Spell = { GetSpellName = function(id) return NAMES[id] end, PickupSpell = function(id) CURSOR = id end,
            GetSpellLink = function(id) return "[" .. NAMES[id] .. "]" end, GetSpellSubtext = function(id) return "Rank ?" end }
BAR = { [1] = 133, [2] = 122, [5] = 133 }
GetActionInfo = function(a) if BAR[a] then return "spell", BAR[a] end end
PlaceAction = function(a) BAR[a] = CURSOR end
ClearCursor = function() CURSOR = nil end
GetCursorInfo = function() return nil end
UnitCreatureFamily = function() return nil end

-- reload the uprank module with the fake API now defined
FIRE("ADDON_LOADED", "FreeQoL")
FIRE("PLAYER_LOGIN")
eq("no init error", #(FreeQoLDB.errors or {}), 0)
for _, e in ipairs(FreeQoLDB.errors or {}) do io.write("  init error: " .. e.where .. ": " .. e.msg .. "\n") end

-- rank diff
local into, was = {}, { Fireball = 133 }
ns.RankDiff({ Fireball = 143, ["Frost Nova"] = 122 }, was, into)
eq("diff changed", into.Fireball, true); eq("diff new", into["Frost Nova"], true); eq("memory", was.Fireball, 143)

-- the first check of a character upgrades everything
local runner
FIRE("SPELLS_CHANGED")
-- run the queued OnUpdate check: find the frame with an OnUpdate and _shown
for f, _ in pairs(getmetatable(UIParent)._methods) do end
local function RunChecks()
    for _, fr in ipairs(ALLFRAMES or {}) do
        local s = fr:GetScript("OnUpdate")
        if s and fr._shown then s(fr, 0.02) end
    end
end
RunChecks()
eq("first check: slot 1 upranked", BAR[1], 143)
eq("first check: slot 5 upranked", BAR[5], 143)
eq("other spell untouched", BAR[2], 122)
-- a lower rank put back on purpose stays
BAR[1] = 133
FIRE("SPELLS_CHANGED"); RunChecks()
eq("deliberate low rank stays", BAR[1], 133)
-- learning a new rank swaps again
table.insert(BOOK, { id = 145, name = "Fireball" }); BOOK[2].low = true
FIRE("LEARNED_SPELL_IN_SKILL_LINE", 145); RunChecks()
eq("new rank swapped", BAR[1], 145)
eq("new rank swapped 2", BAR[5], 145)

-- coins / durability
eq("coins", ns.Coins(12345), "1g 23s 45c")
eq("coins 0", ns.Coins(0), "0c")
local low, broken = ns.LowestDurability({ { 50, 100 }, { 10, 80 }, { nil, nil } })
eq("lowest", low, 12.5); eq("not broken", broken, false)
local _, b2 = ns.LowestDurability({ { 0, 100 } })
eq("broken", b2, true)

-- merchant: repair with own money then sell junk
MONEY = 100000
CanMerchantRepair = function() return true end
GetRepairAllCost = function() return 2500, true end
IsInGuild = function() return false end
RepairAllItems = function(g) REPAIRED = g; MONEY = MONEY - 2500 end
BAGS = { [0] = { { quality = 0, hyperlink = "j1", stackCount = 2 }, { quality = 1, hyperlink = "w" } } }
C_Container = { GetContainerNumSlots = function(b) return BAGS[b] and #BAGS[b] or 0 end,
                GetContainerItemInfo = function(b, s) return BAGS[b] and BAGS[b][s] end,
                UseContainerItem = function(b, s) BAGS[b][s] = nil end }
C_Item = { GetItemInfo = function(l) if l == "j1" then return "Junk", l, 0, 1, 1, "", "", 1, "", 1, 50 end return "W", l, 1, 1, 1, "", "", 1, "", 1, 0 end }
C_MerchantFrame = { SellAllJunkItems = function() BAGS[0][1] = nil; SOLD = true end }
TIMERS = {}
C_Timer.NewTimer = function(_, fn) table.insert(TIMERS, fn); return { Cancel = function() end } end
FIRE("MERCHANT_SHOW")
eq("repaired with own money", REPAIRED, false)
for i = 1, 5 do local t = table.remove(TIMERS, 1); if t then t() end end
eq("junk sold", SOLD, true)
local found = false
for _, l in ipairs(PRINTED) do if l:find("sold junk for 1s", 1, true) then found = true end end
eq("sale reported", found, true)

-- (audit, unreleased): the sale starts when our own repair debit lands, not after a fixed delay
local function Drain() local g = 0; while #TIMERS > 0 and g < 50 do g = g + 1; table.remove(TIMERS, 1)() end end
local function JunkOnly() BAGS = { [0] = { { quality = 0, hyperlink = "j1", stackCount = 2 } } } end
TIMERS = {}; MONEY = 100000; SOLD = false; JunkOnly()
IsInGuild = function() return false end
FIRE("MERCHANT_SHOW")
eq("repair debited", MONEY, 97500)
FIRE("PLAYER_MONEY")
eq("sold at the debit", SOLD, true)
Drain()
-- (audit, unreleased): a guild that cannot pay leaves the bill: our own gold repairs it
TIMERS = {}; MONEY = 100000; SOLD = false; JunkOnly()
IsInGuild = function() return true end
CanGuildBankRepair = function() return true end
ns.P().repairGuild = true
RepairAllItems = function(g) REPAIRED = g; if not g then MONEY = MONEY - 2500 end end
FIRE("MERCHANT_SHOW")
eq("guild tried first", REPAIRED, true)
Drain()
eq("own gold after the guild", REPAIRED, false)
eq("own gold paid", MONEY, 97500)
eq("sold after the repair", SOLD, true)
IsInGuild = function() return false end

eq("no runtime error", #(FreeQoLDB.errors or {}), 0)
for _, e in ipairs(FreeQoLDB.errors or {}) do io.write("  error: " .. e.where .. ": " .. e.msg .. "\n") end
io.write(string.format("%d passed, %d failed\n", pass, fail))
pass, fail = 0, 0
local b, m = ns.BestReward({ { value = 100 }, { value = 350 }, { value = 200 } })
eq("best reward", b, 2); eq("none missing", m, false)
local b2, m2 = ns.BestReward({ { value = 100 }, { value = nil } })
eq("best known", b2, 1); eq("missing flagged", m2, true)
io.write(string.format("0.2: %d passed, %d failed\n", pass, fail))

-- 0.2.1: faster auto loot
do
    local pass, fail = 0, 0
    local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end
    local ns = NS
    eq("auto on, no key", ns.ShouldFastLoot(true, false, 10, 0, 0.3), true)
    eq("auto on, key held", ns.ShouldFastLoot(true, true, 10, 0, 0.3), false)
    eq("auto off, key held", ns.ShouldFastLoot(false, true, 10, 0, 0.3), true)
    eq("auto off", ns.ShouldFastLoot(false, false, 10, 0, 0.3), false)
    eq("too soon", ns.ShouldFastLoot(true, false, 10.1, 10, 0.3), false)
    local looted = {}
    GetCVarBool = function() return true end
    IsModifiedClick = function() return false end
    GetNumLootItems = function() return 3 end
    LootSlot = function(i) looted[#looted + 1] = i end
    NOW = 50000
    FIRE("LOOT_READY")
    eq("three slots, last first", table.concat(looted, ","), "3,2,1")
    looted = {}
    FIRE("LOOT_READY")
    eq("same frame: not twice", #looted, 0)
    eq("defaults", ns.P().fastLoot and ns.P().fastLootDelay, 0.3)
    io.write(string.format("0.2.1 loot: %d passed, %d failed\n", pass, fail))
end
