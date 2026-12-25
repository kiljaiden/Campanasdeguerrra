-- ============================================================================
-- Campañas de Guerra 8.3 - MiniEventos: el núcleo común (CdG.Mini)
-- Cada minievento es una ficha { key, name, icon, short, how, start, tick, hud, points... } en su propio archivo.
--   * «reloj»: empieza a su minuto cada hora, en el mismo frente para todos (La Caravana, La Tormenta, La Corona)
--   * «libre»: cuando quieras
-- Premio completo tres veces al día por minievento; después, una quinta parte.
-- Red: I^m marcador compartido, I^b mejor marca del mes, I^n mensajes propios de un minievento
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mail = CdG.Courier
local floor, sqrt = math.floor, math.sqrt
local Mini = { list = {}, by = {}, tally = {}, away = {}, FULL = 3 }
CdG.Mini = Mini
Mini.ICON = "Interface\\Icons\\"

function Mini.Add(e) Mini.list[#Mini.list + 1] = e; Mini.by[e.key] = e; e.group = e.group or "libre"; return e end

-- ---------------------------------------------------------------------------
-- Azar repetible y geometría
-- ---------------------------------------------------------------------------
function Mini.Hash(s) local h = 7; for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000003 end return h end
--- Número de 0 a 1 que siempre sale igual para la misma semilla y posición.
function Mini.Rnd(seed, i) local h = (seed % 1000003) * 7919 + (i or 0) * 104729 + 12345; h = h % 2147483647; h = h * 16807 % 2147483647; h = h * 16807 % 2147483647; return h / 2147483647 end
--- Se mueve dx metros al este y dy al sur desde un punto del mapa.
function Mini.Shift(map, x, y, dx, dy) local w, h = CdG.ZoneYards(map); return x + dx / w, y + dy / h end
--- Un paso de «step» metros de a hacia b; devuelve el sitio y lo que falta.
function Mini.Step(map, ax, ay, bx, by, step)
    local d = CdG.Yards(map, ax, ay, bx, by)
    if d <= step then return bx, by, 0 end
    return ax + (bx - ax) * step / d, ay + (by - ay) * step / d, d - step
end
--- Sitio a «dist» metros del principio de un recorrido; el segundo dato es true si ya ha llegado.
function Mini.Along(map, stops, dist)
    for i = 2, #stops do
        local a, b = stops[i - 1], stops[i]
        local d = CdG.Yards(map, a.x, a.y, b.x, b.y)
        if dist <= d then local k = d > 0 and dist / d or 1; return a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k, false, i end
        dist = dist - d
    end
    return stops[#stops].x, stops[#stops].y, true, #stops
end
--- Un sitio suelto del frente a entre lo y hi metros de (x, y), al azar; si no hay, el más parecido.
function Mini.SpotNear(front, x, y, lo, hi, skip)
    local good, best, miss = {}, nil, nil
    for _, s in ipairs(Mail.Spots(front)) do
        if not (skip and skip[s]) then
            local d = CdG.Yards(front.map, x, y, s.x, s.y)
            if d >= lo and d <= hi then good[#good + 1] = s end
            local m = d < lo and lo - d or d - hi
            if not miss or m < miss then best, miss = s, m end
        end
    end
    return #good > 0 and good[math.random(#good)] or best
end

-- ---------------------------------------------------------------------------
-- Marcas en el mapa, el minimapa y el mundo (las tablas se reutilizan)
-- ---------------------------------------------------------------------------
local kept = {}
--- Mini.P(id, x, y, nombre, textura, { size, mini, col, r, main, text, radius, num, alpha, scale, noring })
function Mini.P(id, x, y, name, tex, more)
    local p = kept[id]; if not p then p = { id = id, kind = "mini" }; kept[id] = p end
    p.x, p.y, p.name, p.tex = x, y, name or "", tex or Mini.ICON .. "INV_Misc_QuestionMark"
    p.size, p.r, p.mini, p.col, p.main, p.text, p.radius, p.num, p.alpha, p.scale, p.noring = 20, 10, nil, nil, nil, nil, nil, nil, nil, nil, nil
    if more then for k, v in pairs(more) do p[k] = v end end
    return p
end
local points = {}
--- Segundos del reloj con decimales (time() va a saltos de uno).
local off = time() - GetTime()
function Mini.Now() return GetTime() + off end
--- Cadena de n sitios que sale de donde estás.
function Mini.Chain(front, x, y, n, lo, hi)
    local out, skip = {}, {}
    for i = 1, n do local s = Mini.SpotNear(front, x, y, lo, hi, skip); if not s then return out end out[i] = s; skip[s] = true; x, y = s.x, s.y end
    return out
end
local ROSE = { "norte", "noreste", "este", "sureste", "sur", "suroeste", "oeste", "noroeste" }
--- Metros y rumbo para ir de a hacia b.
function Mini.Bearing(map, ax, ay, bx, by)
    local w, h = CdG.ZoneYards(map); local dx, dy = (bx - ax) * w, (ay - by) * h
    return sqrt(dx * dx + dy * dy), ROSE[floor(math.deg(math.atan2(dx, dy)) / 45 + 0.5) % 8 + 1]
end
function Mini.Points(map)
    for i = #points, 1, -1 do points[i] = nil end
    if not map or not CdG.ZoneYards(map) then return points end
    local r = Mini.run
    if r then if r.map == map and r.e.points then r.e.points(r, map, points) end end
    for _, e in ipairs(Mini.list) do
        if e.sched and e.public and not (r and r.e == e) then local s = Mini.Clock(e); if s.active and s.front.map == map and not Mini.away[s.id] then local n = #points; e.public(s, map, points); for i = n + 1, #points do points[i].main = nil end end end      -- quien no juega lo ve, pero sin flecha
    end
    return points
end
function Mini.Target(map) local r = Mini.run; if r and r.map == map and r.e.target then return r.e.target(r) end end
function Mini.Busy()
    if Mini.run then return true end
    for _, e in ipairs(Mini.list) do if e.sched then local s = Mini.Clock(e); if s.active and s.front.map == CdG.curMap and not Mini.away[s.id] then return true end end end
end

-- ---------------------------------------------------------------------------
-- Horario
-- ---------------------------------------------------------------------------
local clocks = {}
--- Turno actual (o el siguiente) de un minievento con hora: { id, start, finish, active, front, data }
function Mini.Clock(e, t)
    t = t or time()
    local c = clocks[e.key]
    if not c or t >= c.finish + 6 or t < c.start - 3600 then
        local start = floor(t / 3600) * 3600 + e.sched * 60
        if t >= start + e.lasts + 6 then start = start + 3600 end
        c = { id = e.key .. floor(start / 3600), start = start, finish = start + e.lasts }
        c.front = CdG.TurnFront(start, e.salt or 0)
        c.data = e.plan and e.plan(c.front, Mini.Hash(c.id)) or nil
        clocks[e.key] = c
    end
    c.active = t >= c.start and t < c.finish
    return c
end

-- ---------------------------------------------------------------------------
-- Libros: premios de hoy, marcas propias y del mes
-- ---------------------------------------------------------------------------
function Mini.Book()
    local c = CdG.char; local day, month = date("%Y%m%d"), CdG.WeekId()
    c.mini = c.mini or { best = {}, plays = {}, relics = {} }
    local b = c.mini
    if b.day ~= day then b.day, b.today = day, {} end
    if b.month ~= month then b.month, b.best = month, {} end
    return b
end
function Mini.Top(key)
    local d = CdG.db; local month = CdG.WeekId()
    if not d.minitop or d.minitop.month ~= month then d.minitop = { month = month } end
    d.minitop[key] = d.minitop[key] or {}
    return d.minitop[key]
end
local function better(e, a, b) if e.low then return a < b end return a > b end
local function record(e, who, v, f)
    local top = Mini.Top(e.key)
    for i, q in ipairs(top) do if q.who == who then if not better(e, v, q.v) then return end table.remove(top, i) break end end
    top[#top + 1] = { who = who, v = v, f = f }
    table.sort(top, function(a, b) return better(e, a.v, b.v) end)
    while #top > 10 do table.remove(top) end
    return top[1].who == who
end
function Mini.Value(e, v) return e.unit == "s" and CdG.Clock(v) or v .. " " .. (e.unit or "puntos") end
--- Gloria y monedas según lo jugado hoy.
function Mini.Share(glory, coins, played) if played > Mini.FULL then return floor(glory / 5), floor(coins / 5) end return floor(glory), floor(coins) end

-- ---------------------------------------------------------------------------
-- Jugar
-- ---------------------------------------------------------------------------
local function Print(s) CdG.Print(s) end
--- Empieza (o se une a) un minievento.
function Mini.Start(key)
    local e = Mini.by[key]; if not e or not CdG.db then return end
    if Mail.run then return Print("Llevas una carta: entrégala o abandónala antes.") end
    if Mini.run then return Print("Ya estás en «" .. Mini.run.e.name .. "». Termínalo o abandónalo antes.") end
    if IsInInstance() then return Print("Los minieventos se juegan en el mundo abierto.") end
    local map, x, y = Mail.Pos()
    local run = { e = e, t0 = GetTime(), pts = 0 }
    if e.sched then
        local s = Mini.Clock(e)
        if not s.active then return Print(("«%s» empieza en %s, en %s."):format(e.name, CdG.Countdown(s.start - time()), s.front.name)) end
        run.s, run.front, run.data, run.id = s, s.front, s.data, s.id
        Mini.away[s.id] = nil
    elseif e.need == "frente" then
        run.front = map and CdG.FRONT_BY_MAP[map]
        if not run.front then return Print("«" .. e.name .. "» se juega en una zona de frente (cualquier zona de exterior de la lista «Frentes»). Ve a una y vuelve a pulsar.") end
    elseif e.need == "mapa" and not (map and CdG.ZoneYards(map)) then return Print("«" .. e.name .. "» necesita sitio: ve a una zona de exterior.") end
    run.map = run.front and run.front.map or map
    if not e.sched and not x and e.need then return Print("El juego aún no sabe dónde estás. Prueba otra vez en un segundo.") end
    local no = e.start and e.start(run, map, x, y)
    if no then return Print(no) end
    Mini.run = run; CdG.Relato.Clear()
    if e.first then Mini.Say(e, e.first) end
    if CdG.UI and CdG.UI.main and CdG.UI.main:IsShown() then CdG.UI.main:Hide() end
    Mail.Shout("«" .. e.name .. "»: " .. (e.go or "¡empieza!"), nil, "ReadyCheck")
    CdG.Changed()
end
--- Acaba con premio: { glory, coins, value (marca), text, win }
function Mini.Finish(r, res)
    if Mini.run ~= r then return end
    Mini.run = nil
    if r.s then Mini.away[r.s.id] = true end
    local e, b = r.e, Mini.Book()
    local count = not e.hidden and (res.win or (res.glory or 0) >= 20)             -- un intento fallido no gasta premio
    if count then b.today[e.key] = (b.today[e.key] or 0) + 1 end
    b.plays[e.key] = (b.plays[e.key] or 0) + 1
    local glory, coins = Mini.Share(res.glory or 0, res.coins or 0, count and b.today[e.key] or (b.today[e.key] or 0) + 1)
    if glory > 0 or coins > 0 then Mail.PayOut(glory, coins) end
    local first, mine
    if res.value and (not e.low or res.win) then
        local v = floor(res.value + 0.5)
        mine = b.best[e.key] == nil or better(e, v, b.best[e.key])
        if mine then b.best[e.key] = v; first = record(e, CdG.myName, v, CdG.myFK); Mail.Send("b", e.key, v, CdG.myFK) end
        res.text = (res.text or "") .. " Marca: " .. Mini.Value(e, v) .. "."
    end
    Mail.Shout("«" .. e.name .. "»: " .. (res.win and "¡conseguido!" or "se acabó") .. (first and " ¡Récord del mes!" or mine and " Tu mejor marca." or ""), nil, res.win and "QUESTCOMPLETED" or "RaidWarning")
    Print(("|cffffcc55%s|r: %s |cffffcc55+%d de gloria, +%d monedas|r.%s"):format(e.name, res.text or "", glory, coins, (b.today[e.key] or 0) > Mini.FULL and " Ya has cobrado los " .. Mini.FULL .. " premios completos de hoy." or ""))
    if e.stop then e.stop(r) end
    if res.win and e.last then Mini.Say(e, e.last, true) end
    if res.win then local clue = CdG.Myst.Find(e.key); if clue then Mini.Clue(clue) end end
    CdG.Changed()
end
--- Habla quien narra el minievento.
function Mini.Say(e, text, long, who) CdG.Relato.Say(e.icon, who or e.who or e.name, text, long) end
function Mini.Clue(text)
    local _, n = CdG.Myst.Known()
    CdG.Relato.Say(Mini.ICON .. "INV_Misc_Spyglass_03", "Caso: " .. CdG.Myst.Case().name, text .. (n >= 5 and " Ya lo sabes todo: abre MiniEventos, El caso, y acusa." or (" Sabes %d de 5 datos."):format(n)), true)
end
--- Lo deja sin premio.
function Mini.Quit(why)
    local r = Mini.run; if not r then return end
    Mini.run = nil
    if r.s then Mini.away[r.s.id] = true end
    if r.e.quit then r.e.quit(r) end
    if r.e.stop then r.e.stop(r) end
    Print("«" .. r.e.name .. "»: " .. (why or "lo has dejado.")); CdG.Changed()
end

-- ---------------------------------------------------------------------------
-- Marcador compartido: cada uno manda su total, así un mensaje perdido o repetido no estropea la suma
-- ---------------------------------------------------------------------------
function Mini.Mark(id, who, f, pts)
    local t = Mini.tally[id] or {}; Mini.tally[id] = t
    local q = t[who] or { f = f, pts = 0 }; t[who] = q
    if pts > q.pts then q.pts, q.at = pts, GetTime() end
end
--- Suma por bando, número de jugadores y lista ordenada de { quién, bando, puntos }.
function Mini.Sum(id)
    local a, h, list = 0, 0, {}
    for who, q in pairs(Mini.tally[id] or {}) do
        if q.f == "A" then a = a + q.pts else h = h + q.pts end
        list[#list + 1] = { who, q.f, q.pts, q.at }
    end
    table.sort(list, function(x, y) if x[3] ~= y[3] then return x[3] > y[3] end return x[1] < y[1] end)
    return a, h, list
end
function Mini.Rank(id, who) for i, q in ipairs((select(3, Mini.Sum(id)))) do if q[1] == who then return i, q end end end

function Mini.Net(what, p, from)
    if what == "m" then
        local id, f, pts = p[3], p[4], tonumber(p[5])
        local key, hour = (id or ""):match("^(%a+)(%d+)$")
        if Mini.by[key or ""] and (f == "A" or f == "H") and pts and pts >= 0 and pts <= 3600 and math.abs(tonumber(hour) - time() / 3600) < 2 then Mini.Mark(id, from, f, pts) end
        return true
    elseif what == "b" then
        local e, v, f = Mini.by[p[3] or ""], tonumber(p[4]), p[5]
        if e and v and v > 0 and v <= (e.cap or 3600) and v >= (e.floor or 1) and (f == "A" or f == "H") then
            if record(e, from, v, f) and CdG.db.chat then Print(("%s tiene el récord del mes de |cffffcc55%s|r: %s."):format(from, e.name, Mini.Value(e, v))) end
        end
        return true
    elseif what == "n" then
        local e = Mini.by[p[3] or ""]
        if e and e.net then e.net(p, from) end
        return true
    end
end

-- ---------------------------------------------------------------------------
-- Pulso
-- ---------------------------------------------------------------------------
local acc, slow, told = 0, 0, {}
local pulse = CreateFrame("Frame")
pulse:SetScript("OnUpdate", function(_, el)
    if Mini.run and Mini.run.e.frame then Mini.run.e.frame(Mini.run) end
    acc = acc + el; if acc < 0.1 then return end
    local dt = acc; acc = 0; slow = slow + dt
    if not CdG.db or not CdG.myFK then return end
    if slow >= 1 then
        slow = 0
        for _, e in ipairs(Mini.list) do
            if e.sched then
                local s = Mini.Clock(e)
                if s.active and not told[s.id] then
                    told[s.id] = true
                    if CdG.db.eventalerts ~= false and time() - s.start < 60 and not IsInInstance() then Print(("Empieza |cffffcc55%s|r en %s. Ábrelo en la ventana MiniEventos (/minieventos)."):format(e.name, s.front.name)) end
                end
            end
        end
    end
    local r = Mini.run; if not r then return end
    if IsInInstance() then return Mini.Quit("has entrado en una estancia.") end
    local map, x, y = Mail.Pos()
    if r.map then
        if map ~= r.map then
            -- con hora: puedes ir de camino desde otra zona; libre: medio minuto para volver
            r.out = (r.out or 0) + dt
            if r.out > 30 and not r.s then return Mini.Quit("has salido de la zona.") end
            if not r.s then return end
            x, y = nil, nil
        else r.out = 0 end
    end
    r.now = GetTime() - r.t0
    if UnitOnTaxi("player") and not r.s then return Mini.Quit("volando no vale.") end
    r.e.tick(r, dt, x, y, UnitIsDeadOrGhost("player") and true or false)
    if Mini.run == r and r.id then
        r.sync = (r.sync or 6) + dt
        if r.sync >= 8 then
            r.sync = 0; local v = floor(r.pts)
            if v ~= r.sent and v > 0 then r.sent = v; Mail.Send("m", r.id, CdG.myFK, v) end
            if v > 0 then Mini.Mark(r.id, CdG.myName, CdG.myFK, v) end
        end
    end
end)
--- Puntos definitivos al acabar un minievento con hora (se mandan ya, sin esperar turno).
function Mini.Seal(r) local v = floor(r.pts); if v > 0 and not r.sealed then r.sealed = true; Mini.Mark(r.id, CdG.myName, CdG.myFK, v); Mail.Send("m", r.id, CdG.myFK, v) end end

-- bajas de jugadores enemigos
local baseKill = CdG.ActionOnKill
function CdG.ActionOnKill(victim) if baseKill then baseKill(victim) end local r = Mini.run; if r and r.e.kill then r.e.kill(r, victim) end end

-- saltos y gestos: varios minieventos se juegan con ellos
hooksecurefunc("JumpOrAscendStart", function() local r = Mini.run; if r and r.e.jump then r.e.jump(r) end end)
hooksecurefunc("DoEmote", function(token) local r = Mini.run; if r and r.e.emote then r.e.emote(r, (token or ""):upper()) end end)
--- El objetivo, si es otro jugador amigo que está al lado.
function Mini.Neighbour() if UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player") and not UnitIsEnemy("player", "target") and CheckInteractDistance("target", 4) then return (UnitName("target")) end end
