-- ============================================================================
-- Campañas de Guerra 8.3 - Minieventos que se juegan donde estés
-- El Cazador, El Rito de las Runas, Asedio Fantasma, El Tambor de Guerra, El Rumor y Bingo de Guerra
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mini, Mail = CdG.Mini, CdG.Courier
local I, C = Mini.ICON, CdG.C
local floor, max, min, random = math.floor, math.max, math.min, math.random
local function around(r, x, y, lo, hi) local a, d = random() * 6.2832, lo + random() * (hi - lo); return Mini.Shift(r.map, x, y, math.cos(a) * d, math.sin(a) * d) end

-- ---------------------------------------------------------------------------
-- El Cazador
-- ---------------------------------------------------------------------------
Mini.Add({ key = "cazador", name = "El Cazador", icon = I .. "Ability_Hunter_Pet_Wolf", need = "mapa", unit = "s", cap = 600, floor = 5, short = "Algo te persigue, y no deja de acelerar",
    how = "Una bestia espectral te sigue el rastro. Empieza lenta, pero cada vez corre más, y a caballo corre el doble. Los amuletos que aparecen cerca la aturden cinco segundos y la hacen retroceder. Aguanta: dos minutos ya es de valientes.",
    first = "Un aullido, muy cerca. En el barro aparecen huellas, pero nadie las está dejando.", who = "El rastro", last = "La bestia se sienta y te mira. En el collar pone tu nombre.",
    start = function(r, map, x, y) r.hx, r.hy = around(r, x, y, 75, 80); r.ax, r.ay = around(r, x, y, 35, 60); r.aend, r.stun, r.d = GetTime() + 28, 0, 75 end,
    tick = function(r, dt, x, y, dead)
        if not x then return end
        local t = GetTime()
        local v = min(9.5, 5 + r.now * 0.018) * (IsMounted() and 2.1 or 1)
        if t > r.stun then r.hx, r.hy = Mini.Step(r.map, r.hx, r.hy, x, y, v * dt) end
        r.d = CdG.Yards(r.map, x, y, r.hx, r.hy)
        if CdG.Yards(r.map, x, y, r.ax, r.ay) <= 6 then
            r.stun = t + 5; r.hx, r.hy = Mini.Step(r.map, r.hx, r.hy, 2 * r.hx - x, 2 * r.hy - y, 20); r.got = (r.got or 0) + 1
            Mail.Shout("¡Amuleto! La bestia se detiene", nil, "MapPing"); r.ax, r.ay = around(r, x, y, 35, 65); r.aend = t + 28
        elseif t > r.aend then r.ax, r.ay = around(r, x, y, 30, 55); r.aend = t + 28 end
        if not r.told and r.now > 60 then r.told = true; Mini.Say(r.e, "Las huellas ya no van detrás de ti. Van al lado.") end
        if dead or (r.d < 4 and t > r.stun) or r.now >= 600 then
            local k = min(1, r.now / 180)
            return Mini.Finish(r, { win = r.now >= 120, glory = 75 * k, coins = 20 * k, value = max(5, r.now), text = "has aguantado " .. CdG.Clock(r.now) .. "." })
        end
    end,
    points = function(r, map, out)
        out[#out + 1] = Mini.P("bestia", r.hx, r.hy, "El Cazador", r.e.icon, { size = 24, mini = 18, r = 4, col = C.horde, scale = 1.2 })
        out[#out + 1] = Mini.P("amuleto", r.ax, r.ay, "Amuleto", I .. "INV_Jewelry_Talisman_01", { size = 18, mini = 14, r = 6, main = true })
    end,
    target = function(r) return r.ax, r.ay, "Amuleto" end,
    hud = function(r) return { big = CdG.Clock(r.now or 0), info = GetTime() < r.stun and "|cff5cdc7aAturdida|r" or ("La bestia está a %s%d m|r"):format(r.d < 25 and "|cffff6040" or "|cffffcc55", r.d), sub = "Amuletos: " .. (r.got or 0), bar = max(0, 1 - r.d / 80), col = C.horde } end })

-- ---------------------------------------------------------------------------
-- El Rito de las Runas
-- ---------------------------------------------------------------------------
local RUNES = { { "Fuego", I .. "Spell_Fire_Fire", 0, -14 }, { "Escarcha", I .. "Spell_Frost_FrostBolt02", 14, 0 }, { "Vida", I .. "Spell_Nature_ResistNature", 0, 14 }, { "Arcano", I .. "Spell_Holy_MagicalSentry", -14, 0 } }
local function grow(r) local last, k = r.seq[#r.seq], nil; repeat k = random(4) until k ~= last; r.seq[#r.seq + 1] = k; r.mode, r.k, r.at = "ver", 0, GetTime() + 1.2 end
Mini.Add({ key = "runas", name = "El Rito de las Runas", icon = I .. "INV_Misc_Rune_01", need = "mapa", unit = "rondas", cap = 60, short = "Memoriza el orden y písalo",
    how = "Cuatro runas aparecen a tu alrededor (norte, este, sur y oeste). Se encienden en un orden: memorízalo y písalas igual. Cada ronda añade una runa más y un fallo rompe el rito. Busca un sitio llano y sin enemigos.",
    first = "Cuatro piedras salen de la tierra y zumban. Una voz antigua dice: «Repite conmigo.»", who = "Las piedras", last = "Las cuatro piedras cantan a la vez. Durante un instante recuerdas una vida que no es la tuya.",
    start = function(r, map, x, y) r.pos = {}; for i, q in ipairs(RUNES) do local a, b = Mini.Shift(map, x, y, q[3], q[4]); r.pos[i] = { x = a, y = b } end r.seq, r.round = {}, 0; grow(r); grow(r) end,
    tick = function(r, dt, x, y)
        local t = GetTime()
        if r.mode == "ver" then
            if t >= r.at then r.k = r.k + 1; r.at = t + 1; if r.k > #r.seq then r.mode, r.k, r.limit, r.inside = "hacer", 1, t + 8 + 5 * #r.seq, r.on; Mail.Shout("¡Ahora tú!", nil, "MapPing") elseif CdG.db.sound then PlaySound("igMainMenuOptionCheckBoxOn") end end
        end
        if not x then return end
        r.on = nil; for i, p in ipairs(r.pos) do if CdG.Yards(r.map, x, y, p.x, p.y) <= 5 then r.on = i end end
        if r.mode ~= "hacer" then return end
        local bad = t > r.limit
        if r.on ~= r.inside then
            r.inside = r.on
            if r.on then
                if r.on == r.seq[r.k] then
                    r.k = r.k + 1; if CdG.db.sound then PlaySound("igMainMenuOptionCheckBoxOn") end
                    if r.k > #r.seq then r.round = r.round + 1; Mail.Shout("Ronda " .. r.round .. " superada", nil, "MapPing"); if r.round == 3 then Mini.Say(r.e, "«Bien. El último que llegó hasta aquí sigue aquí.»") end return grow(r) end
                else bad = true end
            end
        end
        if bad then local n = r.round; return Mini.Finish(r, { win = n >= 4, glory = min(90, n * 14), coins = min(24, n * 4), value = n > 0 and n or nil, text = n == 1 and "1 ronda superada." or n .. " rondas superadas." }) end
    end,
    points = function(r, map, out) for i, p in ipairs(r.pos) do local lit = r.mode == "ver" and r.k > 0 and GetTime() < r.at - 0.25 and r.seq[r.k] == i; out[#out + 1] = Mini.P("runa" .. i, p.x, p.y, RUNES[i][1], RUNES[i][2], { r = 5, size = lit and 26 or 14, mini = lit and 22 or 12, alpha = (lit or r.mode == "hacer") and 1 or 0.3, scale = lit and 1.5 or 0.8, main = lit, noring = not lit }) end end,
    target = function() end,
    hud = function(r)
        local lit = r.mode == "ver" and RUNES[r.seq[r.k] or 0]
        return { big = tostring(r.round), info = r.mode == "ver" and "|cffffcc55Mira el orden|r" or ("|cff5cdc7aTu turno: %d de %d|r"):format(r.k, #r.seq), sub = lit and lit[1] or r.mode == "hacer" and ("Quedan %d s"):format(max(0, r.limit - GetTime())) or "", bar = r.mode == "hacer" and (r.k - 1) / #r.seq or min(1, r.k / #r.seq), icon = lit and lit[2] }
    end })

-- ---------------------------------------------------------------------------
-- Asedio Fantasma
-- ---------------------------------------------------------------------------
local function wave(r) r.wave = r.wave + 1; r.left = 3 + r.wave; r.spawn = GetTime() + 2.5; Mail.Shout("Oleada " .. r.wave, nil, "RaidWarning") end
local GHOSTS = { [2] = "Uno de los fantasmas se detiene, te saluda y sigue avanzando. Era de tu bando.", [4] = "Llevan uniformes de las dos facciones. Marchan juntos.", [6] = "Ya no gritan. Ahora cantan, y conoces la canción." }
Mini.Add({ key = "asedio", name = "Asedio Fantasma", icon = I .. "Spell_Shadow_RaiseDead", need = "mapa", unit = "puntos", cap = 9000, short = "Defiende una bandera contra muertos que avanzan",
    how = "Plantas una bandera donde estás y soldados fantasma vienen a por ella desde todos lados. Tócalos (a pie) antes de que lleguen: cinco que pasen y cae la bandera. Cada oleada trae más, y más rápidos.",
    first = "La niebla sube del suelo, y con ella, los que se quedaron aquí la última vez.", who = "La niebla", last = "La niebla se abre. En el sitio de cada fantasma ha crecido una flor blanca.",
    start = function(r, map, x, y) r.cx, r.cy, r.foes, r.life, r.wave, r.kills, r.n = x, y, {}, 5, 0, 0, 0; wave(r) end,
    tick = function(r, dt, x, y, dead)
        local t = GetTime()
        if r.left > 0 and t > r.spawn then r.left = r.left - 1; r.n = r.n + 1; r.spawn = t + max(0.8, 2.6 - r.wave * 0.2); local fx, fy = around(r, r.cx, r.cy, 48, 55); r.foes[#r.foes + 1] = { id = "fant" .. r.n % 40, x = fx, y = fy, v = 2 + r.wave * 0.28 } end
        for i = #r.foes, 1, -1 do
            local f = r.foes[i]; local far; f.x, f.y, far = Mini.Step(r.map, f.x, f.y, r.cx, r.cy, f.v * dt)
            if x and not dead and not IsMounted() and CdG.Yards(r.map, x, y, f.x, f.y) <= 5 then table.remove(r.foes, i); r.kills = r.kills + 1; r.pts = r.pts + 10 * r.wave; if CdG.db.sound then PlaySound("igMainMenuOptionCheckBoxOn") end
            elseif far <= 2 then
                table.remove(r.foes, i); r.life = r.life - 1; Mail.Shout("¡Uno ha llegado a la bandera! Quedan " .. r.life, nil, "RaidWarning")
                if r.life <= 0 then local w = r.wave - 1; return Mini.Finish(r, { win = w >= 5, glory = min(90, w * 13), coins = min(24, w * 4), value = r.pts > 0 and r.pts or nil, text = ("%d oleadas y %d fantasmas."):format(w, r.kills) }) end
            end
        end
        if r.left == 0 and #r.foes == 0 then if GHOSTS[r.wave] then Mini.Say(r.e, GHOSTS[r.wave]) end wave(r) end
    end,
    points = function(r, map, out)
        for _, f in ipairs(r.foes) do out[#out + 1] = Mini.P(f.id, f.x, f.y, "Fantasma", r.e.icon, { size = 14, mini = 13, r = 5, scale = 0.8 }) end
        out[#out + 1] = Mini.P("bandera", r.cx, r.cy, "Tu bandera", I .. "INV_BannerPVP_02", { size = 20, mini = 15, r = 3, main = true })
    end,
    target = function(r) return r.cx, r.cy, "Tu bandera" end,
    hud = function(r) return { big = tostring(floor(r.pts)), info = "Oleada " .. r.wave .. " · vienen " .. (r.left + #r.foes), sub = IsMounted() and "|cffff6040Baja de la montura|r" or "Bandera: " .. ("|cffffcc55#|r "):rep(max(0, r.life)), bar = r.life / 5, col = r.life < 3 and C.horde or C.good } end })

-- ---------------------------------------------------------------------------
-- El Tambor de Guerra
-- ---------------------------------------------------------------------------
local BEATS = 45
local function gap(i) return 1.6 - 0.6 * (i - 1) / BEATS end
Mini.Add({ key = "tambor", name = "El Tambor de Guerra", icon = I .. "INV_Misc_Drum_01", unit = "puntos", cap = 30000, short = "Salta al ritmo, que se va acelerando",
    how = "Cuarenta y cinco golpes de tambor, cada vez más seguidos. Salta (barra espaciadora) justo cuando la barra se llene. Clavado da 100, casi da 50, y cada acierto seguido sube 10 el siguiente. Mejor a pie y en llano.",
    first = "«Un ejército que salta a la vez no tiene miedo. Tampoco tiene rodillas, pero eso viene luego.»", who = "El tamborilero", last = "«Eso no era un baile, era una guerra. Ahora ya sabes que son casi lo mismo.»",
    start = function(r) r.b, r.next, r.prev, r.combo, r.best, r.hits, r.used = 1, GetTime() + 4, GetTime() + 2.4, 0, 0, 0, 0; r.say = "Prepárate..." end,
    frame = function(r)
        local t = GetTime()
        if t < r.next then return end
        if t < r.next + 0.25 then if r.beat ~= r.b then r.beat = r.b; if CdG.db.sound then PlaySound("igMainMenuOptionCheckBoxOn") end end return end
        if r.used < r.b then r.combo = 0; r.say = "|cffff6040Se te ha pasado|r" end
        r.b = r.b + 1; r.prev, r.next = r.next, r.next + gap(r.b)
        if r.b > BEATS then Mini.Finish(r, { win = r.pts >= 6000, glory = min(80, r.pts / 120), coins = min(20, r.pts / 480), value = r.pts > 0 and r.pts or nil, text = ("%d de %d golpes, mejor racha %d."):format(r.hits, BEATS, r.best) }) end
    end,
    jump = function(r)
        if r.used >= r.b then return end
        local e = math.abs(GetTime() - r.next); if e > 0.5 then return end                 -- lejos del golpe: no cuenta ni falla
        r.used = r.b
        if e <= 0.25 then
            r.combo = r.combo + 1; r.best = max(r.best, r.combo); r.hits = r.hits + 1
            r.pts = r.pts + (e <= 0.12 and 100 or 50) + 10 * r.combo; r.say = e <= 0.12 and "|cff5cdc7a¡Clavado!|r" or "|cffffcc55Casi|r"
        else r.combo = 0; r.say = GetTime() < r.next and "|cffff6040Pronto|r" or "|cffff6040Tarde|r" end
    end,
    tick = function() end, points = function() end, target = function() end, fast = true,
    hud = function(r) return { big = tostring(r.pts), info = r.say .. (r.combo > 1 and "  x" .. r.combo or ""), sub = ("Golpe %d de %d: salta cuando se llene"):format(min(r.b, BEATS), BEATS), bar = max(0, min(1, (GetTime() - r.prev) / (r.next - r.prev))), col = r.combo >= 5 and C.good or C.gold } end })

-- ---------------------------------------------------------------------------
-- El Rumor
-- ---------------------------------------------------------------------------
local RUMOR = { "Dicen que el general...", "...ha comprado un barco...", "...en una ciudad sin mar...", "...y que lo llena de noche...", "...con espejos." }
Mini.Add({ key = "rumor", name = "El Rumor", icon = I .. "INV_Letter_05", unit = "s", low = true, floor = 5, short = "Saluda a cinco jugadores y junta el rumor",
    how = "Cada persona sabe un trozo del rumor. Selecciona a otro jugador que esté cerca y pulsa «Saludar»; no hace falta que tenga el addon. Necesitas cinco personas distintas en diez minutos: ve a una ciudad concurrida.",
    first = "«¿No te has enterado? Pues yo no te he dicho nada. Pregunta por ahí. Con educación.»", who = "Alguien en la barra", last = "El rumor completo: «Dicen que el general ha comprado un barco en una ciudad sin mar, y que lo llena de noche con espejos.» Era mentira. ¿O no?",
    start = function(r) r.map = nil; r.met, r.n = {}, 0 end,
    tick = function(r) if r.now > 600 then Mini.Finish(r, { glory = 8 * r.n, coins = r.n, text = ("solo has juntado %d de 5 trozos."):format(r.n) }) end end,
    emote = function(r, token)
        if token ~= "WAVE" and token ~= "HELLO" and token ~= "GREET" and token ~= "BOW" and token ~= "SALUTE" then return end
        local who = Mini.Neighbour(); if not who then return CdG.Print("Selecciona a otro jugador que tengas al lado.") end
        if r.met[who] then return CdG.Print(who .. " ya te ha contado lo que sabía.") end
        r.met[who] = true; r.n = r.n + 1
        if r.n == 5 then return Mini.Finish(r, { win = true, glory = 60, coins = 16, value = r.now, text = "rumor completo." }) end
        Mini.Say(r.e, "«" .. RUMOR[r.n] .. "»", nil, who)
    end,
    points = function() end, target = function() end,
    hud = function(r) return { big = r.n .. "/5", info = "Selecciona a alguien cercano", sub = "Quedan " .. CdG.Clock(max(0, 600 - (r.now or 0))), bar = r.n / 5, buttons = { { "Saludar", function() DoEmote("WAVE") end, "Saluda al jugador que tienes seleccionado." } } } end })

-- ---------------------------------------------------------------------------
-- Bingo de Guerra
-- ---------------------------------------------------------------------------
local function hold(key, secs, test) return function(r, dt) r[key] = test(r) and (r[key] or 0) + dt or 0; return r[key] >= secs end end
local function gest(token) return function(r) return r.did[token] end end
local TASKS = {
    { "Salta 25 veces", "Ability_Rogue_Sprint", function(r) return r.jumps >= 25 end },
    { "Baila (/bailar)", "INV_Misc_Drum_02", gest("DANCE") }, { "Ruge (/rugir)", "Ability_Druid_DemoralizingRoar", gest("ROAR") }, { "Arrodíllate (/arrodillarse)", "Spell_Holy_PrayerOfHealing", gest("KNEEL") }, { "Saluda a otro jugador cercano (/saludar)", "INV_Misc_GroupLooking", function(r) return r.met end },
    { "Nada 10 segundos", "Ability_Druid_AquaticForm", hold("swim", 10, function() return IsSwimming() end) },
    { "Cabalga 30 segundos", "Ability_Mount_RidingHorse", hold("ride", 30, function() return IsMounted() and GetUnitSpeed("player") > 0 end) },
    { "Camina 400 metros a pie", "INV_Boots_05", function(r) return r.walk >= 400 end },
    { "Pisa 4 lugares con nombre distinto", "INV_Misc_Map_01", function(r) return r.places >= 4 end },
    { "Entra en un punto de captura", "INV_BannerPVP_02", function() return CdG.Engine.state.node ~= nil end },
    { "Descansa en una posada o ciudad", "INV_Drink_05", function() return IsResting() end },
    { "Quédate 25 segundos sin moverte", "Spell_Nature_Sleep", hold("still", 25, function() return GetUnitSpeed("player") == 0 end) },
    { "Cae durante más de un segundo", "Spell_Magic_FeatherFall", hold("fall", 1.1, function() return IsFalling() end) },
    { "Mira justo al norte 4 segundos", "INV_Misc_PocketWatch_01", hold("north", 4, function() local a = GetPlayerFacing() or 3; return a < 0.12 or a > 6.16 end) },
    { "Selecciona una criatura muerta", "Ability_Creature_Cursed_02", function() return UnitExists("target") and UnitIsDead("target") and not UnitIsPlayer("target") end },
    { "Ten a otro jugador como objetivo", "Ability_Hunter_SniperShot", function() return UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player") end },
}
local LINES = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 }, { 1, 4, 7 }, { 2, 5, 8 }, { 3, 6, 9 }, { 1, 5, 9 }, { 3, 5, 7 } }
Mini.Bingo = { TASKS = TASKS, LINES = LINES }
function Mini.Bingo.Line(done) for _, l in ipairs(LINES) do if done[l[1]] and done[l[2]] and done[l[3]] then return l end end end
Mini.Add({ key = "bingo", name = "Bingo de Guerra", icon = I .. "INV_Misc_Note_02", unit = "s", low = true, floor = 5, short = "Un cartón de nueve retos: haz una línea",
    how = "Nueve retos al azar en un cartón de tres por tres. Haz una línea: fila, columna o diagonal. Pasa el ratón por cada casilla para ver qué pide. Tienes quince minutos y puedes ir adonde quieras.",
    first = "«Reglamento del bingo de trinchera. Uno: no hay reglas. Dos: el sargento siempre gana. Tres: hoy el sargento duerme.»", who = "Un cabo aburrido", last = "¡LÍNEA! El sargento se despierta. Nadie sabe nada.",
    start = function(r, map, x, y)
        r.map = nil; r.jumps, r.did, r.walk, r.sub, r.places, r.done, r.count, r.card = 0, {}, 0, {}, 0, {}, 0, {}
        local o = {}; for i = 1, #TASKS do o[i] = i end
        for i = 1, 9 do local j = random(i, #TASKS); o[i], o[j] = o[j], o[i]; r.card[i] = TASKS[o[i]] end
    end,
    tick = function(r, dt)
        if r.now > 900 then return Mini.Finish(r, { glory = 4 * r.count, coins = r.count, text = ("sin línea: %d casillas."):format(r.count) }) end
        if not IsMounted() and not IsFlying() then r.walk = r.walk + GetUnitSpeed("player") * dt end
        local s = GetSubZoneText(); if s and s ~= "" and not r.sub[s] then r.sub[s] = true; r.places = r.places + 1 end
        for i, q in ipairs(r.card) do if not r.done[i] and q[3](r, dt) then r.done[i] = true; r.count = r.count + 1; Mail.Shout("Bingo: " .. q[1], nil, "MapPing") end end
        if Mini.Bingo.Line(r.done) then return Mini.Finish(r, { win = true, glory = 60 + 3 * r.count, coins = 16, value = r.now, text = "¡línea!" }) end
    end,
    jump = function(r) if (r.jt or 0) < GetTime() then r.jt = GetTime() + 0.6; r.jumps = r.jumps + 1 end end,
    emote = function(r, token) r.did[token] = true; if (token == "WAVE" or token == "HELLO" or token == "GREET") and Mini.Neighbour() then r.met = true end end,
    points = function() end, target = function() end,
    hud = function(r) local c = {}; for i, q in ipairs(r.card) do c[i] = { I .. q[2], r.done[i], q[1] } end return { big = CdG.Clock(max(0, 900 - (r.now or 0))), info = "Haz una línea de tres", sub = "Casillas: " .. r.count .. " de 9", bar = r.count / 9, cells = c } end })
