-- Free QoL - "Learn all" at a class trainer (0.4.0, off by default). Never buys by itself: the button shows the number
-- of spells and the total first, a popup asks, and the purchase only goes ahead when the list is still the one shown.
-- Read before writing (no code copied): WhatsTraining's Forever/Trainer.lua. GetNumTrainerServices and
-- GetTrainerServiceInfo (the service type is the second value: "available" = to learn), GetTrainerServiceCost (the cost,
-- then whether it is a profession: professions are left to the game's own window), BuyTrainerService(index), bought
-- from the last index to the first because a learned row leaves the list.
-- Not verified: the button's placement in Forever's trainer window (checked in game only).

local ADDON, ns = ...

local button
local pending = false     -- a purchase is running: nothing else until the list has refreshed

-- the services to learn now: { {index, cost}, ... } and their total
local function Services()
    local list, total = {}, 0
    for i = 1, (GetNumTrainerServices() or 0) do
        local name, serviceType = GetTrainerServiceInfo(i)
        if name and serviceType == "available" then
            local cost, isProfession = GetTrainerServiceCost(i)
            if not isProfession then
                cost = cost or 0
                list[#list + 1] = { index = i, cost = cost }
                total = total + cost
            end
        end
    end
    return list, total
end

local function Refresh()
    if not button then return end
    local list, total = Services()
    button:SetEnabled(#list > 0 and not pending and GetMoney() >= total)
end

local function Buy(confirmed)
    local now, total = Services()
    if pending or #now == 0 or #now ~= #confirmed or total ~= confirmed.total or GetMoney() < total then return end
    for i = 1, #now do
        if now[i].index ~= confirmed[i].index or now[i].cost ~= confirmed[i].cost then return end
    end
    pending = true
    for i = #now, 1, -1 do BuyTrainerService(now[i].index) end
    -- the list changes as rows are learned: release the lock once the game has caught up, or after 5 s
    C_Timer.After(5, function() pending = false; Refresh() end)
    Refresh()
end

local function Ask()
    if pending then return end
    local list, total = Services()
    if #list == 0 then ns.Print("nothing to learn here.") return end
    if GetMoney() < total then ns.Print("not enough money to learn all of it (" .. ns.Coins(total) .. ").") return end
    list.total = total
    local text = string.format("Learn %d spell%s for %s? You have %s.", #list, #list > 1 and "s" or "",
                               ns.Coins(total), ns.Coins(GetMoney()))
    StaticPopup_Show("FREEQOL_LEARN_ALL", text, nil, list)
end

local function RegisterPopup()
    StaticPopupDialogs["FREEQOL_LEARN_ALL"] = {
        text = "%s",
        button1 = ACCEPT or "Accept",
        button2 = CANCEL or "Cancel",
        OnAccept = function(_, data) ns.Safe("learn all", Buy, data) end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

local function Create()
    if button or not ClassTrainerFrame then return end
    button = CreateFrame("Button", "FreeQoLLearnAllButton", ClassTrainerFrame, "UIPanelButtonTemplate")
    button:SetSize(110, 22)
    button:SetText("Learn all")
    button:SetPoint("BOTTOMLEFT", ClassTrainerFrame, "BOTTOMLEFT", 90, 8)
    button:SetScript("OnClick", function() ns.Safe("learn all", Ask) end)
end

local function Show()
    Create()
    if button then button:SetShown(ns.P().trainerLearnAll and true or false) end
    Refresh()
end

ns.Module("trainer", function()
    RegisterPopup()
    ns.On("TRAINER_SHOW", Show)
    ns.On("TRAINER_UPDATE", Refresh)
    ns.OnSetting(Show)
end)
