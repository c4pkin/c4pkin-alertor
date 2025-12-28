local QBCore = exports['qb-core']:GetCoreObject()

RegisterNetEvent('c4pkin-mdt:server:loginLog', function(username)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if Player then
        print(string.format("^3[MDT-LOG]^7 %s (ID: %s) MDT sistemine giriş yaptı. Kullanılan Kullanıcı Adı: %s", 
            Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname, 
            src, 
            username
        ))
    end
end)

RegisterNetEvent('c4pkin-mdt:server:sendNPCAlert', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local name = Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname
    
    local notifData = {
        title = "Lobi Mesajı",
        content = string.format("%s lobide bekliyor.", name),
        sender = name
    }

    local players = QBCore.Functions.GetQBPlayers()
    for _, v in pairs(players) do
        if v and v.PlayerData.job.name == "vinewood" then
            TriggerClientEvent('c4pkin-mdt:client:newNotification', v.PlayerData.source, notifData)
        end
    end
end)
