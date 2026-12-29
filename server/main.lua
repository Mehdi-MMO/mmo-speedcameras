-- Discord http://discord.gg/FqQFzndxZ4
local maxDistance = 100.0
local maxSpeed = 1000
local cooldownTime = 4000
local cooldowns = {}
local QBCore

if not Config.useNDCore then
    QBCore = exports['qb-core']:GetCoreObject()
end

local function getFine(zone, speed)
    local overLimit = speed - zone.limit
    local additionalFine = 0

    for _, extraPrice in ipairs(Config.extraZonePrice) do
        if overLimit >= extraPrice then
            additionalFine = extraPrice
        end
    end

    return zone.price + additionalFine
end

local function payPolice(amount)
    local paid = pcall(function()
        exports['qb-banking']:AddMoney('police', amount, 'Speeding fine')
    end)

    if not paid then
        exports['qb-management']:AddMoney('police', amount)
    end
end

local function fineNDPlayer(src, amount)
    local player = exports['ND_Core']:getPlayer(src)
    if not player or Config.byPassedJobs[player.job] then return end

    TriggerClientEvent('mmo-speedcameras:client:Caught', src)

    if Config.useBilling then
        player.deductMoney('bank', amount, 'Speed Fine')
    end
end

local function fineQBPlayer(src, amount, speed)
    local player = QBCore.Functions.GetPlayer(src)
    if not player or Config.byPassedJobs[player.PlayerData.job.name] then return end

    TriggerClientEvent('mmo-speedcameras:client:Caught', src)

    local paid = Config.useBilling and player.Functions.RemoveMoney('bank', amount, 'Speeding fine')

    if Config.SendEmail then
        local charinfo = player.PlayerData.charinfo
        TriggerClientEvent('mmo-speedcameras:client:SendBillEmail', src, {
            gender = charinfo.gender,
            lastname = charinfo.lastname
        }, math.floor(speed), paid and amount or nil)
    end

    if paid then
        payPolice(amount)
    end
end

RegisterNetEvent('mmo-speedcameras:PayBill', function(zoneIndex, cameraIndex, speed)
    local src = source
    if math.type(zoneIndex) ~= 'integer' or math.type(cameraIndex) ~= 'integer' or type(speed) ~= 'number' then return end

    local zone = Zones[zoneIndex]
    local camera = zone and zone.cameras[cameraIndex]
    if not camera or not (speed > zone.limit and speed < maxSpeed) then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - vector3(camera.x, camera.y, camera.z)) > maxDistance then return end

    local now = GetGameTimer()
    if cooldowns[src] and now - cooldowns[src] < cooldownTime then return end
    cooldowns[src] = now

    if Config.useNDCore then
        fineNDPlayer(src, getFine(zone, speed))
    else
        fineQBPlayer(src, getFine(zone, speed), speed)
    end
end)

AddEventHandler('playerDropped', function()
    cooldowns[source] = nil
end)