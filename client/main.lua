-- Discord http://discord.gg/FqQFzndxZ4
local catchDistance = 20.0
local nearDistance = 150.0
local mphMultiplier = 2.236936

CreateThread(function()
    if not Config.useBlips then
        return
    end
    for _, info in ipairs(Config.blips) do
        info.blip = AddBlipForCoord(info.x, info.y, info.z)
        SetBlipSprite(info.blip, info.id)
        SetBlipDisplay(info.blip, 4)
        SetBlipScale(info.blip, 0.5)
        SetBlipColour(info.blip, info.colour)
        SetBlipAsShortRange(info.blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentSubstringPlayerName(info.title)
        EndTextCommandSetBlipName(info.blip)
    end
end)

local function checkCameras(ped, vehicle)
    local playerPos = GetEntityCoords(ped)
    local speed = GetEntitySpeed(vehicle) * mphMultiplier
    local wait = 500

    for zoneIndex, zone in ipairs(Zones) do
        for cameraIndex, camera in ipairs(zone.cameras) do
            local distance = #(playerPos - vector3(camera.x, camera.y, camera.z))

            if distance <= catchDistance and speed > zone.limit then
                TriggerServerEvent('mmo-speedcameras:PayBill', zoneIndex, cameraIndex, speed)
                return 5000
            end

            if distance <= nearDistance then
                wait = 50
            end
        end
    end

    return wait
end

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local vehicle = GetVehiclePedIsIn(ped, false)

        if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped then
            Wait(checkCameras(ped, vehicle))
        else
            Wait(500)
        end
    end
end)

RegisterNetEvent('mmo-speedcameras:client:Caught', function()
    SendNUIMessage({
        type = 'caught',
        flash = Config.useFlashingScreen,
        sound = Config.useCameraSound
    })
end)

RegisterNetEvent('mmo-speedcameras:client:SendBillEmail', function(charinfo, travelSpeed, amount)
    local playerPed = PlayerPedId()
    local playerPos = GetEntityCoords(playerPed)
    local street1, street2 = GetStreetNameAtCoord(playerPos.x, playerPos.y, playerPos.z)
    local streetName = GetStreetNameFromHashKey(street1)
    local plate = GetVehicleNumberPlateText(GetVehiclePedIsIn(playerPed, false))
    local gender = charinfo.gender == 1 and "Mrs." or "Mr."

    if street2 ~= 0 then
        streetName = streetName .. " / " .. GetStreetNameFromHashKey(street2)
    end

    local message = string.format(
        "Dear %s %s,<br/><br/>Hereby, we inform you that you have received a speeding ticket on <strong>%s</strong>.<br/><br/>Your driving speed was <strong>%d MPH</strong><br/><br/>Vehicle license plate: <strong>%s</strong>",
        gender, charinfo.lastname, streetName, travelSpeed, plate)

    if amount then
        message = message .. string.format("<br/><br/>Total fine: <strong>$%d</strong><br/>", amount)
    end

    SetTimeout(5000, function()
        TriggerServerEvent('qb-phone:server:sendNewMail', {
            sender = "SAS Traffic Control",
            subject = "Speeding Fine",
            message = message
        })
    end)
end)