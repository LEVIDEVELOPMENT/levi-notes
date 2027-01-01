-- Levi-notes © 2027 LEVI. All rights reserved. Free to use, not to sell or upload again. See LICENSE.txt | https://discord.gg/MmFq9zenuY
-- Notes are kept in the server's own storage (KVP). No database needed.
local notes, count, last, asks = {}, 0, {}, {}
local nextId = GetResourceKvpInt('next')
local T = Config.Text

local function save(n) SetResourceKvp('note:' .. n.id, json.encode(n)) end

local function remove(id)
    if not notes[id] then return end
    notes[id], count = nil, count - 1
    DeleteResourceKvp('note:' .. id)
    TriggerClientEvent('Levi-notes:del', -1, id)
end

do -- load
    local h, keys = StartFindKvp('note:'), {}
    local key = FindKvp(h)
    while key do
        keys[#keys + 1] = key
        key = FindKvp(h)
    end
    EndFindKvp(h)
    for _, k in ipairs(keys) do
        local ok, n = pcall(json.decode, GetResourceKvpString(k) or '')
        if ok and type(n) == 'table' and n.id then notes[n.id], count = n, count + 1 else DeleteResourceKvp(k) end
    end
end

-- what other players may know before they read: only where it is
local function public(n)
    return { id = n.id, p = n.p, l = n.l, r = n.r, u = n.u, plate = n.plate, model = n.model, o = n.o }
end

-- ---------------------------------------------------------------- who is it
-- The script stands alone: no framework, no database, no other script. One player has one pocket
local function owner(src)
    return GetPlayerIdentifierByType(src, 'license') or GetPlayerIdentifier(src, 0)
end

local function pocket(who)
    local s = GetResourceKvpString('pocket:' .. who)
    return s and json.decode(s) or {}
end
local function setPocket(who, list)
    if #list == 0 then DeleteResourceKvp('pocket:' .. who) else SetResourceKvp('pocket:' .. who, json.encode(list)) end
end

-- ---------------------------------------------------------------- never trust the client
local function clean(s, chars, lines)
    if type(s) ~= 'string' or #s > chars * 4 or not utf8.len(s) then return '' end
    s = s:gsub('%c', function(c) return c == '\n' and '\n' or ' ' end)
    if utf8.len(s) > chars then s = s:sub(1, utf8.offset(s, chars + 1) - 1) end
    local out, n = {}, 0
    for line in (s .. '\n'):gmatch('(.-)\n') do
        n = n + 1
        if n <= lines then out[n] = line end
    end
    return (table.concat(out, '\n'):gsub('%s+$', ''))
end

local function vec(t, limit)
    if type(t) ~= 'table' then return end
    local out = {}
    for i = 1, 3 do
        local v = tonumber(t[i])
        if not v or not (v >= -limit and v <= limit) then return end
        out[i] = math.floor(v * 10000 + 0.5) / 10000
    end
    return out
end
local function dir(t)
    local v = vec(t, 1.1)
    if not v then return end
    local len = v[1] ^ 2 + v[2] ^ 2 + v[3] ^ 2
    return len > 0.8 and len < 1.2 and v or nil
end

local onesync = GetConvar('onesync', 'off') ~= 'off'
local function near(src, x, y, z, meters)
    if not onesync then return true end
    local c = GetEntityCoords(GetPlayerPed(src))
    return (c.x - x) ^ 2 + (c.y - y) ^ 2 + (c.z - z) ^ 2 <= meters * meters
end
local function trim(s) return (tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', '')) end

local function nearCar(src, net, plate)
    if not onesync then return true end
    net = math.tointeger(tonumber(net))
    local car = net and NetworkGetEntityFromNetworkId(net) or 0
    if car == 0 or not DoesEntityExist(car) or trim(GetVehicleNumberPlateText(car)) ~= plate then return false end
    local c = GetEntityCoords(car)
    return near(src, c.x, c.y, c.z, 14.0)
end

local function checkPlace(src, d)
    if type(d) ~= 'table' then return nil, T.place end
    if onesync and GetPlayerRoutingBucket(src) ~= 0 then return nil, T.place end -- not in a private copy of a room
    local r, u = dir(d.r), dir(d.u)
    if not r or not u then return nil, T.place end
    if d.plate then
        local plate, l = trim(d.plate), vec(d.l, 14)
        if plate == '' or #plate > 12 or not l then return nil, T.place end
        if not nearCar(src, d.net, plate) then return nil, T.far end
        return { plate = plate, model = math.tointeger(tonumber(d.model)), l = l, r = r, u = u }
    end
    local p = vec(d.p, 20000)
    if not p then return nil, T.place end
    if not near(src, p[1], p[2], p[3], Config.Reach + 2.0) then return nil, T.far end
    if d.o then -- a door or another object: the note moves with it
        local o, l, model = vec(d.o, 20000), vec(d.l, 50), math.tointeger(tonumber(d.model))
        if not o or not l or not model then return nil, T.place end
        return { p = p, o = o, l = l, model = model, r = r, u = u }
    end
    return { p = p, r = r, u = u }
end

local function canReach(src, n, net)
    if n.plate then return nearCar(src, net, n.plate) end
    return near(src, n.p[1], n.p[2], n.p[3], Config.Read + 3.0) -- a door can be open
end

-- ---------------------------------------------------------------- what a player can do
local act = {}

function act.all()
    local out = {}
    for _, n in pairs(notes) do out[#out + 1] = public(n) end
    return { list = out }
end

function act.put(src, d, who)
    if last[src] and os.time() - last[src] < Config.Wait then return { error = T.wait } end
    if count >= Config.Total then return { error = T.total } end
    local mine = 0
    for _, n in pairs(notes) do if n.who == who then mine = mine + 1 end end
    if mine >= Config.Max then return { error = T.max } end

    local n, err = checkPlace(src, d.place)
    if not n then return { error = err } end

    if d.pocket then -- a note from the pocket goes back on the street
        local list = pocket(who)
        for i, v in ipairs(list) do
            if v.id == d.pocket then
                n.text, n.big, n.pen, n.by, n.name = v.text, v.big, v.pen, v.by, v.name
                table.remove(list, i)
                setPocket(who, list)
                break
            end
        end
        if not n.text then return { error = T.fail } end
    else
        n.text, n.big = clean(d.text, 400, 9), clean(d.big, 30, 1)
        if n.text == '' and n.big == '' then return { error = T.fail } end
        n.pen = (d.pen == 2 or d.pen == 3) and d.pen or 1
        n.by, n.name = who, GetPlayerName(src)
    end

    nextId = nextId + 1
    SetResourceKvpInt('next', nextId)
    n.id, n.who, n.at = nextId, who, os.time()
    notes[n.id], count, last[src] = n, count + 1, n.at
    save(n)
    TriggerClientEvent('Levi-notes:add', -1, public(n))
    if Config.Log then
        local words = (n.text .. ' / ' .. n.big):gsub('\n', ' ')
        print(('#%d by %s (%s), put up by %s: %s'):format(n.id, n.name, n.by, GetPlayerName(src), words))
    end
    return { ok = true }
end

local function find(src, d)
    local n = notes[d.id]
    if not n then return nil, { error = T.gone, gone = true } end
    if not canReach(src, n, d.net) then return nil, { error = T.far } end
    return n
end

function act.read(src, d)
    local n, err = find(src, d)
    return err or { id = n.id, text = n.text, big = n.big, pen = n.pen }
end

function act.take(src, d, who)
    local n, err = find(src, d)
    if not n then return err end
    local list = pocket(who)
    if #list >= Config.PocketMax then return { error = T.full } end
    table.insert(list, 1, { id = n.id, text = n.text, big = n.big, pen = n.pen, by = n.by, name = n.name })
    setPocket(who, list)
    remove(n.id)
    return { ok = true }
end

function act.tear(src, d, who)
    if d.pocket then
        local list = pocket(who)
        for i, v in ipairs(list) do
            if v.id == d.pocket then
                table.remove(list, i)
                setPocket(who, list)
                return { ok = true }
            end
        end
        return { error = T.fail }
    end
    local n, err = find(src, d)
    if not n then return err end
    remove(n.id)
    return { ok = true }
end

function act.pocket(_, _, who)
    local out = {}
    for i, v in ipairs(pocket(who)) do out[i] = { id = v.id, text = v.text, big = v.big, pen = v.pen } end
    return { list = out }
end

RegisterNetEvent('Levi-notes:ask', function(n, what, d)
    local src = source
    if type(n) ~= 'number' or type(what) ~= 'string' or not act[what] then return end
    local now = GetGameTimer()
    local a = asks[src]
    if not a or now - a.t > 1000 then
        a = { t = now, n = 0 }
        asks[src] = a
    end
    a.n = a.n + 1
    if a.n > 10 then return end
    d = type(d) == 'table' and d or {}
    local who = what ~= 'all' and owner(src) or nil
    local res = (who or what == 'all') and act[what](src, d, who) or { error = T.fail }
    TriggerClientEvent('Levi-notes:answer', src, n, res)
end)

AddEventHandler('playerDropped', function() last[source], asks[source] = nil, nil end)

-- ---------------------------------------------------------------- old notes and admins
CreateThread(function()
    while Config.Days > 0 do
        local old = {}
        for id, n in pairs(notes) do if os.time() - n.at > Config.Days * 86400 then old[#old + 1] = id end end
        for _, id in ipairs(old) do remove(id) end
        Wait(300000)
    end
end)

RegisterCommand(Config.Clear, function(src, args)
    local meters, plates, gone = tonumber(args[1]) or 10.0, {}, {}
    if src ~= 0 and onesync then
        for _, car in ipairs(GetAllVehicles()) do
            local c = GetEntityCoords(car)
            if near(src, c.x, c.y, c.z, meters) then plates[trim(GetVehicleNumberPlateText(car))] = true end
        end
    end
    for id, n in pairs(notes) do
        local hit
        if src == 0 then hit = true -- from the console: all of them
        elseif not onesync then hit = false
        elseif n.plate then hit = plates[n.plate]
        else hit = near(src, n.p[1], n.p[2], n.p[3], meters) end
        if hit then gone[#gone + 1] = id end
    end
    for _, id in ipairs(gone) do remove(id) end
    local text = T.cleared:format(#gone)
    if src == 0 then print(text) else TriggerClientEvent('Levi-notes:say', src, text) end
end, true)

print('Levi-notes by LEVI is ready | https://discord.gg/MmFq9zenuY')
