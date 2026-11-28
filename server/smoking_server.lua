local QBCore = exports['qb-core']:GetCoreObject()
local InvType = Config.CoreSettings.Inventory.Type
local NotifyType = Config.CoreSettings.Notify.Type

--notification function
local function SendNotify(src, msg, type, time, title)
    if NotifyType == nil then print("SH_Smoking: NotifyType Not Set in Config.CoreSettings.Notify.Type!") return end
    if not title then title = "Smoking" end
    if not time then time = 5000 end
    if not type then type = 'success' end
    if not msg then print("Notification Sent With No Message") return end
    if NotifyType == 'qb' then
        TriggerClientEvent('QBCore:Notify', src, msg, type, time)
    elseif NotifyType == 'okok' then
        TriggerClientEvent('okokNotify:Alert', src, title, msg, time, type, Config.CoreSettings.Notify.Sound)
    elseif NotifyType == 'mythic' then
        TriggerClientEvent('mythic_notify:client:SendAlert', src, { type = type, text = msg, style = { ['background-color'] = '#00FF00', ['color'] = '#FFFFFF' } })
    elseif NotifyType == 'ox' then 
        TriggerClientEvent('ox_lib:notify', src, ({ title = title, description = msg, length = time, type = type, style = 'default'}))
    end
end

--remove items
local function removeItem(src, item, amount)
    if InvType == 'qb' then
        if exports['qb-inventory']:RemoveItem(src, item, amount, false, false, false) then
            TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[item], 'remove', amount)
        end
    elseif InvType == 'ox' then
        exports.ox_inventory:RemoveItem(src, item, amount)
    end
end

--add items
local function addItem(src, item, amount)
    if InvType == 'qb' then
        if exports['qb-inventory']:AddItem(src, item, amount, false, false, false) then
            TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[item], 'add', amount)
        end
    elseif InvType == 'ox' then
        if exports.ox_inventory:CanCarryItem(src, item, amount) then
            exports.ox_inventory:AddItem(src, item, amount)
        else
            SendNotify(src, Config.Language.Notifications.CantCarry, 'error', 5000)
        end
    end
end

--useable items
for itemName, _ in pairs(Config.Consumables) do
    QBCore.Functions.CreateUseableItem(itemName, function(source, item)
        TriggerClientEvent('sh_smoking:client:UseItem', source, item.name)
    end)
end


--callback for items and required items
QBCore.Functions.CreateCallback('sh_smoking:server:hasItem', function(source, cb, itemName)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local item = Config.Consumables[itemName]
    if item then
        if item.requiredItem then
            local requiredItem = Player.Functions.GetItemByName(item.requiredItem)         
            if requiredItem then
                cb(true)
            else
                SendNotify(src, 'You need a ' .. item.requiredLabel .. ' to use this!', 'error', 5000)    
                cb(false)
            end
        else
            cb(true)
        end
    else
        cb(false)       
    end
end)

--use item
RegisterNetEvent('sh_smoking:server:UseItem', function(itemName)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if Player then
        removeItem(src, itemName, 1)
    end
end)

--return item
RegisterNetEvent('sh_smoking:server:returnItems', function(itemName, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if Player then
        addItem(src, itemName, amount)
    end
end)

--use vape juice
RegisterNetEvent('sh_smoking:server:UseVapeJuice', function(itemName, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local chance = 25 -- 25% chance to remove vape juice upon use
    local juice = 'vapejuice' -- if changing the name of vapejuice make sure to change it here also so it removes correctly
    if Player then
        if chance >= math.random(1,100) then
            removeItem(src, juice, 1)
        end
    end
end)











--------------< MANUAL CIGARETTE (server authoritative) >-------------
-- Sessions[src] = { lit = bool, remaining = 0-100, lastPuff = ms }
-- The server owns the "remaining" amount, so it can only ever go down by a puff.
local Sessions = {}
local VapeSessions = {} -- VapeSessions[src] = { lastPuff = ms }
local Cig = Config.Cigarette

local function hasItem(Player, name)
    return Player and Player.Functions.GetItemByName(name) ~= nil
end

local function broadcastSmoke(src, kind, speed, delay)
    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local origin = GetEntityCoords(ped)
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        local other = GetPlayerPed(id)
        if other ~= 0 and #(GetEntityCoords(other) - origin) <= Cig.Smoke.range then
            TriggerClientEvent('sh_smoking:client:smoke', id, src, kind, speed, delay)
        end
    end
end

-- lighter flame: shown to everybody nearby EXCEPT the owner (the owner already started it locally, so it is in sync)
RegisterNetEvent('sh_smoking:server:flame', function(netId, duration)
    local src = source
    if not Sessions[src] then return end
    netId = tonumber(netId)
    duration = math.min(math.max(tonumber(duration) or 0, 200), 6000)
    if not netId then return end
    local ped = GetPlayerPed(src)
    if ped == 0 then return end
    local origin = GetEntityCoords(ped)
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        local other = GetPlayerPed(id)
        if id ~= src and other ~= 0 and #(GetEntityCoords(other) - origin) <= Cig.Smoke.range then
            TriggerClientEvent('sh_smoking:client:flame', id, netId, duration)
        end
    end
end)

RegisterNetEvent('sh_smoking:server:begin', function(itemName)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or Sessions[src] or VapeSessions[src] then
        return TriggerClientEvent('sh_smoking:client:sessionDenied', src)
    end
    -- 'cigs' (cigarette) or one of the cigar items (Config.Consumables[...].cigar = true)
    local item = 'cigs'
    local cc = type(itemName) == 'string' and Config.Consumables[itemName]
    if cc and cc.cigar then item = itemName end
    if not hasItem(Player, item) then
        SendNotify(src, item == 'cigs' and Config.Language.Notifications.NoCig or Config.Language.Notifications.NoCigar, 'error', 3000)
        return TriggerClientEvent('sh_smoking:client:sessionDenied', src)
    end
    Sessions[src] = { lit = false, remaining = 100.0, lastPuff = 0, item = item }
    TriggerClientEvent('sh_smoking:client:sessionStarted', src, item)
end)

-- Lighting: consumes the cigarette ITEM once, but none of its remaining amount.
RegisterNetEvent('sh_smoking:server:light', function()
    local src = source
    local s = Sessions[src]
    local Player = QBCore.Functions.GetPlayer(src)
    if not s or s.lit or not Player then return end
    local item = s.item or 'cigs'
    local ic = Config.Consumables[item]
    local req = ic.requiredItem
    if req and not hasItem(Player, req) then
        SendNotify(src, 'You need a ' .. ic.requiredLabel .. ' to use this!', 'error', 5000)
        return TriggerClientEvent('sh_smoking:client:lightDenied', src)
    end
    if not hasItem(Player, item) then
        Sessions[src] = nil
        SendNotify(src, item == 'cigs' and Config.Language.Notifications.NoCig or Config.Language.Notifications.NoCigar, 'error', 3000)
        return TriggerClientEvent('sh_smoking:client:forceEnd', src)
    end
    removeItem(src, item, 1)
    s.lit = true
    s.remaining = 100.0
    TriggerClientEvent('sh_smoking:client:lit', src)
end)

-- One puff = one event. Consumption happens here and only here.
RegisterNetEvent('sh_smoking:server:puff', function(kind, speed, delay)
    local src = source
    local s = Sessions[src]
    if not s or not s.lit then return end
    local now = GetGameTimer()
    if now - s.lastPuff < Cig.ServerMinPuffInterval then return end
    s.lastPuff = now
    kind = (kind == 'fast' or kind == 'hand') and kind or 'normal'
    speed = math.min(math.max(tonumber(speed) or 1.0, 0.5), 3.0)
    delay = math.min(math.max(tonumber(delay) or 0, 0), 8000)
    local cfg = (kind == 'fast' and Cig.FastPuff) or (kind == 'hand' and Cig.HandPuff) or Cig.NormalPuff
    s.remaining = math.max(0.0, s.remaining - cfg.consume)
    local finished = s.remaining <= 0.0
    if finished then Sessions[src] = nil end
    TriggerClientEvent('sh_smoking:client:puffConfirmed', src, s.remaining, finished)
    broadcastSmoke(src, kind, speed, delay)
end)

-- Give the lit cigarette (with its remaining amount) to a nearby player.
RegisterNetEvent('sh_smoking:server:give', function(targetId)
    local src = source
    targetId = tonumber(targetId)
    local s = Sessions[src]
    local function deny(msg)
        if msg then SendNotify(src, msg, 'error', 3000) end
        TriggerClientEvent('sh_smoking:client:giveDenied', src)
    end
    if not s or not s.lit or not targetId or targetId == src or not GetPlayerName(targetId) then return deny() end
    if Sessions[targetId] then return deny(Config.Language.Notifications.GiveBusy) end
    local myPed, theirPed = GetPlayerPed(src), GetPlayerPed(targetId)
    if myPed == 0 or theirPed == 0 then return deny() end
    if #(GetEntityCoords(myPed) - GetEntityCoords(theirPed)) > Cig.Give.range + 2.0 then
        return deny(Config.Language.Notifications.GiveNoOne)
    end
    Sessions[targetId] = { lit = true, remaining = s.remaining, lastPuff = 0, item = s.item }
    Sessions[src] = nil
    TriggerClientEvent('sh_smoking:client:gave', src)
    TriggerClientEvent('sh_smoking:client:received', targetId, s.remaining, s.item)
end)

RegisterNetEvent('sh_smoking:server:end', function()
    Sessions[source] = nil
end)

AddEventHandler('playerDropped', function()
    Sessions[source] = nil
    VapeSessions[source] = nil
end)


--------------< MANUAL VAPE (server authoritative) >-------------
-- The vape item is never consumed. 1 vapejuice fills the tank (Config.Vape.PuffsPerJuice puffs).
-- The tank is saved in the player metadata ("vapetank"), so it survives relogs.
local V = Config.Vape

local function getTank(Player)
    local md = Player.PlayerData and Player.PlayerData.metadata
    return math.max(0, math.floor(tonumber(md and md.vapetank) or 0))
end

local function setTank(Player, n)
    Player.Functions.SetMetaData('vapetank', n)
end

-- uses 1 vapejuice from the inventory to fill the tank. returns true when it worked
local function refillTank(src, Player)
    if not hasItem(Player, 'vapejuice') then return false end
    removeItem(src, 'vapejuice', 1)
    setTank(Player, V.PuffsPerJuice)
    SendNotify(src, Config.Language.Notifications.VapeRefilled, 'success', 3000)
    return true
end

RegisterNetEvent('sh_smoking:server:vapeBegin', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local function deny(msg)
        if msg then SendNotify(src, msg, 'error', 4000) end
        TriggerClientEvent('sh_smoking:client:vapeDenied', src)
    end
    if not Player or VapeSessions[src] or Sessions[src] then return deny() end
    if not hasItem(Player, 'vape') then return deny(Config.Language.Notifications.NoVape) end
    local tank = getTank(Player)
    if tank <= 0 then
        if not refillTank(src, Player) then return deny(Config.Language.Notifications.VapeNoJuice) end
        tank = V.PuffsPerJuice
    end
    VapeSessions[src] = { lastPuff = 0 }
    TriggerClientEvent('sh_smoking:client:vapeStarted', src, tank)
end)

-- One puff = one event. The tank only goes down here.
RegisterNetEvent('sh_smoking:server:vapePuff', function(delay)
    local src = source
    local vs = VapeSessions[src]
    local Player = QBCore.Functions.GetPlayer(src)
    if not vs or not Player then return end
    local now = GetGameTimer()
    if now - vs.lastPuff < V.ServerMinPuffInterval then return end
    vs.lastPuff = now
    delay = math.min(math.max(tonumber(delay) or 0, 0), 8000)
    local tank = getTank(Player)
    if tank <= 0 then -- empty: new juice from the inventory, or the session ends
        if not refillTank(src, Player) then
            VapeSessions[src] = nil
            SendNotify(src, Config.Language.Notifications.VapeNoJuice, 'error', 4000)
            return TriggerClientEvent('sh_smoking:client:vapeEmpty', src)
        end
        tank = V.PuffsPerJuice
    end
    tank = tank - 1
    setTank(Player, tank)
    TriggerClientEvent('sh_smoking:client:vapePuffConfirmed', src, tank)
    broadcastSmoke(src, 'vape', 1.0, delay)
end)

RegisterNetEvent('sh_smoking:server:vapeEnd', function()
    VapeSessions[source] = nil
end)

--qb inventory shop
RegisterNetEvent('sh_smoking:server:openShop', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local smokingShop = {
        { name = "marlboro",      price = 250, amount = 100, info = {}, type = "item", slot = 1,}, 
        { name = "cedars",    price = 250, amount = 100, info = {}, type = "item", slot = 2,},
        { name = "davidoff",    price = 250, amount = 100, info = {}, type = "item", slot = 3,},
        { name = "winston",        price = 250, amount = 100, info = {}, type = "item", slot = 4,},
        { name = "vape",             price = 100, amount = 100, info = {}, type = "item", slot = 5,},
        { name = "vapejuice",        price = 50,  amount = 100, info = {}, type = "item", slot = 6,},
        { name = "lighter",          price = 5,   amount = 100, info = {}, type = "item", slot = 7,},
        { name = "cohiba",           price = 5000, amount = 100, info = {}, type = "item", slot = 8,},
        { name = "padron",           price = 5000, amount = 100, info = {}, type = "item", slot = 9,},
    }
    exports['qb-inventory']:CreateShop({
        name = 'smokingShop',
        label = 'Smoking Shop',
        slots = 9,
        items = smokingShop
    })
    if Player then
        exports['qb-inventory']:OpenShop(source, 'smokingShop')
    end
end)

--ox_ivnentory shop
AddEventHandler('onResourceStart', function(resourceName)
    if (GetCurrentResourceName() == resourceName) then
        if InvType == 'ox' then
            exports.ox_inventory:RegisterShop('smokingShop', {
                name = 'Smoking Shop',
                inventory = {
                    { name = 'marlboro',     price = 250 },
                    { name = 'winston',       price = 250 },
                    { name = 'davidoff',   price = 250 },
                    { name = 'cedars',   price = 250 },
                    { name = 'vape',            price = 100 },
                    { name = 'vapejuice',       price = 50 },
                    { name = 'lighter',         price = 5 },
                    { name = 'cohiba',          price = 5000 },
                    { name = 'padron',          price = 5000 },
                },
            })
        end
    end
end)
    