local QBCore = exports['qb-core']:GetCoreObject()
local spawnedNPC = nil
local isInDialog = false
local dialogCam = nil
local nextAvailableTime = 0 

RegisterCommand('mdt', function()
    local PlayerData = QBCore.Functions.GetPlayerData()
    
    if PlayerData.job.name == "vinewood" then
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = "open",
            officerName = PlayerData.charinfo.firstname .. " " .. PlayerData.charinfo.lastname
        })
    else
        QBCore.Functions.Notify("Bu tablete erişim yetkiniz yok (Vinewood Job Gerekli).", "error")
    end
end)

RegisterNUICallback('close', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('loginSuccess', function(data, cb)
    TriggerServerEvent('c4pkin-mdt:server:loginLog', data.username)
    cb('ok')
end)

RegisterNetEvent('c4pkin-mdt:client:newNotification', function(data)
    SendNUIMessage({
        action = "newNotification",
        data = data
    })
    QBCore.Functions.Notify("Yeni MDT Bildirimi!", "primary")
end)

-- =========================================================================================
--                                      c4pkin Developments
-- =========================================================================================

local function stopDialogCamera()
    if not isInDialog then return end

    RenderScriptCams(false, true, 1500, true, true)
    
    if dialogCam then
        DestroyCam(dialogCam, false)
        dialogCam = nil
    end

    if spawnedNPC and DoesEntityExist(spawnedNPC) then
        ClearPedTasks(spawnedNPC)
        TaskStartScenarioInPlace(spawnedNPC, "WORLD_HUMAN_GUARD_STAND", 0, true)
    end

    isInDialog = false
end

local function closeDialog()
    if not isInDialog then return end
    
    SendNUIMessage({
        action = 'hideDialog'
    })

    SetNuiFocus(false, false)
    stopDialogCamera()
    
    local playerPed = PlayerPedId()
    FreezeEntityPosition(playerPed, false)
    SetPlayerControl(PlayerId(), true, 0)
    ClearPedTasks(playerPed)
    
    DisplayHud(true)
    DisplayRadar(true)
end

local function handleCloseDialog()
    SetNuiFocus(false, false)
    
    if dialogCam then
        SetCamActive(dialogCam, false)
        RenderScriptCams(false, true, 1000, true, true)
        DestroyCam(dialogCam, false)
        dialogCam = nil
    end
    
    local playerPed = PlayerPedId()
    FreezeEntityPosition(playerPed, false)
    SetPlayerControl(PlayerId(), true, 0)
    ClearPedTasks(playerPed)
    ClearPedTasksImmediately(playerPed)
    
    if spawnedNPC and DoesEntityExist(spawnedNPC) then
        ClearPedTasks(spawnedNPC)
        ClearPedTasksImmediately(spawnedNPC)
        TaskStartScenarioInPlace(spawnedNPC, "WORLD_HUMAN_GUARD_STAND", 0, true)
    end
    
    isInDialog = false
    
    SetTimeout(1100, function()
        RenderScriptCams(false, false, 0, true, false)
    end)
end

local function handleNextDialog()
    print('[CLIENT] handleNextDialog called!')
    SetNuiFocus(false, false)
    
    if dialogCam then
        RenderScriptCams(false, true, 1000, true, true)
        DestroyCam(dialogCam, false)
        dialogCam = nil
    end
    
    local playerPed = PlayerPedId()
    FreezeEntityPosition(playerPed, false)
    SetPlayerControl(PlayerId(), true, 0)
    ClearPedTasks(playerPed)
    
    if spawnedNPC and DoesEntityExist(spawnedNPC) then
        ClearPedTasks(spawnedNPC)
        TaskStartScenarioInPlace(spawnedNPC, "WORLD_HUMAN_GUARD_STAND", 0, true)
    end
    
    isInDialog = false
    
    nextAvailableTime = GetGameTimer() + (30 * 60 * 1000)

    QBCore.Functions.Notify("Bildiriniz gönderildi", "success", 3000)
    TriggerServerEvent('c4pkin-mdt:server:sendNPCAlert')
end

local function startDialogCamera()
    if isInDialog then return end

    local npcCoords = GetEntityCoords(spawnedNPC)
    local npcHeading = GetEntityHeading(spawnedNPC)
    local distance = 1.8 

    local headingRad = math.rad(npcHeading + 180)
    
    local camX = npcCoords.x + math.sin(headingRad) * distance
    local camY = npcCoords.y - math.cos(headingRad) * distance
    local camZ = npcCoords.z + 0.6 

    dialogCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamCoord(dialogCam, camX, camY, camZ)
    
    PointCamAtCoord(dialogCam, npcCoords.x, npcCoords.y, npcCoords.z + 0.6)
    SetCamFov(dialogCam, 30.0)
    
    SetCamActive(dialogCam, true)
    RenderScriptCams(true, true, 1000, true, true)
    
    isInDialog = true
end

local function openDialog()
    if isInDialog then return end
    
    startDialogCamera()
    
    local playerPed = PlayerPedId()
    FreezeEntityPosition(playerPed, true)
    
    local currentTime = GetGameTimer()
    local showNext = true
    local textContent = 'Merhabalar ben Carl, Vinewood Departmanının danışmanıyım! Saha personellerimizle mi görüşmek istiyorsunuz?'

    if currentTime < nextAvailableTime then
        showNext = false
        textContent = 'Şu an polislerimiz yolda, lütfen bekleyiniz.'
    end

    SendNUIMessage({
        action = 'showDialog',
        npcName = 'Carl Axe',
        text = textContent,
        showNextBtn = showNext
    })

    SetNuiFocus(true, true)

    if spawnedNPC and DoesEntityExist(spawnedNPC) then
        TaskPlayAnim(spawnedNPC, "gestures@m@standing@casual", "gesture_hello", 8.0, -8.0, 2000, 48, 0, false, false, false)
    end
end

-- Events
RegisterNetEvent('npc:talk', function()
    if isInDialog then return end
    openDialog()
end)

RegisterNUICallback('closeDialog', function(data, cb)
    handleCloseDialog()
    cb('ok')
end)

RegisterNUICallback('nextDialog', function(data, cb)
    handleNextDialog()
    cb('ok')
end)

local function spawnNPC()
    local model = `cs_solomon` 
    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(100)
    end

    local coords = vector4(610.77, -5.24, 81.76, 256.61)

    spawnedNPC = CreatePed(4, model, coords.x, coords.y, coords.z, coords.w, false, true)
    SetEntityHeading(spawnedNPC, coords.w)
    FreezeEntityPosition(spawnedNPC, true)
    SetEntityInvincible(spawnedNPC, true)
    SetBlockingOfNonTemporaryEvents(spawnedNPC, true)
    TaskStartScenarioInPlace(spawnedNPC, "WORLD_HUMAN_GUARD_STAND", 0, true)

    exports['ox_target']:addLocalEntity(spawnedNPC, {
        {
            name = 'npc_talk',
            event = 'npc:talk',
            icon = 'fas fa-comments',
            label = 'Konuş',
            distance = 2.5
        }
    })
end

CreateThread(function()
    spawnNPC()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if (GetCurrentResourceName() ~= resourceName) then return end
    if spawnedNPC and DoesEntityExist(spawnedNPC) then
        DeleteEntity(spawnedNPC)
    end
end)

CreateThread(function()
    while true do
        Wait(0)
        if isInDialog and IsControlJustPressed(0, 177) then 
            closeDialog()
        end
    end
end)
