-- Free QoL - faster auto loot (0.2.1).
--
-- Read before writing (no code copied): Faster Loot and Leatrix Plus ("Faster auto loot", "Disable loot warnings").
-- Both do the same thing, which works: when the loot is ready (LOOT_READY, before the window is drawn) and auto loot
-- applies (the autoLootDefault setting, reversed by the auto-loot key, Shift by default), every slot is taken at once,
-- last to first; a short delay (0.3 s by default, 0.1 to 0.3) keeps two LOOT_READY of the same corpse from looting
-- twice. When an item cannot be taken (bags full, an item that asks to be confirmed) the game's own window shows it.
-- Our additions: the game's auto loot can be switched on from here, and the "Bind on Pickup" question can be skipped
-- when you loot alone (never in a group, where it may matter who gets the item).

local ADDON, ns = ...

local last = 0

-- pure: may we loot now? auto = autoLootDefault on, key = the auto-loot key held, now / last / delay in seconds
function ns.ShouldFastLoot(auto, key, now, last, delay)
    if auto == key then return false end           -- auto loot off, or on but reversed by the key
    return (now - (last or 0)) >= (delay or 0.3)
end

local function FastLoot()
    local p = ns.P()
    if not p.fastLoot then return end
    local now = GetTime()
    local auto = GetCVarBool and GetCVarBool("autoLootDefault") or false
    local key = IsModifiedClick and IsModifiedClick("AUTOLOOTTOGGLE") or false
    if not ns.ShouldFastLoot(auto and true or false, key and true or false, now, last, tonumber(p.fastLootDelay) or 0.3) then return end
    last = now
    -- an addon that is destroying items (TSM) waits for its own loot window: leave it alone
    if TSMDestroyBtn and TSMDestroyBtn:IsShown() and TSMDestroyBtn:GetButtonState() == "DISABLED" then return end
    for i = GetNumLootItems(), 1, -1 do LootSlot(i) end
    last = GetTime()
end

ns.Module("loot", function()
    local p = ns.P()
    if p.autoLootCVar and SetCVar and GetCVarBool and not GetCVarBool("autoLootDefault") then pcall(SetCVar, "autoLootDefault", "1") end
    ns.On("LOOT_READY", FastLoot)
    ns.On("LOOT_BIND_CONFIRM", function(_, slot, ...)
        if not ns.P().skipBindConfirm or IsInGroup() then return end
        if ConfirmLootSlot then ConfirmLootSlot(slot, ...) end
        if StaticPopup_Hide then StaticPopup_Hide("LOOT_BIND") end
    end)
    ns.OnSetting(function()
        if ns.P().autoLootCVar and SetCVar and GetCVarBool and not GetCVarBool("autoLootDefault") then pcall(SetCVar, "autoLootDefault", "1") end
    end)
end)
