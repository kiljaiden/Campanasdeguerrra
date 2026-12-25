-- ============================================================================
-- Campañas de Guerra 8.3 - Minieventos de recorrido, en cualquier zona de frente y a cualquier hora
-- La Mecha Corta, El Zahorí, El Fragmento de Mapa, El Contrabandista, La Sombra del Espía, La Ruta de las Especias y La Captura
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mini, Mail = CdG.Mini, CdG.Courier
local I, C = Mini.ICON, CdG.C
local floor, max, min = math.floor, math.max, math.min
local function dist(r, x, y, p) return CdG.Yards(r.map, x, y, p.x, p.y) end
local NOROOM = "Aquí no hay sitio suficiente. Prueba en otra zona."

-- ---------------------------------------------------------------------------
-- La Mecha Corta
-- ---------------------------------------------------------------------------
local BOOM = { "El zapador pega la oreja al suelo: «Ahí abajo están cavando ellos. Llegan mañana. Nosotros, hoy.»", "Encuentras una carga que no es tuya. Alguien tuvo la misma idea.", "Un topo te mira, mira la mecha y se marcha con toda su familia.", "«¿Quedan dos? Pues respira. O mejor no, que se apaga.»" }
local function fuse(r, x, y) local d = dist(r, x, y, r.list[r.i]); r.total = d / 5.5 + 20; r.fuse = r.total end
Mini.Add({ key = "mecha", name = "La Mecha Corta", icon = I .. "INV_Misc_Bomb_05", need = "frente", unit = "s", low = true, floor = 30, short = "Coloca cinco cargas antes de que te estalle una",
    how = "Llevas una carga encendida. Colócala en el sitio marcado antes de que se consuma la mecha y recoge la siguiente: son cinco. A caballo el viento aviva la llama y la mecha arde el doble de rápido, y cada salto le quita dos segundos.",
    first = "«Cinco agujeros, cinco cargas. No corras a caballo, no saltes y, sobre todo, no estornudes.»", who = "El zapador", last = "Cinco truenos a la vez. Donde había un túnel enemigo ahora hay un lago. «Bonito», dice el zapador.",
    start = function(r, map, x, y) r.list = Mini.Chain(r.front, x, y, 5, 140, 480); if #r.list < 5 then return NOROOM end r.i = 1; fuse(r, x, y) end,
    tick = function(r, dt, x, y, dead)
        if dead then r.fuse = 0 end
        r.fuse = r.fuse - dt * (IsMounted() and 2 or 1)
        if r.fuse <= 0 then Mail.Shout("¡BUM!", nil, "RaidWarning"); return Mini.Finish(r, { glory = 8 * (r.i - 1), coins = 2 * (r.i - 1), text = ("te ha estallado encima. Cargas puestas: %d."):format(r.i - 1) }) end
        if x and dist(r, x, y, r.list[r.i]) <= 14 then
            if r.i == 5 then return Mini.Finish(r, { win = true, glory = 75, coins = 20, value = r.now, text = "cinco cargas en su sitio." }) end
            Mini.Say(r.e, BOOM[r.i]); r.i = r.i + 1; fuse(r, x, y); Mail.Shout(("Carga %d de 5"):format(r.i), nil, "MapPing")
        end
    end,
    jump = function(r) if (r.jt or 0) < GetTime() then r.jt = GetTime() + 0.8; r.fuse = r.fuse - 2 end end,
    points = function(r, map, out) for i = r.i, 5 do local p = r.list[i]; out[#out + 1] = Mini.P("mecha" .. i, p.x, p.y, i == r.i and "Pon aquí la carga" or "Carga " .. i, r.e.icon, { r = 14, main = i == r.i, size = i == r.i and 24 or 16, scale = i == r.i and 1 or 0.6, num = i }) end end,
    target = function(r) local p = r.list[r.i]; return p.x, p.y, "Carga " .. r.i .. ": " .. p.name end,
    hud = function(r) return { big = ("%.0f"):format(max(0, r.fuse)), bigcol = r.fuse < 12 and C.horde or C.gold, info = "Carga " .. r.i .. " de 5: " .. r.list[r.i].name, sub = IsMounted() and "|cffff6040¡A caballo la mecha arde el doble!|r" or "Tiempo total " .. CdG.Clock(r.now or 0), bar = r.fuse / r.total, col = r.fuse < 12 and C.horde or C.orange } end })

-- ---------------------------------------------------------------------------
-- El Zahorí
-- ---------------------------------------------------------------------------
local HEAT = { { 15, "|cffffffff¡AQUÍ!|r", 1, { 1, 1, 1 } }, { 45, "|cffff3020Ardiendo|r", 0.85, { 1, 0.2, 0.1 } }, { 90, "|cffff8030Caliente|r", 0.65, { 1, 0.5, 0.15 } }, { 170, "|cffffd050Templado|r", 0.45, { 1, 0.8, 0.3 } }, { 300, "|cff70c0ffFrío|r", 0.25, { 0.4, 0.7, 1 } }, { 1e9, "|cff4070ffHelado|r", 0.08, { 0.25, 0.4, 1 } } }
Mini.Add({ key = "zahori", name = "El Zahorí", icon = I .. "INV_Staff_08", need = "frente", unit = "s", low = true, floor = 8, short = "Busca un tesoro sin flecha: solo frío o caliente",
    how = "Hay un tesoro enterrado cerca y ninguna flecha. La vara solo dice si estás frío o caliente, y si te acercas o te alejas. Cuando ponga «¡AQUÍ!», pulsa «Cavar». Tienes tres paladas y diez minutos.",
    first = "«La vara no miente, pero tampoco habla claro. Camina. Cuando tiemble, cava.»", who = "El zahorí", last = "Bajo la tierra, un cofre pequeño y una nota: «Si has encontrado esto, el resto tampoco estaba lejos.»",
    start = function(r, map, x, y) r.spot = Mini.SpotNear(r.front, x, y, 180, 650); r.digs = 3; if not r.spot then return NOROOM end end,
    tick = function(r, dt, x, y)
        if r.now > 600 then return Mini.Finish(r, { glory = 8, coins = 1, text = "se ha hecho de noche. Estaba en " .. r.spot.name .. "." }) end
        if not x then return end
        local d = dist(r, x, y, r.spot); r.d = d
        r.w = (r.w or 0) + dt; if r.w >= 1.5 then r.w = 0; if r.ref then local k = r.ref - d; r.trend = k > 3 and "|cff5cdc7ate acercas|r" or k < -3 and "|cffff6040te alejas|r" or "" end r.ref = d end
        for i, h in ipairs(HEAT) do if d <= h[1] then if r.lvl and i < r.lvl and CdG.db.sound then PlaySound("MapPing") end r.lvl = i break end end
    end,
    dig = function(r)
        DoEmote("KNEEL")
        if r.d and r.d <= 15 then return Mini.Finish(r, { win = true, glory = 65, coins = 22, value = r.now, text = "has desenterrado el tesoro." }) end
        r.digs = r.digs - 1
        if r.digs <= 0 then return Mini.Finish(r, { glory = 8, coins = 1, text = "te has quedado sin paladas. Estaba en " .. r.spot.name .. "." }) end
        Mini.Say(r.e, r.digs == 2 and "Una bota vieja. Le falta la otra, y también el dueño." or "Una piedra muy bonita. Sigue siendo una piedra.")
    end,
    points = function() end, target = function() end,
    hud = function(r) local h = HEAT[r.lvl or 6]; return { big = CdG.Clock(600 - (r.now or 0)), info = h[2] .. "  " .. (r.trend or ""), sub = "Paladas: " .. r.digs, bar = h[3], col = h[4], buttons = { { "Cavar", function() r.e.dig(r) end, "Solo cuando la vara diga «¡AQUÍ!»." } } } end })

-- ---------------------------------------------------------------------------
-- El Fragmento de Mapa
-- ---------------------------------------------------------------------------
local PIECE = { "El primer trozo. En el reverso, una letra infantil: «papá, no tardes».", "El segundo trozo encaja. El camino dibujado rodea una tumba sin nombre.", "La última equis. No hay oro: hay una caja con cartas que nadie llegó a enviar." }
local function riddle(r, p)
    local best, bd
    for _, n in ipairs(CdG.BY_MAP[r.map] or {}) do local d = CdG.Yards(r.map, n.x, n.y, p.x, p.y); if d > 60 and (not bd or d < bd) then best, bd = n, d end end
    if not best then return "Está en «" .. p.name .. "»." end
    local d, rose = Mini.Bearing(r.map, best.x, best.y, p.x, p.y)
    return ("Busca a unos |cffffcc55%d metros al %s|r de «%s»."):format(floor(d / 10 + 0.5) * 10, rose, best.name)
end
Mini.Add({ key = "mapa", name = "El Fragmento de Mapa", icon = I .. "INV_Misc_Map_01", need = "frente", unit = "s", low = true, floor = 30, short = "Tres acertijos con rumbo y distancia",
    how = "Tres trozos de un mapa roto. De cada uno solo sabes el rumbo y la distancia desde un punto conocido del frente: abre el mapa (M), calcula y ve. No hay flecha. Si te pierdes, «Pista» lo marca a cambio de parte del premio.",
    first = "«Rompí el mapa para que nadie lo tuviera entero. Ahora soy viejo, y ya no recuerdo dónde dejé los trozos.»", who = "El viejo cartógrafo", last = "Lees una carta al azar: «Cuando acabe la guerra, volveré por el camino de siempre.» Está fechada hace cien años.",
    start = function(r, map, x, y) r.list = Mini.Chain(r.front, x, y, 3, 200, 750); if #r.list < 3 then return NOROOM end r.i, r.help = 1, 0; r.text = riddle(r, r.list[1]); CdG.Print(r.text) end,
    tick = function(r, dt, x, y)
        if r.now > 1500 then return Mini.Finish(r, { glory = 10 * (r.i - 1), coins = 2 * (r.i - 1), text = ("tiempo agotado con %d de 3 trozos."):format(r.i - 1) }) end
        if x and dist(r, x, y, r.list[r.i]) <= 22 then
            Mini.Say(r.e, PIECE[r.i], nil, "Trozo " .. r.i .. " de 3")
            if r.i == 3 then return Mini.Finish(r, { win = true, glory = 90 - 20 * r.help, coins = 26 - 6 * r.help, value = r.now, text = "mapa completo." }) end
            r.i = r.i + 1; r.show = nil; r.text = riddle(r, r.list[r.i]); CdG.Print(r.text); Mail.Shout("¡Trozo encontrado!", nil, "MapPing")
        end
    end,
    points = function(r, map, out) if r.show then local p = r.list[r.i]; out[#out + 1] = Mini.P("trozo", p.x, p.y, "Trozo del mapa", r.e.icon, { r = 22, main = true }) end end,
    target = function(r) if r.show then local p = r.list[r.i]; return p.x, p.y, "Trozo del mapa" end end,
    hud = function(r) return { big = CdG.Clock(r.now or 0), info = "Trozo " .. r.i .. " de 3", sub = r.text, tall = true, bar = (r.i - 1) / 3, buttons = not r.show and { { "Pista", function() r.show = true; r.help = r.help + 1 end, "Lo marca en el mapa. Cuesta 20 de gloria y 6 monedas." } } or nil } end })

-- ---------------------------------------------------------------------------
-- El Contrabandista
-- ---------------------------------------------------------------------------
local function patrol(r, i) local p = r.guard[i]; local a = p.a + (GetTime() - r.t0) * p.w; return Mini.Shift(r.map, p.x, p.y, math.cos(a) * p.o, math.sin(a) * p.o) end
Mini.Add({ key = "contrabando", name = "El Contrabandista", icon = I .. "INV_Misc_Bag_10", need = "frente", unit = "s", low = true, floor = 30, short = "Cruza entre patrullas sin que te registren",
    how = "Llevas tres cajas sin papeles al otro lado. Seis patrullas dan vueltas por el camino: míralas en el minimapa y pasa entre ellas. Si te acercas a menos de 16 metros (28 a caballo) te quitan una caja. Sin cajas no hay trato.",
    first = "«Son quesos. Si te paran, son quesos. Si los quesos hacen ruido, siguen siendo quesos.»", who = "Capitana Salmuera", last = "El comprador abre una caja y sonríe: medicinas, para el hospital de los dos bandos. «Lo de los quesos no se lo cree nadie.»",
    start = function(r, map, x, y)
        r.goal = Mini.SpotNear(r.front, x, y, 450, 950); if not r.goal then return NOROOM end
        r.boxes, r.safe, r.guard, r.x0, r.y0 = 3, 0, {}, x, y
        for i = 1, 6 do local k = (i + 0.4) / 7.2; r.guard[i] = { x = x + (r.goal.x - x) * k, y = y + (r.goal.y - y) * k, a = math.random() * 6.28, o = 26 + math.random() * 34, w = (0.10 + math.random() * 0.10) * (i % 2 == 0 and 1 or -1) } end
    end,
    tick = function(r, dt, x, y)
        if r.now > 900 then return Mini.Finish(r, { glory = 8, coins = 1, text = "el comprador se ha cansado de esperar." }) end
        if not x then return end
        if dist(r, x, y, r.goal) <= 16 then return Mini.Finish(r, { win = true, glory = 30 + 15 * r.boxes, coins = 6 + 5 * r.boxes, value = r.now, text = ("%d de 3 cajas entregadas."):format(r.boxes) }) end
        r.close = nil
        for i = 1, 6 do
            local gx, gy = patrol(r, i); local d = CdG.Yards(r.map, x, y, gx, gy)
            if not r.close or d < r.close then r.close = d end
            if GetTime() > r.safe and d < (IsMounted() and 28 or 16) then
                r.boxes = r.boxes - 1; r.safe = GetTime() + 8; Mail.Shout("¡Alto! Te han quitado una caja", nil, "RaidWarning")
                if r.boxes == 0 then return Mini.Finish(r, { glory = 8, coins = 1, text = "te han requisado las tres cajas." }) end
                Mini.Say(r.e, r.boxes == 2 and "«¿Quesos? Huelen a pólvora. Me quedo este.»" or "«Otra vez tú. Y otra vez con quesos.»", nil, "La patrulla")
            end
        end
    end,
    points = function(r, map, out)
        for i = 1, 6 do local gx, gy = patrol(r, i); out[#out + 1] = Mini.P("guardia" .. i, gx, gy, "Patrulla", I .. "Ability_Hunter_MarkedForDeath", { r = 16, size = 18, mini = 14, scale = 0.7, col = C.horde }) end
        out[#out + 1] = Mini.P("comprador", r.goal.x, r.goal.y, "El comprador", r.e.icon, { r = 16, size = 24, main = true })
    end,
    target = function(r) return r.goal.x, r.goal.y, "El comprador" end,
    hud = function(r) return { big = CdG.Clock(r.now or 0), info = "Cajas: " .. ("|cffffcc55#|r "):rep(r.boxes) .. ("|cff666666-|r "):rep(3 - r.boxes), sub = GetTime() < r.safe and "Te dejan marchar..." or r.close and ("Patrulla más cercana: %s%d m|r"):format(r.close < 35 and "|cffff6040" or "|cff5cdc7a", r.close) or "", bar = r.close and max(0, 1 - r.close / 120) or 0, col = C.horde } end })

-- ---------------------------------------------------------------------------
-- La Sombra del Espía
-- ---------------------------------------------------------------------------
local WALK = { "Se detiene junto a un árbol y deja algo en el hueco. No lo toques: volverá a mirar.", "Quema un papel. El viento te trae una esquina: «...en tu propia tienda...».", "Silba una canción de cuna. Alguien le contesta desde muy lejos." }
Mini.Add({ key = "sombra", name = "La Sombra del Espía", icon = I .. "Ability_Stealth", need = "frente", unit = "puntos", cap = 100, short = "Sigue a un espía sin que te vea",
    how = "Un espía camina hacia su escondite. Síguelo a entre 10 y 50 metros. Demasiado cerca sospecha; demasiado lejos lo pierdes. De vez en cuando se gira: |cffffcc55quédate quieto|r hasta que siga. A 100 de sospecha, huye.",
    first = "«Ese de la capa. No lo mires. ¡Que no lo mires! Tú solo síguelo y dime dónde duerme.»", who = "Agente del camino", last = "El escondite es una casa de muñecas del tamaño de un granero. Dentro, un mapa del frente con todos vuestros nombres.",
    start = function(r, map, x, y)
        local list = Mini.Chain(r.front, x, y, 3, 170, 420); if #list < 3 then return NOROOM end
        r.list = { { x = x, y = y } }; for i, s in ipairs(list) do r.list[i + 1] = s end
        r.len = 0; for i = 2, 4 do r.len = r.len + dist(r, r.list[i - 1].x, r.list[i - 1].y, r.list[i]) end
        r.go, r.sus, r.peak, r.lost, r.turn, r.leg = 25, 0, 0, 0, GetTime() + 18, 2
        r.sx, r.sy = Mini.Along(r.map, r.list, r.go)
    end,
    tick = function(r, dt, x, y)
        if not x then return end
        local t = GetTime()
        if r.look then
            if t > r.look + 1 and GetUnitSpeed("player") > 0 then r.sus = r.sus + 28 * dt end
            if t > r.look + 4.5 then r.look, r.turn = nil, t + 14 + math.random() * 12 end
        else
            r.sus = max(0, r.sus - 1.5 * dt)
            if t > r.turn then r.look = t; Mail.Shout("¡Se gira! Quieto", nil, "igQuestLogAbandonQuest") end
        end
        r.d = CdG.Yards(r.map, x, y, r.sx, r.sy)
        if not r.look and r.d < 50 then r.go = r.go + 5 * dt end                       -- si te quedas atrás, descansa y te espera
        local done, leg; r.sx, r.sy, done, leg = Mini.Along(r.map, r.list, r.go)
        if leg ~= r.leg then Mini.Say(r.e, WALK[r.leg - 1]); r.leg = leg end
        if r.d < 10 then r.sus = r.sus + 18 * dt end
        if r.d > 60 then r.lost = r.lost + dt else r.lost = 0 end
        r.peak = max(r.peak, r.sus)
        if r.sus >= 100 then return Mini.Finish(r, { glory = 25 * r.go / r.len, coins = 3, text = "te ha descubierto." }) end
        if r.lost > 30 then return Mini.Finish(r, { glory = 25 * r.go / r.len, coins = 3, text = "lo has perdido de vista." }) end
        if done then local v = max(1, 100 - r.peak); return Mini.Finish(r, { win = true, glory = 45 + v / 2, coins = 12 + v / 8, value = v, text = "ya sabes dónde duerme." }) end
    end,
    points = function(r, map, out) out[#out + 1] = Mini.P("espia", r.sx, r.sy, r.look and "¡Te mira!" or "El espía", r.look and I .. "Spell_Shadow_EvilEye" or r.e.icon, { size = 22, mini = 16, r = 10, main = true }) end,
    target = function(r) return r.sx, r.sy, "El espía" end,
    hud = function(r) return { big = floor(100 * r.go / r.len) .. "%", info = r.look and "|cffff6040¡QUIETO! Está mirando|r" or r.lost > 0 and ("|cffff6040Lo pierdes: %d s|r"):format(30 - r.lost) or (r.d or 0) < 10 and "|cffff6040Demasiado cerca|r" or ("|cff5cdc7aA %d metros|r"):format(r.d or 0), sub = "Sospecha " .. floor(min(100, r.sus)) .. "%", bar = r.sus / 100, col = r.sus > 60 and C.horde or C.orange } end })

-- ---------------------------------------------------------------------------
-- La Ruta de las Especias
-- ---------------------------------------------------------------------------
local WARES = { { "Pimienta", 8 }, { "Azafrán", 22 }, { "Seda", 55 } }
local SELLER = { "«¡Fresco, fresco! Bueno, fresco para una guerra.»", "«Aquí la seda es para vendas. ¿Cuánta traes?»", "«Los soldados pagan por el sabor. Cualquier sabor.»", "«Compra barato, vende caro, corre rápido. Eso decía mi abuela, la rápida.»" }
Mini.Add({ key = "especias", name = "La Ruta de las Especias", icon = I .. "INV_Misc_Bag_09_Green", need = "frente", unit = "de beneficio", cap = 9000, short = "Compra barato y vende caro entre cuatro mercados",
    how = "Empiezas con 100 monedas de juguete y un carrito de 12 fardos. Cuatro mercados y tres mercancías, con precios distintos en cada uno que solo ves al llegar. Al entrar en un mercado vendes lo que traes; luego compra algo y ve a otro. Tienes ocho minutos.",
    first = "«Te presto cien monedas. Devuélveme cien. Lo demás es tuyo. Y si no hay demás, no vuelvas.»", who = "Perla Dorada", last = "Perla cuenta tus monedas dos veces. «Otros hacen la guerra, tú haces negocio. Algún día alguien tendrá que elegir.»",
    start = function(r, map, x, y)
        r.list = Mini.Chain(r.front, x, y, 4, 110, 420); if #r.list < 4 then return NOROOM end
        r.gold, r.load, r.price, r.seen = 100, nil, {}, {}
        local deal = { 0.55, 0.85, 1.25, 1.75 }
        for g = 1, 3 do local o = { 1, 2, 3, 4 }; for i = 4, 2, -1 do local j = math.random(i); o[i], o[j] = o[j], o[i] end for m = 1, 4 do r.price[m] = r.price[m] or {}; r.price[m][g] = max(1, floor(WARES[g][2] * deal[o[m]] + 0.5)) end end
    end,
    done = function(r) local v = r.gold - 100; Mini.Finish(r, { win = v >= 250, glory = min(90, max(0, v) / 5), coins = min(26, max(0, v) / 18), value = v >= 1 and v or nil, text = ("has cerrado con %d monedas de juguete."):format(r.gold) }) end,
    buy = function(r, g)
        local p = r.price[r.at][g]; local n = min(12, floor(r.gold / p))
        if n < 1 then return CdG.Print("No te llega el dinero.") end
        r.gold = r.gold - n * p; r.load = { g = g, n = n, p = p, m = r.at }; CdG.Print(("Compras %d fardos de %s a %d. Llévalos a otro mercado."):format(n, WARES[g][1], p))
    end,
    tick = function(r, dt, x, y)
        if r.now > 480 then return r.e.done(r) end
        if not x then return end
        r.at = nil
        for m, p in ipairs(r.list) do if dist(r, x, y, p) <= 16 then r.at = m end end
        if r.at and r.last ~= r.at then
            r.last = r.at
            if not r.seen[r.at] then r.seen[r.at] = true; Mini.Say(r.e, SELLER[r.at], nil, "Mercado de " .. r.list[r.at].name) end
            local l = r.load
            if l and l.m ~= r.at then
                local p = r.price[r.at][l.g]; r.gold = r.gold + p * l.n; r.load = nil
                Mail.Shout(("Vendes %d fardos: %+d"):format(l.n, (p - l.p) * l.n), nil, "MapPing"); r.price[r.at][l.g] = max(1, floor(p * 0.92))
            end
        elseif not r.at then r.last = nil end
    end,
    points = function(r, map, out)
        for m, p in ipairs(r.list) do
            local t; if r.seen[m] then local q = r.price[m]; t = ("Pimienta %d · Azafrán %d · Seda %d"):format(q[1], q[2], q[3]) else t = "Aún no conoces sus precios." end
            out[#out + 1] = Mini.P("tienda" .. m, p.x, p.y, "Mercado de " .. p.name, r.e.icon, { r = 16, size = 22, mini = 15, num = m, text = t, main = not r.at and r.load and m ~= r.load.m and not r.seen[m] or nil })
        end
    end,
    target = function() end,
    hud = function(r)
        local b = {}
        if r.at and not r.load then for g = 1, 3 do local tip = "Precios que conoces:"; for m = 1, 4 do if r.seen[m] then tip = tip .. ("\n%d. %s: %d"):format(m, r.list[m].name, r.price[m][g]) end end b[g] = { WARES[g][1] .. " " .. r.price[r.at][g], function() if r.at and not r.load then r.e.buy(r, g) end end, tip } end
        else b[1] = { "Cerrar caja", function() if not r.load then r.e.done(r) else CdG.Print("Vende antes lo que llevas.") end end, "Acaba ya y cobra lo ganado." } end
        return { big = CdG.Clock(max(0, 480 - (r.now or 0))), info = r.at and "Mercado de " .. r.list[r.at].name or r.load and ("Llevas %d de %s (a %d)"):format(r.load.n, WARES[r.load.g][1], r.load.p) or "Ve a un mercado (mapa)", sub = "Monedas: |cffffcc55" .. r.gold .. "|r", bar = min(1, r.gold / 600), buttons = b }
    end })

-- ---------------------------------------------------------------------------
-- La Captura: el final de cada caso resuelto (se abre desde la pestaña del caso)
-- ---------------------------------------------------------------------------
Mini.Add({ key = "captura", name = "La captura", icon = I .. "Ability_Rogue_Sprint", need = "frente", hidden = true, unit = "s", low = true, floor = 5, short = "Alcanza al culpable",
    how = "El culpable huye por la zona. Alcánzalo antes de que se esfume.", go = "¡que no escape!",
    start = function(r, map, x, y)
        local b = CdG.Myst.Book(); if not b.solved or b.caught then return "No hay nadie a quien perseguir." end
        r.w = b.w; local list = Mini.Chain(r.front, x, y, 5, 160, 420); if #list < 5 then return NOROOM end
        r.list = { { x = x, y = y } }; for i, s in ipairs(list) do r.list[i + 1] = s end
        r.go, r.rest = 70, 0; r.sx, r.sy = Mini.Along(r.map, r.list, r.go); r.leg = 2
    end,
    tick = function(r, dt, x, y, dead)
        if not x then return end
        r.d = CdG.Yards(r.map, x, y, r.sx, r.sy)
        r.go = r.go + dt * (GetTime() < r.rest and 0 or IsMounted() and 11 or 6)
        local done, leg; r.sx, r.sy, done, leg = Mini.Along(r.map, r.list, r.go)
        if leg ~= r.leg then r.leg = leg; r.rest = GetTime() + 5; Mail.Shout("¡Se para a tomar aliento!", nil, "MapPing") end
        local c = CdG.Myst.Case(r.w); local s = c.list[c.who]
        if r.d <= 7 and not dead then
            CdG.Myst.Book().caught = true
            CdG.Relato.Say(s.icon, s.name, c.ending, true)
            return Mini.Finish(r, { win = true, glory = CdG.Myst.CATCH_GLORY, coins = CdG.Myst.CATCH_COINS, value = r.now, text = s.name .. " está entre rejas. El lunes, un caso nuevo." })
        end
        if done then return Mini.Finish(r, { text = "se ha escapado. Puedes volver a intentarlo." }) end
    end,
    points = function(r, map, out) out[#out + 1] = Mini.P("culpable", r.sx, r.sy, "¡El culpable!", r.e.icon, { size = 24, mini = 16, r = 7, main = true }) end,
    target = function(r) return r.sx, r.sy, "El culpable" end,
    hud = function(r) return { big = ("%d m"):format(r.d or 0), info = GetTime() < r.rest and "|cff5cdc7aEstá parado: ¡ahora!|r" or "¡Que no escape!", sub = "Se para a respirar en cada esquina.", bar = max(0, 1 - (r.d or 200) / 200) } end })
