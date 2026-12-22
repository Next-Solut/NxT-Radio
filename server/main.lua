local NX = nil
local ChannelMembers = {} -- [freqKey] = { [src] = { src = src, name = name } }
local PlayerChannel = {}  -- [src] = freqKey

local function getNX()
    if NX then return NX end
    local ok, obj = pcall(function() return exports['NxT-Base']:GetCoreObject() end)
    if ok and obj then NX = obj end
    return NX
end

local function getPlayer(src)
    local core = getNX()
    if not core then return nil end
    if core.GetPlayer then return core.GetPlayer(src) end
    if core.Players then return core.Players[src] end
    return nil
end

local function getCharName(src)
    local p = getPlayer(src)
    if p and (p.firstname or p.lastname) then
        return ((p.firstname or '') .. ' ' .. (p.lastname or '')):gsub('^%s*(.-)%s*$', '%1')
    end
    return GetPlayerName(src) or ('ID ' .. tostring(src))
end

local function getJob(src)
    local p = getPlayer(src)
    if p and p.job then
        return p.job.name or 'unemployed', tonumber(p.job.grade) or 0
    end
    return 'unemployed', 0
end

local function hasRadioItem(src)
    if not Config.RequireItem then return true end
    local ok, cnt = pcall(function() return exports['NxT-Inventory']:GetItemCount(src, Config.RadioItem or 'radio') end)
    return ok and (tonumber(cnt) or 0) > 0
end

local function canJoinChannel(src, freq)
    local base = math.floor(freq)
    local rule = Config.RestrictedChannels and Config.RestrictedChannels[base]
    if not rule then return true end
    local jobName, grade = getJob(src)
    local minGrade = rule.jobs and rule.jobs[jobName]
    if minGrade ~= nil and grade >= minGrade then
        return true
    end
    return false, rule.label
end

local function broadcastChannel(freqKey)
    if not freqKey then return end
    local members = ChannelMembers[freqKey]
    if not members then return end
    local list = {}
    for _, m in pairs(members) do
        list[#list + 1] = m
    end
    for srcId in pairs(members) do
        TriggerClientEvent('nxt_radio:client:syncMembers', srcId, freqKey, list)
    end
end

local function removeFromCurrentChannel(src)
    local oldKey = PlayerChannel[src]
    if not oldKey then return end
    PlayerChannel[src] = nil
    if ChannelMembers[oldKey] then
        ChannelMembers[oldKey][src] = nil
        if next(ChannelMembers[oldKey]) == nil then
            ChannelMembers[oldKey] = nil
        else
            broadcastChannel(oldKey)
        end
    end
end

RegisterNetEvent('nxt_radio:server:join', function(freq)
    local src = source
    local num = tonumber(freq)
    if not num then return end
    if not hasRadioItem(src) then
        TriggerClientEvent('nxt_radio:client:joinResult', src, false, nil, 'Du benoetigst ein Funkgeraet.')
        return
    end
    if num < Config.MinFrequency or num > Config.MaxFrequency then
        TriggerClientEvent('nxt_radio:client:joinResult', src, false, nil,
            ('Frequenz muss zwischen %.1f und %.1f liegen.'):format(Config.MinFrequency, Config.MaxFrequency))
        return
    end
    local allowed, restrictedLabel = canJoinChannel(src, num)
    if not allowed then
        TriggerClientEvent('nxt_radio:client:joinResult', src, false, nil,
            ('Kanal gesperrt (%s).'):format(restrictedLabel or 'Dienstfunk'))
        return
    end

    local freqKey = Config.AllowDecimals and (math.floor(num * 10 + 0.5) / 10) or math.floor(num)
    removeFromCurrentChannel(src)
    PlayerChannel[src] = freqKey
    ChannelMembers[freqKey] = ChannelMembers[freqKey] or {}
    ChannelMembers[freqKey][src] = { src = src, name = getCharName(src) }

    TriggerClientEvent('nxt_radio:client:joinResult', src, true, freqKey)
    broadcastChannel(freqKey)
end)

RegisterNetEvent('nxt_radio:server:leave', function()
    local src = source
    removeFromCurrentChannel(src)
    TriggerClientEvent('nxt_radio:client:syncMembers', src, nil, {})
end)

AddEventHandler('playerDropped', function()
    removeFromCurrentChannel(source)
end)

RegisterNetEvent('nxt_radio:server:setName', function(customName)
    local src = source
    local clean = tostring(customName or ''):gsub('[<>]', ''):sub(1, 28)
    if clean == '' then clean = getCharName(src) end
    local fk = PlayerChannel[src]
    if fk and ChannelMembers[fk] and ChannelMembers[fk][src] then
        ChannelMembers[fk][src].name = clean
        broadcastChannel(fk)
    end
end)

local Jammers = {}
local JAMMER_FILE = 'data/jammer.json'

local function loadJammers()
    local raw = LoadResourceFile(GetCurrentResourceName(), JAMMER_FILE)
    if raw and raw ~= '' then
        local ok, dec = pcall(json.decode, raw)
        if ok and type(dec) == 'table' then Jammers = dec end
    end
end

local function saveJammers()
    SaveResourceFile(GetCurrentResourceName(), JAMMER_FILE, json.encode(Jammers, { indent = true }), -1)
end

CreateThread(function()
    loadJammers()
end)

RegisterNetEvent('nxt_radio:server:requestJammers', function()
    TriggerClientEvent('nxt_radio:client:syncJammers', source, Jammers)
end)

RegisterNetEvent('nxt_radio:server:placeJammer', function(coords)
    local src = source
    if not Config.Jammer or not Config.Jammer.enabled or not coords then return end
    local id = ('jam_%d_%d'):format(os.time(), math.random(100, 999))
    Jammers[id] = {
        id = id,
        x = coords.x,
        y = coords.y,
        z = coords.z,
        radius = Config.Jammer.radius or 35.0
    }
    saveJammers()
    TriggerClientEvent('nxt_radio:client:syncJammers', -1, Jammers)
end)

RegisterNetEvent('nxt_radio:server:removeJammer', function(id)
    local src = source
    if not Jammers[id] then return end
    Jammers[id] = nil
    saveJammers()
    TriggerClientEvent('nxt_radio:client:syncJammers', -1, Jammers)
end)
