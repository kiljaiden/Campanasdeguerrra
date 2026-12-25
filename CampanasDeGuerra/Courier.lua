-- ============================================================================
-- Campañas de Guerra 8.2 - El Correo de Guerra
-- Una carta sellada va de tu capital a la primera línea pasando por unos sellos (puntos de control) en orden.
--   * Cada frente tiene cuatro cartas por bando, con recogidas y entregas distintas; el reloj echa a andar al salir del círculo
--   * El Fantasma: corres contra el recorrido real del mejor correo del mes, aunque no esté conectado
--   * Si caes, la carta queda en el suelo dos minutos: un compañero puede recogerla y seguir, y un enemigo, robarla
--   * También se puede soltar a propósito y hacer relevos
--   * Entregarla en un frente en guerra acelera las capturas de tu bando allí durante 15 minutos
-- Red (mensaje I): I^s salida, I^k sello, I^d carta en el suelo, I^p recogida, I^e entrega, I^g trozo del recorrido
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local floor, max, min = math.floor, math.max, math.min
local Mail = { active = {}, letters = {}, boost = {} }
CdG.Courier = Mail
Mail.STOPS, Mail.GROUND, Mail.TOPSPEED, Mail.BOOST, Mail.DAILY = 5, 120, 26, 900, 5
local EMBARGO = 12          -- lo que tarda quien suelta la carta en poder volver a cogerla

-- ---------------------------------------------------------------------------
-- Rutas (igual en todos los clientes: solo dependen del frente, el bando y el mes)
-- ---------------------------------------------------------------------------
local function rank(seed, n) local h = seed % 1000003; for i = 1, #n.key do h = (h * 31 + n.key:byte(i)) % 1000003 end return h end
--- Los sitios sueltos de un frente (SpotsGen.lua): suelo seco al que se llega andando, lejos de los pueblos.
local spots = {}
function Mail.Spots(front)
    local list = spots[front.key]; if list then return list end
    list = {}
    for i, s in ipairs(CdG.SPOTS and CdG.SPOTS[front.map] or {}) do list[i] = { key = "s" .. i, name = s[1], x = s[2], y = s[3], r = 30, kind = "spot", map = front.map } end
    if #list < 6 then for _, n in ipairs(front.points) do if n.kind == "point" and not n.home then list[#list + 1] = n end end end
    spots[front.key] = list
    return list
end
--- Un recorrido por n sitios, cada uno a entre lo y hi metros del anterior (o lo más parecido que haya). Igual para todos con la misma semilla.
function Mail.SpotRoute(front, seed, n, lo, hi, first)
    local list, out, used, names = {}, {}, {}, {}
    for i, s in ipairs(Mail.Spots(front)) do list[i] = s end
    if #list < n then return end
    -- con «rank» a secas, dos semillas seguidas daban el mismo orden: se mezcla tres veces
    local w = {}; for _, s in ipairs(list) do local h = rank(seed, s); for _ = 1, 3 do h = (h * 48271 + seed * 7 + 11) % 2147483647 end w[s] = h end
    table.sort(list, function(a, b) local x, y = w[a], w[b]; if x ~= y then return x < y end return a.key < b.key end)
    out[1] = first or list[1]; used[out[1]] = true; names[out[1].name] = true
    while #out < n do
        local last, pick, bad = out[#out], nil, nil
        for _, s in ipairs(list) do
            if not used[s] then
                local d = CdG.Yards(front.map, last.x, last.y, s.x, s.y)
                local miss = (d < lo and (lo - d) * 2 or d > hi and d - hi or 0) + (names[s.name] and 60 or 0)
                if not bad or miss < bad then pick, bad = s, miss end
                if bad == 0 then break end
            end
        end
        out[#out + 1] = pick; used[pick] = true; names[pick.name] = true
    end
    return out
end
-- Cuatro cartas por frente. La primera va de capital a capital y dura un mes; las otras tres cambian cada día de sitio de recogida y de entrega
Mail.LETTERS = {
    { name = "Parte de guerra", short = "Parte", text = "De tu capital a la primera línea. La misma ruta todo el mes." },
    { name = "Carta secreta", short = "Secreta", n = 5, lo = 250, hi = 900, text = "La deja un espía en un sitio apartado y la espera otro. Cambia cada día." },
    { name = "Paquete urgente", short = "Urgente", n = 3, lo = 350, hi = 1100, text = "Corta y directa: dos sellos a toda prisa. Cambia cada día." },
    { name = "La vuelta al frente", short = "La vuelta", n = 8, lo = 350, hi = 1200, text = "Siete sellos por toda la zona, para correos de verdad. Cambia cada día." },
}
--- Marca del periodo de una carta: el mes para la primera, el día para las demás.
function Mail.Stamp(v) return (v or 1) == 1 and CdG.WeekId() or floor(time() / 86400) end
local routes = {}
--- Devuelve { recogida, sello1, ..., entrega } o nil si el frente no da para una ruta.
function Mail.Route(front, fk, stamp, v)
    v = v or 1
    local k = front.key .. fk .. v .. ":" .. stamp
    if routes[k] == nil then
        if v == 1 then routes[k] = Mail.MakeRoute(front, fk, stamp) or false
        else
            local seed, L = (stamp * 977 + v * 7717 + (fk == "A" and 13 or 5003)) % 1000003, Mail.LETTERS[v]
            for i = 1, #front.key do seed = (seed * 33 + front.key:byte(i)) % 1000003 end
            routes[k] = Mail.SpotRoute(front, seed, L.n, L.lo, L.hi) or false
        end
    end
    return routes[k] or nil
end
-- en la red y en los récords una carta se llama «frente» (la primera) o «frente/n»
local function tok(front, v) return (v or 1) == 1 and front.key or front.key .. "/" .. v end
local function untok(s) local key, v = (s or ""):match("^([^/]+)/?(%d*)$"); v = v ~= "" and tonumber(v) or 1; local front = CdG.FRONT_BY_KEY[key or ""]; if front and Mail.LETTERS[v] then return front, v end end
Mail.Token, Mail.Untoken = tok, untok
function Mail.MakeRoute(front, fk, month)
    local start = front.caps[fk]
    if not start then return end
    local seed = month * 131 + (fk == "A" and 7 or 4001)
    for i = 1, #front.key do seed = (seed * 33 + front.key:byte(i)) % 1000003 end
    local foe = fk == "A" and "H" or "A"
    local function ok(n) return n.kind == "point" and n.home ~= foe end
    local function by(list) local t = {}; for _, n in ipairs(list) do if ok(n) then t[#t + 1] = n end end table.sort(t, function(a, b) local x, y = rank(seed, a), rank(seed, b); if x ~= y then return x < y end return a.key < b.key end) return t end
    -- el camino más largo (hasta cinco sellos) por las líneas del frente, sin repetir
    local best, path, used, steps = { start }, { start }, { [start] = true }, 0
    local function walk(n)
        steps = steps + 1
        if #path > #best then best = {}; for i, v in ipairs(path) do best[i] = v end end
        if #best > Mail.STOPS or steps > 4000 then return end
        for _, m in ipairs(by(n.links)) do
            if not used[m] then
                used[m] = true; path[#path + 1] = m; walk(m); path[#path] = nil; used[m] = nil
                if #best > Mail.STOPS then return end
            end
        end
    end
    walk(start)
    -- si las líneas no dan, se sigue por el punto libre más cercano
    local have = {}; for _, n in ipairs(best) do have[n] = true end
    while #best <= Mail.STOPS do
        local last, pick, pd = best[#best], nil, nil
        for _, n in ipairs(by(front.points)) do if not have[n] then local d = CdG.Yards(front.map, last.x, last.y, n.x, n.y); if not pd or d < pd then pick, pd = n, d end end end
        if not pick then break end
        have[pick] = true; best[#best + 1] = pick
    end
    return #best >= 4 and best or nil
end
function Mail.Length(front, route) local d = 0; for i = 2, #route do d = d + CdG.Yards(front.map, route[i - 1].x, route[i - 1].y, route[i].x, route[i].y) end return d end
--- Tiempos de oro, plata y límite, en segundos (metros en línea recta: el camino real da rodeos).
function Mail.Par(front, route) local d = Mail.Length(front, route); return floor(d / 8.5), floor(d / 6), floor(d / 3 + 180) end
function Mail.Medal(front, route, t) local g, s = Mail.Par(front, route); return t <= g and "oro" or t <= s and "plata" or "bronce" end

-- ---------------------------------------------------------------------------
-- El recorrido, en texto: 4 letras por muestra (dos para x y dos para y)
-- ---------------------------------------------------------------------------
local ABC = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_"
local VAL = {}; for i = 1, 64 do VAL[ABC:sub(i, i)] = i - 1 end
local function put(v) v = max(0, min(4095, floor(v * 4095 + 0.5))); local a = floor(v / 64); return ABC:sub(a + 1, a + 1) .. ABC:sub(v % 64 + 1, v % 64 + 1) end
function Mail.At(list, k)
    k = max(0, min(1, k)) * (#list - 1)
    local i = floor(k); local a, b = list[i + 1], list[min(#list, i + 2)]
    return a[1] + (b[1] - a[1]) * (k - i), a[2] + (b[2] - a[2]) * (k - i)
end
--- Muestras a intervalos iguales -> texto, con «n» muestras como mucho.
function Mail.Pack(samples, n)
    n = min(n or 100, #samples)
    if n < 2 then return "" end
    local t = {}
    for i = 0, n - 1 do local x, y = Mail.At(samples, i / (n - 1)); t[#t + 1] = put(x) .. put(y) end
    return table.concat(t)
end
function Mail.Unpack(s)
    if type(s) ~= "string" or #s < 8 or #s % 4 ~= 0 or s:find("[^%w%-_]") then return end
    local t = {}
    for i = 1, #s, 4 do t[#t + 1] = { (VAL[s:sub(i, i)] * 64 + VAL[s:sub(i + 1, i + 1)]) / 4095, (VAL[s:sub(i + 2, i + 2)] * 64 + VAL[s:sub(i + 3, i + 3)]) / 4095 } end
    return t
end
--- A qué segundo pasó un recorrido por cada sello.
function Mail.Splits(front, route, list, total)
    local out, i = {}, 2
    for k, p in ipairs(list) do
        while route[i] and CdG.Yards(front.map, p[1], p[2], route[i].x, route[i].y) <= route[i].r + 12 do out[i] = (k - 1) / (#list - 1) * total; i = i + 1 end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Libro del mes (cuenta) y marcas propias (personaje)
-- ---------------------------------------------------------------------------
local function db() return CdG.db end
local function ck(fkey, f) return fkey .. ":" .. f end
function Mail.Book()
    local d = db(); local m = CdG.WeekId()
    if not d.mail or d.mail.month ~= m then d.mail = { month = m, top = {}, ghost = {}, done = { A = 0, H = 0 }, stolen = { A = 0, H = 0 }, seen = {} } end
    local today = Mail.Stamp(2)
    if d.mail.day ~= today then d.mail.day = today; for _, t in ipairs({ d.mail.top, d.mail.ghost }) do for k in pairs(t) do if k:find("/", 1, true) then t[k] = nil end end end end
    return d.mail
end
function Mail.Mine()
    local c = CdG.char; local m = CdG.WeekId()
    if not c.mail or c.mail.month ~= m then c.mail = { month = m, best = {}, runs = 0, stolen = 0, total = c.mail and c.mail.total or 0 } end
    local today = Mail.Stamp(2)
    if c.mail.stamp ~= today then c.mail.stamp = today; for k in pairs(c.mail.best) do if k:find("/", 1, true) then c.mail.best[k] = nil end end end
    return c.mail
end
local function addTop(front, v, f, who, t, medal)
    local b = Mail.Book(); local k = ck(tok(front, v), f)
    local top = b.top[k] or {}; b.top[k] = top
    for i, e in ipairs(top) do if e.who == who then if e.t <= t then return end table.remove(top, i) break end end
    top[#top + 1] = { who = who, t = t, m = medal }
    table.sort(top, function(x, y) return x.t < y.t end)
    while #top > 10 do table.remove(top) end
    return top[1].who == who and top[1].t == t
end
--- El fantasma contra el que se corre: el mejor recorrido conocido del mes, propio o ajeno.
function Mail.Ghost(front, f, v)
    local k = ck(tok(front, v), f)
    local g, mine = Mail.Book().ghost[k], Mail.Mine().best[k]
    if mine and mine.path and (not g or mine.t < g.t) then g = { t = mine.t, who = CdG.myName, path = mine.path } end
    return g
end

-- ---------------------------------------------------------------------------
-- El frente urgente: cada hora, uno de los que están en guerra paga el doble
-- ---------------------------------------------------------------------------
function Mail.Urgent(t)
    t = t or time()
    local hour, list = floor(t / 3600), CdG.FeaturedList and CdG.FeaturedList() or {}
    local war = {}
    for _, e in ipairs(list) do if CdG.FrontOpen(e.front) and e.front.caps[CdG.myFK or "A"] then war[#war + 1] = e.front end end
    if #war == 0 then return nil, (hour + 1) * 3600 end
    return war[hour * 7 % #war + 1], (hour + 1) * 3600
end

-- ---------------------------------------------------------------------------
-- Carrera
-- ---------------------------------------------------------------------------
local function Print(s) CdG.Print(s) end
local function shout(text, fk, sound)
    if db().alerts then local c = fk and CdG.FactionColor(fk) or CdG.C.gold; RaidNotice_AddMessage(RaidWarningFrame, text, { r = c[1], g = c[2], b = c[3] }) end
    if sound and db().sound then PlaySound(sound) end
end
local function send(...) CdG.Send(strjoin("^", "I", ...), true) end
local function i2(v) return ("%d"):format(floor(v + 0.5)) end
local lastX, lastY
--- Mapa y posición al instante (PlayerPos va por detrás medio segundo).
function Mail.Pos()
    local map, x, y = CdG.PlayerPos()
    if map and not WorldMapFrame:IsShown() and GetMapInfo() == map then local a, b = GetPlayerMapPosition("player"); if a and (a > 0 or b > 0) then x, y = a, b end end
    if x and (x > 0 or y > 0) then lastX, lastY = x, y; return map, x, y end
end
Mail.Shout, Mail.Send = shout, send
local function changed() CdG.Changed(); if Mail.OnChange then Mail.OnChange() end end

--- Prepara una carta de un frente: hay que ir a recogerla.
function Mail.Take(front, v)
    v = v or 1
    if CdG.Mini and CdG.Mini.run then return Print("Termina antes el minievento en el que estás.") end
    if Mail.run then return Print("Ya llevas una carta. Suéltala o abandónala antes.") end
    local route = Mail.Route(front, CdG.myFK, Mail.Stamp(v), v)
    if not route then return Print("En ese frente no hay correo para tu bando.") end
    Mail.run = { front = front, v = v, tok = tok(front, v), f = CdG.myFK, route = route, i = 1, state = "ir", names = CdG.myName, ghost = Mail.Ghost(front, CdG.myFK, v) }
    if Mail.run.ghost then Mail.run.gpath = Mail.Unpack(Mail.run.ghost.path); if Mail.run.gpath then Mail.run.gsplit = Mail.Splits(front, route, Mail.run.gpath, Mail.run.ghost.t) end end
    Print("Recoge la carta en |cffffcc55" .. route[1].name .. "|r (" .. front.name .. "). La flecha te lleva. El tiempo empieza cuando salgas del círculo.")
    changed()
end
local function stop() Mail.run = nil; changed() end
function Mail.Abandon()
    if not Mail.run then return Print("No llevas ninguna carta.") end
    if Mail.run.state == "correr" then send("x", Mail.run.uid) end
    stop(); Print("Has abandonado el correo.")
end
local function lose(why) if Mail.run and Mail.run.state == "correr" then send("x", Mail.run.uid) end stop(); shout("Correo perdido: " .. why, CdG.myFK, "RaidWarning"); Print("Has perdido la carta: " .. why) end

--- Deja la carta en el suelo: al morir, o para pasarla a un compañero.
function Mail.Drop(dead)
    local r = Mail.run
    if not r or r.state ~= "correr" then return dead or Print("No llevas ninguna carta en marcha.") end
    local x, y = lastX, lastY
    if not x then return end
    local t = GetTime() - r.t0
    Mail.letters[r.uid] = { uid = r.uid, front = r.front, v = r.v, f = r.f, x = x, y = y, i = r.i, t = t, at = GetTime(), names = r.names, by = CdG.myName, pvp = r.pvp, free = GetTime() + (dead and 1 or EMBARGO) }
    send("d", r.uid, r.tok, r.f, i2(x * 10000), i2(y * 10000), r.i, i2(t), r.names, r.pvp and 1 or 0)
    stop()
    Print(dead and "Has caído: la carta está en el suelo. Vuelve a por ella antes de 2 minutos, o que la coja un compañero." or "Has soltado la carta. Un compañero con el addon puede recogerla pasando por encima (2 minutos).")
end

local LINES = { "«Aguantad. Los refuerzos salen al alba.»", "«El puente está minado. Id por el vado.»", "«Han cambiado la guardia: atacad al anochecer.»", "«No os fiéis del mercader del camino.»", "«La munición va en los toneles de cerveza.»", "«Nuestro espía lleva una pluma roja.»", "«Quemad esta carta después de leerla.»", "«El General pregunta si queda cecina.»" }
local PAY = { oro = { 80, 20 }, plata = { 60, 14 }, bronce = { 40, 8 } }
--- Gloria y monedas de una entrega.
function Mail.Reward(medal, pvp, urgent, spent) local p = PAY[medal]; local k = (pvp and 1.5 or 1) * (urgent and 2 or 1); if spent then return 10, 0 end return floor(p[1] * k), floor(p[2] * k) end
local function pay(glory, coins) CdG.AddGlory(glory); CdG.char.coins = min(CdG.MAX_COINS, (CdG.char.coins or 0) + coins) end
Mail.PayOut = pay
local function empower(front, f) if CdG.FrontOpen(front) then Mail.boost[ck(front.key, f)] = time() + Mail.BOOST return true end end
local baseMult = CdG.CaptureMult
function CdG.CaptureMult(n, fk)
    local m = baseMult and baseMult(n, fk) or 1
    if n and n.front and fk and (Mail.boost[ck(n.front.key, fk)] or 0) > time() then m = m * 0.9 end
    return m
end

local function deliver(r)
    local t = floor(GetTime() - r.t0 + 0.5)
    local medal = Mail.Medal(r.front, r.route, t)
    local me = Mail.Mine()
    local today = date("%Y%m%d")
    if me.day ~= today then me.day, me.today = today, 0 end
    me.today = me.today + 1; me.runs = me.runs + 1; me.total = (me.total or 0) + 1
    local urgent = Mail.Urgent() == r.front
    local glory, coins = Mail.Reward(medal, r.pvp, urgent, me.today > Mail.DAILY)
    pay(glory, coins)
    local solo, k = r.names == CdG.myName, ck(r.tok, r.f)
    local path = solo and Mail.Pack(r.samples, 100) or nil
    local first = addTop(r.front, r.v, r.f, r.names, t, medal)
    local best = me.best[k]
    if solo and (not best or t < best.t) then me.best[k] = { t = t, path = path, m = medal } end
    local book = Mail.Book(); book.done[r.f] = book.done[r.f] + 1; book.seen[r.uid] = true
    local help = empower(r.front, r.f)
    send("e", r.uid, r.tok, r.f, t, r.names)
    if first and path and path ~= "" then
        book.ghost[k] = { t = t, who = CdG.myName, path = path }
        for i = 1, #path, 180 do send("g", r.tok, r.f, t, i, #path, path:sub(i, i + 179)) end
    end
    stop(); Mail.Tale(r, #r.route)
    local clue = CdG.Myst.Find("correo"); if clue then CdG.Mini.Clue(clue) end
    shout(("¡Carta entregada! %s · %s%s"):format(CdG.Clock(t), medal, first and " · ¡récord del mes!" or ""), CdG.myFK, "QUESTCOMPLETED")
    Print(("Carta entregada en %s (%s%s%s): |cffffcc55+%d de gloria, +%d monedas|r.%s"):format(CdG.Clock(t), medal, r.pvp and ", con JcJ" or "", urgent and ", urgente" or "", glory, coins, me.today > Mail.DAILY and " Has pasado las " .. Mail.DAILY .. " cartas de hoy: el resto dan poco." or ""))
    if help then Print("Tu bando captura un 10% más rápido en " .. r.front.name .. " durante 15 minutos.") end
    CdG.Log(("%s entregó el correo de %s en %s"):format(r.names, r.front.name, CdG.Clock(t)))
end

local function pvpOn() return UnitIsPVP("player") and true or false end
local function resume(l)
    local route = Mail.Route(l.front, l.f, Mail.Stamp(l.v), l.v)
    if not route then return end
    Mail.run = { front = l.front, v = l.v, tok = tok(l.front, l.v), f = l.f, route = route, i = l.i, state = "correr", uid = l.uid, t0 = GetTime() - l.t - (GetTime() - l.at), leg = GetTime(), lx = l.x, ly = l.y, pvp = l.pvp and pvpOn(), samples = {},
        names = l.names:find(CdG.myName, 1, true) and l.names or CdG.Cut(l.names .. "+" .. CdG.myName, 60) }
    if l.names == CdG.myName then Mail.run.names = CdG.myName .. " (caída)" end
    shout("¡Tienes la carta! Sello " .. (l.i - 1) .. " de " .. (#route - 1), CdG.myFK, "MapPing")
end
local function pickup(map, x, y)
    for uid, l in pairs(Mail.letters) do
        if GetTime() - l.at > Mail.GROUND then Mail.letters[uid] = nil; changed()
        elseif l.front.map == map and not (l.by == CdG.myName and GetTime() < l.free) and not UnitIsDeadOrGhost("player") and not UnitOnTaxi("player") and CdG.Yards(map, x, y, l.x, l.y) < 15 then
            if l.f == CdG.myFK then
                if not Mail.run or Mail.run.state == "ir" then Mail.letters[uid] = nil; send("p", uid, CdG.myFK); resume(l); changed() end
            else
                Mail.letters[uid] = nil; send("p", uid, CdG.myFK)
                local b = Mail.Book(); b.stolen[CdG.myFK] = b.stolen[CdG.myFK] + 1; Mail.Mine().stolen = Mail.Mine().stolen + 1
                pay(60, 15); shout("¡Has interceptado el correo enemigo!", CdG.myFK, "QUESTCOMPLETED")
                Print("Has robado la carta de " .. l.names .. ": |cffffcc55+60 de gloria, +15 monedas|r. Decía: |cffd8c8a0" .. LINES[floor(l.t) % #LINES + 1] .. "|r")
                CdG.Log(CdG.myName .. " interceptó el correo de " .. l.names .. " en " .. l.front.name); changed()
            end
            return
        end
    end
end

local acc, sample = 0, 0
local driver = CreateFrame("Frame")
driver:SetScript("OnUpdate", function(_, e)
    acc = acc + e; if acc < 0.2 then return end
    local dt = acc; acc = 0
    if not CdG.db or not CdG.myFK then return end
    local r = Mail.run
    if not r and not next(Mail.letters) then return end
    local map, x, y = Mail.Pos()
    if x and next(Mail.letters) then pickup(map, x, y); r = Mail.run end
    if not r or not x then return end
    local now, there = GetTime(), map == r.front.map
    if r.state ~= "correr" then
        local s = r.route[1]
        local inside = there and CdG.Yards(map, x, y, s.x, s.y) <= s.r and not UnitIsDeadOrGhost("player")
        if inside and r.state == "ir" then r.state = "lista"; shout("Carta en mano. ¡Sal cuando quieras!", CdG.myFK, "ReadyCheck"); if not r.told then r.told = true; Mail.Tale(r, 1) end changed()
        elseif r.state == "lista" and not inside then
            if not there or UnitOnTaxi("player") then r.state = "ir" return end
            r.state, r.t0, r.leg, r.i, r.lx, r.ly, r.pvp, r.samples = "correr", now, now, 2, x, y, pvpOn(), { { x, y } }
            r.uid = CdG.myName .. time(); sample = 0
            send("s", r.uid, r.tok, r.f, r.pvp and 1 or 0)
            shout("¡En marcha! Próximo sello: " .. r.route[2].name, CdG.myFK, "igCharacterInfoOpen"); changed()
        end
        return
    end
    -- en carrera
    if UnitOnTaxi("player") then return lose("el correo no viaja en grifo.") end
    if not there then r.out = (r.out or 0) + dt; if r.out > 30 then lose("has salido del frente.") end return end
    r.out = nil
    local _, _, limit = Mail.Par(r.front, r.route)
    if now - r.t0 > limit then return lose("se ha acabado el tiempo.") end
    if r.pvp and not pvpOn() then r.pvp = false; Print("Sin JcJ activo la carta vale menos.") end
    sample = sample + dt
    if sample >= 2 then sample = sample - 2; r.samples[#r.samples + 1] = { x, y } end
    local s = r.route[r.i]
    if CdG.Yards(map, x, y, s.x, s.y) <= s.r and not UnitIsDeadOrGhost("player") then
        local d = CdG.Yards(map, r.lx, r.ly, x, y)
        if d / max(1, now - r.leg) > Mail.TOPSPEED then return lose("nadie corre tanto sin magia.") end
        r.leg, r.lx, r.ly = now, x, y
        local g = r.gsplit and r.gsplit[r.i]
        r.diff = g and (now - r.t0) - g or nil
        if r.i == #r.route then r.samples[#r.samples + 1] = { x, y }; return deliver(r) end
        shout(("Sello %d de %d%s"):format(r.i - 1, #r.route - 1, r.diff and (" · %+.0f s"):format(r.diff) or ""), CdG.myFK, "MapPing")
        send("k", r.uid, r.tok, r.f, r.i); Mail.Tale(r, r.i)
        r.i = r.i + 1; changed()
    end
end)
driver:RegisterEvent("PLAYER_DEAD"); driver:SetScript("OnEvent", function() if Mail.run and Mail.run.state == "correr" then Mail.Drop(true) end end)

-- ---------------------------------------------------------------------------
-- Red
-- ---------------------------------------------------------------------------
local parts = {}
Mail.Empower = empower
local function near(front, x, y, yards) local map, px, py = Mail.Pos(); return map == front.map and CdG.Yards(map, px, py, x, y) <= yards end
CdG.PayloadHandlers = CdG.PayloadHandlers or {}
CdG.PayloadHandlers.I = function(p, from)
    local what, uid = p[2], p[3]
    if CdG.Mini and CdG.Mini.Net(what, p, from) then return end
    if what == "g" then
        local front, v = untok(p[3])
        local f, t, at, len, data = p[4], tonumber(p[5]), tonumber(p[6]), tonumber(p[7]), p[8]
        if not front or (f ~= "A" and f ~= "H") or not t or not at or not len or len > 400 or not data then return end
        local id = from .. p[3] .. f .. t
        local b = parts[from]; if not b or b.id ~= id then b = { id = id, n = 0 }; parts[from] = b end
        if not b[at] then b[at] = data; b.n = b.n + #data end
        if b.n < len then return end
        parts[from] = nil
        local s = ""; for i = 1, len, 180 do s = s .. (b[i] or "") end
        local route, list = Mail.Route(front, f, Mail.Stamp(v), v), Mail.Unpack(s)
        -- un recorrido vale si pasa por todos los sellos y a una velocidad posible
        if not route or not list or #s ~= len or t < Mail.Length(front, route) / Mail.TOPSPEED or not Mail.Splits(front, route, list, t)[#route] then return end
        local k, g = ck(tok(front, v), f), Mail.Book().ghost
        if not g[k] or t < g[k].t then g[k] = { t = t, who = from, path = s }; changed() end
        return
    end
    if what == "p" then
        local l, f = Mail.letters[uid or ""], p[4]
        local r = Mail.run
        if r and r.uid == uid and r.state == "correr" and from < CdG.myName then stop(); Print(from .. " ha cogido la carta antes que tú.") return end      -- a la vez: gana el primero por orden de nombre
        if not l then return end
        Mail.letters[uid] = nil
        if f == l.f then if f == CdG.myFK then Print("|cffffcc55" .. from .. "|r ha recogido la carta y sigue la ruta.") end
        else
            local b = Mail.Book(); if b.stolen[f] then b.stolen[f] = b.stolen[f] + 1 end
            Mail.active[uid] = nil
            shout(from .. (f == CdG.myFK and " ha interceptado el correo enemigo" or " nos ha robado el correo") .. " en " .. l.front.name, f)
        end
        return changed()
    end
    if what == "x" then Mail.active[uid or ""] = nil; Mail.letters[uid or ""] = nil; return changed() end
    local front, v = untok(p[4])
    local f = p[5]
    if not front or (f ~= "A" and f ~= "H") or not uid then return end
    local foe = f ~= CdG.myFK
    if what == "s" or what == "k" then
        local new = not Mail.active[uid]
        Mail.active[uid] = { who = from, front = front, v = v, f = f, i = what == "k" and tonumber(p[6]) or 1, at = time() }
        if new and db().mailalerts ~= false and (CdG.current == front or Mail.Urgent() == front) then
            if foe then shout("¡Correo enemigo en " .. front.name .. "! Interceptadlo", f, "RaidWarning") else Print("|cffffcc55" .. from .. "|r lleva el correo por " .. front.name .. ". Escoltarlo hasta la entrega da gloria.") end
        end
    elseif what == "d" then
        local x, y, i, t = tonumber(p[6]), tonumber(p[7]), tonumber(p[8]), tonumber(p[9])
        if not x or not y or not i or not t or i < 2 or i > 8 then return end
        Mail.letters[uid] = { uid = uid, front = front, v = v, f = f, x = x / 10000, y = y / 10000, i = i, t = t, at = GetTime(), names = p[10] or from, by = from, pvp = p[11] == "1", free = 0 }
        if CdG.current == front then shout(foe and "¡La carta enemiga está en el suelo!" or "¡Nuestra carta está en el suelo! Recogedla", f, "MapPing") end
    elseif what == "e" then
        local t, names = tonumber(p[6]), p[7]
        local b = Mail.Book()
        Mail.active[uid] = nil; Mail.letters[uid] = nil
        local route = Mail.Route(front, f, Mail.Stamp(v), v)
        if b.seen[uid] or not route or not t or t < Mail.Length(front, route) / Mail.TOPSPEED then return end
        b.seen[uid] = true; b.done[f] = b.done[f] + 1
        addTop(front, v, f, (names and names ~= "") and names or from, t, Mail.Medal(front, route, t))
        local boosted = empower(front, f)
        CdG.Log(("%s entregó el correo de %s en %s"):format(names or from, front.name, CdG.Clock(t)))
        if not foe then
            local last = route[#route]
            if boosted and CdG.current == front then Print("El correo de " .. from .. " ha llegado: capturáis un 10% más rápido en " .. front.name .. " durante 15 minutos.") end
            if (UnitInParty(from) or UnitInRaid(from)) and near(front, last.x, last.y, 120) then pay(20, 3); Print("Has escoltado el correo de " .. from .. ": +20 de gloria, +3 monedas.") end
        end
    end
    changed()
end

-- ---------------------------------------------------------------------------
-- Para los mapas, la flecha y el mundo
-- ---------------------------------------------------------------------------
--- Próximo sitio al que ir: x, y, nombre, punto.
function Mail.Target(map)
    local r = Mail.run
    if r and r.front.map == map then local n = r.route[r.i]; return n.x, n.y, r.i == 1 and "Recoge la carta: " .. n.name or n.name, n end
end
--- Dónde va ahora mismo el fantasma: x, y (nil si ya ha llegado o no hay).
function Mail.GhostPos() local r = Mail.run; if r and r.state == "correr" and r.gpath then local k = (GetTime() - r.t0) / r.ghost.t; if k < 1 then return Mail.At(r.gpath, k) end end end
