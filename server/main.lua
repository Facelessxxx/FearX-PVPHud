local frameworkName = 'standalone'
local qbcore

local function detectFramework()
    if GetResourceState('es_extended') == 'started' then
        frameworkName = 'esx'
    elseif GetResourceState('qbx_core') == 'started' then
        frameworkName = 'qbox'
    elseif GetResourceState('qb-core') == 'started' then
        frameworkName = 'qbcore'
        qbcore = exports['qb-core']:GetCoreObject()
    end
end

detectFramework()

AddEventHandler('onResourceStart', function(res)
    if res == 'es_extended' or res == 'qbx_core' or res == 'qb-core' then
        detectFramework()
    end
end)

local lastGang, manualGang, lastReq, gangSeq, pendingReq = {}, {}, {}, {}, {}

local function started(res)
    return GetResourceState(res) == 'started'
end

local function playerToken(src)
    return GetPlayerIdentifierByType(src, 'license') or GetPlayerName(src)
end

local function normalize(gang)
    if type(gang) == 'table' then
        local name = gang.name or gang.gang
        if type(name) ~= 'string' or name == '' or name == 'none' then return nil end
        local label = gang.label
        return { label = (type(label) == 'string' and label ~= '') and label or name }
    elseif type(gang) == 'string' and gang ~= '' and gang ~= 'none' then
        return { label = gang }
    end
    return nil
end

local function nativeQb(src)
    local pd
    if frameworkName == 'qbox' then
        local ok, player = pcall(function() return exports.qbx_core:GetPlayer(src) end)
        if ok and player then pd = player.PlayerData end
    elseif frameworkName == 'qbcore' then
        local player = qbcore.Functions.GetPlayer(src)
        if player then pd = player.PlayerData end
    end
    local g = pd and pd.gang
    if not g or type(g.name) ~= 'string' or g.name == '' or g.name == 'none' then return nil end
    return {
        label = (type(g.label) == 'string' and g.label ~= '') and g.label or g.name,
        gradeName = g.grade and type(g.grade.name) == 'string' and g.grade.name or nil
    }
end

local adapters = {
    { key = 'turfs', resource = 'FearX-Turfs', resolve = function(src)
        local ok, pg = pcall(function() return exports['FearX-Turfs']:GetPlayerGang(src) end)
        if not ok or type(pg) ~= 'table' or type(pg.gang) ~= 'string' or pg.gang == '' then return nil end
        local label = pg.gang
        local ok2, cfg = pcall(function() return exports['FearX-Turfs']:GetGangConfig(pg.gang) end)
        if ok2 and type(cfg) == 'table' and type(cfg.label) == 'string' and cfg.label ~= '' then
            label = cfg.label
        end
        return { label = label }
    end },
    { key = 'wasabi', resource = 'wasabi_gangs', resolve = function(src)
        local ok, gang = pcall(function() return exports.wasabi_gangs:getPlayerGang(src) end)
        if not ok then return nil end
        return normalize(gang)
    end },
    { key = 'okok', resource = 'okokGangs', resolve = function(src)
        local ok, name = pcall(function() return exports.okokGangs:getPlayerGang(src) end)
        if not ok or type(name) ~= 'string' or name == '' then return nil end
        local ok2, label = pcall(function() return exports.okokGangs:getGangLabel(name) end)
        return { label = (ok2 and type(label) == 'string' and label ~= '') and label or name }
    end },
    { key = 'rcore', resource = 'rcore_gangs', resolve = function(src)
        local ok, gang = pcall(function() return exports.rcore_gangs:GetPlayerGang(src) end)
        if not ok or not gang then
            ok, gang = pcall(function() return exports.rcore_gangs:GetGangOfPlayer(src) end)
        end
        if not ok or not gang then
            ok, gang = pcall(function() return exports.rcore_gangs:GetPlayerGangData(src) end)
        end
        if not ok then return nil end
        return normalize(gang)
    end },
    { key = 'zyke', resource = 'zyke_gangsystem', resolve = function(src)
        local ok, gang = pcall(function() return exports.zyke_gangsystem:GetPlayerGang(src) end)
        if not ok then return nil end
        return normalize(gang)
    end },
    { key = 'lation', resource = 'lation_gangs', resolve = function(src)
        local ok, gang = pcall(function() return exports.lation_gangs:GetPlayerGang(src) end)
        if not ok then return nil end
        return normalize(gang)
    end },
    { key = 'gangs', resource = 'gangs', resolve = function(src)
        local ok, gang = pcall(function() return exports.gangs:getPlayerGangData(src) end)
        if not ok then return nil end
        return normalize(gang)
    end },
    { key = 'bridge', resource = 'fearx_bridge', resolve = function(src)
        local ok, name, label, _, gradeName = pcall(function() return exports.fearx_bridge:GetPlayerGang(src) end)
        if not ok or type(name) ~= 'string' or name == '' or name == 'none' then return nil end
        return {
            label = (type(label) == 'string' and label ~= '') and label or name,
            gradeName = type(gradeName) == 'string' and gradeName or nil
        }
    end },
    { key = 'native', resource = nil, resolve = nativeQb }
}

local function resolveGang(src)
    if manualGang[src] then return manualGang[src] end
    local system = Config.Gang.system or 'auto'
    if system == 'none' then return nil end
    for i = 1, #adapters do
        local a = adapters[i]
        if (system == 'auto' or system == a.key) and (not a.resource or started(a.resource)) then
            local g = a.resolve(src)
            if g and g.label then
                if Config.Gang.showGrade and g.gradeName then
                    return ('%s - %s'):format(g.label, g.gradeName)
                end
                return g.label
            end
        end
    end
    return ''
end

local function pushGang(src, force)
    if not GetPlayerEndpoint(src) then return end
    local token = playerToken(src)
    gangSeq[src] = (gangSeq[src] or 0) + 1
    local seq = gangSeq[src]
    local label = resolveGang(src)
    if label == nil then return end
    if seq ~= gangSeq[src] then return end
    if not GetPlayerEndpoint(src) or playerToken(src) ~= token then return end
    if not force and lastGang[src] == label then return end
    lastGang[src] = label
    TriggerClientEvent('FearX-HudV2:client:gang', src, label)
end

local function requestPush(src)
    local now = os.time()
    if lastReq[src] and now - lastReq[src] < 2 then
        if not pendingReq[src] then
            pendingReq[src] = true
            SetTimeout(2500, function()
                pendingReq[src] = nil
                if GetPlayerEndpoint(src) then
                    lastReq[src] = os.time()
                    pushGang(src, true)
                end
            end)
        end
        return
    end
    lastReq[src] = now
    pushGang(src, true)
end

AddEventHandler('esx:playerLoaded', function(playerId)
    pushGang(playerId, true)
end)

RegisterNetEvent('QBCore:Server:OnPlayerLoaded', function()
    local src = source
    if frameworkName ~= 'qbcore' and frameworkName ~= 'qbox' then return end
    requestPush(src)
end)

RegisterNetEvent('FearX-HudV2:server:refresh', function()
    local src = source
    requestPush(src)
end)

RegisterNetEvent('fearx-turfs:respondGangInvite', function()
    local src = source
    if not started('FearX-Turfs') then return end
    SetTimeout(2000, function()
        if GetPlayerEndpoint(src) then pushGang(src, true) end
    end)
end)

RegisterNetEvent('fearx-turfs:leaveGang', function()
    local src = source
    if not started('FearX-Turfs') then return end
    SetTimeout(2000, function()
        if GetPlayerEndpoint(src) then pushGang(src, true) end
    end)
end)

AddEventHandler('playerDropped', function()
    local src = source
    lastGang[src] = nil
    manualGang[src] = nil
    lastReq[src] = nil
    gangSeq[src] = nil
    pendingReq[src] = nil
end)

exports('RefreshGang', function(src)
    pushGang(src, true)
end)

exports('SetPlayerGang', function(src, label)
    manualGang[src] = type(label) == 'string' and label or nil
    pushGang(src, true)
end)

exports('GetGangLabel', function(src)
    return lastGang[src]
end)

CreateThread(function()
    local interval = Config.Gang.refreshInterval or 10000
    if interval < 1000 then return end
    while true do
        Wait(interval)
        local players = GetPlayers()
        for i = 1, #players do
            pushGang(tonumber(players[i]))
        end
    end
end)
