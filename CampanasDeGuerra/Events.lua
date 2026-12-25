-- ============================================================================
-- Campañas de Guerra 6.0 - Motor de eventos
--   * Minieventos de capital: 15, rotan cada 90 min (1 h activos, 30 min de pausa).
--   * Operaciones de mundo: 22 (7.1), rotan cada hora (45 min activas, 15 min de pausa).
--   * Control de las capitales: influencia por facción durante el mes.
--   * Frentes destacados: 3 a la vez, cada uno con su bonificación, cambian cada 8 h.
-- El horario sale de la hora del reloj (time()), así que todos los jugadores con el
-- addon ven el mismo evento sin servidor. Las puntuaciones se comparten por la red
-- de Campañas (mensajes V, Y y X).
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG

local floor = math.floor
local function now() return time() end
local function db() return CdG.db end

local SPY_SECS, HOLD_SECS, OP_SECS = 25, 30, 60
local SPY_PTS, HOLD_PTS, KILL_PTS, HUNT_PTS, OP_PTS = 10, 1, 3, 5, 1
local CITY_WIN, HUNT_WIN = 25, 10
local CITY_RADIUS = 20

-- ---------------------------------------------------------------------------
-- Horarios
-- ---------------------------------------------------------------------------
--- Minievento de capital en el momento t.
--- @return table ev, number cycle, number start, number finish, boolean active
function CdG.CapitalEventAt(t)
    t = t or now()
    local c = floor(t / CdG.CAPITAL_CYCLE)
    local start = c * CdG.CAPITAL_CYCLE
    local ev = CdG.CAPITAL_EVENTS[c % #CdG.CAPITAL_EVENTS + 1]
    return ev, c, start, start + CdG.CAPITAL_ACTIVE, t - start < CdG.CAPITAL_ACTIVE
end

--- Operación de mundo en el momento t.
function CdG.WorldOpAt(t)
    t = t or now()
    local c = floor(t / CdG.OP_CYCLE)
    local start = c * CdG.OP_CYCLE
    local op = CdG.WORLD_OPS[c % #CdG.WORLD_OPS + 1]
    return op, c, start, start + CdG.OP_ACTIVE, t - start < CdG.OP_ACTIVE
end

--- Próximos n minieventos de capital (incluye el actual): { ev, start, finish, active }
function CdG.CapitalSchedule(n)
    local list = {}
    local _, c = CdG.CapitalEventAt()
    for i = 0, (n or 6) - 1 do
        local start = (c + i) * CdG.CAPITAL_CYCLE
        local ev, _, s, f, active = CdG.CapitalEventAt(start)
        list[#list + 1] = { ev = ev, start = s, finish = f, active = active and s <= now() and now() < f }
    end
    return list
end
function CdG.OpSchedule(n)
    local list = {}
    local _, c = CdG.WorldOpAt()
    for i = 0, (n or 6) - 1 do
        local op, _, s, f = CdG.WorldOpAt((c + i) * CdG.OP_CYCLE)
        list[#list + 1] = { op = op, start = s, finish = f, active = s <= now() and now() < f }
    end
    return list
end

-- ---------------------------------------------------------------------------
-- Bonificaciones. (6.1) Los frentes "destacados" son ahora los frentes en guerra
-- de la rotación: CdG.FeaturedList / CdG.FrontBonus viven en Rotation.lua.
-- ---------------------------------------------------------------------------
local function OpBonus(key)
    local op, _, _, _, active = CdG.WorldOpAt()
    return active and op.bonus and op.bonus[key] or 1
end
--- Multiplicador del tiempo de captura del nodo n para la facción fk
function CdG.CaptureMult(n, fk)
    local m = OpBonus("speed")
    if n and n.front then
        local b = CdG.FrontBonus(n.front)
        if b == "speed" then m = m * 0.75 end
        -- contraofensiva: el bando que perdió el frente va más rápido
        if b == "counter" and fk then
            local _, _, win = CdG.FrontState(n.front)
            if win and fk ~= win then m = m * 0.75 end
        end
    end
    return m
end
function CdG.GloryMult(n)
    local m = OpBonus("glory")
    if n and n.front and CdG.FrontBonus(n.front) == "glory" then m = m * 2 end
    return m
end
function CdG.CoinMult() return OpBonus("coins") end
function CdG.WoodMult() return OpBonus("wood") end

-- ---------------------------------------------------------------------------
-- Temporada mensual
-- ---------------------------------------------------------------------------
local MONTHS = { "enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre" }
function CdG.MonthName(id)
    id = id or CdG.WeekId()
    return MONTHS[id % 12 + 1] .. " de " .. floor(id / 12)
end
function CdG.SeasonLeft() return math.max(0, CdG.WeekStart(CdG.WeekId() + 1) - now()) end
function CdG.Countdown(s)
    s = math.max(0, floor(s or 0))
    if s >= 86400 then return format("%d d %d h", s / 86400, (s % 86400) / 3600) end
    if s >= 3600 then return format("%d h %02d min", s / 3600, (s % 3600) / 60) end
    return format("%d:%02d", s / 60, s % 60)
end

-- ---------------------------------------------------------------------------
-- Control de las capitales
-- ---------------------------------------------------------------------------
local function Cities()
    local d = db()
    d.cities = d.cities or {}
    return d.cities
end
--- Porcentaje de control de la Alianza y de la Horda en una capital
function CdG.CityControl(map)
    local cap = CdG.CAPITAL_BY_MAP[map]
    local inf = Cities()[map] or { A = 0, H = 0 }
    local baseA = cap.owner == "A" and 100 or (cap.owner == "N" and 50 or 0)
    local baseH = cap.owner == "H" and 100 or (cap.owner == "N" and 50 or 0)
    local a, h = baseA + (inf.A or 0), baseH + (inf.H or 0)
    local pa = a / math.max(1, a + h) * 100
    return pa, 100 - pa
end
--- Facción que controla de verdad la ciudad y un texto de estado
function CdG.CityStatus(map)
    local cap = CdG.CAPITAL_BY_MAP[map]
    local a, h = CdG.CityControl(map)
    local lead = a > h and "A" or (h > a and "H" or nil)
    if cap.owner == "N" then
        if not lead then return nil, "Disputada" end
        return lead, "Bajo influencia de la " .. CdG.FactionName(lead)
    end
    local mine = cap.owner == "A" and a or h
    if mine < 50 then return CdG.Enemy(cap.owner), "¡Infiltrada por la " .. CdG.FactionName(CdG.Enemy(cap.owner)) .. "!" end
    if mine < 75 then return cap.owner, "Bajo vigilancia: hay espías" end
    return cap.owner, "Bajo control"
end

local function AddInfluence(map, fk, v)
    local c = Cities()
    c[map] = c[map] or { A = 0, H = 0 }
    c[map][fk] = (c[map][fk] or 0) + v
end

-- ---------------------------------------------------------------------------
-- Puntuaciones de eventos
-- ---------------------------------------------------------------------------
local function Entry(id, key, finish)
    local d = db()
    d.ev = d.ev or {}
    local e = d.ev[id]
    if not e then
        e = { A = 0, H = 0, seen = {}, mine = {}, key = key, finish = finish }
        d.ev[id] = e
    end
    if key and not e.key then e.key = key end
    if finish and finish > 0 and (e.finish or 0) <= 0 then e.finish = finish end
    return e
end
CdG.EventEntry = Entry

local function Score(id, key, finish, fk, pts, uid)
    local e = Entry(id, key, finish)
    if e.seen[uid] or e.resolved then return end
    e.seen[uid] = true
    e[fk] = (e[fk] or 0) + pts
    e.mine.any = true
    CdG.Send(format("V^%s^%s^%d^%s^%s^%d", id, fk, pts, uid, key or "", finish or 0))
    CdG.Changed()
end

local function Reward(glory, coins, msg)
    if CdG.AddGlory then CdG.AddGlory(glory) end
    if coins and coins > 0 then CdG.char.coins = math.min(CdG.MAX_COINS, CdG.char.coins + coins) end
    if msg then CdG.Print(msg) end
end

-- ---------------------------------------------------------------------------
-- Estado del jugador (para el HUD y el panel)
-- ---------------------------------------------------------------------------
local Ev = { cap = nil, op = nil }
CdG.EventState = Ev
local prog, holdAcc = {}, {}
local holdCount = 0

local function InZone(zone) return zone and GetRealZoneText() == zone end
local function InSub(sub) return GetSubZoneText() == sub or GetMinimapZoneText() == sub end

--- Ciudades de un minievento (lista de mapas)
function CdG.EventCities(ev)
    if ev.cities then return ev.cities end
    if ev.city == "all" then
        local l = {}
        for _, c in ipairs(CdG.CAPITALS) do if c.owner ~= "N" then l[#l + 1] = c.map end end
        return l
    end
    return { ev.city }
end

--- ¿Puede la facción fk infiltrarse en este objetivo?
local function CanSpy(ev, o, fk)
    if ev.kind == "cross" then return o.side == fk end
    local cap = CdG.CAPITAL_BY_MAP[o.map or ev.city]
    return cap and cap.owner ~= fk and cap.owner ~= "N"
end
CdG.CanSpy = CanSpy

-- ¿dónde está el jugador respecto a un objetivo?
local function Inside(ev, o)
    local cap = CdG.CAPITAL_BY_MAP[o.map or ev.city]
    if not cap or not InZone(cap.zone) then return false end
    if o.sub then return InSub(o.sub) end
    local map, px, py = CdG.PlayerPos()
    if map ~= cap.map or not px then return false end
    return CdG.Yards(map, px, py, o.x, o.y) <= (o.r or CITY_RADIUS)
end

local function InEventCity(ev)
    for _, m in ipairs(CdG.EventCities(ev)) do
        local cap = CdG.CAPITAL_BY_MAP[m]
        if cap and InZone(cap.zone) then return cap end
    end
end
CdG.InEventCity = InEventCity

local function TickCapital(dt)
    local ev, c, start, finish, active = CdG.CapitalEventAt()
    Ev.cap = { ev = ev, cycle = c, start = start, finish = finish, active = active, id = "c" .. c }
    if not active then return end
    local id, fk = "c" .. c, CdG.myFK
    local e = Entry(id, ev.key, finish)
    local city = InEventCity(ev)
    Ev.cap.here = city
    if not city then return end
    local status, bar, total
    for _, o in ipairs(ev.obj) do
        if Inside(ev, o) then
            local spy = (ev.kind == "spy" or ev.kind == "cross") and CanSpy(ev, o, fk)
            if spy then
                if e.mine[o.k] then
                    status, bar, total = o.name .. ": información ya robada", 1, 1
                elseif UnitAffectingCombat("player") then
                    prog[id .. o.k] = 0
                    status, bar, total = "¡Descubierto! Sal de combate y vuelve a empezar", 0, SPY_SECS
                else
                    local v = (prog[id .. o.k] or 0) + dt
                    prog[id .. o.k] = v
                    status, bar, total = format("Infiltrándote en %s (%d / %d s)", o.name, v, SPY_SECS), v / SPY_SECS, SPY_SECS
                    if v >= SPY_SECS then
                        e.mine[o.k] = true
                        Score(id, ev.key, finish, fk, SPY_PTS, CdG.myName .. ":" .. o.k)
                        Reward(25, 3, format("Has robado información en |cffffcc55%s|r (+%d para tu facción).", o.name, SPY_PTS))
                        if db().sound then PlaySound("QUESTCOMPLETED") end
                    end
                end
            elseif ev.kind ~= "hunt" then
                -- patrulla (dueña en espionaje) o presencia (sabotaje / control)
                local k = id .. o.k
                local v = (holdAcc[k] or 0) + dt
                if v >= HOLD_SECS then
                    v = 0
                    holdCount = holdCount + 1
                    Score(id, ev.key, finish, fk, HOLD_PTS, format("%s:h:%s:%d:%d", CdG.myName, o.k, now(), holdCount))
                    if CdG.AddGlory then CdG.AddGlory(3) end
                end
                holdAcc[k] = v
                local verb = ev.kind == "spy" and "Patrullando" or (ev.kind == "control" and "Ocupando" or "Defendiendo")
                if ev.kind == "sabotage" and CdG.CAPITAL_BY_MAP[ev.city].owner ~= fk then verb = "Saboteando" end
                status, bar, total = format("%s %s: +1 cada %d s", verb, o.name, HOLD_SECS), v / HOLD_SECS, HOLD_SECS
            end
        end
    end
    Ev.cap.status, Ev.cap.bar = status, bar
end

local opAcc = {}
local function TickOp(dt)
    local op, c, start, finish, active = CdG.WorldOpAt()
    Ev.op = { op = op, cycle = c, start = start, finish = finish, active = active, id = "o" .. c }
    if not active or op.global then return end
    Ev.op.here = InZone(op.zone)
    if not Ev.op.here then return end
    local id, fk = "o" .. c, CdG.myFK
    local e = Entry(id, op.key, finish)
    local map, px, py = CdG.PlayerPos()
    for _, pt in ipairs(op.pts or {}) do
        -- (6.1) dentro si estás en la subzona o a menos de r metros de la torre / baliza
        local inside = (pt.sub and InSub(pt.sub))
            or (pt.x and map == op.map and px and CdG.Yards(map, px, py, pt.x, pt.y) <= (pt.r or 45))
        if inside then
            local key = pt.name
            local v = (opAcc[id .. key] or 0) + dt
            if v >= OP_SECS then
                v = 0
                holdCount = holdCount + 1
                Score(id, op.key, finish, fk, OP_PTS, format("%s:o:%s:%d:%d", CdG.myName, key, now(), holdCount))
                if not e.mine[key] then
                    e.mine[key] = true
                    Reward(10, 2, format("Controlas |cffffcc55%s|r para la %s.", key, CdG.FactionName(fk)))
                end
            end
            opAcc[id .. key] = v
            Ev.op.status, Ev.op.bar = format("Controlando %s: +1 cada %d s", key, OP_SECS), v / OP_SECS
            break
        end
    end
end

--- Nombres de los objetivos de una operación (texto)
function CdG.OpTargets(op)
    local n = {}
    for _, pt in ipairs(op.pts or {}) do n[#n + 1] = pt.name end
    return table.concat(n, ", ")
end

-- bajas: las llama Campaign.lua (CreditKill)
function CdG.EventOnKill(victim)
    local ev, c, _, finish, active = CdG.CapitalEventAt()
    if active and InEventCity(ev) then
        local pts = ev.kind == "hunt" and HUNT_PTS or KILL_PTS
        Score("c" .. c, ev.key, finish, CdG.myFK, pts, format("%s:k:%s:%d", CdG.myName, victim, now()))
    end
    local op, oc, _, ofinish, oactive = CdG.WorldOpAt()
    if oactive and not op.global and InZone(op.zone) then
        Score("o" .. oc, op.key, ofinish, CdG.myFK, 1, format("%s:k:%s:%d", CdG.myName, victim, now()))
    end
end

-- capturas: las llama Campaign.lua (Captured); cuentan para las operaciones globales
function CdG.EventOnCapture(n)
    local op, oc, _, finish, active = CdG.WorldOpAt()
    if active and op.global then
        Score("o" .. oc, op.key, finish, CdG.myFK, 3, format("%s:c:%s:%d", CdG.myName, n.id, now()))
    end
end

-- ---------------------------------------------------------------------------
-- Cierre de eventos: el ganador se lleva influencia y gloria
-- ---------------------------------------------------------------------------
local function FindCapital(key) for _, e in ipairs(CdG.CAPITAL_EVENTS) do if e.key == key then return e end end end
local function FindOp(key) for _, o in ipairs(CdG.WORLD_OPS) do if o.key == key then return o end end end
CdG.FindCapitalEvent, CdG.FindOp = FindCapital, FindOp

local function Resolve()
    local d = db()
    if not d.ev then return end
    local t = now()
    for id, e in pairs(d.ev) do
        if not e.resolved and e.finish and e.finish > 0 and t >= e.finish then
            e.resolved = true
            local win = (e.A or 0) > (e.H or 0) and "A" or ((e.H or 0) > (e.A or 0) and "H" or nil)
            e.win = win
            local isCap = id:sub(1, 1) == "c"
            local ev = isCap and FindCapital(e.key) or FindOp(e.key)
            if win and ev then
                if isCap then
                    if ev.kind == "hunt" then
                        for _, c in ipairs(CdG.CAPITALS) do if c.owner == CdG.Enemy(win) then AddInfluence(c.map, win, HUNT_WIN) end end
                    else
                        for _, m in ipairs(CdG.EventCities(ev)) do AddInfluence(m, win, CITY_WIN) end
                    end
                else
                    d.don[win] = (d.don[win] or 0) + 1
                end
                if t - e.finish < 600 then
                    local msg = format("%s: victoria de la %s (%d - %d).", ev.title, CdG.FactionName(win), e.A or 0, e.H or 0)
                    CdG.Print(msg)
                    if win == CdG.myFK and e.mine.any then Reward(50, 5, "Has participado en la victoria: +50 de gloria y +5 monedas.") end
                    CdG.Log(msg)
                end
            end
        end
        -- las que se crearon sin hora de fin (al mirar el mapa antes de tiempo) caducan desde que se vieron
        if not e.finish or e.finish <= 0 then e.born = e.born or t end
        if t - ((e.finish and e.finish > 0) and e.finish or e.born) > 3 * 86400 then d.ev[id] = nil end
    end
end

-- ---------------------------------------------------------------------------
-- Avisos de inicio y de "en 5 minutos"
-- ---------------------------------------------------------------------------
local announced = {}
local function Announce()
    local d = db()
    if d.eventalerts == false then return end
    local ev, c, start, finish, active = CdG.CapitalEventAt()
    local nev = CdG.CAPITAL_EVENTS[(c + 1) % #CdG.CAPITAL_EVENTS + 1]
    local nstart = (c + 1) * CdG.CAPITAL_CYCLE
    local function city(e) return e.city == "all" and "todas las capitales" or (CdG.CAPITAL_BY_MAP[e.city] or {}).name or "?" end
    if active and not announced["c" .. c] and now() - start < 120 then
        announced["c" .. c] = true
        RaidNotice_AddMessage(RaidWarningFrame, format("Minievento de capital: %s (%s)", ev.title, city(ev)), { r = 1, g = 0.82, b = 0.3 })
        CdG.Print(format("|cffffcc55%s|r en %s: %s Termina en 1 h.", ev.title, city(ev), ev.desc))
        if d.sound then PlaySound("ReadyCheck") end
    end
    if not active and nstart - now() <= 300 and not announced["n" .. c] then
        announced["n" .. c] = true
        CdG.Print(format("En 5 minutos: |cffffcc55%s|r (%s).", nev.title, city(nev)))
    end
    local op, oc, ostart, _, oactive = CdG.WorldOpAt()
    if oactive and not announced["o" .. oc] and now() - ostart < 120 then
        announced["o" .. oc] = true
        CdG.Print(format("Operación de mundo: |cffffcc55%s|r. %s", op.title, op.desc))
    end
end

-- ---------------------------------------------------------------------------
-- Red: V (punto), Y (totales de un evento), X (influencia de una ciudad)
-- ---------------------------------------------------------------------------
function CdG.HandleEventPayload(kind, p)
    if kind == "V" then
        local id, fk, pts, uid = p[2], p[3], tonumber(p[4]) or 0, p[5]
        if not id or (fk ~= "A" and fk ~= "H") or not uid then return end
        local e = Entry(id, p[6] ~= "" and p[6] or nil, tonumber(p[7]))
        if e.seen[uid] or e.resolved then return end
        e.seen[uid] = true
        e[fk] = (e[fk] or 0) + pts
        CdG.Changed()
    elseif kind == "Y" then
        local e = Entry(p[2], p[5] ~= "" and p[5] or nil, tonumber(p[6]))
        if e.resolved then return end
        e.A = math.max(e.A or 0, tonumber(p[3]) or 0)
        e.H = math.max(e.H or 0, tonumber(p[4]) or 0)
        CdG.Changed()
    elseif kind == "X" then
        local map = p[2]
        if not CdG.CAPITAL_BY_MAP[map or ""] then return end
        local c = Cities()
        c[map] = c[map] or { A = 0, H = 0 }
        c[map].A = math.max(c[map].A or 0, tonumber(p[3]) or 0)
        c[map].H = math.max(c[map].H or 0, tonumber(p[4]) or 0)
        CdG.Changed()
    end
end

function CdG.EventStateReply(send)
    local d = db()
    for id, e in pairs(d.ev or {}) do
        if not e.resolved and ((e.A or 0) + (e.H or 0)) > 0 then
            send(format("Y^%s^%d^%d^%s^%d", id, e.A or 0, e.H or 0, e.key or "", e.finish or 0))
        end
    end
    for map, c in pairs(d.cities or {}) do
        if (c.A or 0) + (c.H or 0) > 0 then send(format("X^%s^%d^%d", map, c.A or 0, c.H or 0)) end
    end
end

-- reinicio mensual: lo llama Campaign.lua
function CdG.EventSeasonReset()
    local d = db()
    d.cities, d.ev = {}, {}
end

-- ---------------------------------------------------------------------------
-- Bucle
-- ---------------------------------------------------------------------------
local f = CreateFrame("Frame")
local acc, slow = 0, 0
f:SetScript("OnUpdate", function(_, e)
    if not CdG.db or not CdG.myFK then return end
    acc = acc + e
    if acc < 1 then return end
    local dt = acc
    acc = 0
    TickCapital(dt)
    TickOp(dt)
    slow = slow + dt
    if slow >= 5 then
        slow = 0
        Resolve()
        Announce()
    end
end)
