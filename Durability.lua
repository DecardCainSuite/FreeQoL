-- Free QoL - durability: one chat line (and a sound) when an equipped item falls under the chosen percentage, and
-- again when one breaks. Checked on UPDATE_INVENTORY_DURABILITY, warned once until repaired above the line again.

local ADDON, ns = ...

local SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
local warned, broken = false, false

-- pure: lowest percentage among { {cur, max}, ... } (items without durability ignored) -> pct, any broken
function ns.LowestDurability(list)
    local low, anyBroken = 100, false
    for _, d in ipairs(list) do
        local cur, max = d[1], d[2]
        if cur and max and max > 0 then
            local pct = cur / max * 100
            if pct < low then low = pct end
            if cur == 0 then anyBroken = true end
        end
    end
    return low, anyBroken
end

local function Check()
    local P = ns.P()
    if not P.durability then return end
    local list = {}
    for _, slot in ipairs(SLOTS) do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and not ns.IsSecret(cur) and not ns.IsSecret(max) then list[#list + 1] = { cur, max } end
    end
    local low, anyBroken = ns.LowestDurability(list)
    local limit = tonumber(P.durabilityAt) or 20
    if anyBroken and not broken then
        broken = true
        ns.Print("|cffff6b61an item is broken.|r Repair it at a merchant.")
        if PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.RAID_WARNING or 8959, "Master") end
    elseif low < limit and not warned then
        warned = true
        ns.Print(string.format("|cffffd25aequipment at %d%% durability.|r", math.floor(low)))
    end
    if low >= limit then warned = false end
    if not anyBroken then broken = false end
end

ns.Module("durability", function()
    ns.On("UPDATE_INVENTORY_DURABILITY", Check)
    ns.On("PLAYER_ENTERING_WORLD", Check)
end)
