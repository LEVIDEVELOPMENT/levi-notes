-- Levi-notes © 2027 LEVI. All rights reserved. Free to use, not to sell or upload again. See LICENSE.txt | https://discord.gg/MmFq9zenuY
local T = Config.Text
local notes, near = {}, {}         -- notes: all in the city. near: the ones to draw now
local mode, prompt = nil, nil      -- mode: nil, 'paper' or 'place'. prompt: the note you can read now
local reading, block, light = nil, 0, 1.0
local W, H = Config.Size / 2, Config.Size / 2 * 1.297 -- half of the paper

local function send(what, data) SendNUIMessage({ type = what, data = data }) end
local function say(text) send('say', text) end

-- ---------------------------------------------------------------- talking to the server
local waiting, turn = {}, 0
local function ask(what, data)
    turn = turn + 1
    local n, p = turn, promise.new()
    waiting[n] = p
    TriggerServerEvent('Levi-notes:ask', n, what, data or {})
    SetTimeout(6000, function()
        if waiting[n] then
            waiting[n] = nil
            p:resolve({ error = T.fail })
        end
    end)
    return Citizen.Await(p)
end
RegisterNetEvent('Levi-notes:answer', function(n, res)
    local p = waiting[n]
    waiting[n] = nil
    if p then p:resolve(res) end
end)
RegisterNetEvent('Levi-notes:add', function(n) notes[n.id] = n end)
RegisterNetEvent('Levi-notes:del', function(id) notes[id] = nil end)
RegisterNetEvent('Levi-notes:say', say)

-- ---------------------------------------------------------------- the paper in the world
local poly = DrawTexturedPoly or DrawSpritePoly
CreateRuntimeTextureFromImage(CreateRuntimeTxd('levi_notes'), 'paper', 'html/world.png')

local function v3(t) return vector3(t[1] + 0.0, t[2] + 0.0, t[3] + 0.0) end
local function arr(v) return { v.x, v.y, v.z } end
local function unit(v) return v / #v end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b) return vector3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x) end

local function corners(p, r, u) -- top left, top right, bottom right, bottom left
    return { p - r * W + u * H, p + r * W + u * H, p + r * W - u * H, p - r * W - u * H }
end

local function tri(a, b, c, k, alpha, u1, w1, u2, w2, u3, w3)
    poly(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, k, k, k, alpha, 'levi_notes', 'paper', u1, w1, 1.0, u2, w2, 1.0, u3, w3, 1.0)
end
local function draw(c, alpha) -- both sides, so you also see it from inside the car
    local a, b, d, e = c[1], c[2], c[3], c[4]
    local k = math.floor(255 * light)
    tri(a, b, d, k, alpha, 0.0, 0.0, 1.0, 0.0, 1.0, 1.0)
    tri(a, d, e, k, alpha, 0.0, 0.0, 1.0, 1.0, 0.0, 1.0)
    tri(d, b, a, k, alpha, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0)
    tri(e, d, a, k, alpha, 0.0, 1.0, 1.0, 1.0, 0.0, 0.0)
end

local function trim(s) return (tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', '')) end

local function isDay() -- the paper is darker at night
    if GetInteriorFromEntity(PlayerPedId()) ~= 0 then return 0.8 end
    local h = GetClockHours() + GetClockMinutes() / 60
    local day = h < 12 and (h - 5.5) / 2.0 or (21.0 - h) / 2.0
    return 0.36 + 0.64 * math.max(0.0, math.min(1.0, day))
end

local function scan()
    local out, me, cars = {}, GetEntityCoords(PlayerPedId()), nil
    for id, n in pairs(notes) do
        local ent, pos = 0, nil
        if n.plate then
            if not cars then
                cars = {}
                for _, car in ipairs(GetGamePool('CVehicle')) do
                    if #(GetEntityCoords(car) - me) < Config.See + 6.0 then cars[trim(GetVehicleNumberPlateText(car))] = car end
                end
            end
            ent = cars[n.plate] or 0
            if ent ~= 0 and (not n.model or GetEntityModel(ent) == n.model) then
                pos = GetOffsetFromEntityInWorldCoords(ent, n.l[1] + 0.0, n.l[2] + 0.0, n.l[3] + 0.0)
            end
        elseif #(v3(n.p) - me) < Config.See + 3.0 then
            if n.model then
                ent = GetClosestObjectOfType(n.o[1] + 0.0, n.o[2] + 0.0, n.o[3] + 0.0, 0.6, n.model, false, false, false)
                if ent ~= 0 then pos = GetOffsetFromEntityInWorldCoords(ent, n.l[1] + 0.0, n.l[2] + 0.0, n.l[3] + 0.0) end
            else
                pos = v3(n.p)
            end
        end
        local dist = pos and #(pos - me)
        if dist and dist < Config.See then
            n.c = n.c or corners(v3(n.l or n.p), v3(n.r), v3(n.u))
            out[#out + 1] = { id = id, ent = ent, car = n.plate ~= nil, c = n.c, dist = dist }
        end
    end
    table.sort(out, function(a, b) return a.dist < b.dist end)
    for i = #out, 31, -1 do out[i] = nil end
    near = out
    if #out > 0 then light = isDay() end
end

local function free()
    return not mode and GetGameTimer() > block and not IsNuiFocused() and not IsPauseMenuActive() and not IsEntityDead(PlayerPedId())
end

local function setPrompt(p)
    if (p and p.id) ~= (prompt and prompt.id) then send('prompt', p ~= nil) end
    prompt = p
end

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(500) end
    for _, n in ipairs(ask('all').list or {}) do notes[n.id] = n end
    while true do
        scan()
        local first = near[1]
        local ok = first and first.dist <= Config.Read and free()
        if ok and first.ent ~= 0 and GetEntitySpeed(first.ent) > 1.0 then ok = false end
        setPrompt(ok and first or nil)
        Wait(next(notes) and 250 or 1000)
    end
end)

local open
CreateThread(function()
    while true do
        if #near == 0 then
            Wait(250)
        else
            for i = 1, #near do
                local n = near[i]
                local c = n.c
                if n.ent ~= 0 then
                    if DoesEntityExist(n.ent) then
                        local add = vector3(0.0, 0.0, 0.0)
                        if n.car and GetEntitySpeed(n.ent) > 0.5 then add = GetEntityVelocity(n.ent) * GetFrameTime() end -- a driving car is one frame ahead
                        local w = {}
                        for k = 1, 4 do w[k] = GetOffsetFromEntityInWorldCoords(n.ent, c[k].x, c[k].y, c[k].z) + add end
                        c = w
                    else
                        c = nil
                    end
                end
                if c then draw(c, math.floor(255 * math.min(1.0, (Config.See - n.dist) / 4.0))) end
            end
            if prompt then
                DisableControlAction(0, 86, true) -- the horn is on the same key
                if IsControlJustReleased(0, 38) and free() then open(prompt) end
            end
            Wait(0)
        end
    end
end)

-- ---------------------------------------------------------------- the paper on the screen
local function play(dict, name, ms)
    RequestAnimDict(dict)
    local ends = GetGameTimer() + 1000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < ends do Wait(10) end
    TaskPlayAnim(PlayerPedId(), dict, name, 4.0, 4.0, ms, 48, 0.0, false, false, false)
    RemoveAnimDict(dict)
end

local pen = false
local function hide()
    if mode ~= 'paper' then return end
    mode, reading = nil, nil
    block = GetGameTimer() + 400
    SetNuiFocus(false, false)
    send('hide')
    if pen then
        pen = false
        ClearPedTasks(PlayerPedId())
    end
    CreateThread(function() -- Esc closes the paper, not opens the map
        while GetGameTimer() < block do
            DisableControlAction(0, 199, true)
            DisableControlAction(0, 200, true)
            Wait(0)
        end
    end)
end

local function show(what, data)
    hide()
    setPrompt(nil)
    mode = 'paper'
    SetNuiFocus(true, true)
    data = data or {}
    data.mode = what
    send('show', data)
    if what == 'write' then
        pen = true
        TaskStartScenarioInPlace(PlayerPedId(), 'CODE_HUMAN_MEDIC_TIME_OF_DEATH', 0, true) -- a notebook and a pen
    end
    CreateThread(function()
        while mode == 'paper' do
            Wait(300)
            if IsEntityDead(PlayerPedId()) then hide() end
        end
    end)
end

local function netOf(ent, car) return car and NetworkGetEntityIsNetworked(ent) and NetworkGetNetworkIdFromEntity(ent) or nil end

local busy = false
open = function(n)
    if busy then return end
    busy = true
    CreateThread(function()
        local net = netOf(n.ent, n.car)
        local r = ask('read', { id = n.id, net = net })
        busy = false
        if r.gone then notes[n.id] = nil end
        if r.error then return say(r.error) end
        if not free() then return end
        show('read', r)
        reading = { id = n.id, net = net }
    end)
end

-- ---------------------------------------------------------------- sticking it
local function aim(angle)
    local cam, rot = GetFinalRenderedCamCoord(), GetFinalRenderedCamRot(2)
    local z, x = math.rad(rot.z), math.rad(rot.x)
    local fwd = vector3(-math.sin(z) * math.cos(x), math.cos(z) * math.cos(x), math.sin(x))
    local ped = PlayerPedId()
    local me = GetEntityCoords(ped)
    local to = cam + fwd * (#(cam - me) + Config.Reach + 1.0)
    -- 1 map, 2 vehicles, 16 objects. The last 4: glass counts too
    local _, hit, pos, n, ent = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(cam.x, cam.y, cam.z, to.x, to.y, to.z, 19, ped, 4))
    if hit ~= 1 and hit ~= true or #(pos - me) > Config.Reach or #n < 0.5 then return end

    n = unit(n)
    local up = math.abs(n.z) > 0.9 and vector3(-math.sin(z), math.cos(z), 0.0) or vector3(0.0, 0.0, 1.0)
    up = unit(up - n * dot(up, n))
    local right = cross(up, n)
    local a = math.rad(angle)
    local r, u = right * math.cos(a) + up * math.sin(a), up * math.cos(a) - right * math.sin(a)

    local kind = ent ~= 0 and GetEntityType(ent) or 0
    local p = pos + n * (kind == 2 and 0.018 or 0.008)
    local out = { r = arr(r), u = arr(u), p = arr(p) }
    if kind == 1 then return end
    if kind == 2 or kind == 3 then
        if IsEntityAttached(ent) then return end
        local l = GetOffsetFromEntityGivenWorldCoords(ent, p.x, p.y, p.z)
        local function turned(v)
            local w = p + v
            return arr(unit(GetOffsetFromEntityGivenWorldCoords(ent, w.x, w.y, w.z) - l))
        end
        out.l, out.r, out.u, out.model = arr(l), turned(r), turned(u), GetEntityModel(ent)
        if kind == 2 then
            out.plate, out.net, out.p = trim(GetVehicleNumberPlateText(ent)), netOf(ent, true), nil
            if out.plate == '' or not out.net then return end
        else
            out.o = arr(GetEntityCoords(ent))
        end
    end
    return out, corners(p, r, u)
end

local function place(note)
    hide()
    if IsPedInAnyVehicle(PlayerPedId(), false) then return say(T.car) end
    mode = 'place'
    local angle, was = math.random(-5, 5) + 0.0, nil
    local function back()
        mode = nil
        block = GetGameTimer() + 400
        send('place', nil)
    end
    CreateThread(function()
        while mode == 'place' do
            for _, c in ipairs({ 14, 15, 16, 17, 24, 25, 37, 140, 141, 142, 177, 199, 200, 257 }) do DisableControlAction(0, c, true) end
            local where, c = aim(angle)
            light = isDay()
            if c then draw(c, 225) end
            if (where ~= nil) ~= was then
                was = where ~= nil
                send('place', { ok = was })
            end
            if IsDisabledControlPressed(0, 15) then angle = angle + 4.0 elseif IsDisabledControlPressed(0, 14) then angle = angle - 4.0 end

            local ped = PlayerPedId()
            if IsEntityDead(ped) or IsPedInAnyVehicle(ped, false) then return back() end
            if IsDisabledControlJustReleased(0, 177) then
                back()
                if not note.pocket then show('write', {}) end -- what you wrote is still on the paper
                return
            end
            if where and IsControlJustReleased(0, 38) then
                back()
                play('mp_common', 'givetake1_a', 900)
                note.place = where
                local r = ask('put', note)
                if r.error then
                    say(r.error)
                elseif not note.pocket then
                    send('wipe')
                end
                return
            end
            Wait(0)
        end
    end)
end

-- ---------------------------------------------------------------- buttons of the page
local function on(name, fn)
    RegisterNUICallback(name, function(d, cb)
        cb({})
        if mode == 'paper' then fn(d or {}) end
    end)
end
RegisterNUICallback('ready', function(_, cb) cb({ text = T, accent = Config.Accent }) end)

on('close', hide)
on('reply', function() show('write', {}) end)
on('stick', function(d) place({ text = d.text, big = d.big, pen = d.pen, pocket = d.pocket }) end)

on('take', function()
    local n = reading
    if not n then return end
    hide()
    local r = ask('take', n)
    if r.ok then play('mp_common', 'givetake1_a', 900) end
    say(r.ok and T.taken:format(Config.Pocket) or r.error)
end)

on('tear', function(d) -- the page shows the tearing and closes by itself
    local n = d.pocket and { pocket = d.pocket } or reading
    if not n then return end
    reading = nil
    local r = ask('tear', n)
    say(r.ok and T.torn or r.error)
end)

-- ---------------------------------------------------------------- commands
RegisterCommand(Config.Command, function()
    if not free() then return end
    if IsPedInAnyVehicle(PlayerPedId(), false) then return say(T.car) end
    show('write', {})
end, false)
if Config.Key ~= '' then RegisterKeyMapping(Config.Command, T.help, 'keyboard', Config.Key) end

RegisterCommand(Config.Pocket, function()
    if not free() then return end
    local r = ask('pocket')
    if r.error then return say(r.error) end
    if #r.list == 0 then return say(T.empty) end
    if free() then show('pocket', r) end
end, false)

TriggerEvent('chat:addSuggestion', '/' .. Config.Command, T.help)
TriggerEvent('chat:addSuggestion', '/' .. Config.Pocket, T.helpPocket)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if mode == 'paper' then SetNuiFocus(false, false) end
    if pen then ClearPedTasks(PlayerPedId()) end
end)
