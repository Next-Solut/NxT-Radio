local isOpen = false
local currentFreq = nil
local volume = Config.DefaultVolume or 50
local radioProp = nil

local function notify(msg, nType, title)
    if RadioBridge and RadioBridge.Notify then
        RadioBridge.Notify(msg, nType, title)
    else
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(msg)
        EndTextCommandThefeedPostTicker(false, false)
    end
end

local function hasRadioItem()
    if not Config.RequireItem then return true end
    local ok, res = pcall(function() return exports['NxT-Inventory']:HasItem(Config.RadioItem or 'radio', 1) end)
    return ok and res == true
end

local function toggleProp(show)
    if not Config.EnableProp then return end
    local ped = PlayerPedId()
    if show then
        if radioProp and DoesEntityExist(radioProp) then return end
        local dict = 'cellphone@'
        RequestAnimDict(dict)
        local t = GetGameTimer() + 2000
        while not HasAnimDictLoaded(dict) and GetGameTimer() < t do Wait(10) end
        TaskPlayAnim(ped, dict, 'cellphone_text_read_base', 8.0, -8.0, -1, 49, 0, false, false, false)

        local hash = joaat(Config.PropModel or 'prop_cs_hand_radio')
        RequestModel(hash)
        t = GetGameTimer() + 2000
        while not HasModelLoaded(hash) and GetGameTimer() < t do Wait(10) end
        if HasModelLoaded(hash) then
            radioProp = CreateObject(hash, 0.0, 0.0, 0.0, true, true, false)
            AttachEntityToEntity(radioProp, ped, GetPedBoneIndex(ped, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true,
                false, true, 1, true)
        end
    else
        ClearPedSecondaryTask(ped)
        if radioProp and DoesEntityExist(radioProp) then
            DeleteEntity(radioProp)
            radioProp = nil
        end
    end
end

local function setOpen(state)
    if state and not hasRadioItem() then
        notify('Du benoetigst ein Funkgeraet.', 'error', 'Funk')
        return
    end
    isOpen = state
    SetNuiFocus(isOpen, isOpen)
    toggleProp(isOpen)
    SendNUIMessage({
        action = isOpen and 'open' or 'close',
        freq = currentFreq,
        volume = volume,
        presets = Config.Presets,
        minFreq = Config.MinFrequency,
        maxFreq = Config.MaxFrequency,
        showList = Config.ShowMemberList
    })
end

local function disconnectRadio()
    currentFreq = nil
    pcall(function()
        exports['pma-voice']:setRadioChannel(0)
        exports['pma-voice']:setVoiceProperty('radioEnabled', false)
    end)
    TriggerServerEvent('nxt_radio:server:leave')
    SendNUIMessage({ action = 'status', freq = nil, members = {} })
end

RegisterCommand(Config.Command or 'radio', function()
    setOpen(not isOpen)
end, false)

if Config.OpenKey and Config.OpenKey ~= '' then
    RegisterKeyMapping(Config.Command or 'radio', 'Funkgeraet oeffnen/schliessen', 'keyboard', Config.OpenKey)
end

RegisterNetEvent('nxt_inventory:client:onUseItem', function(name)
    if name == (Config.RadioItem or 'radio') then
        setOpen(not isOpen)
    end
end)

RegisterNetEvent('nxt_radio:client:joinResult', function(ok, freqKey, errMsg)
    if not ok then
        notify(errMsg or 'Konnte Kanal nicht betreten.', 'error', 'Funk')
        return
    end
    currentFreq = freqKey
    pcall(function()
        exports['pma-voice']:setVoiceProperty('radioEnabled', true)
        exports['pma-voice']:setRadioChannel(freqKey)
        exports['pma-voice']:setRadioVolume(volume)
    end)
    notify(('Verbunden mit %.1f MHz.'):format(freqKey), 'success', 'Funk')
    SendNUIMessage({ action = 'status', freq = freqKey })
end)

RegisterNetEvent('nxt_radio:client:syncMembers', function(freqKey, members)
    if freqKey ~= currentFreq then return end
    SendNUIMessage({ action = 'members', freq = freqKey, members = members or {} })
end)

RegisterNUICallback('close', function(_, cb)
    cb(1)
    setOpen(false)
end)

RegisterNUICallback('join', function(data, cb)
    cb(1)
    if data and data.freq then
        TriggerServerEvent('nxt_radio:server:join', tonumber(data.freq))
    end
end)

RegisterNUICallback('leave', function(_, cb)
    cb(1)
    disconnectRadio()
    notify('Funkverbindung getrennt.', 'info', 'Funk')
end)

RegisterNUICallback('setVolume', function(data, cb)
    cb(1)
    local v = math.max(0, math.min(100, math.floor(tonumber(data and data.volume) or 50)))
    volume = v
    pcall(function() exports['pma-voice']:setRadioVolume(volume) end)
end)

CreateThread(function()
    while true do
        Wait(3000)
        if currentFreq and not hasRadioItem() then
            disconnectRadio()
            notify('Funkgeraet verloren — Verbindung getrennt.', 'error', 'Funk')
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    toggleProp(false)
    SetNuiFocus(false, false)
    if currentFreq then
        pcall(function() exports['pma-voice']:setRadioChannel(0) end)
    end
end)

RegisterNUICallback('setName', function(data, cb)
    cb(1)
    if data and data.name then
        TriggerServerEvent('nxt_radio:server:setName', tostring(data.name))
    end
end)

local ActiveJammers = {}
local JammerProps = {}
local isJammed = false

local function clearJammerProps()
    for _, ent in pairs(JammerProps) do
        if DoesEntityExist(ent) then DeleteEntity(ent) end
    end
    JammerProps = {}
end

local function spawnJammerProps()
    clearJammerProps()
    if not Config.Jammer or not Config.Jammer.enabled then return end
    local hash = joaat(Config.Jammer.prop or 'prop_radar_01')
    RequestModel(hash)
    local t = GetGameTimer() + 2500
    while not HasModelLoaded(hash) and GetGameTimer() < t do Wait(10) end
    if not HasModelLoaded(hash) then return end
    for id, j in pairs(ActiveJammers) do
        local obj = CreateObject(hash, j.x, j.y, j.z - 1.0, false, false, false)
        FreezeEntityPosition(obj, true)
        PlaceObjectOnGroundProperly(obj)
        JammerProps[id] = obj
    end
end

RegisterNetEvent('nxt_radio:client:syncJammers', function(jammers)
    ActiveJammers = jammers or {}
    spawnJammerProps()
end)

RegisterCommand((Config.Jammer and Config.Jammer.command) or 'jammer', function()
    if not Config.Jammer or not Config.Jammer.enabled then return end
    local ped = PlayerPedId()
    local front = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.2, 0.0)
    TriggerServerEvent('nxt_radio:server:placeJammer', { x = front.x, y = front.y, z = front.z })
    notify('Funk-Jammer platziert.', 'success', 'Jammer')
end, false)

CreateThread(function()
    Wait(1200)
    TriggerServerEvent('nxt_radio:server:requestJammers')
    local promptShown = false
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        local jammedNow = false
        local nearId = nil
        local remDist = (Config.Jammer and Config.Jammer.removeDistance) or 2.2

        for id, j in pairs(ActiveJammers) do
            local d = #(pos - vector3(j.x, j.y, j.z))
            if d <= (j.radius or 35.0) then jammedNow = true end
            if d <= remDist then nearId = id end
        end

        if jammedNow ~= isJammed then
            isJammed = jammedNow
            SendNUIMessage({ action = 'jammed', jammed = isJammed })
            if isJammed and currentFreq then
                pcall(function() exports['pma-voice']:setRadioChannel(0) end)
                notify('Funksignal gestört (Jammer in der Nähe)!', 'error', 'Funk')
            elseif not isJammed and currentFreq then
                pcall(function() exports['pma-voice']:setRadioChannel(currentFreq) end)
                notify('Funksignal wiederhergestellt.', 'success', 'Funk')
            end
        end

        if nearId then
            if not promptShown and GetResourceState('NxT-lib') == 'started' then
                promptShown = true
                pcall(function() exports['NxT-lib']:showTextUI('[E] Jammer entfernen') end)
            end
            if IsControlJustPressed(0, 38) then
                TriggerServerEvent('nxt_radio:server:removeJammer', nearId)
                notify('Jammer entfernt.', 'info', 'Jammer')
                if GetResourceState('NxT-lib') == 'started' then
                    pcall(function() exports['NxT-lib']:hideTextUI() end)
                end
                promptShown = false
            end
            Wait(0)
        else
            if promptShown and GetResourceState('NxT-lib') == 'started' then
                pcall(function() exports['NxT-lib']:hideTextUI() end)
            end
            promptShown = false
            Wait(600)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    clearJammerProps()
end)
