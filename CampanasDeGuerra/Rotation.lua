-- ============================================================================
-- Campañas de Guerra 6.1 - Rotación de frentes
--   * 4 frentes "en guerra" a la vez, uno por continente. Cada frente se activa
--     durante 2 h y luego pasa el siguiente de su continente. Los continentes
--     cambian escalonados (cada 30 min cambia uno), así siempre hay movimiento.
--     Todos los frentes entran en la rotación.
--   * Estados de un frente:
--       war        en guerra: se puede capturar.
--       calm       en calma: no se puede capturar; cada punto conserva su color.
--       conquered  una facción tomó la capital rival: queda cerrado 2 h 30 min
--                  con los colores del ganador.
--       counter    contraofensiva: 1 h abierto aparte de los 4 turnos; el bando
--                  que perdió captura un 25% más rápido.
--       held       conquistado y fuera de turno: sigue siendo del ganador hasta
--                  que le vuelva a tocar.
--   * El turno sale del reloj (time()) y la conquista de la hora de captura de la
--     capital (sincronizada), así que todos los jugadores ven lo mismo sin servidor.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local floor = math.floor

local WINDOW  = 2 * 3600        -- duración de un turno de guerra
local STAGGER = 30 * 60         -- desfase entre continentes
local LOCK    = 2.5 * 3600      -- tiempo cerrado tras una conquista
local COUNTER = 3600            -- duración de la contraofensiva
local WARN    = 10 * 60         -- aviso antes de que se abra un frente
CdG.ROT = { WINDOW = WINDOW, STAGGER = STAGGER, LOCK = LOCK, COUNTER = COUNTER, WARN = WARN }

local function now() return time() end

-- ---------------------------------------------------------------------------
-- Grupos por continente (orden fijo para que todos coincidan)
-- ---------------------------------------------------------------------------
local ORDER = { "Reinos del Este", "Kalimdor", "Terrallende", "Rasganorte" }
local GROUPS, GROUP_OF = {}, {}
CdG.ROT_GROUPS = GROUPS
do
    local byName = {}
    for i, name in ipairs(ORDER) do GROUPS[i] = { name = name, list = {} }; byName[name] = GROUPS[i] end
    local loose = {}
    for _, f in ipairs(CdG.FRONTS) do
        local g = byName[f.continent]
        if g then table.insert(g.list, f) else table.insert(loose, f) end
    end
    -- frentes sin continente conocido: al grupo más corto
    for _, f in ipairs(loose) do
        local best = GROUPS[1]
        for _, g in ipairs(GROUPS) do if #g.list < #best.list then best = g end end
        table.insert(best.list, f)
    end
    for i = #GROUPS, 1, -1 do if #GROUPS[i].list == 0 then table.remove(GROUPS, i) end end
    for i, g in ipairs(GROUPS) do
        table.sort(g.list, function(a, b) return a.key < b.key end)
        -- salto primo con el tamaño: recorre todos los frentes, pero sin ir en orden alfabético
        local n = #g.list
        local function gcd(a, b) while b > 0 do a, b = b, a % b end return a end
        g.stride = 1
        for _, s in ipairs({ 7, 5, 11, 3, 13 }) do if n > s and gcd(s, n) == 1 then g.stride = s break end end
        g.phase = (i - 1) * STAGGER
        for idx, f in ipairs(g.list) do GROUP_OF[f] = { g = g, i = i } end
    end
end

-- (7.1) Turnos con atajo: si el frente en guerra se conquista antes de sus 2 h, su turno acaba en ese
-- momento y empieza el siguiente de la lista. Cada continente guarda un ancla (momento, turno) en
-- db.rotAnchor; como la hora de la conquista está sincronizada, todos calculan la misma ancla.
local WinInfo
local function Base(g)
    local a = CdG.db and CdG.db.rotAnchor and CdG.db.rotAnchor[g.name]
    if a then return a.t, a.s end
    return g.phase, 0
end
local function FrontOfSlot(g, s) return g.list[(s * g.stride) % #g.list + 1] end
local function RawSlot(g, t)
    local bt, bs = Base(g)
    local s = bs + floor((t - bt) / WINDOW)
    return s, bt + (s - bs) * WINDOW
end

-- turno del grupo en el momento t: índice de turno, inicio, fin, frente
local function Slot(g, t)
    for _ = 1, 4 do
        local s, start = RawSlot(g, t)
        local f = FrontOfSlot(g, s)
        local win, wt = WinInfo(f)
        if win and wt and wt > start and wt < start + WINDOW and wt <= now() and CdG.db and CdG.db.rotation ~= false then
            CdG.db.rotAnchor = CdG.db.rotAnchor or {}
            CdG.db.rotAnchor[g.name] = { t = wt, s = s + 1 }
            if CdG.RotationDirty then CdG.RotationDirty() end
        else
            return s, start, start + WINDOW, f
        end
    end
    local s, start = RawSlot(g, t)
    return s, start, start + WINDOW, FrontOfSlot(g, s)
end
CdG.RotSlot = Slot
--- El frente de un minievento con hora: solo depende de la hora, no de las conquistas, para que nadie vea otro distinto.
function CdG.TurnFront(t, salt)
    local hour = floor(t / 3600); local g = GROUPS[(hour + (salt or 0)) % #GROUPS + 1]
    local h = (hour + (salt or 0) * 5003) % 1000003; for _ = 1, 3 do h = (h * 48271 + 11) % 2147483647 end
    return g.list[h % #g.list + 1]
end

--- Inicio de un turno (con el ancla del continente)
local function SlotStart(g, s) local bt, bs = Base(g); return bt + (s - bs) * WINDOW end

--- Próximo inicio de turno de un frente a partir de t (busca hasta dos vueltas)
local function NextStart(f, t)
    local info = GROUP_OF[f]
    if not info then return nil end
    local g = info.g
    local s = Slot(g, t)
    for k = 1, #g.list * 2 + 1 do
        if FrontOfSlot(g, s + k) == f then return SlotStart(g, s + k) end
    end
end
CdG.FrontNextStart = NextStart

-- ganador del frente y momento de la conquista (captura de la capital rival)
function WinInfo(f)
    local win = CdG.FrontWinner and CdG.FrontWinner(f)
    if not win then return nil end
    local cap = f.caps[CdG.Enemy(win)]
    local s = CdG.db and CdG.db.st[cap.id]
    return win, s and s.t or 0
end

--- Estado de un frente.
--- @return string state, number until, string winner
function CdG.FrontState(f, t)
    if not f then return "calm" end
    t = t or now()
    if CdG.db and CdG.db.rotation == false then return "war", nil, (WinInfo(f)) end
    local win, wt = WinInfo(f)
    if win and wt and wt > 0 then
        if t < wt + LOCK then return "conquered", wt + LOCK, win end
        if t < wt + LOCK + COUNTER then return "counter", wt + LOCK + COUNTER, win end
    end
    local info = GROUP_OF[f]
    if info then
        local _, _, finish, cur = Slot(info.g, t)
        if cur == f then return "war", finish, win end
    end
    return win and "held" or "calm", NextStart(f, t), win
end

--- ¿Se pueden capturar los puntos de este frente ahora?
function CdG.FrontOpen(f)
    local st = CdG.FrontState(f)
    return st == "war" or st == "counter"
end

CdG.STATE_INFO = {
    war       = { label = "En guerra",       color = { 0.30, 0.85, 0.45 } },
    calm      = { label = "En calma",        color = { 0.60, 0.58, 0.62 } },
    conquered = { label = "Conquistado",     color = { 0.98, 0.78, 0.30 } },
    counter   = { label = "Contraofensiva",  color = { 1.00, 0.55, 0.10 } },
    held      = { label = "Ocupado",         color = { 0.98, 0.78, 0.30 } },
}

--- Texto corto del estado: "En guerra · 1:20:00", "Se abre en 6 h 10 min"...
function CdG.FrontStateText(f, t)
    t = t or now()
    local st, untilT, win = CdG.FrontState(f, t)
    local left = untilT and CdG.Countdown(untilT - t) or "?"
    if st == "war" then return "En guerra · termina en " .. left, st, win end
    if st == "counter" then return "Contraofensiva · " .. left, st, win end
    if st == "conquered" then return format("Conquistado por la %s · contraofensiva en %s", CdG.FactionName(win), left), st, win end
    if st == "held" then return format("Ocupado por la %s · vuelve en %s", CdG.FactionName(win), left), st, win end
    return "En calma · se abre en " .. left, st, win
end

--- Motivo por el que un punto de frente no se puede atacar (o nil)
function CdG.FrontClosedReason(n)
    if not n or not n.front or (n.kind ~= "point" and n.kind ~= "capital") then return nil end
    local st, untilT, win = CdG.FrontState(n.front)
    if st == "war" or st == "counter" then return nil end
    local left = untilT and CdG.Countdown(untilT - now()) or "?"
    if st == "conquered" then return format("Frente conquistado por la %s: contraofensiva en %s", CdG.FactionName(win), left) end
    if st == "held" then return format("Frente ocupado por la %s: vuelve a la guerra en %s", CdG.FactionName(win), left) end
    return "Frente en calma: se abre en " .. left
end

-- ---------------------------------------------------------------------------
-- Frentes en guerra (sustituyen a los "destacados" de la 6.0)
-- ---------------------------------------------------------------------------
CdG.COUNTER_BONUS = { key = "counter", label = "Contraofensiva", icon = "Interface\\Icons\\Ability_Warrior_Revenge",
    tip = "El bando que perdió el frente captura un 25% más rápido. Si recupera su capital, el frente vuelve a ser suyo." }

--- Lista de turnos actuales: { front, bonus, state, start, finish, group } (uno por continente) + contraofensivas
local cacheT, cacheList
function CdG.FeaturedList(t)
    -- caché de un segundo: el mapa del continente la pide decenas de veces por refresco
    if not t and cacheT == now() and cacheList then return cacheList end
    local fresh = not t
    t = t or now()
    local list = {}
    for i, g in ipairs(GROUPS) do
        local s, start, finish, f = Slot(g, t)
        local bonus = CdG.FEATURED_BONUS[(s + i) % #CdG.FEATURED_BONUS + 1]
        list[#list + 1] = { front = f, bonus = bonus, state = (CdG.FrontState(f, t)), start = start, finish = finish, group = g.name }
    end
    for _, f in ipairs(CdG.FRONTS) do
        local st, untilT = CdG.FrontState(f, t)
        if st == "counter" then
            list[#list + 1] = { front = f, bonus = CdG.COUNTER_BONUS, state = st, finish = untilT, counter = true, group = f.continent }
        end
    end
    if fresh then cacheT, cacheList = t, list end
    return list
end
--- Olvida la caché (tras una captura que cambia el estado de un frente)
function CdG.RotationDirty() cacheT = nil end
function CdG.Featured() return CdG.FeaturedList()[1].front end
--- Próximo cambio de turno (el más cercano de los cuatro continentes)
function CdG.FeaturedEnds()
    local t, best = now(), nil
    for _, g in ipairs(GROUPS) do
        local _, _, finish = Slot(g, t)
        if not best or finish < best then best = finish end
    end
    return best or t
end

--- Bonificación activa de un frente: clave ("kills", "speed", "glory", "counter") y datos
function CdG.FrontBonus(front)
    if not front then return nil end
    for _, e in ipairs(CdG.FeaturedList()) do
        if e.front == front and (e.state == "war" or e.state == "counter") then return e.bonus.key, e.bonus end
    end
end
function CdG.IsFeatured(front) return CdG.FrontBonus(front) ~= nil end

--- Próximos turnos (para el calendario): { front, start, group }
function CdG.RotationSchedule(n, t)
    t = t or now()
    local out = {}
    for _, g in ipairs(GROUPS) do
        local s = Slot(g, t)
        for k = 1, 4 do
            out[#out + 1] = { front = FrontOfSlot(g, s + k), start = SlotStart(g, s + k), group = g.name }
        end
    end
    table.sort(out, function(a, b) return a.start < b.start end)
    while #out > (n or 8) do table.remove(out) end
    return out
end

-- ---------------------------------------------------------------------------
-- Avisos de cambio de estado
-- ---------------------------------------------------------------------------
local last, warned, ready = {}, {}, false
local function Notice(msg, col)
    if CdG.db.alerts then RaidNotice_AddMessage(RaidWarningFrame, msg, col or { r = 1, g = 0.82, b = 0.3 }) end
end
local function Watch()
    local d = CdG.db
    if not d or not CdG.myFK or d.rotation == false then return end
    local t = now()
    local chat = d.rotalerts ~= false
    for _, f in ipairs(CdG.FRONTS) do
        local st, untilT, win = CdG.FrontState(f, t)
        local prev = last[f]
        last[f] = st
        if ready and prev and prev ~= st and chat then
            local mine = CdG.current == f
            if st == "war" then
                CdG.Print(format("|cff55ff55Frente abierto:|r |cffffcc55%s|r (%s). Hasta 2 horas de guerra: si se conquista antes, pasa el siguiente frente.", f.name, f.continent or ""))
                if mine then Notice("¡El frente de " .. f.name .. " entra en guerra!") end
            elseif st == "conquered" then
                CdG.Print(format("|cffffcc55%s|r queda en manos de la %s. Contraofensiva en %s.", f.name, CdG.FactionName(win), CdG.Countdown(untilT - t)))
                if prev == "war" then CdG.Print("|cff55ff55Conquista antes de tiempo:|r la rotación avanza y se abre el siguiente frente del continente.") end
            elseif st == "counter" then
                local loser = CdG.Enemy(win)
                CdG.Print(format("|cffff8800¡Contraofensiva en %s!|r La %s tiene 1 hora para recuperarlo (captura un 25%% más rápida).", f.name, CdG.FactionName(loser)))
                if loser == CdG.myFK then Notice("¡Contraofensiva en " .. f.name .. "! Recupera tu capital.", { r = 1, g = 0.55, b = 0.1 })
                    if d.sound then PlaySound("RaidWarning") end end
            elseif prev == "counter" and st == "held" then
                CdG.Print(format("La %s resiste en |cffffcc55%s|r: el frente sigue siendo suyo.", CdG.FactionName(win), f.name))
            elseif prev == "counter" and not win then
                CdG.Print(format("|cff55ff55¡%s recuperado!|r La contraofensiva ha tenido éxito.", f.name))
            elseif prev == "war" and st == "calm" then
                CdG.Print(format("El frente de |cffffcc55%s|r vuelve a la calma.", f.name))
            end
            if CdG.Changed then CdG.Changed() end
        end
    end
    -- aviso 10 minutos antes de que se abra un frente
    if chat then
        for _, g in ipairs(GROUPS) do
            local s, _, finish = Slot(g, t)
            if finish - t <= WARN and not warned[g.name .. s] then
                warned[g.name .. s] = true
                if ready then
                    local nf = FrontOfSlot(g, s + 1)
                    CdG.Print(format("En %d min se abre el frente de |cffffcc55%s|r (%s).", math.ceil((finish - t) / 60), nf.name, g.name))
                end
            end
        end
    end
    ready = true
end

local w = CreateFrame("Frame")
local acc = 0
w:SetScript("OnUpdate", function(_, e)
    acc = acc + e
    if acc < 5 then return end
    acc = 0
    Watch()
end)
