-- Free QoL - at a merchant: repair everything (with the guild's money when allowed), then sell grey items.
-- Hold Shift while opening the merchant to skip both.
--
-- Read before writing (no code copied): EllesmereUI's QoL merchant code and Leatrix Plus' "Sell junk".
--   * C_MerchantFrame.SellAllJunkItems() is fire-and-forget: the server drops requests past its rate limit, so the bags
--     are counted again after each pass and the call repeated while the count still falls, with a growing delay;
--   * selling is allowed while the merchant interaction is open (MERCHANT_SHOW .. MERCHANT_CLOSED), whether or not the
--     window is already drawn;
--   * repair first, and only after the repair's debit has landed start selling: sale income in the same money event
--     would hide who paid the repair (you or the guild).
-- Without SellAllJunkItems (older clients) grey stacks are sold one by one, in small batches.

local ADDON, ns = ...

local open = false
local sweep            -- running junk timer
local soldValue = 0

-- pure: copper -> "1g 20s 5c"
function ns.Coins(c)
    c = math.floor(c or 0)
    local g, s, cu = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local t = {}
    if g > 0 then t[#t + 1] = g .. "g" end
    if s > 0 then t[#t + 1] = s .. "s" end
    if cu > 0 or #t == 0 then t[#t + 1] = cu .. "c" end
    return table.concat(t, " ")
end

-- grey items in the bags that sell for something: count, total value, list of { bag, slot }
local function Junk()
    local n, value, list = 0, 0, {}
    local CC = C_Container
    if not CC then return 0, 0, list end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        for slot = 1, (CC.GetContainerNumSlots(bag) or 0) do
            local info = CC.GetContainerItemInfo(bag, slot)
            if info and info.quality == 0 and not info.hasNoValue and not info.isLocked then
                local price = info.hyperlink and select(11, C_Item.GetItemInfo(info.hyperlink)) or 0
                if price and price > 0 then
                    n = n + 1
                    value = value + price * (info.stackCount or 1)
                    list[#list + 1] = { bag, slot }
                end
            end
        end
    end
    return n, value, list
end

local function StopSweep() if sweep then sweep:Cancel(); sweep = nil end end

local function Done()
    StopSweep()
    if soldValue > 0 and ns.P().merchantReport then ns.Print("sold junk for " .. ns.Coins(soldValue) .. ".") end
    soldValue = 0
end

local function SellJunk()
    StopSweep()
    local first, value = Junk()
    if first == 0 then return end
    soldValue = value
    local passes, last, stalls, delay = 0, math.huge, 0, 0.4
    local function Pass()
        sweep = nil
        if not open then return Done() end
        -- never sell in a fight, and wait while the cursor holds an item
        if InCombatLockdown() then return Done() end
        if CursorHasItem and CursorHasItem() then sweep = C_Timer.NewTimer(0.4, Pass); return end
        local n, _, list = Junk()
        if n == 0 then return Done() end
        if n >= last then stalls = stalls + 1; delay = math.min(1.6, delay * 2) else stalls = 0; delay = 0.4 end
        if stalls >= 3 or passes >= 12 then
            -- what is left did not sell: count only what went
            soldValue = math.max(0, soldValue - select(2, Junk()))
            return Done()
        end
        last = n
        passes = passes + 1
        if C_MerchantFrame and C_MerchantFrame.SellAllJunkItems then
            C_MerchantFrame.SellAllJunkItems()
        else
            for i = 1, math.min(#list, 6) do C_Container.UseContainerItem(list[i][1], list[i][2]) end
        end
        sweep = C_Timer.NewTimer(delay, Pass)
    end
    Pass()
end

-- (audit, unreleased): one repair call, then wait for its debit. PLAYER_MONEY (below) settles the wait as soon as our own
-- gold moves; a guild repair debits the guild bank, which sends no PLAYER_MONEY, so a timeout settles it instead.
local waitRepair                 -- the settle function of the repair in progress
local function RepairCall(guild, done)
    local before = GetMoney()
    RepairAllItems(guild and true or false)
    local settled = false
    local watch
    local function Settle()
        if settled then return end
        settled = true
        if waitRepair == watch then waitRepair = nil end
        done(before)
    end
    -- only a fall in our gold settles the wait: other money changes (loot, sales) must not end it early
    watch = function() if GetMoney() < before then Settle() end end
    waitRepair = watch
    C_Timer.After(1.5, Settle)
end

local function Report(start, cost, guild)
    if not ns.P().merchantReport then return end
    local mine = math.max(0, start - GetMoney())
    if guild and mine < cost then
        ns.Print("repaired for " .. ns.Coins(cost) .. (mine > 0 and (" (you paid " .. ns.Coins(mine) .. ", the guild the rest)") or " (guild funds)") .. ".")
    else
        ns.Print("repaired for " .. ns.Coins(cost) .. ".")
    end
end

local function Repair(after)
    local P = ns.P()
    if not (P.repair and CanMerchantRepair and CanMerchantRepair()) then return after() end
    local cost, can = GetRepairAllCost()
    if not can or not cost or cost <= 0 then return after() end
    local guild = P.repairGuild and IsInGuild() and CanGuildBankRepair and CanGuildBankRepair()
    if not guild and GetMoney() < cost then
        if P.merchantReport then ns.Print("not enough gold to repair (" .. ns.Coins(cost) .. ").") end
        return after()
    end
    local start = GetMoney()
    RepairCall(guild, function()
        -- (audit, unreleased): the guild could not pay (the bill is still there): repair with our own gold if we can
        local left, can2 = GetRepairAllCost()
        if guild and open and can2 and left and left > 0 and GetMoney() >= left and CanMerchantRepair() then
            RepairCall(false, function()
                Report(start, cost, guild)
                after()
            end)
            return
        end
        Report(start, cost, guild)
        -- only now sell: the sale income must not hide who paid the repair
        after()
    end)
end

ns.Module("merchant", function()
    ns.On("MERCHANT_SHOW", function()
        open = true
        if IsShiftKeyDown() then return end
        Repair(function() if open and ns.P().sellJunk then SellJunk() end end)
    end)
    ns.On("MERCHANT_CLOSED", function()
        open = false
        if sweep then Done() end
    end)
    ns.On("PLAYER_REGEN_DISABLED", function()
        if sweep then Done() end
    end)
    -- (audit, unreleased): our own repair debit has landed: sell now instead of after a fixed delay
    ns.On("PLAYER_MONEY", function()
        if waitRepair then waitRepair() end
    end)
end)
