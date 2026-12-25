-- ============================================================================
-- Campañas de Guerra 8 - Parte de guerra (la portada del Cuartel)
-- Responde a «¿qué hago ahora?»: tu frente y tu siguiente objetivo, los cuatro
-- frentes en guerra, lo que pasa en el mundo y lo último que ha ocurrido.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI
local FLAT = CdG.FLAT

local p = UI.Page({ key = "war", group = "guerra", order = 1, title = "Parte de guerra", icon = "Interface\\Icons\\INV_BannerPVP_02",
    sub = "Tu frente, los frentes en guerra y lo que pasa ahora en Azeroth.", tick = 1 })

local LW = 560
local function StateColor(st) return (CdG.STATE_INFO[st] or CdG.STATE_INFO.calm).color end

function p:build(f)
    p:Action("Sincronizar", "Interface\\Icons\\Spell_Arcane_PortalDalaran", function()
        CdG.RequestSync(); CdG.Print("Pidiendo el estado de la campaña a otros jugadores...")
    end, 130).tip = "Pide el estado de la campaña a los demás jugadores con el addon."

    -- ===== Tu frente =====
    local hero = K.Card(f, "Tu frente", "Interface\\Icons\\INV_Sword_27")
    hero:SetPoint("TOPLEFT"); hero:SetWidth(LW); hero:SetHeight(232)
    local b = hero.body
    hero.glow = hero:CreateTexture(nil, "BORDER"); hero.glow:SetPoint("TOPLEFT", 1, -27); hero.glow:SetPoint("BOTTOMRIGHT", -1, 1)
    hero.zone = CdG.ZoneImage(b, 168, 112); hero.zone:SetPoint("TOPRIGHT", 0, 0); hero.zone:SetAlpha(0.95)
    hero.zoneEdge = CreateFrame("Frame", nil, b); hero.zoneEdge:SetPoint("TOPLEFT", hero.zone, -1, 1); hero.zoneEdge:SetPoint("BOTTOMRIGHT", hero.zone, 1, -1)
    CdG.Box(hero.zoneEdge); hero.zoneEdge:SetBackdropColor(0, 0, 0, 0); hero.zoneEdge:SetBackdropBorderColor(rgba(C.goldDark))
    hero.name = CdG.Title(b, 24); hero.name:SetPoint("TOPLEFT", 0, 0); hero.name:SetPoint("RIGHT", hero.zone, "LEFT", -10, 0); hero.name:SetJustifyH("LEFT")
    hero.state = CdG.Text(b, 11); hero.state:SetPoint("TOPLEFT", hero.name, "BOTTOMLEFT", 0, -3); hero.state:SetPoint("RIGHT", hero.zone, "LEFT", -10, 0)
    hero.state:SetJustifyH("LEFT")
    hero.score = CdG.VersusBar(b, 14); hero.score:SetPoint("TOPLEFT", 22, -54); hero.score:SetPoint("RIGHT", hero.zone, "LEFT", -30, 0)
    hero.scoreLbl = CdG.Text(b, 9, "muted"); hero.scoreLbl:SetPoint("TOP", hero.score, "BOTTOM", 0, -3)
    -- objetivo
    hero.obj = CreateFrame("Frame", nil, b); hero.obj:SetPoint("TOPLEFT", 0, -92); hero.obj:SetPoint("RIGHT", hero.zone, "LEFT", -10, 0); hero.obj:SetHeight(40)
    hero.objIcon = hero.obj:CreateTexture(nil, "ARTWORK"); hero.objIcon:SetWidth(30); hero.objIcon:SetHeight(30); hero.objIcon:SetPoint("LEFT")
    hero.objLbl = CdG.Label(hero.obj, "Siguiente objetivo", "muted"); hero.objLbl:SetPoint("TOPLEFT", hero.objIcon, "TOPRIGHT", 8, -1)
    hero.objName = CdG.Text(hero.obj, 14, "gold"); hero.objName:SetPoint("TOPLEFT", hero.objLbl, "BOTTOMLEFT", 0, -2); hero.objName:SetPoint("RIGHT")
    hero.objName:SetJustifyH("LEFT")
    hero.info = CdG.Text(b, 11); hero.info:SetPoint("TOPLEFT", 0, -138); hero.info:SetPoint("RIGHT", 0, 0); hero.info:SetJustifyH("LEFT")
    hero.active = CdG.Progress(b, 12); hero.active:SetPoint("TOPLEFT", 0, -158); hero.active:SetPoint("RIGHT", 0, 0)
    -- botones
    hero.mapBtn = CdG.WarButton(b, "Ver en el mapa", "Interface\\Icons\\INV_Misc_Map_01", 150, 26); hero.mapBtn:SetPoint("BOTTOMLEFT", 0, 0)
    hero.reinf = CdG.WarButton(b, "Reforzar", "Interface\\Icons\\Spell_Holy_DevotionAura", 130, 26); hero.reinf:SetPoint("LEFT", hero.mapBtn, "RIGHT", 6, 0)
    hero.reinf.tip = format("Cuesta %d monedas. La próxima captura enemiga en tu punto propio más cercano tardará un minuto más (máx. 3).", CdG.COST)
    hero.reinf:SetScript("OnClick", function() CdG.BuyReinforce(); UI.Refresh() end)
    hero.attack = CdG.WarButton(b, "Atacar", "Interface\\Icons\\Ability_Warrior_Charge", 130, 26); hero.attack:SetPoint("LEFT", hero.reinf, "RIGHT", 6, 0)
    hero.attack.tip = format("Cuesta %d monedas. Tu próxima captura será un minuto más corta (no en capitales con menos de un minuto).", CdG.COST)
    hero.attack:SetScript("OnClick", function() CdG.BuyAttack(); UI.Refresh() end)
    hero.frontsBtn = CdG.WarButton(b, "Todos los frentes", "Interface\\Icons\\INV_Misc_Map02", 150, 26); hero.frontsBtn:SetPoint("BOTTOMRIGHT", 0, 0)
    hero.frontsBtn:SetScript("OnClick", function() UI.Open("fronts") end)
    p.hero = hero

    -- ===== Frentes en guerra =====
    local wars = K.Card(f, "Frentes en guerra", "Interface\\Icons\\Ability_Warrior_BattleShout")
    wars:SetPoint("TOPLEFT", hero, "BOTTOMLEFT", 0, -10); wars:SetWidth(LW); wars:SetHeight(196)
    wars.tiles = {}
    local TW = math.floor((LW - 20 - 18) / 4)
    for i = 1, 4 do
        local t = CreateFrame("Button", nil, wars.body)
        t:SetWidth(TW); t:SetHeight(128); t:SetPoint("TOPLEFT", (i - 1) * (TW + 6), 0)
        CdG.Inset(t, 0.6)
        t.top = t:CreateTexture(nil, "BORDER"); t.top:SetTexture(FLAT); t.top:SetHeight(2); t.top:SetPoint("TOPLEFT", 1, -1); t.top:SetPoint("TOPRIGHT", -1, -1)
        t.hl = CdG.Row(t, "HIGHLIGHT")
        t.cont = CdG.Label(t, "", "muted"); t.cont:SetPoint("TOPLEFT", 8, -9)
        t.name = CdG.Text(t, 13, "gold"); t.name:SetPoint("TOPLEFT", 8, -22); t.name:SetPoint("RIGHT", -6, 0); t.name:SetJustifyH("LEFT"); t.name:SetHeight(32)
        t.name:SetJustifyV("TOP")
        t.bicon = t:CreateTexture(nil, "ARTWORK"); t.bicon:SetWidth(16); t.bicon:SetHeight(16); t.bicon:SetPoint("TOPLEFT", 8, -58)
        t.bicon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        t.blabel = CdG.Text(t, 10); t.blabel:SetPoint("LEFT", t.bicon, "RIGHT", 5, 0); t.blabel:SetPoint("RIGHT", -6, 0); t.blabel:SetJustifyH("LEFT")
        t.score = CdG.VersusBar(t, 10); t.score:SetPoint("BOTTOMLEFT", 20, 30); t.score:SetPoint("BOTTOMRIGHT", -20, 30)
        t.time = CdG.Text(t, 11); t.time:SetPoint("BOTTOM", 0, 9)
        t:SetScript("OnClick", function(self) if self.front then UI.Open("map", self.front.map) end end)
        CdG.Tip(t, function(self) return self.front and self.front.name end, function(self) return self.tipText end)
        wars.tiles[i] = t
    end
    wars.counter = CdG.Text(wars.body, 10); wars.counter:SetPoint("BOTTOMLEFT", 0, 2); wars.counter:SetPoint("RIGHT"); wars.counter:SetJustifyH("LEFT")
    p.wars = wars

    -- ===== Últimos sucesos =====
    local log = K.Card(f, "Últimos sucesos", "Interface\\Icons\\INV_Letter_15")
    log:SetPoint("TOPLEFT", wars, "BOTTOMLEFT", 0, -10); log:SetWidth(LW); log:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
    log.lines = {}
    for i = 1, 9 do
        local fs = CdG.Text(log.body, 11); fs:SetPoint("TOPLEFT", 0, -(i - 1) * 18); fs:SetPoint("RIGHT"); fs:SetJustifyH("LEFT")
        log.lines[i] = fs
    end
    p.log = log

    -- ===== Ahora en el mundo =====
    local now = K.Card(f, "Ahora en el mundo", "Interface\\Icons\\INV_Misc_PocketWatch_01")
    now:SetPoint("TOPLEFT", hero, "TOPRIGHT", 10, 0); now:SetPoint("RIGHT", f, "RIGHT", 0, 0); now:SetHeight(232)
    now.rows = {}
    for i = 1, 3 do
        local r = CreateFrame("Button", nil, now.body)
        r:SetHeight(56); r:SetPoint("TOPLEFT", 0, -(i - 1) * 62); r:SetPoint("RIGHT")
        r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetTexture(FLAT); r.bg:SetVertexColor(1, 1, 1, 0.035)
        r.hl = CdG.Row(r, "HIGHLIGHT")
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetWidth(38); r.icon:SetHeight(38); r.icon:SetPoint("LEFT", 8, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.kind = CdG.Label(r, "", "muted"); r.kind:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 9, -1)
        r.title = CdG.Text(r, 13, "gold"); r.title:SetPoint("TOPLEFT", r.kind, "BOTTOMLEFT", 0, -2); r.title:SetPoint("RIGHT", -70, 0); r.title:SetJustifyH("LEFT")
        r.where = CdG.Text(r, 10, "muted"); r.where:SetPoint("TOPLEFT", r.title, "BOTTOMLEFT", 0, -1); r.where:SetPoint("RIGHT", -70, 0); r.where:SetJustifyH("LEFT")
        r.time = CdG.Text(r, 13); r.time:SetPoint("TOPRIGHT", -8, -12)
        r.timeLbl = CdG.Text(r, 9, "muted"); r.timeLbl:SetPoint("TOPRIGHT", r.time, "BOTTOMRIGHT", 0, -1)
        r:SetScript("OnClick", function(self) if self.go then self.go() end end)
        now.rows[i] = r
    end
    p.now = now

    -- ===== Tu campaña del mes =====
    local mine = K.Card(f, "Tu campaña este mes", "Interface\\Icons\\Achievement_PVP_A_A")
    mine:SetPoint("TOPLEFT", now, "BOTTOMLEFT", 0, -10); mine:SetPoint("RIGHT", f, "RIGHT", 0, 0); mine:SetHeight(196)
    local sw = math.floor((UI.CW - LW - 10 - 20) / 3)
    mine.stats = {}
    for i, lbl in ipairs({ "Bajas", "Capturas", "Puesto" }) do
        local s = K.Stat(mine.body, lbl, sw); s:SetPoint("TOPLEFT", (i - 1) * sw, 0)
        mine.stats[i] = s
    end
    mine.quick = {}
    local QUICK = {
        { "call", "Llamada a las armas", "Interface\\Icons\\Ability_Warrior_BattleShout" },
        { "general", "Tomar el mando", "Interface\\Icons\\INV_Sword_27" },
        { "donate", "Donar madera", "Interface\\Icons\\INV_TradeskillItem_01" },
        { "arsenal", "Arsenal de guerra", "Interface\\Icons\\INV_Misc_Bomb_05" },
    }
    local qw = math.floor((UI.CW - LW - 10 - 20 - 6) / 2)
    for i, q in ipairs(QUICK) do
        local bt = CdG.WarButton(mine.body, q[2], q[3], qw, 28)
        bt:SetPoint("TOPLEFT", ((i - 1) % 2) * (qw + 6), -56 - math.floor((i - 1) / 2) * 34)
        bt.key = q[1]
        if q[1] == "arsenal" then
            bt:SetScript("OnClick", function() UI.Open("arsenal") end)
            bt.tip = "Diecisiete acciones de guerra: bengalas, estandartes, trampas, órdenes, duelos..."
        else
            bt:SetScript("OnClick", function(self) CdG.UseAction(self.key); UI.Refresh() end)
            bt.tip = function()
                local a = CdG.ACTIONS[q[1]]
                local why = CdG.ActionBlocked(a)
                return a.desc .. (why and ("\n\n|cffff6650" .. why .. "|r") or "")
            end
        end
        mine.quick[i] = bt
    end
    mine.foot = CdG.Text(mine.body, 10, "muted"); mine.foot:SetPoint("BOTTOMLEFT", 0, 0); mine.foot:SetPoint("RIGHT"); mine.foot:SetJustifyH("LEFT")
    p.mine = mine

    -- ===== Actividad reciente =====
    local act = K.Card(f, "Combates de los últimos 5 min", "Interface\\Icons\\Ability_DualWield")
    act:SetPoint("TOPLEFT", mine, "BOTTOMLEFT", 0, -10); act:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    act.list = K.Rows(act.body, 7, 20, 1)
    act.list.onClick = function(d) if d.front then UI.Open("map", d.front.map) end end
    act.empty = K.Empty(act.body, "Todo tranquilo. Las bajas y capturas de los frentes aparecerán aquí.")
    p.act = act
end

-- ---------------------------------------------------------------------------
local function FillHero(hero)
    local fk = CdG.myFK
    local front = CdG.current
    local S = CdG.Engine.state
    local st
    if front then
        local text
        text, st = CdG.FrontStateText(front)
        local col = StateColor(st)
        hero:SetTitle("Tu frente")
        hero.name:SetText(front.name)
        hero.state:SetText(text); hero.state:SetTextColor(col[1], col[2], col[3])
        local a, h, n = CdG.FrontScore(front)
        hero.score:SetScore(a, h); hero.score:Show()
        hero.scoreLbl:SetText(format("Puntos de control de %d", n)); hero.scoreLbl:Show()
        hero.zone:SetMap(front.map); hero.zone:Show(); hero.zoneEdge:Show()
        local obj, dist = CdG.NextObjective(front)
        if obj then
            CdG.SetNodeIcon(hero.objIcon, obj, CdG.GetOwner(obj.id)); hero.objIcon:Show()
            hero.objLbl:SetText(CdG.Upper("Siguiente objetivo"))
            hero.objName:SetText(obj.name)
            hero.info:SetText(format("%s · captura en %s. Quédate a pie dentro del círculo; más aliados que enemigos hace que avance.",
                dist and format("A unos %d metros", dist) or "Viaja hasta allí", CdG.Clock(CdG.CaptureTime(obj, fk, true))))
        else
            hero.objIcon:Hide()
            hero.objLbl:SetText(CdG.Upper(CdG.STATE_INFO[st].label))
            local _, _, win = CdG.FrontState(front)
            if st ~= "war" and st ~= "counter" then hero.objName:SetText("Sin objetivos ahora")
            else hero.objName:SetText(win and ("Frente de la " .. CdG.FactionName(win)) or "Sin objetivos") end
            hero.info:SetText(st ~= "war" and st ~= "counter" and "Este frente no está en guerra: mira abajo cuáles lo están."
                or (win == fk and "Defiende lo conquistado: el enemigo intentará recuperarlo." or "Recupera un punto conectado con tu capital para volver a avanzar."))
        end
        hero.mapBtn.map = front.map
    else
        hero:SetTitle("Tu frente")
        hero.name:SetText("No estás en ningún frente")
        hero.state:SetText("Viaja a uno de los frentes en guerra para luchar por tu bando."); hero.state:SetTextColor(rgba(C.muted))
        hero.score:Hide(); hero.scoreLbl:Hide()
        -- propuesta: el frente en guerra de tu continente (o el primero)
        local cont = CdG.ZONES and GetMapInfo and CdG.ZONES[GetMapInfo() or ""] and CdG.ZONES[GetMapInfo()][5]
        local pick
        for _, e in ipairs(CdG.FeaturedList()) do
            if e.state == "war" and (not pick or (cont and e.front.cont == cont)) then pick = e end
        end
        if pick then
            hero.zone:SetMap(pick.front.map); hero.zone:Show(); hero.zoneEdge:Show()
            hero.objIcon:SetTexture(pick.bonus.icon); hero.objIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92); hero.objIcon:Show()
            hero.objLbl:SetText(CdG.Upper("Te proponemos"))
            hero.objName:SetText(pick.front.name)
            hero.info:SetText(format("%s · %s. Termina en %s.", pick.group or "", pick.bonus.label, CdG.Countdown(pick.finish - time())))
            hero.mapBtn.map = pick.front.map
        else
            hero.zone:Hide(); hero.zoneEdge:Hide(); hero.objIcon:Hide()
            hero.objLbl:SetText(""); hero.objName:SetText(""); hero.info:SetText("")
            hero.mapBtn.map = nil
        end
    end
    CdG.Gradient(hero.glow, "HORIZONTAL", C.accent[1], C.accent[2], C.accent[3], 0.10, 0)
    -- zona activa (lo que estás haciendo dentro de un círculo)
    if S.node then
        local pct = S.pct or (S.mode == "hold" and 1 or 0)
        local col = (S.mode == "mine" and C.mine) or (S.mode == "lumber" and C.lumber) or CdG.FactionColor(fk)
        hero.active:SetValue(pct, col)
        hero.active.text:SetText(S.node.name .. " · " .. (S.status or ""))
        hero.active:Show()
    else
        local c = CdG.ActiveCaptures()[1]
        if c and c.node then
            hero.active:SetValue(c.prog / c.total, CdG.FactionColor(c.f))
            hero.active.text:SetText(format("%s: la %s lo está capturando", c.node.name, CdG.FactionName(c.f)))
            hero.active:Show()
        else hero.active:Hide() end
    end
    hero.mapBtn:SetScript("OnClick", function(self) UI.Open("map", self.map) end)
    hero.mapBtn:SetEnabledLook(hero.mapBtn.map ~= nil)
    local ch = CdG.char
    hero.reinf:SetLabel(format("Reforzar  %d", CdG.COST)); hero.reinf:SetEnabledLook(ch.coins >= CdG.COST)
    hero.attack:SetLabel(ch.attack and "Ataque listo" or format("Atacar  %d", CdG.COST)); hero.attack:SetEnabledLook(ch.coins >= CdG.COST and not ch.attack)
end

local function FillWars(wars)
    local t = time()
    local list, counters = {}, {}
    for _, e in ipairs(CdG.FeaturedList()) do if e.counter then counters[#counters + 1] = e else list[#list + 1] = e end end
    for i, tile in ipairs(wars.tiles) do
        local e = list[i]
        if e then
            tile.front = e.front
            local col = StateColor(e.state)
            tile.top:SetVertexColor(col[1], col[2], col[3], 0.9)
            tile.cont:SetText(CdG.Upper(e.group or e.front.continent or ""))
            tile.name:SetText(e.front.name)
            if e.state == "war" then
                tile.bicon:SetTexture(e.bonus.icon); tile.blabel:SetText(e.bonus.label)
            else
                tile.bicon:SetTexture("Interface\\Icons\\INV_BannerPVP_02"); tile.blabel:SetText((CdG.STATE_INFO[e.state] or {}).label or "")
            end
            local a, h = CdG.FrontScore(e.front)
            tile.score:SetScore(a, h)
            tile.time:SetText((e.state == "war" and "termina en " or "") .. CdG.Countdown(e.finish - t))
            tile.tipText = { (CdG.FrontStateText(e.front, t)), e.state == "war" and (e.bonus.label .. ": " .. (e.bonus.tip or "")) or "",
                { "Clic: abrir en el mapa de campaña", 0.6, 0.6, 0.6 } }
            tile:Show()
        else tile:Hide() end
    end
    if #counters > 0 then
        local n = {}
        for _, e in ipairs(counters) do n[#n + 1] = format("%s (%s)", e.front.short or e.front.name, CdG.Countdown(e.finish - t)) end
        wars.counter:SetText("|cffff8f24Contraofensivas:|r " .. table.concat(n, ", "))
    else
        local nx = CdG.RotationSchedule(1, t)[1]
        wars.counter:SetText(nx and format("|cff999999Siguiente turno:|r %s (%s) a las %s", nx.front.name, nx.group, date("%H:%M", nx.start)) or "")
    end
    wars.extra:SetText("cambio en " .. CdG.Countdown(CdG.FeaturedEnds() - t))
end

local function FillNow(now)
    local t = time()
    local r1, r2, r3 = now.rows[1], now.rows[2], now.rows[3]
    -- minievento de capital
    local ev, c, start, finish, active = CdG.CapitalEventAt()
    if not active then ev, c, start, finish = CdG.CapitalEventAt((c + 1) * CdG.CAPITAL_CYCLE) end
    local cap = CdG.CAPITAL_BY_MAP[ev.city]
    r1.icon:SetTexture(ev.city == "all" and "Interface\\Icons\\Ability_Hunter_MarkedForDeath" or (cap and cap.icon) or "Interface\\Icons\\Ability_Warrior_BattleShout")
    r1.kind:SetText(CdG.Upper("Minievento de capital"))
    r1.title:SetText(ev.title)
    r1.where:SetText(CdG.EventCityName and CdG.EventCityName(ev) or "")
    r1.time:SetText(CdG.Countdown((active and finish or start) - t)); r1.time:SetTextColor(rgba(active and C.good or C.text))
    r1.timeLbl:SetText(active and "en curso" or "empieza en")
    r1.go = function() UI.Open("ops") end
    -- operación de mundo
    local op, oc, ostart, ofinish, oactive = CdG.WorldOpAt()
    if not oactive then op, oc, ostart, ofinish = CdG.WorldOpAt((oc + 1) * CdG.OP_CYCLE) end
    r2.icon:SetTexture(op.icon)
    r2.kind:SetText(CdG.Upper("Operación de mundo"))
    r2.title:SetText(op.title)
    r2.where:SetText(op.global and "En todos los frentes" or (op.zone or ""))
    r2.time:SetText(CdG.Countdown((oactive and ofinish or ostart) - t)); r2.time:SetTextColor(rgba(oactive and C.good or C.text))
    r2.timeLbl:SetText(oactive and "en curso" or "empieza en")
    r2.go = function() UI.Open("ops") end
    -- próximo cambio de frentes
    local nx = CdG.RotationSchedule(1, t)[1]
    r3.icon:SetTexture("Interface\\Icons\\INV_Misc_Map02")
    r3.kind:SetText(CdG.Upper("Próximo frente en guerra"))
    r3.title:SetText(nx and nx.front.name or "-")
    r3.where:SetText(nx and nx.group or "")
    r3.time:SetText(nx and CdG.Countdown(nx.start - t) or ""); r3.time:SetTextColor(rgba(C.text))
    r3.timeLbl:SetText("empieza en")
    r3.go = function() if nx then UI.Open("map", nx.front.map) end end
    local _ = c
end

function p:refresh()
    FillHero(self.hero)
    FillWars(self.wars)
    FillNow(self.now)
    -- tu mes
    local e = CdG.db.board.players[CdG.myName] or {}
    local mine = self.mine
    mine.stats[1]:Set(tostring(e.k or 0))
    mine.stats[2]:Set(tostring(e.c or 0))
    local pos, list = nil, {}
    for name, x in pairs(CdG.db.board.players) do if (x.k or 0) > 0 then list[#list + 1] = { name, x.k } end end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    for i, x in ipairs(list) do if x[1] == CdG.myName then pos = i end end
    mine.stats[3]:Set(pos and ("#" .. pos) or "-", pos and pos <= 3 and C.gold or C.text)
    for _, bt in ipairs(mine.quick) do
        if bt.key ~= "arsenal" then
            local a = CdG.ACTIONS[bt.key]
            if bt.key == "general" then bt:SetLabel(CdG.IsGeneral() and "Dejar el mando" or "Tomar el mando") end
            if bt.key == "call" then
                local cd = CdG.CallCooldown()
                bt:SetLabel(cd > 0 and ("Llamada · " .. CdG.Countdown(cd)) or "Llamada a las armas")
            end
            if bt.key == "donate" then bt:SetLabel(CdG.char.wood >= 500 and "Donar madera" or format("Madera %d/500", CdG.char.wood)) end
            bt:SetEnabledLook(not CdG.ActionBlocked(a))
        end
    end
    mine.foot:SetText(format("Campaña de %s · reinicio en %s", CdG.MonthName(CdG.db.board.week), CdG.Countdown(CdG.SeasonLeft())))
    -- sucesos
    local log = CdG.db.log or {}
    for i, fs in ipairs(self.log.lines) do
        local x = log[i]
        if x then fs:SetText(format("|cff8a7a5a%s|r  %s", date("%d/%m %H:%M", x.t), x.text))
        else fs:SetText(i == 1 and "|cff888888Sin sucesos todavía. Ve a un frente y captura un punto.|r" or "") end
    end
    -- combates recientes
    local rows = {}
    for _, r in ipairs(CdG.RecentActivity()) do
        rows[#rows + 1] = { icon = "Interface\\Icons\\Ability_DualWield", name = r.front.short or r.front.name,
            mid = CdG.Ago(r.last), right = format("|cff4a8cff%d|r - |cffff4033%d|r", r.a, r.h), front = r.front,
            tip = { r.front.name, format("Bajas en los últimos 5 min: %d de la Alianza, %d de la Horda.", r.a, r.h), "Clic: verlo en el mapa." } }
    end
    self.act.list:Fill(rows)
    if #rows == 0 then self.act.empty:Show() else self.act.empty:Hide() end
end
