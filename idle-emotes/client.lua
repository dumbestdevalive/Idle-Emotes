local isIdleEmotePlaying = false
local lastPosition = vector3(0, 0, 0)
local idleTimer = 0
local currentEmote = nil
local loadedDicts = {}

local function GetPedPosition()
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then return nil end
    return GetEntityCoords(ped)
end

local function CanPlayIdleEmote()
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then return false end
    if IsPedInAnyVehicle(ped, false) then return false end
    if IsPedRagdoll(ped) or IsPedFalling(ped) then return false end
    if IsPedSwimming(ped) or IsPedSwimmingUnderWater(ped) then return false end
    if IsEntityDead(ped) then return false end
    return true
end

local function LoadAnimDict(dict)
    if loadedDicts[dict] then return true end
    if not DoesAnimDictExist(dict) then return false end
    RequestAnimDict(dict)
    local timeout = 0
    while not HasAnimDictLoaded(dict) and timeout < 100 do
        Wait(10)
        timeout = timeout + 1
    end
    if HasAnimDictLoaded(dict) then
        loadedDicts[dict] = true
        return true
    end
    return false
end

local function StopIdleEmote()
    if not isIdleEmotePlaying then return end
    local ped = PlayerPedId()
    if DoesEntityExist(ped) then
        ClearPedTasks(ped)
    end
    isIdleEmotePlaying = false
    currentEmote = nil
end

local function PlayRandomIdleEmote()
    if #Config.Emotes == 0 then return end
    local ped = PlayerPedId()
    if not CanPlayIdleEmote() then return end

    local emote = Config.Emotes[math.random(1, #Config.Emotes)]
    if not LoadAnimDict(emote.dict) then return end

    currentEmote = emote
    isIdleEmotePlaying = true

    local duration = Config.EmoteDuration
    if duration == -1 then duration = 0 end

    TaskPlayAnim(ped, emote.dict, emote.anim, 8.0, -8.0, duration, emote.flag or 1, 0, false, false, false)
end

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local pos = GetPedPosition()

        if pos and CanPlayIdleEmote() then
            local dist = #(pos - lastPosition)
            lastPosition = pos

            if isIdleEmotePlaying then
                if dist > 0.5 then
                    StopIdleEmote()
                elseif Config.EmoteDuration > 0 and currentEmote then
                    if not IsEntityPlayingAnim(ped, currentEmote.dict, currentEmote.anim, 3) then
                        isIdleEmotePlaying = false
                        PlayRandomIdleEmote()
                    end
                end
            else
                if dist < 0.1 then
                    idleTimer = idleTimer + 1
                    if idleTimer >= Config.IdleTimeout then
                        idleTimer = 0
                        PlayRandomIdleEmote()
                    end
                else
                    idleTimer = 0
                end
            end
        else
            if isIdleEmotePlaying then
                StopIdleEmote()
            end
            idleTimer = 0
            if pos then lastPosition = pos end
        end

        Wait(1000)
    end
end)

CreateThread(function()
    while true do
        if isIdleEmotePlaying and not CanPlayIdleEmote() then
            StopIdleEmote()
        end
        Wait(500)
    end
end)
