local QBCore = exports['qb-core']:GetCoreObject()
local InvType = Config.CoreSettings.Inventory.Type
local TargetType = Config.CoreSettings.Target.Type
local NotifyType = Config.CoreSettings.Notify.Type
local busy = false

--notification function
local function SendNotify(msg,type,time,title)
    if NotifyType == nil then print("SH_Smoking: NotifyType Not Set in Config.CoreSettings.Notify.Type!") return end
    if not title then title = "Smoking" end
    if not time then time = 5000 end
    if not type then type = 'success' end
    if not msg then print("Notification Sent With No Message.") return end
    if NotifyType == 'qb' then
        QBCore.Functions.Notify(msg,type,time)
    elseif NotifyType == 'okok' then
        exports['okokNotify']:Alert(title, msg, time, type, true)
    elseif NotifyType == 'mythic' then
        exports['mythic_notify']:DoHudText(type, msg)
    elseif NotifyType == 'boii' then
        exports['boii_ui']:notify(title, msg, type, time)
    elseif NotifyType == 'ox' then
        lib.notify({ title = title, description = msg, type = type, duration = time})
    end
end

--blips
CreateThread(function()
    for k, v in pairs(Config.Blips) do
        if v.useblip then
            v.blip = AddBlipForCoord(v.coords.x, v.coords.y, v.coords.z)
            SetBlipSprite(v.blip, v.id)
            SetBlipDisplay(v.blip, 4)
            SetBlipScale(v.blip, v.scale)
            SetBlipColour(v.blip, v.colour)
            SetBlipAsShortRange(v.blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString(v.title)
            EndTextCommandSetBlipName(v.blip)
        end
    end
end)




--use smoking item
function useSmokingItems(itemName)
    local playerPed = PlayerPedId()
    local item = Config.Consumables[itemName]
    if item.returnItem == true then
        TriggerServerEvent('sh_smoking:server:returnItems', item.returned, item.amountReturned)
    end
    if item.stress > 0 then
        TriggerServerEvent('hud:server:RelieveStress', item.stress)
    end
    if item.armour > 0 then
        SetPedArmour(playerPed, GetPedArmour(playerPed) + item.armour)
    end
    if item.damageHealth > 0 then
        SetEntityHealth(playerPed, GetEntityHealth(playerPed) - item.damageHealth)
    end
    if itemName == 'vape' then -- if changing vape item name make sure to change it here also
        TriggerServerEvent('sh_smoking:server:UseVapeJuice') -- triggers chance to remove vape juice on use
    else
        TriggerServerEvent('sh_smoking:server:UseItem', itemName) -- normal item removal
    end
    Wait(500) -- wait timer just to stop the rats that try spam items or remove them from inventory before declaring busy as false and unlocking inventory again
    busy = false
    LockInventory(false)
end


--------------< MANUAL CIGARETTE SYSTEM >-------------
local Cig = Config.Cigarette
local Keys = Cig.Keys
local S = nil            -- active cigarette session (nil = not smoking)
local pending = false    -- waiting for the server to approve a session
local healthAcc = 0.0

-- controls disabled while a cigarette session is active so clicks never shoot / punch
local BlockedControls = { 24, 25, 257, 140, 141, 142, 143, 263, 264, 69, 70, 92 }

local endSession -- forward declaration

local function loadDict(dict)
    if HasAnimDictLoaded(dict) then return true end
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do Wait(0) end
    return HasAnimDictLoaded(dict)
end

local function playClip(ped, c, speed)
    if not loadDict(c.dict) then return end
    TaskPlayAnim(ped, c.dict, c.clip, c.blendIn or 6.0, c.blendOut or -6.0, -1, c.flag or 48, 0.0, false, false, false)
    if speed and speed ~= 1.0 then SetEntityAnimSpeed(ped, c.dict, c.clip, speed) end
end

-- the hand "holding" idle comes from the existing Config.Consumables['cigs'] entry
local function playIdle(ped)
    local it = Config.Consumables['cigs']
    if loadDict(it.dict) then
        TaskPlayAnim(ped, it.dict, it.anim, 4.0, -4.0, -1, it.flags, 0.0, false, false, false)
    end
end

-- every clip this script can play, so they can be blended out smoothly (never a hard cut)
local function softStopAll(ped)
    local list = { Cig.HandPuff, Cig.Cough,
                   { dict = Cig.Give.dict, clip = Cig.Give.giverClip },
                   { dict = Cig.Give.dict, clip = Cig.Give.receiverClip } }
    for _, q in pairs(Cig.Sequences or {}) do list[#list + 1] = q end
    for i = 1, #list do
        local c = list[i]
        if c.dict and c.clip and IsEntityPlayingAnim(ped, c.dict, c.clip, 3) then
            StopAnimTask(ped, c.dict, c.clip, 4.0)
        end
    end
end

-- ===================== HOLD POSES (N key) =====================
-- 0 = no pose, 1..#Cig.Poses = selected pose. Remembered between puffs AND between cigarettes.
local POSE_KVP = 'sh_smoking:holdPose'
local poseIndex = GetResourceKvpInt(POSE_KVP) or 0
if not Cig.Poses or poseIndex < 0 or poseIndex > #Cig.Poses then poseIndex = 0 end

local function currentPose()
    if poseIndex > 0 and Cig.Poses then return Cig.Poses[poseIndex] end
end

local poseToken = 0
-- plays the pose and holds it:
--  * default: the pose clip is FROZEN on its first frame (speed 0) - everything in the upper body stops
--  * P.idle  : a LOOPING idle clip is played instead (NOT frozen), so head / body keep moving naturally
-- left click then plays the full clip (see posePuffCfg) and we come back here
local function playPose(ped)
    local P = currentPose()
    if not P then return false end
    local I = P.idle
    local dict, clip = P.dict, P.clip
    if I then dict, clip = I.dict, I.clip end
    if not loadDict(dict) then return false end
    if not I and not loadDict(P.dict) then return false end
    poseToken = poseToken + 1
    local token = poseToken
    if I then
        TaskPlayAnim(ped, dict, clip, 8.0, -8.0, -1, I.flag or 49, 0.0, false, false, false)
        return true
    end
    TaskPlayAnim(ped, dict, clip, P.blendIn or 8.0, -8.0, -1, P.flag or 49, P.freezeAt or 0.0, false, false, false)
    CreateThread(function()
        local t0 = GetGameTimer()
        while token == poseToken and GetGameTimer() - t0 < 1000
              and not IsEntityPlayingAnim(PlayerPedId(), dict, clip, 3) do Wait(0) end
        if token == poseToken then SetEntityAnimSpeed(PlayerPedId(), dict, clip, 0.0) end
    end)
    return true
end

local function stopPose(ped)
    poseToken = poseToken + 1 -- cancels a pending freeze
    local P = currentPose()
    if not P then return end
    if IsEntityPlayingAnim(ped, P.dict, P.clip, 3) then StopAnimTask(ped, P.dict, P.clip, 3.0) end
    if P.idle and IsEntityPlayingAnim(ped, P.idle.dict, P.idle.clip, 3) then StopAnimTask(ped, P.idle.dict, P.idle.clip, 3.0) end
end

-- true when something must be played again after an action (old hold idle OR a chosen pose)
local function wantsIdle() return Cig.UseHoldIdle or poseIndex > 0 end

-- after any action: either keep the old looping hold-pose (if enabled) or blend everything out
local function restoreIdle(s)
    local ped = PlayerPedId()
    if s.pos == 'hand' and poseIndex > 0 and playPose(ped) then return end
    if Cig.UseHoldIdle and s.pos == 'hand' then playIdle(ped) else softStopAll(ped); stopPose(ped) end
end

-- hand puff timing from the real clip length so the arm always finishes the movement
local function syncHandTiming()
    local H = Cig.HandPuff
    if not H.autoTiming then return end
    if loadDict(H.dict) then
        local ms = math.floor(GetAnimDuration(H.dict, H.clip) * 1000)
        if ms > 0 then
            H.durationMs = math.min(math.max(ms, H.minMs), H.maxMs)
            H.smokeDelayMs = math.floor(H.durationMs * H.smokePct)
        end
    end
end

local function handPose()
    -- a chosen N-pose can carry its own cigarette position, otherwise the usual rules apply
    local P = currentPose()
    if P and P.hold then return P.hold end
    -- with the old hold animation use the original pose, otherwise the tunable Hold pose
    if Cig.UseHoldIdle then return Config.Consumables['cigs'] end
    return Cig.Hold
end

local function attachProp(s, where)
    if not s.prop or not DoesEntityExist(s.prop) then return end
    local ped = PlayerPedId()
    local p
    if where == 'mouth' then p = (s.cfg and s.cfg.mouth) or Cig.Mouth
    elseif where == 'mouthlight' then -- the cigarette in the mouth ONLY while the lighter is used (E after a pack)
        p = (s.cfg and (s.cfg.mouthLight or s.cfg.mouth)) or Cig.MouthLight or Cig.Mouth
    elseif where == 'pack' then p = s.packHold -- /packfit
    else p = (s.cfg and s.cfg.hold) or handPose() end
    AttachEntityToEntity(s.prop, ped, GetPedBoneIndex(ped, p.bone),
        p.pos.x, p.pos.y, p.pos.z, p.rot.x, p.rot.y, p.rot.z,
        true, true, false, true, 1, true)
end

local function uiUpdate(s)
    SendNUIMessage({ action = 'update', remaining = s.remaining, lit = s.stage == 'lit', lightKey = Cig.Labels.Light,
                     giving = s.giving ~= nil, confirmKey = Cig.Labels.Light, cancelKey = Cig.Labels.Give })
end

local function spawnProp(cfg)
    local model = joaat((cfg and cfg.prop) or Config.Consumables['cigs'].prop)
    RequestModel(model)
    local timeout = GetGameTimer() + 3000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(0) end
    if not HasModelLoaded(model) then return nil end
    local c = GetEntityCoords(PlayerPedId())
    local obj = CreateObject(model, c.x, c.y, c.z + 0.2, true, true, false)
    SetModelAsNoLongerNeeded(model)
    if obj == 0 then return nil end
    SetEntityCollision(obj, false, false)
    return obj
end

-- ---------- helpers for the realistic sequences ----------
local function requestModel(name)
    local model = joaat(name)
    if HasModelLoaded(model) then return model end
    RequestModel(model)
    local timeout = GetGameTimer() + 3000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(0) end
    return HasModelLoaded(model) and model or nil
end

-- creates a networked prop and attaches it IN THE SAME FRAME, so it never shows up anywhere else first
local function createAttached(modelName, bone, pos, rot)
    local model = requestModel(modelName)
    if not model then return nil end
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    local obj = CreateObject(model, c.x, c.y, c.z, true, true, false)
    if obj == 0 then return nil end
    SetEntityCollision(obj, false, false)
    AttachEntityToEntity(obj, ped, GetPedBoneIndex(ped, bone), pos.x, pos.y, pos.z, rot.x, rot.y, rot.z,
        true, true, false, true, 1, true)
    return obj
end

local function spawnCigarette(cfg)
    local p = (cfg and cfg.hold) or handPose()
    return createAttached((cfg and cfg.prop) or Config.Consumables['cigs'].prop, p.bone, p.pos, p.rot)
end

local function deletePack(s)
    if s.packProp and DoesEntityExist(s.packProp) then DeleteEntity(s.packProp) end
    s.packProp = nil
end

local function deleteLighter(s)
    if s.lighter and DoesEntityExist(s.lighter) then DeleteEntity(s.lighter) end
    s.lighter = nil
end

local function attachLighter(s)
    if not s.lighter or not DoesEntityExist(s.lighter) then return end
    local L, ped = Cig.Lighter, PlayerPedId()
    AttachEntityToEntity(s.lighter, ped, GetPedBoneIndex(ped, L.bone), L.pos.x, L.pos.y, L.pos.z,
        L.rot.x, L.rot.y, L.rot.z, true, true, false, true, 1, true)
end

-- the flame is a game particle on the lighter prop (looped, stopped after the given time)
local function playFlame(obj, durationMs)
    local F = Cig.Lighter.flame
    if not obj or obj == 0 or not DoesEntityExist(obj) then return end
    if not HasNamedPtfxAssetLoaded(F.asset) then
        RequestNamedPtfxAsset(F.asset)
        local t = GetGameTimer() + 2000
        while not HasNamedPtfxAssetLoaded(F.asset) and GetGameTimer() < t do Wait(0) end
    end
    UseParticleFxAssetNextCall(F.asset)
    local fx = StartParticleFxLoopedOnEntity(F.name, obj, F.offset.x, F.offset.y, F.offset.z,
        0.0, 0.0, 0.0, F.scale, false, false, false)
    SetTimeout(durationMs, function()
        StopParticleFxLooped(fx, false)
        RemoveParticleFx(fx, false)
    end)
    local g = Cig.Lighter.glow
    if g and g.enabled then
        local untilMs = GetGameTimer() + durationMs
        CreateThread(function() -- only runs while the flame burns (about a second)
            while GetGameTimer() < untilMs and DoesEntityExist(obj) do
                local p = GetOffsetFromEntityInWorldCoords(obj, F.offset.x, F.offset.y, F.offset.z)
                DrawLightWithRange(p.x, p.y, p.z, g.r, g.g, g.b, g.range, g.intensity)
                Wait(0)
            end
        end)
    end
    return fx
end

local function stopFlame(s)
    if s.flameFx then
        StopParticleFxLooped(s.flameFx, false)
        RemoveParticleFx(s.flameFx, false)
        s.flameFx = nil
    end
end

-- exhale smoke on any ped (local particle, so every nearby client runs this)
local function spawnSmoke(ped, cfg)
    local sm = cfg or Cig.Smoke
    if not DoesEntityExist(ped) then return end
    if not HasNamedPtfxAssetLoaded(sm.asset) then
        RequestNamedPtfxAsset(sm.asset)
        local timeout = GetGameTimer() + 2000
        while not HasNamedPtfxAssetLoaded(sm.asset) and GetGameTimer() < timeout do Wait(0) end
    end
    UseParticleFxAssetNextCall(sm.asset)
    local fx = StartParticleFxLoopedOnEntityBone(sm.name, ped, sm.offset.x, sm.offset.y, sm.offset.z,
        0.0, 0.0, 0.0, GetPedBoneIndex(ped, sm.bone), sm.scale, false, false, false)
    SetTimeout(sm.durationMs, function()
        StopParticleFxLooped(fx, false)
        RemoveParticleFx(fx, false)
    end)
end

-- one puff animation: inhale then exhale. A newer puff bumps s.token and takes over.
local function runPuffAnim(s, pcfg, speed)
    s.token = s.token + 1
    local token = s.token
    if s.pos == 'mouth' then return end -- cigarette already in the mouth: hand stays down, only smoke + bar
    if pcfg.clip then -- ONE full clip (hand -> mouth -> drag -> back down)
        -- SEAMLESS (Poses[n].seamless = true): the pose and the puff are the SAME clip. Re-tasking it makes the arms
        -- drop for a split second (at the start of the click and again at the end). So the clip that is already
        -- frozen on the ped is just un-frozen (speed 1), plays through, and is frozen again on the pose frame.
        local P = currentPose()
        if P and P.seamless and not P.idle and not P.puff and pcfg.dict == P.dict and pcfg.clip == P.clip then
            local ped = PlayerPedId()
            if IsEntityPlayingAnim(ped, P.dict, P.clip, 3) then
                poseToken = poseToken + 1 -- cancels any pending freeze from playPose
                local at = P.freezeAt or 0.0
                local spd = speed or 1.0
                SetEntityAnimCurrentTime(ped, P.dict, P.clip, at)
                SetEntityAnimSpeed(ped, P.dict, P.clip, spd)
                CreateThread(function()
                    Wait(math.floor(pcfg.durationMs / spd))
                    if S ~= s or s.token ~= token then return end
                    local pp = PlayerPedId()
                    if IsEntityPlayingAnim(pp, P.dict, P.clip, 3) then
                        SetEntityAnimCurrentTime(pp, P.dict, P.clip, at)
                        SetEntityAnimSpeed(pp, P.dict, P.clip, 0.0) -- frozen on the pose frame again, no re-task
                    else
                        restoreIdle(s)
                    end
                end)
                return
            end
        end
        CreateThread(function()
            playClip(PlayerPedId(), pcfg, speed)
            Wait(math.max(math.floor(pcfg.durationMs / speed) - (pcfg.overlapMs or 0), 0))
            if S ~= s or s.token ~= token then return end
            restoreIdle(s)
        end)
        return
    end
    CreateThread(function()
        playClip(PlayerPedId(), pcfg.inhale, speed)
        Wait(math.floor(pcfg.inhaleMs / speed))
        if S ~= s or s.token ~= token then return end
        playClip(PlayerPedId(), pcfg.exhale, speed)
        Wait(math.floor(pcfg.exhaleMs / speed))
        if S ~= s or s.token ~= token then return end
        restoreIdle(s)
    end)
end

-- puff clip that belongs to the chosen pose (Poses[n].puff). Timing is read from the real clip length.
local posePuffCache = {}
local function posePuffCfg(P)
    local pf = P.puff or { dict = P.dict, clip = P.clip } -- default: play the pose's own clip, start to end
    local cached = posePuffCache[P]
    if cached then return cached end
    local ms = pf.durationMs or 4000
    if loadDict(pf.dict) then
        local d = math.floor(GetAnimDuration(pf.dict, pf.clip) * 1000)
        if d > 0 then ms = math.min(math.max(d, pf.minMs or 1500), pf.maxMs or 9000) end
        cached = {
            dict = pf.dict, clip = pf.clip,
            flag = pf.flag or 50,               -- 50 = upper body + secondary + HOLD LAST FRAME (arm never drops at the end)
            blendIn = pf.blendIn or 50.0, blendOut = pf.blendOut or -4.0, -- blendIn 50 = instant: no gap where the arm drops
            overlapMs = pf.overlapMs or 300,    -- the pose starts blending back in this many ms BEFORE the clip ends
            durationMs = ms,
            smokeDelayMs = math.floor(ms * (pf.smokePct or Cig.HandPuff.smokePct or 0.5)),
        }
        posePuffCache[P] = cached
        return cached
    end
    return Cig.HandPuff -- clip could not load: fall back to the normal puff
end

local function puffCfg(kind)
    if kind == 'fast' then return Cig.FastPuff end
    if kind == 'hand' then
        local P = currentPose()
        if P then return posePuffCfg(P) end -- left click = the full pose animation
        return Cig.HandPuff
    end
    return Cig.NormalPuff
end

local function puff(s, kind, speed)
    local pcfg = puffCfg(kind)
    local now = GetGameTimer()
    local delay
    if kind == 'fast' then
        s.busyUntil = now + pcfg.minIntervalMs
        delay = math.floor(pcfg.inhaleMs / speed)
    elseif kind == 'hand' then
        s.busyUntil = now + math.floor(pcfg.durationMs / speed)
        delay = math.floor(pcfg.smokeDelayMs / speed)
    else
        s.busyUntil = now + math.floor((pcfg.inhaleMs + pcfg.exhaleMs) / speed)
        delay = math.floor(pcfg.inhaleMs / speed)
    end
    TriggerServerEvent('sh_smoking:server:puff', kind, speed, delay)
    runPuffAnim(s, pcfg, speed)
end

local function startCough(s)
    local C = Cig.Cough
    local now = GetGameTimer()
    s.recent = {}
    s.coughReadyAt = now + C.cooldownMs
    s.token = s.token + 1
    local token = s.token
    local dur = 2500
    if loadDict(C.dict) then
        dur = math.floor(GetAnimDuration(C.dict, C.clip) * 1000)
    end
    dur = math.min(math.max(dur, C.minMs), C.maxMs)
    s.busyUntil = now + dur -- no puffs while coughing
    playClip(PlayerPedId(), C, 1.0)
    CreateThread(function()
        Wait(dur)
        if S ~= s or s.token ~= token then return end
        restoreIdle(s)
    end)
end

local function fastPuff(s)
    local F = Cig.FastPuff
    local now = GetGameTimer()
    if s.pos ~= 'mouth' then return end -- quick puffs only with the cigarette in the mouth
    if now < s.busyUntil then return end
    local gap = now - s.lastFast
    s.lastFast = now
    local speed = math.min(math.max(F.referenceIntervalMs / math.max(gap, F.minIntervalMs), 1.0), F.maxSpeed)
    puff(s, 'fast', speed)

    -- too many quick puffs in a short time -> cough
    local C = Cig.Cough
    if C and C.enabled then
        local recent, keep = s.recent or {}, {}
        recent[#recent + 1] = now
        for i = 1, #recent do
            if now - recent[i] <= C.windowMs then keep[#keep + 1] = recent[i] end
        end
        s.recent = keep
        if #keep >= C.puffs and now >= (s.coughReadyAt or 0) then startCough(s) end
    end
end

local function togglePositionLegacy(s)
    local ped = PlayerPedId()
    local target = (s.pos == 'hand') and 'mouth' or 'hand'
    local M = Cig.Move
    s.token = s.token + 1 -- cancels any running puff animation thread
    s.busyUntil = GetGameTimer() + M.totalMs
    local clip = M.dict and M or Cig.HandPuff
    playClip(ped, { dict = clip.dict, clip = clip.clip, flag = M.flag or 48 }, 1.0)
    CreateThread(function()
        Wait(M.swapMs)
        if S ~= s then return end
        attachProp(s, target)
        s.pos = target
        Wait(math.max(M.totalMs - M.swapMs, 0))
        if S ~= s then return end
        restoreIdle(s)
    end)
end

local function lightCigaretteLegacy(s)
    local L = Cig.Light
    s.stage = 'lighting'
    s.token = s.token + 1
    local dur = 2500
    if loadDict(L.dict) then
        dur = math.floor(GetAnimDuration(L.dict, L.clip) * 1000)
    end
    dur = math.min(math.max(dur, L.minMs), L.maxMs)
    s.busyUntil = GetGameTimer() + dur
    playClip(PlayerPedId(), L, 1.0)
    CreateThread(function()
        Wait(dur)
        if S ~= s or s.stage ~= 'lighting' then return end
        TriggerServerEvent('sh_smoking:server:light') -- server confirms with ...:client:lit
        Wait(4000) -- safety: no answer from the server -> allow trying again
        if S == s and s.stage == 'lighting' then
            s.stage = 'unlit'
            s.busyUntil = 0
            restoreIdle(s)
        end
    end)
end

-- ====================== REALISTIC SEQUENCES ======================
-- One clip per sequence. Props are moved only when the hand has REALLY reached the pocket / mouth / lighter
-- (measured from the ped's bones every frame). The clip phase is only the earliest / fallback limit.
local Actions = {}
local debugSeq = false
local HandBones = { R = 28422, L = 60309 } -- PH_R_Hand / PH_L_Hand

local function resolveHand(h)
    if h == 'cig' then return Cig.CigHand end
    if h == 'lighter' then return Cig.Lighter.hand end
    return h or 'R'
end

local function handPos(ped, h)
    return GetPedBoneCoords(ped, HandBones[resolveHand(h)] or HandBones.R, 0.0, 0.0, 0.0)
end

local function targetPos(ped, t)
    if t == 'mouth' then return GetPedBoneCoords(ped, Cig.Mouth.bone, 0.0, 0.0, 0.0) end
    local o = Cig.Pockets[t]
    if o then return GetOffsetFromEntityInWorldCoords(ped, o.x, o.y, o.z) end
end

local function eventReady(ped, ev, phase)
    if phase < (ev.at or 0.0) then return false end
    if not ev.target then return true end
    if phase >= (ev.latest or 1.0) then return true end -- fallback: never get stuck
    local tp = targetPos(ped, ev.target)
    if not tp then return true end
    local hp = handPos(ped, ev.hand)
    if ev.zOnly then return math.abs(hp.z - tp.z) <= (ev.within or 0.15) end -- only the height must match
    return #(hp - tp) <= (ev.within or 0.15)
end

local function drawDebug(txt, line)
    SetTextFont(4)
    SetTextScale(0.0, 0.36)
    SetTextColour(255, 255, 255, 235)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(txt)
    EndTextCommandDisplayText(0.02, 0.40 + (line or 0) * 0.025)
end

function Actions.cigShow(s)
    if not s.prop then s.prop = spawnCigarette(s.cfg) end
    s.pos = 'hand'
end
function Actions.cigMouth(s) attachProp(s, 'mouth'); s.pos = 'mouth' end
-- cigarette PACK sequence (Config.Cigarette.Sequences.PackDraw)
function Actions.packShow(s)
    if s.packProp and DoesEntityExist(s.packProp) then return end
    local pc = s.pack and Config.Consumables[s.pack]
    if not pc then return end
    local h = pc.hold or { bone = pc.bone, pos = pc.pos, rot = pc.rot }
    s.packProp = createAttached(pc.prop, h.bone, h.pos, h.rot)
end
function Actions.packCigMouth(s)
    if not s.prop then s.prop = spawnCigarette(s.cfg) end
    attachProp(s, 'mouth')
    s.pos = 'mouth'
end
function Actions.packHide(s) deletePack(s) end
function Actions.cigHand(s) attachProp(s, 'hand'); s.pos = 'hand' end
function Actions.lighterShow(s)
    if s.lighter then return end
    local L = Cig.Lighter
    s.lighter = createAttached(L.model, L.bone, L.pos, L.rot)
end
function Actions.flameOn(s)
    if not s.lighter then return end
    local dur = Cig.Lighter.flameMs
    s.flameFx = playFlame(s.lighter, dur) -- owner: immediately
    local netId = NetworkGetNetworkIdFromEntity(s.lighter)
    if netId and netId ~= 0 then TriggerServerEvent('sh_smoking:server:flame', netId, dur) end -- everybody else
end
function Actions.lighterHide(s) stopFlame(s); deleteLighter(s) end

-- /cigscan: measures where the hands are during a clip, so the sequence can be set up exactly
local function printScan(name, rec)
    local best = {}
    for _, r in ipairs(rec) do
        for k, v in pairs(r.d) do
            if not best[k] or v < best[k].d then best[k] = { d = v, p = r.phase } end
        end
    end
    local keys = { 'R>mouth', 'L>mouth', 'R>pocketCig', 'L>pocketCig', 'R>pocketLighter', 'L>pocketLighter' }
    local out = { ('[cigscan] %s  (closest distance in cm and the clip phase where it happens)'):format(name) }
    for _, k in ipairs(keys) do
        if best[k] then out[#out + 1] = ('  %-16s %5.1f cm  at phase %.2f'):format(k, best[k].d * 100, best[k].p) end
    end
    out[#out + 1] = '  phase   ' .. table.concat(keys, '  ')
    local lastBucket = -1
    for _, r in ipairs(rec) do
        local b = math.floor(r.phase * 20)
        if b ~= lastBucket then
            lastBucket = b
            local cols = {}
            for _, k in ipairs(keys) do cols[#cols + 1] = ('%5.0f'):format((r.d[k] or 0) * 100) end
            out[#out + 1] = ('  %.2f    %s'):format(r.phase, table.concat(cols, '  '))
        end
    end
    print(table.concat(out, '\n'))
    SendNotify('Scan finished - open the F8 console and send me the [cigscan] lines', 'success', 7000)
end

local function runSequence(s, name, onDone, scan)
    local q = Cig.Sequences[name]
    s.seqId = (s.seqId or 0) + 1
    local id = s.seqId
    s.busyUntil = math.huge -- nothing else can start until the sequence is finished
    CreateThread(function()
        local ped = PlayerPedId()
        local dict = q.dict or Cig.HandPuff.dict
        local clip = q.clip or Cig.HandPuff.clip
        local ok = false
        if loadDict(dict) then
            local from, to, rate = q.from or 0.0, q.to or 1.0, q.rate or 1.0
            TaskPlayAnim(ped, dict, clip, q.blendIn or 6.0, q.blendOut or -6.0, -1, q.flag or 48, from, false, false, false)
            if rate ~= 1.0 then SetEntityAnimSpeed(ped, dict, clip, rate) end
            local t0 = GetGameTimer()
            while not IsEntityPlayingAnim(ped, dict, clip, 3) and GetGameTimer() - t0 < 800 do Wait(0) end
            local len = GetAnimDuration(dict, clip) * 1000
            if len < 500 then len = 6000 end
            local slowest = math.min(rate, q.slowRate or rate)
            local deadline = GetGameTimer() + math.floor(len * math.max(to - from, 0.05) / slowest) + 2500
            local evs = q.events or {}
            local idx, lastFire = 1, nil
            local curRate, tailUntil = rate, nil
            local rec = scan and {} or nil
            while true do
                if S ~= s or s.seqId ~= id then return end -- aborted: endSession removes every prop
                ped = PlayerPedId()
                local phase = GetEntityAnimCurrentTime(ped, dict, clip)
                local now = GetGameTimer()
                if scan then
                    local d = {}
                    for _, h in ipairs({ 'R', 'L' }) do
                        local hp = handPos(ped, h)
                        for _, t in ipairs({ 'mouth', 'pocketCig', 'pocketLighter' }) do
                            d[h .. '>' .. t] = #(hp - targetPos(ped, t))
                        end
                    end
                    rec[#rec + 1] = { phase = phase, d = d }
                else
                    while evs[idx] and eventReady(ped, evs[idx], phase) do
                        local act = Actions[evs[idx].act]
                        if act then act(s, q) end
                        if debugSeq then print(('[cigseq] %s fired at phase %.2f'):format(evs[idx].act, phase)) end
                        idx = idx + 1
                        lastFire = now
                    end
                end
                -- slower speed only for the first part (hand -> mouth), normal `rate` afterwards
                if not scan and q.slowRate and q.slowUntilEvent then
                    if idx > q.slowUntilEvent and not tailUntil then tailUntil = now + (q.slowTailMs or 0) end
                    local want = (idx <= q.slowUntilEvent or now < tailUntil) and q.slowRate or rate
                    if want ~= curRate then
                        SetEntityAnimSpeed(ped, dict, clip, want)
                        curRate = want
                    end
                end
                if debugSeq then
                    local nxt = evs[idx]
                    drawDebug(('%s  phase %.2f -> %.2f   next: %s'):format(name, phase, to, nxt and nxt.act or '-'), 0)
                    local hp = handPos(ped, 'R')
                    drawDebug(('R hand: mouth %.0f cm | pocketCig %.0f cm | pocketLighter %.0f cm'):format(
                        #(hp - targetPos(ped, 'mouth')) * 100, #(hp - targetPos(ped, 'pocketCig')) * 100,
                        #(hp - targetPos(ped, 'pocketLighter')) * 100), 1)
                end
                if phase >= to or not IsEntityPlayingAnim(ped, dict, clip, 3) or now > deadline then break end
                -- e.g. the pocket draw: once the cigarette is out, never let the hand continue up to the mouth
                if q.stopNear and lastFire and #(handPos(ped, q.stopNear.hand or 'cig') - targetPos(ped, q.stopNear.target)) <= q.stopNear.within then break end
                -- everything done -> let the arm go (smooth blend out) after a short hold
                if not scan and lastFire and idx > #evs and q.finishHoldMs and now - lastFire >= q.finishHoldMs then break end
                Wait(0)
            end
            if not scan then -- never leave a prop half way: run every action that has not happened yet
                for i = idx, #evs do
                    local act = Actions[evs[i].act]
                    if act then act(s, q) end
                end
            end
            StopAnimTask(ped, dict, clip, 4.0) -- smooth blend out
            if scan then printScan(name, rec) end
            ok = true
        end
        if S ~= s or s.seqId ~= id then return end
        s.busyUntil = 0
        if onDone then onDone(ok) end
    end)
end

-- R: hand -> mouth, or the hand reaches up, takes it out of the mouth and brings it down
local function togglePosition(s)
    if not Cig.RealisticSequences then return togglePositionLegacy(s) end
    runSequence(s, (s.pos == 'hand') and 'MoveIn' or 'MoveOut', function()
        if wantsIdle() then restoreIdle(s) end
    end)
end

-- E: cigarette to the mouth, lighter out of the pocket, flame, lighter back into the pocket, cigarette back to the hand
local function lightCigarette(s)
    if not Cig.RealisticSequences then return lightCigaretteLegacy(s) end
    s.stage = 'lighting'
    s.token = s.token + 1
    -- cigarette already in the mouth (it came out of a pack): the cigarette stays there, only the lighter is used
    local LM = Cig.Sequences.LightMouth
    local inMouth = s.pos == 'mouth' and LM and LM.enabled
    if inMouth then attachProp(s, 'mouthlight') end -- own position for the lighting moment (/lightfit)
    runSequence(s, inMouth and 'LightMouth' or 'Light', function(ok)
        if not ok then
            deleteLighter(s)
            local back = inMouth and 'mouth' or 'hand'
            attachProp(s, back)
            s.pos, s.stage = back, 'unlit'
            return
        end
        if inMouth then attachProp(s, 'mouth') end -- lighting is over: normal mouth position again
        TriggerServerEvent('sh_smoking:server:light') -- server confirms with ...:client:lit
        CreateThread(function()
            Wait(4000) -- safety: no answer from the server -> allow trying again
            if S == s and s.stage == 'lighting' then
                s.stage = 'unlit'
                s.busyUntil = 0
            end
        end)
    end)
end

-- ---------- giving the cigarette to another player ----------
local function nearestPlayer()
    local myId = PlayerId()
    local myCoords = GetEntityCoords(PlayerPedId())
    local bestId, bestPed, bestDist
    for _, id in ipairs(GetActivePlayers()) do
        if id ~= myId then
            local ped = GetPlayerPed(id)
            if DoesEntityExist(ped) and not IsEntityDead(ped) then
                local d = #(GetEntityCoords(ped) - myCoords)
                if d <= Cig.Give.range and (not bestDist or d < bestDist) then
                    bestId, bestPed, bestDist = id, ped, d
                end
            end
        end
    end
    if not bestId then return nil end
    return GetPlayerServerId(bestId), bestPed
end

local function cancelGive(s)
    s.giving = nil
    uiUpdate(s)
end

local function startGive(s)
    local sid, ped = nearestPlayer()
    if not sid then return SendNotify(Config.Language.Notifications.GiveNoOne, 'error', 2500) end
    s.giving = { target = sid, ped = ped, expires = GetGameTimer() + Cig.Give.timeoutMs, nextScan = 0 }
    uiUpdate(s)
end

-- runs every frame ONLY while the give arrow is shown
local function updateGive(s)
    local g, G = s.giving, Cig.Give
    local now = GetGameTimer()
    if now > g.expires then return cancelGive(s) end
    if now >= g.nextScan then
        g.nextScan = now + 250
        local sid, ped = nearestPlayer()
        if not sid then
            cancelGive(s)
            return SendNotify(Config.Language.Notifications.GiveNoOne, 'error', 2500)
        end
        g.target, g.ped = sid, ped
    end
    local head = GetPedBoneCoords(g.ped, 31086, 0.0, 0.0, 0.0)
    local m = G.marker
    DrawMarker(m.type, head.x, head.y, head.z + m.height, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        m.scale, m.scale, m.scale, m.r, m.g, m.b, m.a, true, false, 2, true, nil, nil, false)
end

local function confirmGive(s)
    local g, G = s.giving, Cig.Give
    s.giving = nil
    s.ending = true   -- blocks every input while handing it over
    s.giveSent = true
    uiUpdate(s)
    local ped = PlayerPedId()
    if loadDict(G.dict) then
        TaskPlayAnim(ped, G.dict, G.giverClip, 8.0, -8.0, G.animMs, 48, 0.0, false, false, false)
    end
    CreateThread(function()
        Wait(G.animMs)
        if S ~= s then return end
        TriggerServerEvent('sh_smoking:server:give', g.target) -- server answers with ...:client:gave / giveDenied
        Wait(4000) -- safety: no answer from the server -> take the cigarette back
        if S == s and s.giveSent then
            s.giveSent, s.ending = nil, false
            restoreIdle(s)
            uiUpdate(s)
        end
    end)
end

-- N: next pose (1 > 2 > ... > off). Only while nothing else is animating.
local function cyclePose(s)
    local list = Cig.Poses
    if not list or #list == 0 then return end
    local ped = PlayerPedId()
    stopPose(ped)
    poseIndex = poseIndex + 1
    if poseIndex > #list then poseIndex = 0 end
    SetResourceKvpInt(POSE_KVP, poseIndex)
    attachProp(s, s.pos) -- cigarette follows the new pose's hold position
    if s.pos == 'hand' then
        if poseIndex > 0 then playPose(ped) else softStopAll(ped) end
    end
    local P = currentPose()
    SendNotify(P and ('Pose: ' .. (P.label or poseIndex)) or 'Pose: off', 'primary', 1500)
end

local function handleInput(s)
    local now = GetGameTimer()
    -- N works any time the cigarette is idle (not mid-animation, not giving)
    if Keys.Pose and not s.giving and now >= s.busyUntil and (s.stage == 'unlit' or s.stage == 'lit')
       and IsDisabledControlJustPressed(0, Keys.Pose) then
        cyclePose(s)
        return
    end
    if s.stage == 'unlit' then
        if IsDisabledControlJustPressed(0, Keys.Light) then lightCigarette(s) end
    elseif s.stage == 'lit' then
        if s.giving then
            if IsDisabledControlJustPressed(0, Keys.Light) then
                confirmGive(s)
            elseif IsDisabledControlJustPressed(0, Keys.Give) then
                cancelGive(s)
            end
        elseif IsDisabledControlJustPressed(0, Keys.Fast) then -- LEFT CLICK is the only puff button
            if s.pos == 'hand' then
                if now >= s.busyUntil then puff(s, 'hand', 1.0) end -- in the hand: one slow, full puff
            else
                fastPuff(s) -- in the mouth: click fast = puff fast
            end
        elseif IsDisabledControlJustPressed(0, Keys.Position) then
            if now >= s.busyUntil then togglePosition(s) end
        elseif IsDisabledControlJustPressed(0, Keys.Give) then
            if now >= s.busyUntil then startGive(s) end
        end
    end
    if IsControlJustPressed(0, Keys.Throw) then endSession(true) end
end

local cigFitFrame -- forward declaration (cigar fitting tool, defined further down)

-- input loop only exists while a cigarette session is active
local function startInputLoop(s)
    CreateThread(function()
        while S == s do
            Wait(0)
            local ped = PlayerPedId()
            if IsEntityDead(ped) then endSession(false) break end
            for i = 1, #BlockedControls do DisableControlAction(0, BlockedControls[i], true) end
            DisableControlAction(0, Keys.Position, true)
            DisableControlAction(0, Keys.Give, true)
            if Keys.Pose then DisableControlAction(0, Keys.Pose, true) end
            if s.stage ~= 'lit' or s.giving then DisableControlAction(0, Keys.Light, true) end
            if s.giving and not s.ending then updateGive(s) end
            if s.fit and cigFitFrame then
                cigFitFrame(s) -- /cigarfit is active: the normal keys are paused
            elseif not s.ending and not IsNuiFocused() and not IsPauseMenuActive() then
                handleInput(s)
            end
        end
    end)
end

endSession = function(thrown, silent)
    local s = S
    if not s then return end
    S = nil -- stops every loop/thread belonging to this session
    SendNUIMessage({ action = 'hide' })
    local ped = PlayerPedId()
    softStopAll(ped)
    stopPose(ped)
    local it = Config.Consumables['cigs']
    StopAnimTask(ped, it.dict, it.anim, 3.0)
    stopFlame(s)
    deleteLighter(s)
    deletePack(s)
    local prop = s.prop
    if prop and DoesEntityExist(prop) then
        if thrown then
            DetachEntity(prop, true, true)
            SetEntityCollision(prop, true, true)
            ActivatePhysics(prop)
            local f = GetEntityForwardVector(ped)
            SetEntityVelocity(prop, f.x * 2.0, f.y * 2.0, 1.0)
            SetTimeout(3000, function() if DoesEntityExist(prop) then DeleteEntity(prop) end end)
        else
            DeleteEntity(prop)
        end
    end
    SetModelAsNoLongerNeeded(joaat(Cig.Lighter.model))
    TriggerServerEvent('sh_smoking:server:end')
    if thrown and not silent then SendNotify(Config.Language.Notifications.ThrownAway, 'primary', 2500) end
end

local function poseOf(which)
    local cc = S and S.cfg -- a cigar has its own hand / mouth positions
    if which == 'hand' then return (cc and cc.hold) or Cig.Hold end
    if which == 'mouth' then return (cc and cc.mouth) or Cig.Mouth end
    if which == 'lighter' then return Cig.Lighter end
end

local function reattach(s, which)
    if which == 'lighter' then attachLighter(s) else attachProp(s, s.pos) end
end

-- /cigpose hand|mouth|lighter x y z rx ry rz  -> live-adjust where a prop sits (while smoking)
RegisterCommand('cigpose', function(_, args)
    local s = S
    if not s then return end
    local which = args[1]
    local n = {}
    for i = 1, 6 do n[i] = tonumber(args[i + 1]) end
    local pose = poseOf(which)
    if not pose or not (n[1] and n[2] and n[3] and n[4] and n[5] and n[6]) then
        return SendNotify('Usage: /cigpose hand|mouth|lighter x y z rx ry rz', 'error', 5000)
    end
    pose.pos = vec3(n[1], n[2], n[3])
    pose.rot = vec3(n[4], n[5], n[6])
    reattach(s, which)
    local txt = ('%s = pos vec3(%s, %s, %s), rot vec3(%s, %s, %s)'):format(which, n[1], n[2], n[3], n[4], n[5], n[6])
    print('[cigpose] ' .. txt)
    SendNotify(txt, 'success', 8000)
end, true)

-- /cignudge hand|mouth|lighter px|py|pz|rx|ry|rz amount  -> move a prop a little (e.g. /cignudge hand py 0.01)
RegisterCommand('cignudge', function(_, args)
    local s = S
    if not s then return end
    local which, axis, amt = args[1], args[2], tonumber(args[3])
    local idx = ({ px = 1, py = 2, pz = 3, rx = 4, ry = 5, rz = 6 })[axis or '']
    local pose = poseOf(which)
    if not pose or not idx or not amt then
        return SendNotify('Usage: /cignudge hand|mouth|lighter px|py|pz|rx|ry|rz amount', 'error', 5000)
    end
    local v = { pose.pos.x, pose.pos.y, pose.pos.z, pose.rot.x, pose.rot.y, pose.rot.z }
    v[idx] = math.floor((v[idx] + amt) * 1000 + 0.5) / 1000
    pose.pos = vec3(v[1], v[2], v[3])
    pose.rot = vec3(v[4], v[5], v[6])
    reattach(s, which)
    local txt = ('%s = pos vec3(%s, %s, %s), rot vec3(%s, %s, %s)'):format(which, v[1], v[2], v[3], v[4], v[5], v[6])
    print('[cignudge] ' .. txt)
    SendNotify(txt, 'success', 6000)
end, true)

-- /cigflame x y z scale -> move / resize the lighter flame
RegisterCommand('cigflame', function(_, args)
    local x, y, z, sc = tonumber(args[1]), tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
    if not (x and y and z and sc) then return SendNotify('Usage: /cigflame x y z scale', 'error', 4000) end
    local F = Cig.Lighter.flame
    F.offset, F.scale = vec3(x, y, z), sc
    local txt = ('flame offset vec3(%s, %s, %s), scale %s'):format(x, y, z, sc)
    print('[cigflame] ' .. txt)
    SendNotify(txt, 'success', 6000)
end, true)

-- /cigscan Draw|Light|MoveIn|MoveOut -> plays that clip (no props) and prints where the hands are, in F8
RegisterCommand('cigscan', function(_, args)
    local s = S
    local name = args[1]
    if not s or not name or not Cig.Sequences[name] then
        return SendNotify('Usage (while smoking): /cigscan Draw|Light|MoveIn|MoveOut', 'error', 5000)
    end
    if GetGameTimer() < s.busyUntil then return SendNotify('Wait until the current action is finished', 'error', 3000) end
    runSequence(s, name, function() restoreIdle(s) end, true)
end, true)

-- /cigseq debug | <Draw|Light|MoveIn|MoveOut> from|to <v> | <name> <action> at|latest|within <v>
RegisterCommand('cigseq', function(_, args)
    local a = args[1]
    if a == 'debug' then
        debugSeq = not debugSeq
        return SendNotify('Sequence debug ' .. (debugSeq and 'ON (phase + hand distances on screen)' or 'OFF'), 'primary', 3000)
    end
    local q = a and Cig.Sequences[a]
    if q and (args[2] == 'from' or args[2] == 'to') and tonumber(args[3]) then
        q[args[2]] = tonumber(args[3])
        return SendNotify(('%s.%s = %s'):format(a, args[2], args[3]), 'success', 3000)
    end
    if q and args[2] and (args[3] == 'at' or args[3] == 'latest' or args[3] == 'within') and tonumber(args[4]) then
        for _, e in ipairs(q.events) do
            if e.act == args[2] then
                e[args[3]] = tonumber(args[4])
                return SendNotify(('%s: %s.%s = %s'):format(a, e.act, args[3], args[4]), 'success', 3000)
            end
        end
    end
    SendNotify('Usage: /cigseq debug | <Seq> from|to <v> | <Seq> <action> at|latest|within <v>', 'error', 7000)
end, true)

-- /cigpreset 1..8 -> try a ready-made hand position (then fine-tune with /cignudge)
RegisterCommand('cigpreset', function(_, args)
    local s = S
    if not s then return end
    local n = tonumber(args[1])
    local pr = n and Cig.HoldPresets[n]
    if not pr then return SendNotify('Usage: /cigpreset 1-' .. #Cig.HoldPresets, 'error', 4000) end
    Cig.Hold.bone, Cig.Hold.pos, Cig.Hold.rot = pr.bone or Cig.Hold.bone, pr.pos, pr.rot
    if s.pos == 'hand' then attachProp(s, 'hand') end
    local txt = ('preset %d: bone %d, pos vec3(%s, %s, %s), rot vec3(%s, %s, %s)'):format(n, Cig.Hold.bone, pr.pos.x, pr.pos.y, pr.pos.z, pr.rot.x, pr.rot.y, pr.rot.z)
    print('[cigpreset] ' .. txt)
    SendNotify(txt, 'success', 6000)
end, true)

-- /cigsave -> prints your current hand + mouth positions, ready to paste into shared/config.lua (see F8 console)
RegisterCommand('cigsave', function()
    local cc = S and S.cfg
    local h, m = (cc and cc.hold) or Cig.Hold, (cc and cc.mouth) or Cig.Mouth
    local out = ('Hold  = { bone = %d, pos = vec3(%s, %s, %s), rot = vec3(%s, %s, %s) },\nMouth = { bone = %d, pos = vec3(%s, %s, %s), rot = vec3(%s, %s, %s) },'):format(
        h.bone, h.pos.x, h.pos.y, h.pos.z, h.rot.x, h.rot.y, h.rot.z,
        m.bone, m.pos.x, m.pos.y, m.pos.z, m.rot.x, m.rot.y, m.rot.z)
    print('[cigsave]\n' .. out)
    SendNotify('Positions printed in the F8 console - paste them into shared/config.lua', 'success', 6000)
end, true)

-- /cigbone hand|mouth|lighter boneId -> try another bone (ids: https://docs.altv.mp/gta/articles/ped/bones.html)
RegisterCommand('cigbone', function(_, args)
    local s = S
    if not s then return end
    local id = tonumber(args[2])
    local pose = poseOf(args[1])
    if not pose or not id then
        return SendNotify('Usage: /cigbone hand|mouth|lighter boneId', 'error', 4000)
    end
    pose.bone = id
    reattach(s, args[1])
    SendNotify(args[1] .. ' bone = ' .. id, 'success', 4000)
end, true)

-- /cigpuff 1-6 -> try another smoking clip for hand puffs and for the R movement
RegisterCommand('cigpuff', function(_, args)
    local n = tonumber(args[1])
    local c = n and Cig.PuffAnims[n]
    if not c then return SendNotify('Usage: /cigpuff 1-' .. #Cig.PuffAnims, 'error', 4000) end
    local H = Cig.HandPuff
    H.dict, H.clip = c.dict, c.clip
    local ok = loadDict(c.dict)
    syncHandTiming()
    local len = ok and GetAnimDuration(c.dict, c.clip) or 0.0
    local txt = ('puff clip %d: %s / %s (%s) puff = %d ms'):format(n, c.dict, c.clip, ok and ('%.1fs'):format(len) or 'FAILED TO LOAD', H.durationMs)
    print('[cigpuff] ' .. txt)
    SendNotify(txt, ok and 'success' or 'error', 7000)
end, true)

-- /cigtime move swapMs totalMs   |   /cigtime puff durationMs smokeDelayMs
RegisterCommand('cigtime', function(_, args)
    local a, b, c = args[1], tonumber(args[2]), tonumber(args[3])
    if a == 'move' and b and c then
        Cig.Move.swapMs, Cig.Move.totalMs = b, c
    elseif a == 'puff' and b and c then
        Cig.HandPuff.autoTiming = false
        Cig.HandPuff.durationMs, Cig.HandPuff.smokeDelayMs = b, c
    else
        return SendNotify('Usage: /cigtime move swapMs totalMs  |  /cigtime puff durationMs smokeDelayMs', 'error', 6000)
    end
    SendNotify(('%s timing set: %s / %s'):format(a, b, c), 'success', 4000)
end, true)

-- ===== live fitting tool for cigarettes AND cigars: /cigarfit [mouth] =====
-- Use a cigarette / cigar, wait until it is in your hand, then type  /cigarfit  (hand)  or  /cigarfit mouth
-- (the mouth position is the one used when it goes into the mouth to be lit and when you press R)
-- Move:   Arrows = left/right/forward/back   Q / E = up / down
-- Rotate: keys 1 / 2 / 3 choose the axis (X / Y / Z), then turn the MOUSE WHEEL      (hold LEFT SHIFT = fine steps)
-- ENTER = done (the numbers for the config are printed in F8 and shown on the screen)
local CigFitKeys = { 172, 173, 174, 175, 14, 15, 16, 17, 157, 158, 160, 44, 38, 21, 18, 201, 10, 11 }

local function cigFitText(s)
    local P = s.fitPose
    -- a cigar uses `hold` / `mouth` (inside its own item entry), the cigarette uses `Hold` / `Mouth` (inside Config.Cigarette)
    local key
    if s.cfg then key = (s.fitWhich == 'mouth') and 'mouth' or 'hold ' else key = (s.fitWhich == 'mouth') and 'Mouth' or 'Hold ' end
    if s.fitIsPose then key = 'hold ' end -- inside the pose entry: hold = { ... }
    if s.fitWhich == 'mouthlight' then key = s.cfg and 'mouthLight' or 'MouthLight' end
    if s.fitPack then key = 'hold ' end -- inside the pack item entry
    return ('%s = { bone = %d, pos = vec3(%.3f, %.3f, %.3f), rot = vec3(%.1f, %.1f, %.1f) },'):format(
        key, P.bone, P.pos.x, P.pos.y, P.pos.z, P.rot.x, P.rot.y, P.rot.z)
end

local function cigFitStop(s)
    if s.fitPack then -- /packfit: only a test prop, no smoking session
        s.fit = nil
        local txt = cigFitText(s)
        print(('[packfit] paste inside Config.Consumables[\"%s\"] in shared/config.lua:\n%s'):format(s.fitPack, txt))
        SendNotify(txt, 'success', 20000)
        if s.prop and DoesEntityExist(s.prop) then DeleteEntity(s.prop) end
        s.prop = nil
        local ped = PlayerPedId()
        if s.fitDict then StopAnimTask(ped, s.fitDict, s.fitClip, 3.0) end
        return
    end
    s.fit = nil
    if s.prop then attachProp(s, s.pos) end -- back to where the cigar really is (hand or mouth)
    local txt = cigFitText(s)
    local where = s.cfg and ('Config.Consumables["%s"]'):format(s.item or '?') or 'Config.Cigarette'
    if s.fitIsPose then
        local PP = currentPose()
        where = ('Config.Cigarette.Poses -> the "%s" pose (add it as a field of that entry)'):format(PP and PP.label or '?')
        s.fitIsPose = nil
    end
    print(('[cigarfit] paste in shared/config.lua -> %s:\n%s'):format(where, txt))
    SendNotify(txt, 'success', 20000)
end

cigFitFrame = function(s)
    for i = 1, #CigFitKeys do DisableControlAction(0, CigFitKeys[i], true) end
    local f = IsDisabledControlPressed(0, 21) and 0.25 or 1.0
    local mv = 0.0006 * f
    local P = s.fitPose
    local x, y, z, rx, ry, rz = P.pos.x, P.pos.y, P.pos.z, P.rot.x, P.rot.y, P.rot.z
    local changed = false
    local function key(k, fn) if IsDisabledControlPressed(0, k) then fn(); changed = true end end
    key(174, function() x = x - mv end); key(175, function() x = x + mv end)
    key(173, function() y = y - mv end); key(172, function() y = y + mv end)
    key(38,  function() z = z - mv end); key(44,  function() z = z + mv end) -- E down / Q up
    s.rotAxis = s.rotAxis or 1
    if IsDisabledControlJustPressed(0, 157) then s.rotAxis = 1 end
    if IsDisabledControlJustPressed(0, 158) then s.rotAxis = 2 end
    if IsDisabledControlJustPressed(0, 160) then s.rotAxis = 3 end
    local notch = 0
    if IsDisabledControlJustPressed(0, 15) or IsDisabledControlJustPressed(0, 17) then notch = 1 end
    if IsDisabledControlJustPressed(0, 14) or IsDisabledControlJustPressed(0, 16) then notch = -1 end
    if notch ~= 0 then
        local d = notch * 5.0 * (f < 1.0 and 0.2 or 1.0) -- 5 degrees per notch, 1 degree with SHIFT
        if s.rotAxis == 1 then rx = rx + d elseif s.rotAxis == 2 then ry = ry + d else rz = rz + d end
        changed = true
    end
    if changed then
        P.pos, P.rot = vec3(x, y, z), vec3(rx, ry, rz)
        attachProp(s, s.fitWhich)
    end
    local fitName = s.fitPack and 'PACK IN HAND' or (s.fitWhich == 'mouth' and 'MOUTH' or (s.fitWhich == 'mouthlight' and 'MOUTH WHILE LIGHTING' or 'HAND'))
    drawDebug(('FIT (%s)  -  Arrows = move   Q / E = up / down   SHIFT = fine steps'):format(fitName), 0)
    drawDebug(('ROTATE: press 1 / 2 / 3 to pick the axis, then MOUSE WHEEL   (now: %s)'):format(({ 'X', 'Y', 'Z' })[s.rotAxis]), 1)
    drawDebug('ENTER = done (prints the values in F8)', 2)
    drawDebug(cigFitText(s), 3)
    if s.fitIsPose then
        drawDebug('LEFT CLICK = preview the full animation (check the cigarette follows the hand)', 4)
        if IsDisabledControlJustPressed(0, 24) and not s.fitPreview and currentPose() then
            local pc = posePuffCfg(currentPose())
            s.fitPreview = true
            CreateThread(function()
                playClip(PlayerPedId(), pc, 1.0)
                Wait(pc.durationMs)
                s.fitPreview = nil
                if S == s then playPose(PlayerPedId()) end
            end)
        end
    end
    if IsDisabledControlJustPressed(0, 18) or IsDisabledControlJustPressed(0, 201) then cigFitStop(s) end
end

-- /cigarfit [mouth] -> fit the cigar in the hand (default) or in the mouth, exactly as you want
if Config.DevTools ~= false then -- Config.DevTools = false: the command is not even registered (not in the chat list)
RegisterCommand('cigarfit', function(_, args)
    local s = S
    if not s then
        return SendNotify('Use a cigarette or cigar first, wait until it is in your hand, then type /cigarfit  (or /cigarfit mouth)', 'error', 5000)
    end
    if s.fit then return cigFitStop(s) end
    if not s.prop or s.stage == 'drawing' or s.ending or GetGameTimer() < s.busyUntil then
        return SendNotify('Wait until the cigar is in your hand, then try again', 'error', 3000)
    end
    s.fitWhich = (args[1] == 'mouth') and 'mouth' or 'hand'
    if s.fitWhich == 'mouth' then
        s.fitPose = (s.cfg and s.cfg.mouth) or Cig.Mouth
    else
        s.fitPose = (s.cfg and s.cfg.hold) or handPose()
    end
    s.fit = true
    attachProp(s, s.fitWhich) -- show it in the hand / in the mouth while fitting
    SendNotify('Fit: keys are shown on the screen. ENTER = done.', 'primary', 5000)
end, false) -- false on purpose: client commands marked restricted (true) are blocked by FiveM for normal players

-- /lightfit -> fit the cigarette in the mouth ONLY for the moment the lighter is used.
-- 1) use a pack (the cigarette is in your mouth, not lit yet)  2) type /lightfit  3) arrows / Q / E / 1 2 3 + wheel  4) ENTER
-- Paste the printed  MouthLight = { ... }  inside Config.Cigarette (a cigar: mouthLight = { ... } inside its item).
-- The normal mouth position (/cigarfit mouth) is not touched.
RegisterCommand('lightfit', function()
    local s = S
    if not s then return SendNotify('Use a pack first: the cigarette must be in your mouth (not lit), then type /lightfit', 'error', 5000) end
    if s.fit then return cigFitStop(s) end
    if not s.prop or s.pos ~= 'mouth' or s.stage ~= 'unlit' or s.ending or GetGameTimer() < s.busyUntil then
        return SendNotify('Wait until the cigarette is in your mouth and NOT lit yet, then try again', 'error', 4000)
    end
    local base = (s.cfg and (s.cfg.mouthLight or s.cfg.mouth)) or Cig.MouthLight or Cig.Mouth
    local P = { bone = base.bone, pos = base.pos, rot = base.rot } -- its OWN copy, the normal mouth position stays as it is
    if s.cfg then s.cfg.mouthLight = P else Cig.MouthLight = P end
    s.fitWhich, s.fitPose, s.fit = 'mouthlight', P, true
    attachProp(s, 'mouthlight')
    SendNotify('Fitting the cigarette in the mouth for the LIGHTING moment. ENTER = done, then press E to see it.', 'primary', 6000)
end, false)

-- /packfit [item] [phase] -> fit the PACK in the hand (a test pack in your hand, you do not need to smoke).
-- The hand is frozen where it is when the pack is at the mouth (phase 0.25, change it: /packfit marlboro 0.2).
-- Arrows = move   Q / E = up / down   1 / 2 / 3 + MOUSE WHEEL = rotate   SHIFT = fine   ENTER = done (values printed in F8)
-- A prop can NOT be scaled in GTA, so bigger / smaller = move it closer / further or change `prop` (another pack model).
local PackFit
RegisterCommand('packfit', function(_, args)
    if PackFit then return cigFitStop(PackFit) end
    if S then return SendNotify('Finish smoking first, then type /packfit', 'error', 4000) end
    local item = args[1] or 'marlboro'
    local pc = Config.Consumables[item]
    if not (pc and pc.prop and pc.returnItem and pc.returned == 'cigs') then
        return SendNotify(('"%s" is not a pack item'):format(item), 'error', 4000)
    end
    local ped = PlayerPedId()
    local PD = Cig.Sequences and Cig.Sequences.PackDraw
    requestModel(pc.prop)
    local ent = spawnProp({ prop = pc.prop })
    if not ent then return SendNotify('The pack model could not load', 'error', 4000) end
    if PD then
        loadDict(PD.dict)
        TaskPlayAnim(ped, PD.dict, PD.clip, 6.0, -6.0, -1, 48, tonumber(args[2]) or 0.25, false, false, false)
        local t0 = GetGameTimer()
        while not IsEntityPlayingAnim(ped, PD.dict, PD.clip, 3) and GetGameTimer() - t0 < 800 do Wait(0) end
        SetEntityAnimSpeed(ped, PD.dict, PD.clip, 0.0) -- freeze the hand where the pack is at the mouth
    end
    -- the pack gets its OWN `hold` (the live pack animation uses it at once)
    pc.hold = pc.hold or { bone = pc.bone, pos = pc.pos, rot = pc.rot }
    pc.hold = { bone = pc.hold.bone, pos = pc.hold.pos, rot = pc.hold.rot }
    PackFit = { prop = ent, packHold = pc.hold, fitPose = pc.hold, fitWhich = 'pack', fitPack = item, fit = true,
                fitDict = PD and PD.dict, fitClip = PD and PD.clip }
    attachProp(PackFit, 'pack')
    SendNotify('Fitting the pack. Keys are on the screen, ENTER = done.', 'primary', 5000)
    CreateThread(function()
        while PackFit and PackFit.fit do
            cigFitFrame(PackFit)
            Wait(0)
        end
        PackFit = nil
    end)
end, false)

-- /cigmove -> move the cigarette in the hand of the CURRENT POSE (N) until it is perfect.
-- Only that pose changes (its own `hold`), the other poses and the default Hold stay untouched.
RegisterCommand('cigmove', function()
    local s = S
    if not s then
        return SendNotify('Use a cigarette first, wait until it is in your hand, press N to pick the pose, then type /cigmove', 'error', 6000)
    end
    if s.fit then return cigFitStop(s) end
    local P = currentPose()
    if not P then return SendNotify('Press N to pick a pose first, then /cigmove', 'error', 4000) end
    if s.cfg then return SendNotify('/cigmove is for cigarettes (cigars use /cigarfit)', 'error', 4000) end
    if not s.prop or s.stage == 'drawing' or s.ending or s.pos ~= 'hand' or GetGameTimer() < s.busyUntil then
        return SendNotify('Wait until the cigarette is in your hand (not animating), then try again', 'error', 4000)
    end
    -- the pose gets its OWN copy of the hold position (never edits the shared default)
    if not P.hold then
        local d = Cig.Hold
        P.hold = { bone = d.bone, pos = d.pos, rot = d.rot }
    end
    s.fitWhich, s.fitPose, s.fitIsPose, s.fit = 'hand', P.hold, true, true
    attachProp(s, 'hand')
    SendNotify(('Moving the cigarette for pose "%s". Keys are on the screen, ENTER = done.'):format(P.label or '?'), 'primary', 6000)
end, false)
end -- Config.DevTools

-- another player's lighter flame (their lighter prop is networked, so we can put the particle on it)
RegisterNetEvent('sh_smoking:client:flame', function(netId, duration)
    if not NetworkDoesNetworkIdExist(netId) then return end
    playFlame(NetworkGetEntityFromNetworkId(netId), math.min(math.max(tonumber(duration) or 0, 200), 6000))
end)

RegisterNetEvent('sh_smoking:client:sessionDenied', function() pending = false end)

local function beginSession(lit, remaining, gift, item, pack)
    pending = false
    -- a cigar item: its own prop + hand/mouth positions (everything else works like the cigarette)
    local cfg = item and item ~= 'cigs' and Config.Consumables[item] or nil
    if cfg and not (cfg.cigar and IsModelInCdimage(joaat(cfg.prop))) then
        print(('[sh_smoking] cigar model %s not found - using the cigarette look'):format(cfg.prop or '?'))
        cfg = nil
    end
    local ped = PlayerPedId()
    syncHandTiming()
    if Cig.Cough and Cig.Cough.enabled then loadDict(Cig.Cough.dict) end

    local D = Cig.Sequences and Cig.Sequences.Draw
    local PD = Cig.Sequences and Cig.Sequences.PackDraw
    -- a cigarette pack: pack out of the pocket, one cigarette into the mouth, pack back into the pocket
    local usePack = Cig.RealisticSequences and pack and (not lit) and (not gift) and PD and PD.enabled and Config.Consumables[pack] and true
    -- a cigar: out of the pocket, straight into the mouth, then it waits there until you press E (lighter)
    local CD = Cig.Sequences and Cig.Sequences.CigarDraw
    local useCigar = Cig.RealisticSequences and cfg and cfg.cigar and (not pack) and (not lit) and (not gift) and CD and CD.enabled and true
    local useDraw = Cig.RealisticSequences and (not lit) and (not gift) and D and D.enabled and not usePack and not useCigar
    if Cig.RealisticSequences then
        -- everything the sequences need is loaded BEFORE they start, so nothing waits (= nothing snaps) mid-animation
        requestModel((cfg and cfg.prop) or Config.Consumables['cigs'].prop)
        requestModel(Cig.Lighter.model)
        if usePack then loadDict(PD.dict); requestModel(Config.Consumables[pack].prop) end
        if useCigar then loadDict(CD.dict) end
        if useDraw then loadDict(D.dict) end
        loadDict(Cig.Sequences.Light.dict or Cig.HandPuff.dict)
    end

    local prop
    if not (useDraw or usePack or useCigar) then -- already in the hand (gift / draw disabled / old behaviour)
        prop = spawnProp(cfg)
        if not prop then
            TriggerServerEvent('sh_smoking:server:end')
            return SendNotify(Config.Language.Notifications.PropFailed, 'error', 3000)
        end
    end
    local s = { stage = (useDraw or usePack or useCigar) and 'drawing' or (lit and 'lit' or 'unlit'), pos = 'hand', remaining = remaining,
                prop = prop, busyUntil = 0, token = 0, lastFast = 0, ending = false, item = item or 'cigs', cfg = cfg, pack = pack }
    S = s
    if prop then attachProp(s, 'hand') end
    SendNUIMessage({ action = 'show', keys = Cig.Labels, title = cfg and 'CIGAR' or nil })
    uiUpdate(s)
    startInputLoop(s)
    if usePack then
        runSequence(s, 'PackDraw', function()
            deletePack(s)
            if not s.prop then s.prop = spawnCigarette(s.cfg) end -- safety if the clip could not play
            attachProp(s, 'mouth') -- the cigarette STAYS in the mouth, E lights it
            s.pos, s.stage = 'mouth', 'unlit'
            uiUpdate(s)
        end)
    elseif useCigar then
        runSequence(s, 'CigarDraw', function()
            if not s.prop then s.prop = spawnCigarette(s.cfg) end -- safety if the clip could not play
            attachProp(s, 'mouth') -- the cigar STAYS in the mouth, E lights it
            s.pos, s.stage = 'mouth', 'unlit'
            uiUpdate(s)
        end)
    elseif useDraw then
        -- take the cigarette out of the back pocket: it only appears in the hand when the hand gets there
        runSequence(s, 'Draw', function()
            if not s.prop then s.prop = spawnCigarette(s.cfg) end -- safety if the clip could not play
            attachProp(s, 'hand')
            s.stage = 'unlit'
            uiUpdate(s)
            if wantsIdle() then restoreIdle(s) end
        end)
    elseif gift and loadDict(Cig.Give.dict) then -- receiving animation
        s.busyUntil = GetGameTimer() + Cig.Give.animMs
        TaskPlayAnim(ped, Cig.Give.dict, Cig.Give.receiverClip, 8.0, -8.0, Cig.Give.animMs, 48, 0.0, false, false, false)
    else
        restoreIdle(s)
    end
end

RegisterNetEvent('sh_smoking:client:sessionStarted', function(item, pack) beginSession(false, 100.0, false, item, pack) end)

-- someone gave us their lit cigarette
RegisterNetEvent('sh_smoking:client:received', function(remaining, item)
    if S then return TriggerServerEvent('sh_smoking:server:end') end
    beginSession(true, tonumber(remaining) or 100.0, true, item)
    SendNotify(Config.Language.Notifications.Received, 'success', 3000)
end)

-- our give went through: the cigarette is no longer ours
RegisterNetEvent('sh_smoking:client:gave', function()
    local s = S
    if not s then return end
    s.giveSent = nil
    endSession(false, true)
    SendNotify(Config.Language.Notifications.Gave, 'success', 3000)
end)

RegisterNetEvent('sh_smoking:client:giveDenied', function()
    local s = S
    if not s then return end
    s.giveSent, s.giving, s.ending = nil, nil, false
    restoreIdle(s)
    uiUpdate(s)
end)

RegisterNetEvent('sh_smoking:client:lightDenied', function()
    local s = S
    if not s then return end
    s.stage = 'unlit'
    s.busyUntil = 0
    restoreIdle(s)
end)

RegisterNetEvent('sh_smoking:client:lit', function()
    local s = S
    if not s then return end
    s.stage = 'lit'
    s.remaining = 100.0
    s.busyUntil = 0
    restoreIdle(s)
    uiUpdate(s)
end)

-- server validated a puff: update bar, then stress/health PER PUFF
RegisterNetEvent('sh_smoking:client:puffConfirmed', function(remaining, finished)
    local s = S
    if not s then return end
    s.remaining = remaining
    uiUpdate(s)
    if Cig.StressPerPuff > 0 then
        TriggerServerEvent(Cig.StressEvent, Cig.StressPerPuff)
    end
    if Cig.HealthDamagePerPuff > 0 then
        healthAcc = healthAcc + Cig.HealthDamagePerPuff
        if healthAcc >= 1.0 then
            local dmg = math.floor(healthAcc)
            healthAcc = healthAcc - dmg
            local ped = PlayerPedId()
            SetEntityHealth(ped, math.max(GetEntityHealth(ped) - dmg, 101)) -- never kills
        end
    end
    if finished then
        s.ending = true
        SendNotify(Config.Language.Notifications.Finished, 'primary', 3000)
        SetTimeout(Cig.FinishDelayMs, function()
            if S == s then endSession(false) end
        end)
    end
end)

RegisterNetEvent('sh_smoking:client:forceEnd', function() endSession(false, true) end)

-- smoke for every nearby player (including yourself), timed to the end of the inhale
RegisterNetEvent('sh_smoking:client:smoke', function(serverId, kind, speed, delay)
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then return end
    delay = math.min(math.max(tonumber(delay) or 0, 0), 8000)
    SetTimeout(math.floor(delay), function()
        spawnSmoke(GetPlayerPed(player), kind == 'vape' and Config.Vape.Smoke or nil)
    end)
end)

--------------< MANUAL VAPE SYSTEM >-------------
-- Left click = one puff. The vape stays in the hand. Juice (tank) is tracked by the server.
local VCfg = Config.Vape
local V = nil               -- active vape session (nil = not vaping)
local vapePending = false

local function vapeUi(v)
    local pct = math.max(0, math.min(100, (v.tank / VCfg.PuffsPerJuice) * 100))
    SendNUIMessage({ action = 'update', remaining = pct,
                     stateText = ('Juice: %d / %d puffs'):format(v.tank, VCfg.PuffsPerJuice) })
end

local function vapeIdle()
    if not VCfg.HoldIdle then return end
    local I = VCfg.Idle
    if loadDict(I.dict) then
        TaskPlayAnim(PlayerPedId(), I.dict, I.clip, 4.0, -4.0, -1, I.flag or 49, 0.0, false, false, false)
    end
end

-- puff timing from the real clip length so the arm always finishes the movement
local function syncVapeTiming()
    local P = VCfg.Puff
    if not P.autoTiming then return end
    if loadDict(P.dict) then
        local ms = math.floor(GetAnimDuration(P.dict, P.clip) * 1000)
        if ms > 0 then
            P.durationMs = math.min(math.max(ms, P.minMs), P.maxMs)
            P.smokeDelayMs = math.floor(P.durationMs * P.smokePct)
        end
    end
end

local function endVape(putAway, silent)
    local v = V
    if not v then return end
    V = nil -- stops every loop/thread belonging to this session
    SendNUIMessage({ action = 'hide' })
    local ped = PlayerPedId()
    local I, P = VCfg.Idle, VCfg.Puff
    if IsEntityPlayingAnim(ped, I.dict, I.clip, 3) then StopAnimTask(ped, I.dict, I.clip, 3.0) end
    if IsEntityPlayingAnim(ped, P.dict, P.clip, 3) then StopAnimTask(ped, P.dict, P.clip, 3.0) end
    local DD = Cig.Sequences and Cig.Sequences.Draw -- put away while it is still coming out of the pocket
    if DD and DD.dict and IsEntityPlayingAnim(ped, DD.dict, DD.clip, 3) then StopAnimTask(ped, DD.dict, DD.clip, 3.0) end
    if v.prop and DoesEntityExist(v.prop) then DeleteEntity(v.prop) end
    SetModelAsNoLongerNeeded(joaat(v.model or VCfg.Prop))
    TriggerServerEvent('sh_smoking:server:vapeEnd')
    if putAway and not silent then SendNotify(Config.Language.Notifications.VapePutAway, 'primary', 2500) end
end

local function attachVape(v, pose)
    if not v.prop or not DoesEntityExist(v.prop) then return end
    local ped = PlayerPedId()
    AttachEntityToEntity(v.prop, ped, GetPedBoneIndex(ped, pose.bone),
        pose.pos.x, pose.pos.y, pose.pos.z, pose.rot.x, pose.rot.y, pose.rot.z,
        true, true, false, true, 1, true)
end

local function vapePuff(v)
    local P = VCfg.Puff
    local now = GetGameTimer()
    if now < v.busyUntil then return end
    v.busyUntil = now + P.durationMs
    v.token = v.token + 1
    local token = v.token
    TriggerServerEvent('sh_smoking:server:vapePuff', P.smokeDelayMs)
    CreateThread(function()
        playClip(PlayerPedId(), P, 1.0)
        Wait(P.durationMs)
        if V ~= v or v.token ~= token then return end
        local ped = PlayerPedId()
        if IsEntityPlayingAnim(ped, P.dict, P.clip, 3) then StopAnimTask(ped, P.dict, P.clip, 4.0) end
        vapeIdle()
    end)
end

local vapeFitFrame -- forward declaration

-- ===== live fitting tool: /vapefit =====
-- Move:   Arrows = left/right/forward/back   Q / E = up / down
-- Rotate: keys 1 / 2 / 3 choose the axis (X / Y / Z), then turn the MOUSE WHEEL    (hold LEFT SHIFT = fine steps)
-- F = freeze the "vape at the mouth" pose to check it there     ENTER = done (prints the line for the config)
-- (Numpad 4/6 8/5 7/9, PageUp/PageDown and INSERT still work too if your keyboard has them)
local FitKeys = { 172, 173, 174, 175, 10, 11, 108, 107, 61, 60, 117, 118, 121, 18, 201, 21,
                  14, 15, 16, 17, 157, 158, 160, 44, 38, 23 }

local function vapeFreeze(v, on)
    local P = VCfg.Puff
    local ped = PlayerPedId()
    if on then
        if not loadDict(P.dict) then return end
        local dur = GetAnimDuration(P.dict, P.clip)
        local phase = dur > 0 and math.min(math.max((P.smokeDelayMs / 1000) / dur, 0.05), 0.95) or 0.3
        TaskPlayAnim(ped, P.dict, P.clip, 8.0, -8.0, -1, 49, phase, false, false, false)
        v.frozen = true
        CreateThread(function()
            local t0 = GetGameTimer()
            while v.frozen and GetGameTimer() - t0 < 1000 and not IsEntityPlayingAnim(PlayerPedId(), P.dict, P.clip, 3) do Wait(0) end
            if v.frozen then SetEntityAnimSpeed(PlayerPedId(), P.dict, P.clip, 0.0) end
        end)
    else
        v.frozen = false
        if IsEntityPlayingAnim(ped, P.dict, P.clip, 3) then StopAnimTask(ped, P.dict, P.clip, 4.0) end
    end
end

local function vapeFitText(v)
    local P = v.pose
    return ('Hold = { bone = %d, pos = vec3(%.3f, %.3f, %.3f), rot = vec3(%.1f, %.1f, %.1f) },'):format(
        P.bone, P.pos.x, P.pos.y, P.pos.z, P.rot.x, P.rot.y, P.rot.z)
end

local function vapeFitStop(v)
    if v.frozen then vapeFreeze(v, false) end
    v.fit = false
    v.busyUntil = 0
    vapeIdle()
    local txt = vapeFitText(v)
    print('[vapefit] paste this in shared/config.lua -> Config.Vape:\n' .. txt)
    SendNotify(txt, 'success', 20000)
end

vapeFitFrame = function(v)
    for i = 1, #FitKeys do DisableControlAction(0, FitKeys[i], true) end
    local f = IsDisabledControlPressed(0, 21) and 0.25 or 1.0
    local mv, rt = 0.0006 * f, 0.35 * f
    local P = v.pose
    local x, y, z, rx, ry, rz = P.pos.x, P.pos.y, P.pos.z, P.rot.x, P.rot.y, P.rot.z
    local changed = false
    local function key(k, fn) if IsDisabledControlPressed(0, k) then fn(); changed = true end end
    key(174, function() x = x - mv end); key(175, function() x = x + mv end)
    key(173, function() y = y - mv end); key(172, function() y = y + mv end)
    key(11,  function() z = z - mv end); key(10,  function() z = z + mv end)
    key(38,  function() z = z - mv end); key(44,  function() z = z + mv end) -- E down / Q up
    key(108, function() rx = rx - rt end); key(107, function() rx = rx + rt end)
    key(60,  function() ry = ry - rt end); key(61,  function() ry = ry + rt end)
    key(117, function() rz = rz - rt end); key(118, function() rz = rz + rt end)
    -- rotation with the mouse wheel: keys 1 / 2 / 3 choose X / Y / Z
    v.rotAxis = v.rotAxis or 1
    if IsDisabledControlJustPressed(0, 157) then v.rotAxis = 1 end
    if IsDisabledControlJustPressed(0, 158) then v.rotAxis = 2 end
    if IsDisabledControlJustPressed(0, 160) then v.rotAxis = 3 end
    local notch = 0
    if IsDisabledControlJustPressed(0, 15) or IsDisabledControlJustPressed(0, 17) then notch = 1 end
    if IsDisabledControlJustPressed(0, 14) or IsDisabledControlJustPressed(0, 16) then notch = -1 end
    if notch ~= 0 then
        local d = notch * 5.0 * (f < 1.0 and 0.2 or 1.0) -- 5 degrees per notch, 1 degree with SHIFT
        if v.rotAxis == 1 then rx = rx + d elseif v.rotAxis == 2 then ry = ry + d else rz = rz + d end
        changed = true
    end
    if changed then
        P.pos, P.rot = vec3(x, y, z), vec3(rx, ry, rz)
        attachVape(v, P)
    end
    if IsDisabledControlJustPressed(0, 121) or IsDisabledControlJustPressed(0, 23) then vapeFreeze(v, not v.frozen) end
    drawDebug('VAPE FIT  -  Arrows = move   Q / E = up / down   SHIFT = fine steps', 0)
    drawDebug(('ROTATE: press 1 / 2 / 3 to pick the axis, then MOUSE WHEEL   (now: %s)'):format(({ 'X', 'Y', 'Z' })[v.rotAxis]), 1)
    drawDebug('F = check at the mouth   ENTER = done (prints the values in F8)', 2)
    drawDebug(vapeFitText(v), 3)
    if IsDisabledControlJustPressed(0, 18) or IsDisabledControlJustPressed(0, 201) then vapeFitStop(v) end
end

local function startVapeLoop(v)
    CreateThread(function()
        while V == v do
            Wait(0)
            if IsEntityDead(PlayerPedId()) then endVape(false, true) break end
            for i = 1, #BlockedControls do DisableControlAction(0, BlockedControls[i], true) end
            if not IsNuiFocused() and not IsPauseMenuActive() then
                if v.fit then vapeFitFrame(v) end
                if IsDisabledControlJustPressed(0, VCfg.Keys.Puff) and not v.fit then vapePuff(v) end
                if IsControlJustPressed(0, VCfg.Keys.Throw) then endVape(true) end
            end
        end
    end)
end

-- the player takes the vape out of the pocket: the SAME pocket animation as the cigarette (Config.Cigarette.Sequences.Draw).
-- The vape appears in the hand when the hand really reaches the pocket, then it goes to its normal hand position.
local function vapeDraw(v, D)
    CreateThread(function()
        local ped = PlayerPedId()
        local ev = (D.events and D.events[1]) or { hand = 'cig', target = 'pocketCig', within = 0.15, at = 0.0, latest = 0.20 }
        local from, to, rate = D.from or 0.0, D.to or 1.0, D.rate or 1.0

        local function finish()
            if V ~= v then return end
            if not v.prop then -- safety: the clip could not play / the hand never got there
                local H = v.pose
                v.prop = createAttached(v.model, H.bone, H.pos, H.rot)
                if V ~= v then if v.prop and DoesEntityExist(v.prop) then DeleteEntity(v.prop) end return end
                if not v.prop then
                    SendNotify(Config.Language.Notifications.PropFailed, 'error', 3000)
                    return endVape(false, true)
                end
            end
            attachVape(v, v.pose) -- final position in the hand
            v.busyUntil = 0
            vapeIdle()
        end

        if not loadDict(D.dict) then return finish() end
        TaskPlayAnim(ped, D.dict, D.clip, D.blendIn or 6.0, D.blendOut or -6.0, -1, D.flag or 48, from, false, false, false)
        if rate ~= 1.0 then SetEntityAnimSpeed(ped, D.dict, D.clip, rate) end
        local t0 = GetGameTimer()
        while not IsEntityPlayingAnim(ped, D.dict, D.clip, 3) and GetGameTimer() - t0 < 800 do Wait(0) end
        local len = GetAnimDuration(D.dict, D.clip) * 1000
        if len < 500 then len = 6000 end
        local deadline = GetGameTimer() + math.floor(len * math.max(to - from, 0.05) / rate) + 2500
        local shownAt
        while V == v do
            ped = PlayerPedId()
            local phase = GetEntityAnimCurrentTime(ped, D.dict, D.clip)
            local now = GetGameTimer()
            if not shownAt and eventReady(ped, ev, phase) then
                local DH = VCfg.DrawHold or Cig.Hold
                v.prop = createAttached(v.model, DH.bone, DH.pos, DH.rot)
                shownAt = now
            end
            if phase >= to or not IsEntityPlayingAnim(ped, D.dict, D.clip, 3) or now > deadline then break end
            if shownAt and D.stopNear and #(handPos(ped, ev.hand or 'cig') - targetPos(ped, D.stopNear.target)) <= D.stopNear.within then break end
            if shownAt and D.finishHoldMs and now - shownAt >= D.finishHoldMs then break end
            Wait(0)
        end
        if V ~= v then return end
        StopAnimTask(PlayerPedId(), D.dict, D.clip, 4.0) -- smooth blend out
        finish()
    end)
end

local function beginVape(tank)
    vapePending = false
    syncVapeTiming()
    local modelName, H = VCfg.Prop, VCfg.Hold
    if not IsModelInCdimage(joaat(modelName)) then -- model resource not started: use the old prop
        modelName, H = VCfg.Fallback.prop, VCfg.Fallback
    end
    local DrawCfg = Cig.Sequences and Cig.Sequences.Draw
    local useDraw = VCfg.PocketDraw and Cig.RealisticSequences and DrawCfg and DrawCfg.enabled
    local prop
    if useDraw then -- load everything first, so nothing waits in the middle of the animation
        requestModel(modelName)
        loadDict(DrawCfg.dict)
    else
        prop = createAttached(modelName, H.bone, H.pos, H.rot)
        if not prop then
            TriggerServerEvent('sh_smoking:server:vapeEnd')
            return SendNotify(Config.Language.Notifications.PropFailed, 'error', 3000)
        end
    end
    local v = { prop = prop, tank = tank, busyUntil = useDraw and math.huge or 0, token = 0, pose = H, model = modelName }
    V = v
    SendNUIMessage({ action = 'show', title = 'VAPE', hints = {
        { key = VCfg.Labels.Puff,  label = 'Puff' },
        { key = VCfg.Labels.Throw, label = 'Put away' },
    } })
    vapeUi(v)
    startVapeLoop(v)
    if useDraw then vapeDraw(v, DrawCfg) else vapeIdle() end
end

RegisterNetEvent('sh_smoking:client:vapeStarted', function(tank) beginVape(tonumber(tank) or 0) end)
RegisterNetEvent('sh_smoking:client:vapeDenied', function() vapePending = false end)
RegisterNetEvent('sh_smoking:client:vapeEmpty', function() endVape(false, true) end)

-- server validated a puff: update the juice bar, stress per puff
RegisterNetEvent('sh_smoking:client:vapePuffConfirmed', function(tank)
    local v = V
    if not v then return end
    v.tank = tonumber(tank) or v.tank
    vapeUi(v)
    if VCfg.StressPerPuff > 0 then
        TriggerServerEvent(Cig.StressEvent, VCfg.StressPerPuff)
    end
end)

-- /vapefit -> start / finish the live fitting tool (while vaping)
RegisterCommand('vapefit', function()
    local v = V
    if not v then return SendNotify('Use the vape first, then type /vapefit', 'error', 4000) end
    if v.fit then return vapeFitStop(v) end
    v.fit = true
    v.busyUntil = math.huge -- no puffs while fitting
    SendNotify('Fit mode: keys are shown on the screen. ENTER = done.', 'primary', 5000)
end, true)

-- /vapepose x y z rx ry rz -> set the exact position of the vape in the hand (while vaping)
RegisterCommand('vapepose', function(_, args)
    local v = V
    if not v then return end
    local n = {}
    for i = 1, 6 do n[i] = tonumber(args[i]) end
    if not (n[1] and n[2] and n[3] and n[4] and n[5] and n[6]) then
        return SendNotify('Usage: /vapepose x y z rx ry rz   (or use /vapefit)', 'error', 5000)
    end
    v.pose.pos, v.pose.rot = vec3(n[1], n[2], n[3]), vec3(n[4], n[5], n[6])
    attachVape(v, v.pose)
    local txt = vapeFitText(v)
    print('[vapepose] ' .. txt)
    SendNotify(txt, 'success', 8000)
end, true)

-- /vapebone boneId -> try another bone (e.g. 28422 = right hand, 18905 = left hand)
RegisterCommand('vapebone', function(_, args)
    local v = V
    local id = tonumber(args[1])
    if not v or not id then return SendNotify('Usage: /vapebone boneId', 'error', 4000) end
    v.pose.bone = id
    attachVape(v, v.pose)
    SendNotify('vape bone = ' .. id, 'success', 4000)
end, true)

--use smoking item
RegisterNetEvent('sh_smoking:client:UseItem', function(itemName)
    local item = Config.Consumables[itemName] 
    if not item then return end
    if itemName == 'vape' then -- manual vape system
        if busy or S or V or pending or vapePending then
            return SendNotify(Config.Language.Notifications.Busy, 'error', 2500)
        end
        vapePending = true
        SetTimeout(5000, function() vapePending = false end)
        TriggerServerEvent('sh_smoking:server:vapeBegin')
        return
    end
    local isPack = Cig.PackMode and item.returnItem and item.returned == 'cigs' -- a pack = one cigarette out of the pack
    if itemName == 'cigs' or item.cigar or isPack then -- manual cigarette system (cigars and packs use it too)
        if busy or S or V or pending then
            return SendNotify(Config.Language.Notifications.Busy, 'error', 2500)
        end
        QBCore.Functions.TriggerCallback('sh_smoking:server:hasItem', function(hasItem)
            if not hasItem then return end
            pending = true
            SetTimeout(5000, function() pending = false end)
            TriggerServerEvent('sh_smoking:server:begin', itemName)
        end, itemName)
        return
    end
    if busy then
        SendNotify(Config.Language.Notifications.Busy, 'error', 2500)
    else
        QBCore.Functions.TriggerCallback('sh_smoking:server:hasItem', function(hasItem)
            if hasItem then
                busy = true
                LockInventory(true)
                if lib.progressCircle({
                    duration = item.duration * 1000,
                    label = item.label,
                    position = 'bottom',
                    canCancel = true,
                    disable = {
                        move = false,
                        car = false,
                        combat = false,
                    },
                    anim = {
                        dict = item.dict,
                        clip = item.anim,
                        flag = item.flag,
                    },
                    prop = {
                    
                        model = item.prop,
                        bone = item.bone,
                        pos = item.pos,
                        rot = item.rot,
                        
                    },
                }) 
                then
                    useSmokingItems(itemName)
                else
                    busy = false
                    LockInventory(false)
                    SendNotify(Config.Language.Notifications.Cancelled, 'error', 2500)
                end
            end
        end, itemName)
    end
end)




--open smoking shop
function openSmokingShop()
    if InvType == 'qb'then
		TriggerServerEvent('sh_smoking:server:openShop')
	elseif InvType == 'ox' then
		exports.ox_inventory:openInventory('shop', { type = 'smokingShop' })
	end
end


--target shop
CreateThread(function()
    if Config.UseTargetShop then
        for k,v in pairs(Config.InteractionLocations) do
            if TargetType == 'qb' then
                exports['qb-target']:AddBoxZone(v.Name, v.Coords, v.Width, v.Height, 
                    { 
                        name = v.Name, 
                        heading = v.Heading, 
                        debugPoly = Config.DebugPoly, 
                        minZ = v.Coords.z - 1, 
                        maxZ = v.Coords.z + 1, 
                    }, 
                    { options = { 
                        { 
                            type = "client", 
                            icon = v.Icon, 
                            label = v.Label,
                            action = function()
                                if not busy then
                                    openSmokingShop()
                                else
                                    SendNotify(Config.Language.Notifications.Busy, 'error', 5000)
                                end
                            end,
                        }, 
                    }, 
                    distance = v.Distance, 
                })
            elseif TargetType =='ox' then
                exports.ox_target:addBoxZone({
                    coords = v.Coords, 
                    size = v.Size, 
                    rotation = v.Heading, 
                    debug = Config.DebugPoly, 
                    options = { 
                        { 
                            id = v.Name, 
                            label = v.Label, 
                            icon = v.Icon, 
                            distance = v.Distance,
                            onSelect = function()
                                if not busy then
                                    openSmokingShop()
                                else
                                    SendNotify(Config.Language.Notifications.Busy, 'error', 5000)
                                end
                            end, 
                        }, 
                    }, 
                })
            elseif TargetType == 'custom' then
                --insert your own custom target code here
            end
        end
    end
end)


-- function to lock inventory to prevent exploits
function LockInventory(toggle)
	if toggle then
        LocalPlayer.state:set("inv_busy", true, true)
    else 
        LocalPlayer.state:set("inv_busy", false, true)
    end
end


--dont touch
AddEventHandler('onResourceStop', function(resource)
	if resource == GetCurrentResourceName() then
        busy = false
        LockInventory(false)
        if S then endSession(false, true) end
        if V then endVape(false, true) end
        if Config.UseTargetShop then 
            for k, v in pairs(Config.InteractionLocations) do 
                if TargetType == 'qb' then 
                    exports['qb-target']:RemoveZone(v.Name) 
                elseif TargetType == 'ox' then 
                    exports.ox_target:removeZone(v.Name) 
                end
            end
        end
        print('^5--<^3!^5>-- ^7| SH Smoking |^5 ^5--<^3!^5>--^7 Smoking System Stopped Successfully ^5--<^3!^5>--^7')
	end
end)