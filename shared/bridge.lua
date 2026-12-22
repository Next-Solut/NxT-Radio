RadioBridge = {}

local function detectFramework()
    if Config.Framework and Config.Framework ~= 'auto' then return Config.Framework end
    if GetResourceState('NxT-Base') == 'started' then return 'nxt' end
    if GetResourceState('qbx_core') == 'started' then return 'qbox' end
    if GetResourceState('qb-core') == 'started' then return 'qb' end
    if GetResourceState('es_extended') == 'started' then return 'esx' end
    return 'standalone'
end

local function detectInventory()
    if Config.Inventory and Config.Inventory ~= 'auto' then return Config.Inventory end
    local candidates = {
        'NxT-Inventory',
        'ox_inventory',
        'qb-inventory',
        'qs-inventory',
        'origen_inventory',
        'tgiann-inventory',
        'codem-inventory'
    }
    for _, res in ipairs(candidates) do
        if GetResourceState(res) == 'started' then return res end
    end
    return 'none'
end

RadioBridge.Framework = detectFramework()
RadioBridge.Inventory = detectInventory()

local isServer = IsDuplicityVersion()

-- Framework helpers (Server)
if isServer then
    local ESX, QBCore, NX = nil, nil, nil

    if RadioBridge.Framework == 'esx' then
        pcall(function() ESX = exports['es_extended']:getSharedObject() end)
    elseif RadioBridge.Framework == 'qb' then
        pcall(function() QBCore = exports['qb-core']:GetCoreObject() end)
    elseif RadioBridge.Framework == 'nxt' then
        pcall(function() NX = exports['NxT-Base']:GetCoreObject() end)
    end

    function RadioBridge.GetPlayerName(src)
        if RadioBridge.Framework == 'nxt' and NX and NX.GetPlayer then
            local p = NX.GetPlayer(src)
            if p and (p.firstname or p.lastname) then
                return ((p.firstname or '') .. ' ' .. (p.lastname or '')):gsub('^%s*(.-)%s*$', '%1')
            end
        elseif RadioBridge.Framework == 'esx' and ESX then
            local xP = ESX.GetPlayerFromId(src)
            if xP and xP.getName then return xP.getName() end
        elseif RadioBridge.Framework == 'qb' and QBCore then
            local p = QBCore.Functions.GetPlayer(src)
            if p and p.PlayerData and p.PlayerData.charinfo then
                local c = p.PlayerData.charinfo
                return ((c.firstname or '') .. ' ' .. (c.lastname or '')):gsub('^%s*(.-)%s*$', '%1')
            end
        elseif RadioBridge.Framework == 'qbox' then
            local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
            if ok and p and p.PlayerData and p.PlayerData.charinfo then
                local c = p.PlayerData.charinfo
                return ((c.firstname or '') .. ' ' .. (c.lastname or '')):gsub('^%s*(.-)%s*$', '%1')
            end
        end
        return GetPlayerName(src) or ('ID ' .. tostring(src))
    end

    function RadioBridge.GetJob(src)
        if RadioBridge.Framework == 'nxt' and NX and NX.GetPlayer then
            local p = NX.GetPlayer(src)
            if p and p.job then return p.job.name or 'unemployed', tonumber(p.job.grade) or 0 end
        elseif RadioBridge.Framework == 'esx' and ESX then
            local xP = ESX.GetPlayerFromId(src)
            if xP and xP.job then return xP.job.name or 'unemployed', tonumber(xP.job.grade) or 0 end
        elseif RadioBridge.Framework == 'qb' and QBCore then
            local p = QBCore.Functions.GetPlayer(src)
            if p and p.PlayerData and p.PlayerData.job then
                local j = p.PlayerData.job
                return j.name or 'unemployed', tonumber(j.grade and j.grade.level) or 0
            end
        elseif RadioBridge.Framework == 'qbox' then
            local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
            if ok and p and p.PlayerData and p.PlayerData.job then
                local j = p.PlayerData.job
                return j.name or 'unemployed', tonumber(j.grade and j.grade.level) or 0
            end
        end
        return 'unemployed', 0
    end

    function RadioBridge.HasItem(src, item)
        if not Config.RequireItem then return true end
        local inv = RadioBridge.Inventory
        if inv == 'NxT-Inventory' then
            local ok, cnt = pcall(function() return exports['NxT-Inventory']:GetItemCount(src, item) end)
            return ok and (tonumber(cnt) or 0) > 0
        elseif inv == 'ox_inventory' then
            local ok, cnt = pcall(function() return exports.ox_inventory:GetItemCount(src, item) end)
            return ok and (tonumber(cnt) or 0) > 0
        elseif inv == 'qs-inventory' then
            local ok, cnt = pcall(function() return exports['qs-inventory']:GetItemTotalAmount(src, item) end)
            return ok and (tonumber(cnt) or 0) > 0
        elseif inv == 'qb-inventory' or inv == 'origen_inventory' or inv == 'tgiann-inventory' or inv == 'codem-inventory' then
            local ok, cnt = pcall(function() return exports[inv]:GetItemByName(src, item) end)
            if ok and type(cnt) == 'table' then return (tonumber(cnt.amount or cnt.count) or 0) > 0 end
        end
        return true
    end
else
    -- Client helpers
    function RadioBridge.HasItem(item)
        if not Config.RequireItem then return true end
        local inv = RadioBridge.Inventory
        if inv == 'NxT-Inventory' then
            local ok, res = pcall(function() return exports['NxT-Inventory']:HasItem(item, 1) end)
            return ok and res == true
        elseif inv == 'ox_inventory' then
            local ok, cnt = pcall(function() return exports.ox_inventory:Search('count', item) end)
            return ok and (tonumber(cnt) or 0) > 0
        elseif inv == 'qs-inventory' then
            local ok, cnt = pcall(function() return exports['qs-inventory']:Search(item) end)
            return ok and (tonumber(cnt) or 0) > 0
        end
        return true
    end

    function RadioBridge.Notify(msg, nType, title)
        local mode = Config.Notify or 'auto'
        nType = nType or 'inform'
        title = title or (L and L('radio_title')) or 'Radio'

        if mode == 'auto' then
            if GetResourceState('NxT-lib') == 'started' then mode = 'nxt'
            elseif GetResourceState('ox_lib') == 'started' then mode = 'ox'
            elseif GetResourceState('okokNotify') == 'started' then mode = 'okok'
            elseif GetResourceState('mythic_notify') == 'started' then mode = 'mythic'
            elseif GetResourceState('qb-core') == 'started' or GetResourceState('qbx_core') == 'started' then mode = 'qb'
            elseif GetResourceState('es_extended') == 'started' then mode = 'esx'
            else mode = 'gta' end
        end

        if mode == 'nxt' then
            pcall(function() exports['NxT-lib']:notify({ title = title, description = msg, type = nType }) end)
        elseif mode == 'ox' then
            pcall(function() exports.ox_lib:notify({ title = title, description = msg, type = nType }) end)
        elseif mode == 'okok' then
            pcall(function() exports['okokNotify']:Alert(title, msg, 4000, nType == 'inform' and 'info' or nType) end)
        elseif mode == 'mythic' then
            pcall(function() exports['mythic_notify']:DoHudText(nType == 'inform' and 'inform' or nType, msg) end)
        elseif mode == 'qb' then
            TriggerEvent('QBCore:Notify', msg, nType == 'inform' and 'primary' or nType)
        elseif mode == 'esx' then
            TriggerEvent('esx:showNotification', msg)
        else
            BeginTextCommandThefeedPost('STRING')
            AddTextComponentSubstringPlayerName(msg)
            EndTextCommandThefeedPostTicker(false, false)
        end
    end
end
