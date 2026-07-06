local frameworkName = 'standalone'
local esx, qbcore

if GetResourceState('es_extended') == 'started' then
    frameworkName = 'esx'
    esx = exports['es_extended']:getSharedObject()
elseif GetResourceState('qbx_core') == 'started' then
    frameworkName = 'qbox'
elseif GetResourceState('qb-core') == 'started' then
    frameworkName = 'qbcore'
    qbcore = exports['qb-core']:GetCoreObject()
end

local uiReady = false
local loaded = false
local info = { cash = 0, bank = 0, job = 'Unemployed', gang = '' }
local nativeGang, serverGang = '', nil
local hunger, thirst = 100, 100
local lastInfo, lastTick = '', ''

local function pushInfo(force)
    if not uiReady then return end
    local payload = {
        loaded = loaded,
        cash = info.cash,
        bank = info.bank,
        job = info.job,
        gang = info.gang
    }
    local enc = json.encode(payload)
    if not force and enc == lastInfo then return end
    lastInfo = enc
    SendNUIMessage({ action = 'info', data = payload })
end

local function applyEsx(pd)
    if not pd or not pd.accounts then return end
    for i = 1, #pd.accounts do
        local account = pd.accounts[i]
        if account.name == 'money' then
            info.cash = account.money
        elseif account.name == 'bank' then
            info.bank = account.money
        end
    end
    if pd.job then
        info.job = pd.job.label or pd.job.name
    end
    loaded = true
    pushInfo()
end

local function applyQb(pd)
    if not pd or not pd.money then return end
    info.cash = pd.money.cash or 0
    info.bank = pd.money.bank or 0
    if pd.job then
        info.job = pd.job.label or pd.job.name
    end
    if pd.gang and pd.gang.name and pd.gang.name ~= 'none' then
        local label = pd.gang.label or pd.gang.name
        local grade = pd.gang.grade and pd.gang.grade.name
        nativeGang = grade and ('%s - %s'):format(label, grade) or label
    else
        nativeGang = ''
    end
    info.gang = serverGang or nativeGang
    if pd.metadata then
        hunger = math.floor((pd.metadata.hunger or 100) + 0.5)
        thirst = math.floor((pd.metadata.thirst or 100) + 0.5)
    end
    loaded = true
    pushInfo()
end

local function getQbData()
    if frameworkName == 'qbox' then
        return exports.qbx_core:GetPlayerData()
    end
    return qbcore.Functions.GetPlayerData()
end

RegisterNetEvent('FearX-HudV2:client:gang', function(label)
    serverGang = type(label) == 'string' and label or nil
    info.gang = serverGang or nativeGang
    pushInfo()
end)

RegisterNetEvent('fearx-turfs:gangRemoved', function()
    TriggerServerEvent('FearX-HudV2:server:refresh')
end)

RegisterNetEvent('fearx-turfs:reloadData', function()
    TriggerServerEvent('FearX-HudV2:server:refresh')
end)

RegisterNetEvent('fearx-turfs:refreshUI', function()
    TriggerServerEvent('FearX-HudV2:server:refresh')
end)

if frameworkName == 'esx' then
    RegisterNetEvent('esx:playerLoaded', function(pd)
        applyEsx(pd)
        TriggerServerEvent('FearX-HudV2:server:refresh')
    end)

    RegisterNetEvent('esx:setAccountMoney', function(account)
        if account.name == 'money' then
            info.cash = account.money
        elseif account.name == 'bank' then
            info.bank = account.money
        end
        pushInfo()
    end)

    RegisterNetEvent('esx:setJob', function(job)
        info.job = job.label or job.name
        pushInfo()
    end)

    RegisterNetEvent('esx:onPlayerLogout', function()
        loaded = false
        serverGang = nil
        nativeGang = ''
        info.gang = ''
        pushInfo()
    end)

    AddEventHandler('esx_status:onTick', function(status)
        for i = 1, #status do
            local s = status[i]
            if s.name == 'hunger' then
                hunger = math.floor((s.percent or (s.val or 0) / 10000) + 0.5)
            elseif s.name == 'thirst' then
                thirst = math.floor((s.percent or (s.val or 0) / 10000) + 0.5)
            end
        end
    end)
elseif frameworkName == 'qbcore' or frameworkName == 'qbox' then
    RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
        applyQb(getQbData())
        TriggerServerEvent('FearX-HudV2:server:refresh')
    end)

    RegisterNetEvent('QBCore:Player:SetPlayerData', function(pd)
        applyQb(pd)
    end)

    RegisterNetEvent('QBCore:Client:OnJobUpdate', function()
        applyQb(getQbData())
    end)

    RegisterNetEvent('QBCore:Client:OnGangUpdate', function()
        applyQb(getQbData())
        TriggerServerEvent('FearX-HudV2:server:refresh')
    end)

    RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
        loaded = false
        serverGang = nil
        nativeGang = ''
        info.gang = ''
        pushInfo()
    end)

    RegisterNetEvent('hud:client:UpdateNeeds', function(newHunger, newThirst)
        if type(newHunger) == 'number' then hunger = math.floor(newHunger + 0.5) end
        if type(newThirst) == 'number' then thirst = math.floor(newThirst + 0.5) end
    end)
end

CreateThread(function()
    while not uiReady do Wait(100) end
    if frameworkName == 'esx' then
        while not esx.IsPlayerLoaded() do Wait(500) end
        applyEsx(esx.GetPlayerData())
    elseif frameworkName ~= 'standalone' then
        while not LocalPlayer.state.isLoggedIn do Wait(500) end
        applyQb(getQbData())
    end
    TriggerServerEvent('FearX-HudV2:server:refresh')
end)

CreateThread(function()
    local convert = Config.Speed.unit == 'mph' and 2.236936 or 3.6
    while true do
        local sleep = Config.Intervals.foot
        if uiReady then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            local maxHealth = GetEntityMaxHealth(ped) - 100
            if maxHealth <= 0 then maxHealth = 100 end
            local health = math.max(0, GetEntityHealth(ped) - 100)
            local talkingRaw = MumbleIsPlayerTalking(PlayerId())
            local showSpeed = Config.Speed.showOnFoot
            local speed = 0
            if veh ~= 0 then
                showSpeed = true
                speed = math.floor(GetEntitySpeed(veh) * convert + 0.5)
                sleep = Config.Intervals.vehicle
            end
            local weapon = GetSelectedPedWeapon(ped)
            local showAmmo = false
            local clip, reserve = 0, 0
            if weapon ~= `WEAPON_UNARMED` and GetWeaponClipSize(weapon) > 0 then
                showAmmo = true
                local _, inClip = GetAmmoInClip(ped, weapon)
                clip = inClip or 0
                reserve = math.max(0, (GetAmmoInPedWeapon(ped, weapon) or 0) - clip)
                sleep = Config.Intervals.vehicle
            end
            local tick = {
                visible = not IsPauseMenuActive(),
                health = math.floor(math.min(100, health / maxHealth * 100) + 0.5),
                armor = GetPedArmour(ped),
                hunger = hunger,
                thirst = thirst,
                talking = talkingRaw == true or talkingRaw == 1,
                showSpeed = showSpeed,
                speed = speed,
                showAmmo = showAmmo,
                clip = clip,
                reserve = reserve
            }
            local enc = json.encode(tick)
            if enc ~= lastTick then
                lastTick = enc
                SendNUIMessage({ action = 'tick', data = tick })
            end
        end
        Wait(sleep)
    end
end)

RegisterNUICallback('ready', function(_, cb)
    uiReady = true
    SendNUIMessage({
        action = 'init',
        config = {
            order = Config.Status.order,
            colors = Config.Status.colors,
            hideWhenFull = Config.Status.hideWhenFull,
            accent = Config.Accent,
            iconColor = Config.InfoIconColor,
            scale = Config.Scale,
            noGangText = Config.NoGangText,
            logo = {
                enabled = Config.Logo.enabled,
                image = Config.Logo.image,
                position = Config.Logo.position,
                size = Config.Logo.size
            },
            discordPrefix = Config.Discord.prefix,
            discordName = Config.Discord.name,
            speed = {
                unit = Config.Speed.unit,
                max = Config.Speed.max,
                segments = Config.Speed.segments
            }
        }
    })
    pushInfo(true)
    cb('ok')
end)
