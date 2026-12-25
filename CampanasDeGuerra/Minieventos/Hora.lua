-- ============================================================================
-- Campañas de Guerra 8.3 - Minieventos con hora: La Caravana, La Tormenta y La Corona Errante
-- El sitio y el recorrido salen de la hora, así que todos los jugadores ven lo mismo en el mismo momento.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mini, Mail = CdG.Mini, CdG.Courier
local I, C = Mini.ICON, CdG.C
local floor, max, min = math.floor, math.max, math.min

--- Al llegar la hora: sella los puntos y espera cuatro segundos a los de los demás. «done» si ya se puede cerrar.
local function over(r) local t = time(); if t < r.s.finish then return end Mini.Seal(r); return true, t >= r.s.finish + 4 end
local function left(s) return CdG.Clock(max(0, s.finish - Mini.Now())) end
local function sides(id) local a, h = Mini.Sum(id); return ("|cff4a8cff%d|r - |cffff4033%d|r"):format(a, h) end
local function away(r) return "Ve a " .. r.front.name end

-- ---------------------------------------------------------------------------
-- La Caravana
-- ---------------------------------------------------------------------------
local function cart(s) local d = s.data; if not d then return end return Mini.Along(s.front.map, d.stops, d.len * max(0, min(1, (Mini.Now() - s.start) / (s.finish - s.start)))) end
local CART = { "El carretero azuza a los bueyes: «Llevo pan para quien me proteja. Hoy no pregunto por la bandera.»", "Se rompe una rueda. Mientras la cambian, el carretero cuenta que ayer pasó por aquí mismo... y que el pueblo estaba entero.", "Bajo la lona se mueve algo. «Son gallinas», dice el carretero. Las gallinas estornudan.", "Una niña saca la cabeza de entre los sacos: «¿Falta mucho para la paz?»", "Fin del camino. Bajan doce niños de debajo de la lona. Nunca hubo pan." }
Mini.Add({ key = "caravana", name = "La Caravana", icon = I .. "INV_Crate_01", group = "hora", sched = 0, lasts = 900, salt = 0, unit = "puntos", cap = 1200,
    short = "Escolta un carro que cruza el frente", go = "alcanza el carro",
    how = "Un carro cruza el frente durante 15 minutos, a paso lento. Quédate a menos de 30 metros: sumas medio punto por segundo para tu bando, y 15 por cada enemigo abatido junto a él. Al llegar, el bando con más puntos se lleva la carga.",
    first = "«¡Eh, tú! Este carro sale ya. Camina a mi lado y no hagas preguntas.»", who = "El carretero", last = "El carretero te estrecha la mano. «Si alguien pregunta, llevaba pan.»",
    plan = function(front, seed) local st = Mail.SpotRoute(front, seed, 5, 250, 650); return st and { stops = st, len = Mail.Length(front, st) } end,
    tick = function(r, dt, x, y, dead)
        local wait, done = over(r)
        if done then
            local a, h = Mini.Sum(r.id); local mine, foe = CdG.myFK == "A" and a or h, CdG.myFK == "A" and h or a
            local win, part = r.pts >= 40 and mine >= foe, min(1, r.pts / 200)
            return Mini.Finish(r, { win = win, glory = (win and 100 or 45) * part, coins = (win and 28 or 10) * part, value = r.pts >= 1 and r.pts or nil, text = (mine >= foe and "tu bando se queda la carga" or "la carga es del enemigo") .. (" (%d - %d)."):format(a, h) })
        end
        if wait then return end
        local cx, cy, _, i = cart(r.s); if not cx then return end
        r.d = x and CdG.Yards(r.map, x, y, cx, cy)
        r.near = r.d and r.d <= 30 and not dead
        if r.near then r.pts = r.pts + dt * 0.5; if r.leg ~= i then r.leg = i; Mini.Say(r.e, CART[i - 1]) end end
    end,
    kill = function(r, v) if r.near then r.pts = r.pts + 15; CdG.Print("Has defendido el carro de " .. v .. ": +15 puntos.") end end,
    stop = function() end, quit = function(r) Mini.Seal(r) end,
    public = function(s, map, out)
        local x, y = cart(s); if not x then return end
        out[#out + 1] = Mini.P("carro", x, y, "La Caravana", I .. "INV_Crate_01", { r = 30, size = 26, mini = 17, main = true, text = "Escoltar suma puntos. Quedan " .. left(s) })
        local e = s.data.stops[#s.data.stops]; out[#out + 1] = Mini.P("carro2", e.x, e.y, "Fin del camino", I .. "INV_Misc_Map_01", { size = 16, scale = 0.7 })
    end,
    points = function(r, map, out) return r.e.public(r.s, map, out) end,
    target = function(r) local x, y = cart(r.s); return x, y, "La Caravana" end,
    hud = function(r) return { big = left(r.s), info = r.near and "|cff5cdc7aEscoltando|r" or r.d and ("El carro está a %d m"):format(r.d) or away(r), sub = "Tú: " .. floor(r.pts) .. "    " .. sides(r.id), bar = 1 - (r.s.finish - Mini.Now()) / r.e.lasts } end })

-- ---------------------------------------------------------------------------
-- La Tormenta
-- ---------------------------------------------------------------------------
local function eye(s)
    local p = max(0, min(1, (Mini.Now() - s.start) / (s.finish - s.start)))
    if not s.data then return end
    local x, y = Mini.Along(s.front.map, s.data.stops, s.data.len * p)
    return x, y, 22 + 280 * (1 - p) ^ 1.3, p
end
Mini.Add({ key = "tormenta", name = "La Tormenta", icon = I .. "Spell_Nature_Cyclone", group = "hora", sched = 20, lasts = 480, salt = 1, unit = "puntos", cap = 480,
    short = "Aguanta dentro del ojo, que encoge y se mueve", go = "corre al ojo de la tormenta",
    how = "El único sitio seguro es el ojo de la tormenta: un círculo de 300 metros que en 8 minutos encoge hasta 22, y además se mueve. Fuera pierdes aliento; a cero, se acabó. Un punto por segundo dentro. Los enemigos también querrán entrar.",
    first = "El cielo se pone verde. Una chamana grita desde la colina: «¡Al ojo! ¡El ojo es lo único que respira!»", who = "La chamana", last = "La tormenta se deshace como si nunca hubiera existido. En la hierba queda dibujada una mano abierta.",
    plan = function(front, seed) local st = Mail.SpotRoute(front, seed, 3, 160, 330); return st and { stops = st, len = Mail.Length(front, st) } end,
    start = function(r) r.hp = 100 end,
    tick = function(r, dt, x, y, dead)
        local wait, done = over(r)
        local function out(win) local k = r.pts / 480; Mini.Finish(r, { win = win, glory = 90 * k + (win and 20 or 0), coins = 22 * k + (win and 6 or 0), value = r.pts >= 1 and r.pts or nil, text = win and "has aguantado hasta el final." or "la tormenta te ha llevado." }) end
        if done then return out(r.pts >= 90) end
        if wait then return end
        local cx, cy, rad = eye(r.s); if not cx then return end
        r.d = x and CdG.Yards(r.map, x, y, cx, cy); r.rad = rad
        r.near = r.d and r.d <= rad and not dead
        if r.near then
            r.inz = true; r.hp = min(100, r.hp + 4 * dt); r.pts = r.pts + dt
        elseif r.inz then
            r.hp = r.hp - (dead and 100 or 9 * dt)
            if not r.warn or GetTime() > r.warn then r.warn = GetTime() + 4; Mail.Shout("¡Fuera del ojo! Vuelve dentro", nil, "RaidWarning") end
            if r.hp <= 0 then Mini.Seal(r); return out(false) end
        end
    end,
    quit = function(r) Mini.Seal(r) end,
    public = function(s, map, out)
        local x, y, rad = eye(s); if not x then return end
        out[#out + 1] = Mini.P("ojozona", x, y, "Ojo de la tormenta", nil, { radius = rad, col = { 0.4, 0.9, 1 } })
        out[#out + 1] = Mini.P("ojo", x, y, "Ojo de la tormenta", I .. "Spell_Nature_Cyclone", { size = 22, mini = 16, r = rad, main = true, text = "Quedan " .. left(s) })
    end,
    points = function(r, map, out) return r.e.public(r.s, map, out) end,
    target = function(r) local x, y = eye(r.s); return x, y, "El ojo de la tormenta" end,
    hud = function(r) return { big = left(r.s), info = r.near and "|cff5cdc7aDentro del ojo|r" or r.d and ("|cffff6040Fuera: %d m|r"):format(max(0, r.d - (r.rad or 0))) or away(r), sub = "Aliento " .. floor(max(0, r.hp)) .. "%   Puntos " .. floor(r.pts), bar = max(0, r.hp) / 100, col = r.hp < 40 and C.horde or C.accent } end })

-- ---------------------------------------------------------------------------
-- La Corona Errante
-- ---------------------------------------------------------------------------
local JUMP = 75
local function crown(s) if not s.data then return end local n = floor((Mini.Now() - s.start) / JUMP) + 1; n = max(1, min(#s.data, n)); return s.data[n], n, JUMP - (Mini.Now() - s.start) % JUMP end
local KING = { "«Yo, el rey sin nombre, busco cabeza.»", "«Esa no. Me aprieta.»", "«Reiné sobre tres colinas y un pato. Fueron buenos tiempos.»", "«¿Oyes los tambores? No son por ti. Todavía.»", "«Todos los que me llevaron murieron en la cama. En la cama de otro.»", "«Corre, corre. A las coronas nos gusta que nos persigan.»", "«Una vez fui de hojalata. No se lo digas a nadie.»", "«Última parada. Si me sujetas, te contaré un secreto.»" }
Mini.Add({ key = "corona", name = "La Corona Errante", icon = I .. "INV_Crown_01", group = "hora", sched = 40, lasts = 600, salt = 2, unit = "puntos", cap = 900,
    short = "Sujeta una corona que salta de sitio", go = "ve a por la corona",
    how = "Una corona encantada se posa en un sitio y, cada 75 segundos, salta a otro. Mientras estés a menos de 10 metros sumas un punto por segundo, y abatir a un enemigo junto a ella da 15. Al acabar los 10 minutos, quien tenga más puntos es el rey.",
    first = "«Dicen que quien me lleve mandará en los dos bandos. Lo digo yo, sobre todo.»", who = "La corona", last = "«Mi secreto: nunca hubo un rey. Solo una corona aburrida.»",
    plan = function(front, seed) return Mail.SpotRoute(front, seed, 8, 130, 420) end,
    tick = function(r, dt, x, y, dead)
        local wait, done = over(r)
        if done then
            local pos = r.pts >= 1 and Mini.Rank(r.id, CdG.myName); local king = pos == 1
            return Mini.Finish(r, { win = r.pts >= 60, glory = min(90, r.pts / 3) + (king and r.pts >= 60 and 30 or 0), coins = min(20, r.pts / 12) + (king and r.pts >= 60 and 10 or 0), value = r.pts >= 1 and r.pts or nil, text = king and "¡la corona es tuya!" or pos and ("has quedado en el puesto %d."):format(pos) or "no has llegado a tocar la corona." })
        end
        if wait then return end
        local n, i = crown(r.s); if not n then return end
        r.d = x and CdG.Yards(r.map, x, y, n.x, n.y); r.near = r.d and r.d <= 10 and not dead
        if r.i ~= i then if r.i then Mail.Shout("¡La corona salta!", nil, "MapPing") end r.i = i end
        if r.near then r.pts = r.pts + dt; if r.heard ~= i then r.heard = i; Mini.Say(r.e, KING[i]) end end
    end,
    kill = function(r) if r.near then r.pts = r.pts + 15; CdG.Print("Has defendido la corona: +15 puntos.") end end,
    quit = function(r) Mini.Seal(r) end,
    public = function(s, map, out) local n, _, t = crown(s); if n then out[#out + 1] = Mini.P("corona", n.x, n.y, "La Corona", I .. "INV_Crown_01", { size = 26, mini = 17, r = 10, main = true, text = ("Salta en %d s."):format(t) }) end end,
    points = function(r, map, out) return r.e.public(r.s, map, out) end,
    target = function(r) local n = crown(r.s); if n then return n.x, n.y, "La Corona" end end,
    hud = function(r)
        local _, _, t = crown(r.s); local _, _, list = Mini.Sum(r.id); local top = list[1]
        return { big = left(r.s), info = r.near and "|cff5cdc7a¡La tienes!|r" or r.d and ("La corona está a %d m"):format(r.d) or away(r), sub = "Tú: " .. floor(r.pts) .. (top and ("    1.º " .. top[1] .. " " .. top[3]) or ""), bar = (t or 0) / JUMP }
    end })
