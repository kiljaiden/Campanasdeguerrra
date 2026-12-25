-- ============================================================================
-- Campañas de Guerra 8.1 - Campos de batalla (CdG.Field)
-- Un «campo» es una tabla con enter() y los sucesos que escucha; al salir se apaga todo solo.
--   * Bases, torres, cementerios y talleres: se leen los iconos del mapa (vale en cualquier idioma)
--   * Arathi y Ojo: resultado previsto y cuántas bases os hacen falta para ganar
--   * Alterac: entregas de material; Isla: portones y máquina de asedio; Playa y Conquista: murallas
--   * El tablero con todos los puntos está en Tablero.lua
--   * Colas, inicio del campo, arena y Conquista del Invierno
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Bars = CdG.Bars
local floor, max, min = math.floor, math.max, math.min
local ICON = "Interface\\Icons\\"
local Field = { list = {} }
CdG.Field = Field
local me = UnitName("player")
local function db() return Bars.DB() end
local function warn(text) RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"]); PlaySound("RaidWarning") end
Field.Warn = warn

-- los protegidos esperan a que acabe el combate
local later = {}
function Field.Safe(fn) if InCombatLockdown() then later[#later + 1] = fn else fn() end end

-- ---------------------------------------------------------------------------
-- Puntos del mapa que cambian de manos
-- ---------------------------------------------------------------------------
-- Qué significa cada icono: { tipo, bando, estado }. Sacado de AreaPOI.dbc del cliente (tools/iconos_campos.py), no de oído:
-- los de Arathi van libre, disputa A, Alianza, disputa H, Horda; los de la Isla van libre, Alianza, disputa A, Horda, disputa H.
local A, H = "alliance", "horde"
local WHAT = {
    [1] = { "mina" }, [2] = { "mina", H }, [3] = { "mina", A }, [46] = { "emblema", A }, [48] = { "emblema", H },
    [8] = { "cementerio" }, [4] = { "cementerio", A, "disputa" }, [15] = { "cementerio", A }, [14] = { "cementerio", H, "disputa" }, [13] = { "cementerio", H },
    [6] = { "torre" }, [9] = { "torre", A, "disputa" }, [11] = { "torre", A }, [12] = { "torre", H, "disputa" }, [10] = { "torre", H },
    [54] = { "torre", nil, "dañado" }, [55] = { "torre", nil, "roto" }, [52] = { "torre", H, "dañado" }, [53] = { "torre", H, "roto" }, [50] = { "torre", A, "dañado" }, [51] = { "torre", A, "roto" },
}
for _, n in ipairs({ 16, 21, 26, 31, 36 }) do WHAT[n], WHAT[n + 1], WHAT[n + 2], WHAT[n + 3], WHAT[n + 4] = { "base" }, { "base", A, "disputa" }, { "base", A }, { "base", H, "disputa" }, { "base", H } end
for _, n in ipairs({ 135, 140, 145, 150 }) do local k = n == 135 and "taller" or "base"; WHAT[n], WHAT[n + 1], WHAT[n + 2], WHAT[n + 3], WHAT[n + 4] = { k }, { k, A }, { k, A, "disputa" }, { k, H }, { k, H, "disputa" } end
local HARM = { [0] = nil, "dañado", "roto" }
for n, kind in pairs({ [65] = "taller", [74] = "puerta", [83] = "muralla", [92] = "muralla" }) do for i = 0, 8 do WHAT[n + i] = { kind, i > 5 and A or i > 2 and H or nil, HARM[i % 3] } end end
for i = 0, 8 do WHAT[102 + i] = { "puerta", nil, HARM[i % 3] } end                      -- puertas de color de la Playa
--- Tipo, bando y estado (nil, «disputa», «dañado» o «roto») de un icono del mapa en un campo.
function Field.Icon(icon, map)
    local w = WHAT[icon]; if not w then return end
    if icon == 6 and map == "AlteracValley" then return "torre", nil, "roto" end        -- ahí la torre gris es la quemada
    return w[1], map ~= "StrandoftheAncients" and w[2] or w[1] ~= "puerta" and w[2] or nil, w[3]
end

local function onMyMap()
    if GetMapInfo() == Field.map then return true end
    if WorldMapFrame:IsShown() then return false end      -- estás mirando otro mapa: no se lee
    SetMapToCurrentZone(); return GetMapInfo() == Field.map
end
--- «noroeste», «interior sur»... según dónde queda respecto al centro de la fortaleza de Conquista del Invierno.
function Field.WallSide(x, y)
    local dx, dy = (x - 0.5005) * 1.5, y - 0.205                     -- el mapa es 3:2
    local inner = math.abs(x - 0.5005) < 0.03 and y < 0.225
    local ns = dy > 0.012 and "sur" or dy < -0.012 and "norte" or ""
    local ew = dx > 0.03 and "este" or dx < -0.03 and "oeste" or ""
    if inner then return "interior " .. (ew ~= "" and ew or ns) end
    if ns ~= "" and ew ~= "" then return (ns == "sur" and "sur" or "nor") .. ew end
    return ns .. ew
end
--- Todos los puntos del campo tal como están ahora: [clave] = { name, note, kind, side, state, icon, x, y, since }
local nodes, lastRead = {}, nil
Field.nodes = nodes
local SIDE = { alliance = "la Alianza", horde = "la Horda" }
local function changed(n, side, state, icon, gap)
    local now, wg = Field.now, Field.map == "LakeWintergrasp"
    if n.kind == "base" or n.kind == "cementerio" or n.kind == "torre" or n.kind == "taller" then
        if state == "disputa" and now.nodes and not (now.noTowers and n.kind == "torre") then
            Bars:Start({ id = n.name, text = gap > 4 and "~" .. n.name or nil, left = max(1, now.nodes - (gap > 4 and gap / 2 or 0)), total = now.nodes, color = side, icon = icon, field = true })
            if n.kind == "taller" then Bars:Stop("asedio") end
        elseif n.state == "disputa" then Bars:Stop(n.name) end
    end
    if state == "dañado" and n.state == nil or state == "roto" and n.state ~= "roto" then
        local where = n.kind == "muralla" and Field.WallSide(n.x, n.y) or Field.map == "IsleofConquest" and n.note or ""
        warn(n.name .. (where ~= "" and " (" .. where .. ")" or "") .. (state == "dañado" and ": ¡bajo ataque!" or (n.name:find("^Búnker") or n.name:find("^Taller") or n.name:find("^Portón")) and ": ¡destruido!" or ": ¡destruida!"))
    elseif wg and side and side ~= n.side and n.kind == "taller" and state ~= "roto" then warn(n.name .. ": ahora es de " .. SIDE[side]) end
end
local function readNodes(first)
    local t = GetTime()
    local gap = lastRead and t - lastRead or 0
    lastRead = t
    for i = 1, GetNumMapLandmarks() do
        local name, note, icon, x, y = GetMapLandmarkInfo(i)
        local kind, side, state = Field.Icon(icon, Field.map)
        if kind and name and name ~= "" then
            -- por el nombre: en Alterac el mismo búnker cambia un poco de sitio al ser atacado. Murallas y puertas se llaman igual: por el sitio
            local key = (kind == "muralla" or kind == "puerta" or kind == "emblema") and ("%s@%d:%d"):format(name, floor(x * 500 + 0.5), floor(y * 500 + 0.5)) or name
            local n = nodes[key]
            if not n then nodes[key] = { name = name, note = note, kind = kind, side = side, state = state, icon = icon, x = x, y = y, order = i }
            elseif n.icon ~= icon then
                if not first then changed(n, side, state, icon, gap) end
                if state ~= "roto" and note ~= "" then n.note = note end
                n.kind, n.side, n.state, n.icon, n.since = kind, side, state, icon, t
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Marcador de recursos (Arathi y Ojo): lo que da cada número de bases por segundo
-- ---------------------------------------------------------------------------
local RATE = { ArathiBasin = { [0] = 0, 10 / 12, 10 / 9, 10 / 6, 10 / 3, 30 }, NetherstormArena = { [0] = 0, 0.5, 1, 2.5, 5 } }
local STEP = { ArathiBasin = 10, NetherstormArena = 1 }
--- Pronóstico: a = { bases, puntos }, h = igual; gana quien antes llega. Devuelve bando, segundos y puntos finales de cada uno.
function Field.Forecast(map, a, h, goal)
    local r = RATE[map]
    local ra, rh = r[min(a[1], #r)], r[min(h[1], #r)]
    local ta, th = ra > 0 and (goal - a[2]) / ra or math.huge, rh > 0 and (goal - h[2]) / rh or math.huge
    if ta == math.huge and th == math.huge then return end
    local step = STEP[map]
    local function loser(p, rate, t) return min(goal - step, floor((p + rate * t) / step) * step) end
    if ta <= th then return "alliance", ta, goal, loser(h[2], rh, ta) end
    return "horde", th, loser(a[2], ra, th), goal
end
--- Menor número de bases que, mantenidas desde ahora con el resto en manos del rival, os da la victoria.
function Field.BasesToWin(map, mine, theirs, goal)
    local r = RATE[map]
    for n = 0, #r do
        local ra, rb = r[n], r[#r - n]
        local ta, tb = ra > 0 and (goal - mine) / ra or math.huge, rb > 0 and (goal - theirs) / rb or math.huge
        if ta < tb then return n end
    end
end
local score = {}
--- Lee «bases, puntos/meta» de las líneas del marcador, digan lo que digan las palabras. Primero va la Alianza.
function Field.ReadScore(line) local b, p, g = (line or ""):match("(%d+)%D+(%d+)%s*/%s*(%d+)"); if b then return tonumber(b), tonumber(p), tonumber(g) end end
local function readScore()
    local got = {}
    for i = 1, GetNumWorldStateUI() do
        local _, _, text = GetWorldStateUIInfo(i)
        local b, p, g = Field.ReadScore(text)
        if b then got[#got + 1] = { b, p, g } end
    end
    local a, h = got[1], got[2]
    if not h then return end
    local sig = a[1] .. "," .. a[2] .. "," .. h[1] .. "," .. h[2]
    if sig == score.sig then return end
    score.sig, score.a, score.h = sig, a, h
    local side, t, pa, ph = Field.Forecast(Field.map, a, h, a[3])
    if side then
        local old = Bars:Get("final")
        local gone = old and (old.total - Bars:Left("final")) or 0
        Bars:Start({ id = "final", text = ("Final: %d - %d"):format(pa, ph), left = t, total = t + max(0, gone), color = side, icon = side == "horde" and 48 or 46, field = true })
    else Bars:Stop("final") end
    local ally = UnitFactionGroup("player") == "Alliance"
    score.need = Field.BasesToWin(Field.map, (ally and a or h)[2], (ally and h or a)[2], a[3]); score.have = (ally and a or h)[1]
end

-- ---------------------------------------------------------------------------
-- Los campos
-- ---------------------------------------------------------------------------
local L = Field.list
L.ArathiBasin = { opt = "ab", nodes = 62, UPDATE_WORLD_STATES = readScore, enter = readScore }
L.NetherstormArena = { opt = "eots", UPDATE_WORLD_STATES = readScore, enter = readScore, flags = "one" }
L.WarsongGulch = { opt = "wsg", flags = "two" }
L.StrandoftheAncients = { opt = "sota" }
L.LakeWintergrasp = { opt = "winter", outside = true }

-- Garganta: los tres últimos minutos (el marcador solo da minutos enteros)
local lastMin
function L.WarsongGulch.enter() lastMin = nil end
function L.WarsongGulch.UPDATE_WORLD_STATES()
    for i = 1, GetNumWorldStateUI() do
        local _, _, text = GetWorldStateUIInfo(i)
        local m = text and not text:find("/") and tonumber(text:match("(%d+)"))
        if m then
            if lastMin and m < lastMin and m <= 3 and m > 0 then Bars:Start({ id = "fin", text = "Fin de la batalla", left = m * 60 + 4, total = 190, color = "info2", icon = ICON .. "INV_Misc_Rune_07", field = true }) end
            lastMin = m; return
        end
    end
end

-- Alterac: entregas. Se reconoce al PNJ por su id, así que da igual el idioma.
local TURNIN = { [13176] = { 17422, 20 }, [13257] = { 17422, 20 }, [13236] = { 17306, 1, 5 }, [13442] = { 17423, 1, 5 }, [13577] = { 17643, 1 }, [13441] = { 17642, 1 } }
local SMITH = { [13176] = true, [13257] = true }
L.AlteracValley = { opt = "av", nodes = 245,
    GOSSIP_SHOW = function()
        local id = tonumber((UnitGUID("npc") or UnitGUID("target") or ""):sub(9, 12), 16)
        local want = id and TURNIN[id]
        if not db().avquest or not want or IsShiftKeyDown() then return end
        local option = GetGossipOptions()
        if SMITH[id] and option and CdG.Hear("upgrade", option) then return SelectGossipOption(1) end
        local have = GetItemCount(want[1])
        if have < want[2] or not GetGossipAvailableQuests() then return end
        SelectGossipAvailableQuest(want[3] and have >= want[3] and 2 or 1)       -- con cinco o más, la entrega grande
    end,
    QUEST_PROGRESS = function() if db().avquest and not IsShiftKeyDown() and IsQuestCompletable() then CompleteQuest() end end,
    QUEST_COMPLETE = function() if db().avquest and not IsShiftKeyDown() and GetNumQuestChoices() <= 1 then GetQuestReward(GetNumQuestChoices()) end end,
}

-- Isla de la Conquista: portones (por mensaje) y máquina de asedio (por los gritos del mecánico)
local SIEGE = 183
local function siege(side, left, tell)
    local old = Bars:Left("asedio")
    if old and math.abs(old - left) < 8 then return end
    local name, _, icon = GetSpellInfo(56661)
    Bars:Start({ id = "asedio", text = name or "Máquina de asedio", left = left, total = SIEGE, color = side, icon = icon, field = true })
    if tell then SendAddonMessage("cap", (side == "horde" and "h" or "a") .. tell, "BATTLEGROUND") end
end
local function gates(text, side)
    for keep, name in pairs({ keepA = "Fortaleza de la Alianza", keepH = "Fortaleza de la Horda" }) do
        if CdG.Hear(keep, text) then
            if CdG.Hear("assault", text) then Bars:Start({ id = keep, text = name, left = 62, color = side, icon = side == "horde" and 12 or 9, field = true })
            elseif CdG.Hear("safe", text) then Bars:Stop(keep) end
        end
    end
end
L.IsleofConquest = { opt = "ioc", nodes = 62, noTowers = true,
    CHAT_MSG_BG_SYSTEM_ALLIANCE = function(text) gates(text, "alliance") end,
    CHAT_MSG_BG_SYSTEM_HORDE = function(text) gates(text, "horde") end,
    CHAT_MSG_MONSTER_YELL = function(text, who)
        local side = CdG.Hear("goblin", who) and "horde" or "alliance"
        if CdG.Hear("siegeHalf", text) then siege(side, SIEGE / 2, "2") elseif CdG.Hear("siege", text) then siege(side, SIEGE, "1") end
    end,
}

-- ---------------------------------------------------------------------------
-- Compartir temporizadores (mensajes «cap», los que ya usan otros addons de campos)
-- ---------------------------------------------------------------------------
function Field.AskTimers() if Field.now and Field.now.nodes then SendAddonMessage("cap", "r", "BATTLEGROUND") return true end end
local function shared(prefix, msg, _, from)
    if from == me or not msg then return end
    if Field.map == "IsleofConquest" then
        local side, n = msg:match("^([ahAH])(%d+)$"); n = tonumber(n)
        if (prefix == "cap" or prefix == "Cap") and side then return siege(side:lower() == "h" and "horde" or "alliance", n == 1 and SIEGE or n == 2 and SIEGE / 2 or min(SIEGE, n)) end
        if prefix == "DBMv4-Mod" then
            local isle, _, what, who = strsplit("\t", msg)
            if isle == "IsleofConquest" and who and (what == "SEStart" or what == "SEHalfway") then siege(who:lower() == "horde" and "horde" or "alliance", what == "SEStart" and SIEGE or SIEGE / 2) end
        end
    end
    if Field.now.nodes and prefix == "cap" then
        if msg == "r" then
            for id, t in pairs(Bars.live) do
                if t.field and Field.now.nodes and t.total == Field.now.nodes then SendAddonMessage("cap", ("%s@%d@%d@%s"):format(id, t.total, t.total - Bars:Left(id), t.color), "WHISPER", from) end
            end
        else
            local name, total, gone, side = msg:match("^(.+)@(%d+)@(%d+)@(%a+)$")
            total, gone = tonumber(total), tonumber(gone)
            if name and not Bars:Get(name) and total - gone > 0 and total <= 600 then
                Bars:Start({ id = name, left = total - gone, total = total, color = (side == "horde" or side == "alliance") and side or "info2", icon = nodes[name] and nodes[name].icon or side == "horde" and 48 or 46, field = true })
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Entrar y salir
-- ---------------------------------------------------------------------------
local ev, extra = CreateFrame("Frame"), {}
--- Los módulos del campo (portadores, sanadores...) se apuntan aquí: { enter(map, now), leave(), EVENTO = fn }
Field.parts = {}
local function hook(t) for k in pairs(t) do if type(k) == "string" and k:upper() == k and k ~= "" and k:find("_") then ev:RegisterEvent(k); extra[k] = true end end end
function Field.Leave()
    if not Field.map then return end
    for e in pairs(extra) do ev:UnregisterEvent(e); extra[e] = nil end
    Bars:Drop(function(t) return t.field end)
    for _, p in ipairs(Field.parts) do if p.leave then p.leave() end end
    Field.map, Field.now, Field.kind = nil, nil, nil; wipe(nodes); wipe(score); lastRead = nil
end
function Field.Check()
    local _, kind = IsInInstance()
    Field.pending = WorldMapFrame:IsShown() and true or nil          -- con el mapa abierto podrías estar viendo otra zona: se repasa al cerrarlo
    if not Field.pending then SetMapToCurrentZone() end
    local map = GetMapInfo()
    local now = kind == "arena" and { arena = true, opt = "arena" } or (L[map or ""] and (kind == "pvp" or L[map].outside) and L[map]) or nil
    if now and not db()[now.opt] then now = kind ~= "none" and { opt = now.opt, off = true } or nil end
    if Field.map and (Field.map ~= map or Field.now ~= now) then Field.Leave() end
    if CdG.FieldMap then CdG.FieldMap.Update(kind, map) end
    if not now or Field.map then return end
    Field.map, Field.now, Field.kind = map or "arena", now, kind
    if not now.off then
        hook({ CHAT_MSG_BG_SYSTEM_NEUTRAL = 1, CHAT_MSG_ADDON = 1 }); hook(now)
        if kind ~= "arena" and onMyMap() then readNodes(true) end
        if now.enter then now.enter() end
        if now.nodes then Field.AskTimers() end
    end
    for _, p in ipairs(Field.parts) do hook(p); if p.enter then p.enter(Field.map, now) end end
end
local function gatesOpen(text)
    local n = CdG.HearCountdown(text)
    if n and not CdG.Hear("begun", text) then Bars:Start({ id = "inicio", text = "Comienza la batalla", left = n, total = max(62, n), color = "info2", icon = ICON .. "Spell_Holy_PrayerOfHealing", field = true }) end
    if Field.kind == "arena" and CdG.Hear("begun", text) then
        local name, _, icon = GetSpellInfo(34709)                                 -- Visión de las Sombras
        Bars:Start({ id = "vision", text = name, left = 93, color = "info2", icon = icon, field = true })
    end
end

-- ---------------------------------------------------------------------------
-- Colas y Conquista del Invierno
-- ---------------------------------------------------------------------------
local function queues()
    local keep = {}
    for i = 1, MAX_BATTLEFIELD_QUEUES or 3 do
        local status, name, _, _, _, size = GetBattlefieldStatus(i)
        if name and (size or 0) > 0 then name = ("%s %dc%d"):format(name, size, size) end
        if status == "confirm" and db().port then
            local left = GetBattlefieldPortExpiration(i) or 0
            keep["entrar" .. i] = true
            if left > 0 then Bars:Start({ id = "entrar" .. i, text = "Entrar: " .. name, left = left, total = max(left, Field.kind == "pvp" and 20 or 40), color = "info2", icon = ICON .. "Ability_TownWatch", queue = i, group = "reloj" }) end
        elseif status == "queued" and db().wait then
            local guess = (GetBattlefieldEstimatedWaitTime(i) or 0) / 1000
            keep["cola" .. i] = true
            Bars:Start({ id = "cola" .. i, text = "Cola: " .. name, left = max(1, guess - (GetBattlefieldTimeWaited(i) or 0) / 1000), total = max(1, guess), color = "info1", icon = ICON .. "INV_Misc_Note_03", queue = i, group = "reloj", keep = 3600 })
        end
    end
    Bars:Drop(function(t) return t.queue and not keep[t.id] end)
end
local WG_ICON = ICON .. "INV_EssenceOfWintergrasp"
-- (8.2) dentro de la zona manda el reloj de la propia batalla (Tablero.lua)
local function winterFight() if Field.map ~= "LakeWintergrasp" then Bars:Start({ id = "conquista", text = "Conquista del Invierno en curso", left = 1800, color = "info2", icon = WG_ICON, group = "reloj" }) end end
function Field.Winter()
    if not db().winter or IsInInstance() then return Bars:Stop("invierno") end
    local realm, known = GetRealmName() or "", db().winterAt or {}; db().winterAt = known
    local wait = GetWintergraspWaitTime and GetWintergraspWaitTime()
    if wait and wait > 0 then known[realm] = time() + wait; Bars:Stop("conquista") elseif wait == nil and known[realm] then wait = known[realm] - time() end
    if not wait or wait <= 0 then return Bars:Stop("invierno") end
    local now = Bars:Left("invierno")
    if now and math.abs(now - wait) < 5 then return end
    Bars:Start({ id = "invierno", text = "Conquista del Invierno", left = wait, total = wait > 900 and 9000 or 900, color = "info1", icon = WG_ICON, group = "reloj", done = winterFight })
end
--- La lista de seguimiento ya enseña estos relojes: fuera las barras repetidas (o al revés, vuelven).
function Field.Clocks() if CdG.TrackerShowsTimers and CdG.TrackerShowsTimers() then Bars:Drop(function(t) return t.group == "reloj" end) else queues(); Field.Winter() end end

-- ---------------------------------------------------------------------------
-- Líneas para la lista de seguimiento: { icono, texto, dato, color }
-- ---------------------------------------------------------------------------
function Field.Rows(rows)
    local C = CdG.C
    if score.need and db().needs then
        local ok = score.have >= score.need
        rows[#rows + 1] = { ICON .. "Ability_Warrior_BattleShout", score.need == 0 and "Victoria asegurada" or "Para ganar, mantened", score.need == 0 and "" or score.need .. (score.need == 1 and " base" or " bases") .. " (" .. score.have .. ")", ok and C.good or C.orange }
    end
    for _, p in ipairs(Field.parts) do if p.rows and Field.map then p.rows(rows) end end
end

-- ---------------------------------------------------------------------------
ev:RegisterEvent("PLAYER_LOGIN"); ev:RegisterEvent("PLAYER_ENTERING_WORLD"); ev:RegisterEvent("ZONE_CHANGED_NEW_AREA"); ev:RegisterEvent("UPDATE_BATTLEFIELD_STATUS"); ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_REGEN_ENABLED" then local l = later; later = {}; for _, fn in ipairs(l) do fn() end return end
    if event == "PLAYER_LOGIN" then Bars:Restyle(); return end
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then Field.Check(); Field.Clocks(); if event == "PLAYER_ENTERING_WORLD" then return end end
    if event == "UPDATE_BATTLEFIELD_STATUS" then queues(); if not (Field.now and Field.now[event]) then return end end
    if not Field.now then return end
    if not Field.now.off then
        if event == "CHAT_MSG_BG_SYSTEM_NEUTRAL" then gatesOpen(...) elseif event == "CHAT_MSG_ADDON" then shared(...) end
        if type(Field.now[event]) == "function" then Field.now[event](...) end
    end
    for _, p in ipairs(Field.parts) do if p[event] then p[event](...) end end
end)
local acc, slow = 0, 0
ev:SetScript("OnUpdate", function(_, el)
    acc = acc + el; if acc < 1 then return end
    acc = 0; slow = slow + 1
    if Field.pending and not WorldMapFrame:IsShown() then Field.Check() end
    local now = Field.now
    if now and not now.off and not now.arena and onMyMap() then readNodes() end
    for _, p in ipairs(Field.parts) do if p.second and Field.map then p.second() end end
    if slow >= 10 then slow = 0; Field.Clocks() end
end)
