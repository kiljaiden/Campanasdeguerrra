-- ============================================================================
-- Campañas de Guerra 6.1 - Arsenal de guerra
-- Trece acciones nuevas además de la Llamada a las armas, el mando y las donaciones:
--   Bengala, Estandarte de guerra, Precio por su cabeza, Orden del General, Trampa,
--   Asalto relámpago, Duelo de campeones, Juramento de hermandad, Paga del soldado,
--   Mercado negro, Parte de guerra, Ruta de ataque y Fortificar el frente.
-- Red (mensajes nuevos):
--   F^tipo^mapa^x^y^facción^nombre^t      bengala / estandarte
--   H^víctima^facciónVíctima^pagador^facción^t   precio por su cabeza
--   O^frente^nodo^facción^nombre^t          orden del General
--   J^nodo^facción^nombre^t                 trampa
--   Q^frente^facción^nombre^t               asalto relámpago
--   U^retador^facción^retado^t              duelo de campeones
--   N^hermandad^frente^facción^nombre^t     juramento de hermandad
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local MEDIA = CdG.MEDIA

local FLARE_TTL, BANNER_TTL, BANNER_R = 120, 600, 150
local ORDER_TTL, TRAP_TTL, ASSAULT_TTL, DUEL_TTL = 600, 1800, 300, 600

local function now() return time() end
local function db() return CdG.db end
local function char() return CdG.char end
local function Print(m) CdG.Print(m) end
local function Clean(s) return CdG.Clean and CdG.Clean(s) or tostring(s or "") end
local function Notice(msg, fk)
    if not db().alerts then return end
    local c = CdG.FactionColor(fk)
    RaidNotice_AddMessage(RaidWarningFrame, msg, { r = c[1], g = c[2], b = c[3] })
end

-- estado compartido (dura minutos: no se guarda entre sesiones)
local marks = {}        -- { kind, map, x, y, f, who, t }
local orders = {}       -- [frente:facción] = { id, who, t }
local traps = {}        -- [nodo] = { f, who, t, sprung = {} }
local assaults = {}     -- [frente:facción] = { who, t }
local duels = {}        -- [rival] = { t, mine = true si lo reté yo }
local oaths = {}        -- [hermandad] = { fk = frente, until, who }
CdG.ActionMarks = marks

-- ---------------------------------------------------------------------------
-- Enfriamientos (por personaje)
-- ---------------------------------------------------------------------------
local function CD(key)
    local c = char()
    c.acd = c.acd or {}
    return math.max(0, (c.acd[key] or 0) - now())
end
local function SetCD(key, secs)
    local c = char()
    c.acd = c.acd or {}
    c.acd[key] = now() + secs
end
local function Pay(cost)
    if cost <= 0 then return true end
    if char().coins < cost then Print(format("Necesitas %d monedas de guerra (tienes %d).", cost, char().coins)); return false end
    char().coins = char().coins - cost
    return true
end

local function Here()
    local map, px, py = CdG.PlayerPos()
    return map, px, py
end

local function TargetEnemy()
    if UnitExists("target") and UnitIsPlayer("target") and UnitIsEnemy("player", "target") then
        local name = UnitName("target")
        local f = UnitFactionGroup("target") == "Alliance" and "A" or "H"
        return name, f
    end
end

local function MyGuild() return IsInGuild() and Clean(GetGuildInfo("player") or "") or nil end

-- ---------------------------------------------------------------------------
-- Efectos sobre la captura
-- ---------------------------------------------------------------------------
local function BannerNear(n, fk)
    for _, m in ipairs(marks) do
        if m.kind == "banner" and m.f == fk and m.map == n.map and now() - m.t < BANNER_TTL
            and CdG.Yards(n.map, m.x, m.y, n.x, n.y) <= BANNER_R then return m end
    end
end

local baseMult = CdG.CaptureMult
function CdG.CaptureMult(n, fk)
    local m = baseMult and baseMult(n, fk) or 1
    if n and fk then
        if BannerNear(n, fk) then m = m * 0.8 end
        local a = n.front and assaults[n.front.key .. ":" .. fk]
        if a and now() - a.t < ASSAULT_TTL then m = m * 0.85 end
    end
    return m
end

--- ¿Hay una trampa de la facción fk en el nodo? (para mostrarla a su facción)
function CdG.TrapOn(id, fk)
    local tr = traps[id]
    return tr and tr.f == fk and now() - tr.t < TRAP_TTL and CdG.GetOwner(id) == tr.f
end

local sprungShown = {}
function CdG.CaptureExtra(n, fk)
    local tr = traps[n.id]
    if not tr or tr.f == fk or now() - tr.t >= TRAP_TTL or CdG.GetOwner(n.id) ~= tr.f then return 0 end
    if fk == CdG.myFK and CdG.Engine.state.node == n and not sprungShown[n.id .. tr.t] then
        sprungShown[n.id .. tr.t] = true
        Print(format("|cffff8800¡Has caído en una trampa en %s!|r La captura tarda 30 s más.", n.name))
    end
    return 30
end

-- el enemigo empieza a capturar un nodo con trampa de mi facción
function CdG.OnRemoteCapture(id, f, who)
    local tr = traps[id]
    if not tr or tr.f ~= CdG.myFK or f == tr.f or now() - tr.t >= TRAP_TTL then return end
    tr.sprung = tr.sprung or {}
    if tr.sprung[who] then return end
    tr.sprung[who] = true
    local n = CdG.NODES[id]
    Notice(format("¡Trampa activada en %s! %s ha caído en ella.", n and n.name or "?", who or "?"), CdG.myFK)
    if db().sound then PlaySound("RaidWarning") end
end

local baseGlory = CdG.GloryMult
function CdG.GloryMult(n)
    local m = baseGlory and baseGlory(n) or 1
    local g = MyGuild()
    local o = g and oaths[g]
    if o and n and n.front and n.front.key == o.fk and now() < o["until"] then m = m * 1.5 end
    return m
end

-- el siguiente objetivo es la orden del General, si se puede atacar
local baseNext = CdG.NextObjective
function CdG.NextObjective(front)
    front = front or CdG.current
    local o = front and orders[front.key .. ":" .. (CdG.myFK or "")]
    if o and now() - o.t < ORDER_TTL then
        local n = CdG.NODES[o.id]
        if n and CdG.CanAttack(n, CdG.myFK) then
            local map, px, py = Here()
            return n, (map == n.map and px) and CdG.Yards(map, px, py, n.x, n.y) or nil
        end
    end
    return baseNext(front)
end
function CdG.OrderFor(front)
    local o = front and orders[front.key .. ":" .. (CdG.myFK or "")]
    if o and now() - o.t < ORDER_TTL then return CdG.NODES[o.id], o end
end

-- ---------------------------------------------------------------------------
-- Duelos de campeones (bajas)
-- ---------------------------------------------------------------------------
function CdG.ActionOnKill(victim)
    local d = duels[victim]
    if d and now() - d.t < DUEL_TTL then
        duels[victim] = nil
        CdG.AddGlory(100)
        char().coins = math.min(CdG.MAX_COINS, char().coins + 10)
        Notice(format("¡Has ganado el duelo de campeones contra %s!", victim), CdG.myFK)
        Print(format("Duelo de campeones ganado contra |cffffcc55%s|r: +100 de gloria y +10 monedas.", victim))
        CdG.Log(format("Has ganado un duelo de campeones contra %s", victim))
    end
end

-- ---------------------------------------------------------------------------
-- Red
-- ---------------------------------------------------------------------------
function CdG.HandleActionPayload(kind, p, sender)
    local my = CdG.myFK
    if kind == "F" then
        local m = { kind = p[2], map = p[3], x = tonumber(p[4]), y = tonumber(p[5]), f = p[6], who = p[7], t = tonumber(p[8]) or now() }
        if not m.x or (m.kind ~= "flare" and m.kind ~= "banner") then return true end
        table.insert(marks, m)
        if m.f == my and now() - m.t < 60 then
            if m.kind == "flare" then
                Print(format("|cffff5544Bengala|r de %s en %s. Mira el mapa.", m.who or "?", m.map or "?"))
                if db().sound then PlaySound("MapPing") end
            else
                Print(format("%s ha plantado un |cffffcc55Estandarte de guerra|r: capturas un 20%% más rápidas cerca durante 10 min.", m.who or "?"))
            end
        end
        CdG.Changed()
        return true
    elseif kind == "H" then
        local victim, vf, payer = p[2], p[3], p[4]
        if not victim or victim == "" then return true end
        CdG.bounties[victim] = { f = vf, s = 0, paid = payer, t = tonumber(p[6]) or now() }
        if db().chat then
            if vf == my then Print(format("|cffff3333%s ha puesto precio a la cabeza de %s.|r", payer or "?", victim))
            else Print(format("%s ha puesto |cffffcc55precio a la cabeza|r de %s. Quien lo abata cobra.", payer or "?", victim)) end
        end
        CdG.Changed()
        return true
    elseif kind == "O" then
        local fkey, id, f, who = p[2], p[3], p[4], p[5]
        local n = CdG.NODES[id or ""]
        if not n then return true end
        orders[fkey .. ":" .. f] = { id = id, who = who, t = tonumber(p[6]) or now() }
        if f == my then
            Notice(format("Orden del General %s: ¡atacad %s!", who or "?", n.name), my)
            if db().sound then PlaySound("RaidWarning") end
        end
        CdG.Changed()
        return true
    elseif kind == "J" then
        local id, f = p[2], p[3]
        if CdG.NODES[id or ""] then traps[id] = { f = f, who = p[4], t = tonumber(p[5]) or now(), sprung = {} } end
        if f == my and db().chat then local n = CdG.NODES[id]; Print(format("%s ha puesto una trampa en %s.", p[4] or "?", n and n.name or "?")) end
        CdG.Changed()
        return true
    elseif kind == "Q" then
        local fkey, f, who = p[2], p[3], p[4]
        assaults[fkey .. ":" .. f] = { who = who, t = tonumber(p[5]) or now() }
        local fr = CdG.FRONT_BY_KEY[fkey or ""]
        if f == my then Notice(format("¡Asalto relámpago en %s! El General %s ordena cargar: capturas un 15%% más rápidas 5 min.", fr and fr.name or "?", who or "?"), my)
        elseif db().chat then Print(format("|cffff5544La %s lanza un asalto relámpago en %s.|r", CdG.FactionName(f), fr and fr.name or "?")) end
        CdG.Changed()
        return true
    elseif kind == "U" then
        local challenger, cf, target = p[2], p[3], p[4]
        if target == CdG.myName then
            duels[challenger] = { t = tonumber(p[5]) or now() }
            Notice(format("¡%s te reta a un duelo de campeones! Tienes 10 minutos.", challenger), cf)
            if db().sound then PlaySound("RaidWarning") end
        elseif db().chat and cf == my then
            Print(format("%s ha retado a |cffff3333%s|r a un duelo de campeones.", challenger, target or "?"))
        end
        return true
    elseif kind == "N" then
        local g, fkey, f, who = p[2], p[3], p[4], p[5]
        local fr = CdG.FRONT_BY_KEY[fkey or ""]
        if not fr then return true end
        local _, untilT = CdG.FrontState(fr)
        oaths[g] = { fk = fkey, ["until"] = untilT or (now() + 3600), who = who }
        if g == MyGuild() then Print(format("|cff40ff40<%s>|r ha jurado defender |cffffcc55%s|r (lo juró %s): +50%% de gloria por captura allí mientras dure la guerra.", g, fr.name, who or "?")) end
        CdG.Changed()
        return true
    end
end

local function Send(s) CdG.Send(s, true) end

-- ---------------------------------------------------------------------------
-- Acciones
-- ---------------------------------------------------------------------------
-- cada acción: key, name, icon, cost, cd (s), desc, check() -> nil | motivo, run()
local A = {}
CdG.ACTIONS = A
local function Add(t) A[#A + 1] = t; A[t.key] = t end

Add({ key = "call", name = "Llamada a las armas", icon = "Interface\\Icons\\Ability_Warrior_BattleShout", cost = 0,
    desc = "Avisa a todos los jugadores de tu facción con el addon de que necesitas refuerzos. Una llamada por facción cada 4 horas.",
    cdf = function() return CdG.CallCooldown() end,
    check = function() if not CdG.current and not (CdG.Engine.state.node and CdG.WAR[CdG.Engine.state.node.kind]) then return "Tienes que estar en un frente, una fortaleza o una avanzada." end end,
    run = function() CdG.CallToArms() end })

Add({ key = "general", name = "Tomar el mando", icon = "Interface\\Icons\\INV_Sword_27", cost = 0,
    desc = "Si eres líder de grupo o banda, conviértete en el General de tu facción en este frente: apareces en el mapa y desbloqueas las órdenes.",
    label = function() return CdG.IsGeneral() and "Dejar el mando" or "Tomar el mando" end,
    check = function()
        if CdG.IsGeneral() then return nil end
        if not CdG.current then return "Tienes que estar en un frente." end
        if not (IsPartyLeader() or IsRaidLeader()) then return "Solo el líder de un grupo o banda puede ser General." end
    end,
    run = function() CdG.ToggleGeneral() end })

Add({ key = "donate", name = "Donar madera", icon = "Interface\\Icons\\INV_TradeskillItem_01", cost = 0,
    desc = "500 de madera = +1% de dominación del mes para tu facción.",
    check = function() if char().wood < 500 then return format("Necesitas 500 de madera (tienes %d).", char().wood) end end,
    run = function() CdG.DonateWood() end })

Add({ key = "flare", name = "Bengala", icon = "Interface\\Icons\\Spell_Fire_Flare", cost = 0, cd = 600,
    desc = "Marca tu posición en el mapa de toda tu facción durante 2 minutos. «¡Aquí!»",
    check = function() local map, px = Here(); if not map or not px then return "Necesitas estar en una zona con mapa (no en mazmorras)." end end,
    run = function()
        local map, px, py = Here()
        Send(format("F^flare^%s^%.3f^%.3f^%s^%s^%d", map, px, py, CdG.myFK, CdG.myName, now()))
        table.insert(marks, { kind = "flare", map = map, x = px, y = py, f = CdG.myFK, who = CdG.myName, t = now() })
        Print("Has lanzado una bengala: tu facción ve tu posición en el mapa 2 minutos.")
        PlaySound("MapPing")
    end })

Add({ key = "banner", name = "Estandarte de guerra", icon = "Interface\\Icons\\INV_BannerPVP_02", cost = 30, cd = 900,
    desc = "Planta un estandarte donde estás: los aliados capturan un 20% más rápido a menos de 150 metros durante 10 minutos.",
    check = function()
        local f = CdG.current
        if not f then return "Tienes que estar en un frente." end
        if not CdG.FrontOpen(f) then return "El frente no está en guerra." end
        if not select(2, Here()) then return "No se conoce tu posición." end
    end,
    run = function()
        local map, px, py = Here()
        Send(format("F^banner^%s^%.3f^%.3f^%s^%s^%d", map, px, py, CdG.myFK, CdG.myName, now()))
        table.insert(marks, { kind = "banner", map = map, x = px, y = py, f = CdG.myFK, who = CdG.myName, t = now() })
        Print("Estandarte de guerra plantado: capturas un 20% más rápidas aquí cerca durante 10 minutos.")
    end })

Add({ key = "bounty", name = "Precio por su cabeza", icon = "Interface\\Icons\\INV_Misc_Bag_10", cost = 20, cd = 300,
    desc = "Pon precio a la cabeza del enemigo que tienes de objetivo durante 15 minutos: quien lo abata cobra bajas y monedas extra.",
    check = function() if not TargetEnemy() then return "Selecciona como objetivo a un jugador enemigo." end end,
    run = function()
        local name, vf = TargetEnemy()
        CdG.bounties[name] = { f = vf, s = 0, paid = CdG.myName, t = now() }
        Send(format("H^%s^%s^%s^%s^%d", name, vf, CdG.myName, CdG.myFK, now()))
        Print(format("Has puesto precio a la cabeza de |cffff3333%s|r durante 15 minutos.", name))
    end })

Add({ key = "order", name = "Orden del General", icon = "Interface\\Icons\\Ability_Warrior_CommandingShout", cost = 0,
    cdf = function() return CD("order") end,   -- el enfriamiento empieza al elegir el punto
    desc = "Solo el General: marca el punto que tu facción debe atacar. Sale en el mapa, en la ruta y como siguiente objetivo durante 10 minutos.",
    check = function()
        if not CdG.IsGeneral() or not CdG.current or CdG.Engine.general ~= CdG.current.key then return "Solo el General de este frente puede dar órdenes." end
        if not CdG.FrontOpen(CdG.current) then return "El frente no está en guerra." end
    end,
    run = function() CdG.ShowOrderPicker() end })

Add({ key = "trap", name = "Trampa", icon = "Interface\\Icons\\Spell_Fire_SelfDestruct", cost = 25, cd = 600,
    desc = "Ponla dentro de un punto de tu facción: si el enemigo intenta tomarlo, tarda 30 s más y tu facción recibe un aviso. Dura 30 minutos.",
    check = function()
        local S = CdG.Engine.state
        if not S.node or S.mode ~= "hold" or not CdG.WAR[S.node.kind] then return "Ponte dentro de un punto de tu facción." end
        if CdG.TrapOn(S.node.id, CdG.myFK) then return "Ese punto ya tiene una trampa." end
    end,
    run = function()
        local n = CdG.Engine.state.node
        traps[n.id] = { f = CdG.myFK, who = CdG.myName, t = now(), sprung = {} }
        Send(format("J^%s^%s^%s^%d", n.id, CdG.myFK, CdG.myName, now()))
        Print(format("Trampa preparada en |cffffcc55%s|r.", n.name))
    end })

Add({ key = "assault", name = "Asalto relámpago", icon = "Interface\\Icons\\Ability_Warrior_Charge", cost = 40, cd = 1800,
    desc = "Solo el General: durante 5 minutos tu facción captura un 15% más rápido en todo el frente.",
    check = function()
        if not CdG.IsGeneral() or not CdG.current or CdG.Engine.general ~= CdG.current.key then return "Solo el General de este frente puede ordenar un asalto." end
        if not CdG.FrontOpen(CdG.current) then return "El frente no está en guerra." end
    end,
    run = function()
        local f = CdG.current
        assaults[f.key .. ":" .. CdG.myFK] = { who = CdG.myName, t = now() }
        Send(format("Q^%s^%s^%s^%d", f.key, CdG.myFK, CdG.myName, now()))
        Notice("¡Asalto relámpago! Capturas un 15% más rápidas durante 5 minutos.", CdG.myFK)
    end })

Add({ key = "duel", name = "Duelo de campeones", icon = "Interface\\Icons\\Ability_Warrior_Challange", cost = 0, cd = 1800,
    desc = "Reta al enemigo que tienes de objetivo: el primero que abata al otro en 10 minutos gana 100 de gloria y 10 monedas.",
    check = function() if not TargetEnemy() then return "Selecciona como objetivo a un jugador enemigo." end end,
    run = function()
        local name = TargetEnemy()
        duels[name] = { t = now(), mine = true }
        Send(format("U^%s^%s^%s^%d", CdG.myName, CdG.myFK, name, now()))
        Notice(format("Has retado a %s a un duelo de campeones: 10 minutos.", name), CdG.myFK)
    end })

Add({ key = "oath", name = "Juramento de hermandad", icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01", cost = 0, cd = 7200,
    desc = "Tu hermandad jura defender el frente en guerra en el que estás: sus miembros ganan un 50% más de gloria por captura allí mientras dure la guerra.",
    check = function()
        if not MyGuild() then return "Necesitas una hermandad." end
        if not CdG.current then return "Tienes que estar en un frente." end
        if not CdG.FrontOpen(CdG.current) then return "El frente no está en guerra." end
        local o = oaths[MyGuild()]
        if o and now() < o["until"] then return "Tu hermandad ya tiene un juramento activo." end
    end,
    run = function()
        local f, g = CdG.current, MyGuild()
        local _, untilT = CdG.FrontState(f)
        oaths[g] = { fk = f.key, ["until"] = untilT or (now() + 3600), who = CdG.myName }
        Send(format("N^%s^%s^%s^%s^%d", g, f.key, CdG.myFK, CdG.myName, now()))
        Print(format("<%s> jura defender |cffffcc55%s|r: +50%% de gloria por captura allí.", g, f.name))
    end })

local function Today() return date("%Y%m%d", now() - 4 * 3600) end
Add({ key = "pay", name = "Paga del soldado", icon = "Interface\\Icons\\INV_Misc_Coin_17", cost = 0,
    desc = "Una vez al día (desde las 04:00): cobra 10 monedas de guerra más 1 por cada rango que tengas.",
    cdf = function()
        if char().paid ~= Today() then return 0 end
        local d = date("*t", now() - 4 * 3600)
        return time({ year = d.year, month = d.month, day = d.day + 1, hour = 4, min = 0, sec = 0 }) - now()
    end,
    check = function() if char().coins >= CdG.MAX_COINS then return "Tu bolsa de monedas está llena." end end,
    run = function()
        local v = 10 + (char().rank or 1)
        char().paid = Today()
        char().coins = math.min(CdG.MAX_COINS, char().coins + v)
        Print(format("Has cobrado tu paga del soldado: |cffffcc55+%d monedas|r.", v))
        PlaySound("LOOTWINDOWCOINSOUND")
    end })

Add({ key = "market", name = "Mercado negro", icon = "Interface\\Icons\\INV_Misc_Bag_17", cost = 0,
    desc = "Cambia 100 de madera por 10 monedas de guerra con un contrabandista goblin.",
    check = function()
        if char().wood < 100 then return format("Necesitas 100 de madera (tienes %d).", char().wood) end
        if char().coins >= CdG.MAX_COINS then return "Tu bolsa de monedas está llena." end
    end,
    run = function()
        char().wood = char().wood - 100
        char().coins = math.min(CdG.MAX_COINS, char().coins + 10)
        Print("El contrabandista se lleva 100 de madera y te da |cffffcc5510 monedas|r.")
    end })

Add({ key = "report", name = "Parte de guerra", icon = "Interface\\Icons\\INV_Letter_15", cost = 0, cd = 60,
    desc = "Publica un resumen de la guerra (frentes en guerra, marcadores y dominación) en el chat de tu banda, grupo o hermandad.",
    check = function() if GetNumRaidMembers() == 0 and GetNumPartyMembers() == 0 and not IsInGuild() then return "Necesitas un grupo, banda u hermandad." end end,
    run = function()
        local parts = {}
        for _, e in ipairs(CdG.FeaturedList()) do
            if e.state == "war" or e.state == "counter" then
                local a, h = CdG.FrontScore(e.front)
                parts[#parts + 1] = format("%s %d-%d (%s)", e.front.short or e.front.name, a, h, CdG.Countdown(e.finish - now()))
            end
        end
        local da, dh = CdG.Domination()
        local msg = format("[Campañas] En guerra: %s | Dominación: Alianza %.0f%% - Horda %.0f%%", table.concat(parts, ", "), da, dh)
        if #msg > 250 then msg = msg:sub(1, 247) .. "..." end
        local chan = GetNumRaidMembers() > 0 and "RAID" or (GetNumPartyMembers() > 0 and "PARTY" or "GUILD")
        SendChatMessage(msg, chan)
    end })

Add({ key = "route", name = "Ruta de ataque", icon = "Interface\\Icons\\Ability_Hunter_Pathfinding", cost = 0,
    desc = "Muestra u oculta una flecha que apunta a tu siguiente objetivo (o a la orden del General, o a la última bengala de tu facción).",
    label = function() return db().route and "Ocultar ruta" or "Ruta de ataque" end,
    run = function() db().route = not db().route; Print(db().route and "Ruta de ataque activada." or "Ruta de ataque oculta."); CdG.Changed() end })

Add({ key = "fortify", name = "Fortificar el frente", icon = "Interface\\Icons\\INV_Misc_Bomb_08", cost = 50, cd = 1800,
    desc = "Solo el General: todos los puntos de tu facción en este frente reciben un refuerzo (+1 min para el atacante, máximo 3).",
    check = function()
        if not CdG.IsGeneral() or not CdG.current or CdG.Engine.general ~= CdG.current.key then return "Solo el General de este frente puede fortificarlo." end
    end,
    run = function()
        local n = 0
        for _, p in ipairs(CdG.current.points) do
            if CdG.GetOwner(p.id) == CdG.myFK and CdG.Reinforcements(p.id) < 3 then
                local s = db().st[p.id]
                if not s then s = { o = CdG.myFK, t = 0 }; db().st[p.id] = s end   -- capital propia que nunca cambió de manos
                s.rf = (s.rf or 0) + 1; n = n + 1; CdG.Send(format("E^%s^%s", p.id, CdG.myName))
            end
        end
        Print(format("Has fortificado %d punto%s de %s.", n, n == 1 and "" or "s", CdG.current.name))
        CdG.Changed()
    end })

--- Motivo por el que no se puede usar una acción ahora (o nil)
function CdG.ActionBlocked(a)
    local cd = a.cdf and a.cdf() or (a.cd and CD(a.key) or 0)
    if cd > 0 then return "Disponible en " .. CdG.Countdown(cd), cd end
    if a.cost and a.cost > 0 and char().coins < a.cost then return format("Cuesta %d monedas (tienes %d).", a.cost, char().coins) end
    return a.check and a.check() or nil
end

function CdG.UseAction(key)
    local a = A[key]
    if not a or not CdG.db then return end
    local why = CdG.ActionBlocked(a)
    if why then Print(a.name .. ": " .. why) return end
    if not Pay(a.cost or 0) then return end
    a.run()
    if a.cd then SetCD(a.key, a.cd) end
    CdG.Changed()
end

-- ---------------------------------------------------------------------------
-- Orden del General (la elige la página Arsenal del Cuartel de Guerra)
-- ---------------------------------------------------------------------------
--- Puntos que el General puede marcar ahora en su frente
function CdG.OrderTargets()
    local f, list = CdG.current, {}
    if not f then return list end
    for _, n in ipairs(f.points) do if CdG.CanAttack(n, CdG.myFK) then list[#list + 1] = n end end
    if f.outpost and CdG.CanAttack(f.outpost, CdG.myFK) then list[#list + 1] = f.outpost end
    return list
end
function CdG.IssueOrder(node)
    local f = CdG.current
    if not f or not node then return end
    orders[f.key .. ":" .. CdG.myFK] = { id = node.id, who = CdG.myName, t = now() }
    Send(format("O^%s^%s^%s^%s^%d", f.key, node.id, CdG.myFK, CdG.myName, now()))
    Notice("Orden enviada: ¡atacad " .. node.name .. "!", CdG.myFK)
    SetCD("order", 120)
    CdG.Changed()
end
function CdG.ShowOrderPicker()
    if #CdG.OrderTargets() == 0 then Print("No hay ningún punto atacable ahora mismo en este frente.") return end
    CdG.UI.Open("arsenal", "order")
end

-- ---------------------------------------------------------------------------
-- Marcadores sobre los mapas (Blizzard y Mesa de Guerra)
-- ---------------------------------------------------------------------------
local function APin(store, frame, i, tt)
    store.apins = store.apins or {}
    local p = store.apins[i]
    if p then return p end
    p = CreateFrame("Button", nil, frame)
    p:SetWidth(28); p:SetHeight(28)
    p:SetFrameLevel(frame:GetFrameLevel() + 9)
    p.glow = p:CreateTexture(nil, "BACKGROUND"); p.glow:SetTexture(MEDIA .. "glow"); p.glow:SetBlendMode("ADD")
    p.glow:SetPoint("CENTER"); p.glow:SetWidth(54); p.glow:SetHeight(54)
    p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetAllPoints(); p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p.ring = p:CreateTexture(nil, "OVERLAY"); p.ring:SetTexture(MEDIA .. "ring"); p.ring:SetPoint("CENTER"); p.ring:SetWidth(34); p.ring:SetHeight(34)
    p.tt = tt
    p:SetScript("OnEnter", function(self)
        local T = self.tt or GameTooltip
        T:SetOwner(self, "ANCHOR_RIGHT")
        for _, l in ipairs(self.lines or {}) do T:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1, true) end
        T:Show()
    end)
    p:SetScript("OnLeave", function(self) (self.tt or GameTooltip):Hide() end)
    store.apins[i] = p
    return p
end

function CdG.DrawActionPins(store, frame, map, tt)
    local used = 0
    local w, h = frame:GetWidth(), frame:GetHeight()
    local t = now()
    local my = CdG.myFK
    local function Pin(x, y, icon, col, lines)
        used = used + 1
        local p = APin(store, frame, used, tt)
        p:ClearAllPoints(); p:SetPoint("CENTER", frame, "TOPLEFT", x * w, -y * h)
        p.icon:SetTexture(icon)
        p.ring:SetVertexColor(rgba(col)); p.glow:SetVertexColor(rgba(col))
        p.lines = lines
        p:Show()
    end
    if CdG.db and map then
        for i = #marks, 1, -1 do
            local m = marks[i]
            local ttl = m.kind == "flare" and FLARE_TTL or BANNER_TTL
            if t - m.t >= ttl then table.remove(marks, i)
            elseif m.map == map and m.f == my then
                if m.kind == "flare" then
                    Pin(m.x, m.y, "Interface\\Icons\\Spell_Fire_Flare", C.orange,
                        { { "Bengala de " .. (m.who or "?"), 1, 0.55, 0.1 }, { "Hace " .. CdG.Clock(t - m.t) } })
                else
                    Pin(m.x, m.y, "Interface\\Icons\\INV_BannerPVP_02", C.gold,
                        { { "Estandarte de guerra", 1, 0.82, 0.3 }, { "Plantado por " .. (m.who or "?") },
                          { "Capturas un 20% más rápidas a menos de 150 m. Quedan " .. CdG.Clock(BANNER_TTL - (t - m.t)), 1, 1, 1 } })
                end
            end
        end
        for key, o in pairs(orders) do
            local n = CdG.NODES[o.id]
            if t - o.t >= ORDER_TTL then orders[key] = nil
            elseif n and n.map == map and key:sub(-1) == my then
                Pin(n.x, n.y - 0.035, "Interface\\Icons\\Ability_Warrior_CommandingShout", C.accent,
                    { { "Orden del General " .. (o.who or "?"), 1, 0.82, 0.3 }, { "¡Atacad " .. n.name .. "!", 1, 1, 1 } })
            end
        end
        for id, tr in pairs(traps) do
            local n = CdG.NODES[id]
            if t - tr.t >= TRAP_TTL then traps[id] = nil
            elseif n and n.map == map and CdG.TrapOn(id, my) then
                Pin(n.x + 0.025, n.y + 0.02, "Interface\\Icons\\Spell_Fire_SelfDestruct", C.orange,
                    { { "Trampa de " .. (tr.who or "?"), 1, 0.55, 0.1 }, { "El enemigo tarda 30 s más en capturar " .. n.name } })
            end
        end
    end
    if store.apins then for i = used + 1, #store.apins do store.apins[i]:Hide() end end
end

-- ---------------------------------------------------------------------------
-- Ruta de ataque: flecha hacia el siguiente objetivo
-- ---------------------------------------------------------------------------
local R = CreateFrame("Frame", "CdGRouteArrow", UIParent)
R:SetWidth(120); R:SetHeight(96)
CdG.RouteFrame = R      -- para el reparto de sitios de JaidenUI+
R:SetPoint("TOP", UIParent, "TOP", 0, -260)
R:SetMovable(true); R:EnableMouse(true); R:SetClampedToScreen(true)
R:RegisterForDrag("LeftButton")
R:SetScript("OnDragStart", R.StartMoving)
R:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db().routepos = { p, rp, x, y }
end)
R.arrow = R:CreateTexture(nil, "ARTWORK"); R.arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
R.arrow:SetWidth(56); R.arrow:SetHeight(56); R.arrow:SetPoint("TOP", 0, 0)
R.name = CdG.Text(R, 11, "gold"); R.name:SetPoint("TOP", R.arrow, "BOTTOM", 0, 2)
R.dist = CdG.Text(R, 10); R.dist:SetPoint("TOP", R.name, "BOTTOM", 0, -1)
R:Hide()
local function Rotate(t, a)
    local c, s = math.cos(a), math.sin(a)
    local function p(x, y) return 0.5 + (x - 0.5) * c - (y - 0.5) * s, 0.5 + (x - 0.5) * s + (y - 0.5) * c end
    local ulx, uly = p(0, 0); local llx, lly = p(0, 1); local urx, ury = p(1, 0); local lrx, lry = p(1, 1)
    t:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end
local function RouteTarget(map)
    if CdG.Courier then local x, y, name = CdG.Courier.Target(map); if x then return x, y, name end end
    if CdG.Mini and CdG.Mini.run then return CdG.Mini.Target(map) end      -- en un minievento, su flecha (o ninguna: algunos se juegan a ciegas)      -- (8.2) con una carta, manda el correo
    local f = CdG.current
    if f then
        local n = CdG.NextObjective(f)
        if n then return n.x, n.y, n.name end
    end
    local best
    for _, m in ipairs(marks) do
        if m.kind == "flare" and m.map == map and m.f == CdG.myFK and now() - m.t < FLARE_TTL and m.who ~= CdG.myName then
            if not best or m.t > best.t then best = m end
        end
    end
    if best then return best.x, best.y, "Bengala de " .. (best.who or "?") end
end
local racc = 0
R.driver = CreateFrame("Frame")
R.driver:SetScript("OnUpdate", function(_, e)
    racc = racc + e
    if racc < 0.05 then return end
    racc = 0
    if not CdG.db or not (db().route or (CdG.Courier and CdG.Courier.run) or (CdG.Mini and CdG.Mini.run)) then R:Hide() return end
    local map, px, py = Here()
    if not map or not px then R:Hide() return end
    if not WorldMapFrame:IsShown() then
        local x, y = GetPlayerMapPosition("player")
        if x and x > 0 then px, py = x, y end
    end
    local tx, ty, name = RouteTarget(map)
    if not tx then R:Hide() return end
    local zw, zh = CdG.ZoneYards(map)
    if not zw then R:Hide() return end
    local dx, dy = (tx - px) * zw, (ty - py) * zh
    local dist = math.sqrt(dx * dx + dy * dy)
    local ang = math.atan2(-dx, -dy) - (GetPlayerFacing() or 0)
    Rotate(R.arrow, -ang)
    local col = dist < 50 and C.good or C.gold
    R.arrow:SetVertexColor(rgba(col))
    R.name:SetText(name)
    R.dist:SetText(format("%d metros", dist))
    if not R.placed then
        R.placed = true
        local p = db().routepos
        if p then R:ClearAllPoints(); R:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
    end
    R:SetScale(db().scale or 1)
    R:Show()
end)
