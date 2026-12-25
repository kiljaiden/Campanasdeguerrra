-- ============================================================================
-- Campañas de Guerra 8 - Operaciones
-- Lo que no es un frente: el minievento de capital, la operación de mundo,
-- el control de las capitales del mes y el calendario de las próximas horas.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI
local MEDIA = CdG.MEDIA

local p = UI.Page({ key = "ops", group = "guerra", order = 4, title = "Operaciones", icon = "Interface\\Icons\\Ability_Warrior_BattleShout",
    sub = "Minieventos de capital cada hora y operaciones de mundo: más gloria y dominación para tu bando.", tick = 1 })

local function cityName(ev) return CdG.EventCityName and CdG.EventCityName(ev) or "" end
local LW

local function EventCard(f, title, icon, h)
    local c = K.Card(f, title, icon)
    c:SetHeight(h)
    local b = c.body
    c.icon = b:CreateTexture(nil, "ARTWORK"); c.icon:SetWidth(48); c.icon:SetHeight(48); c.icon:SetPoint("TOPLEFT")
    c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    c.kind = b:CreateTexture(nil, "OVERLAY"); c.kind:SetWidth(22); c.kind:SetHeight(22); c.kind:SetPoint("BOTTOMRIGHT", c.icon, "BOTTOMRIGHT", 7, -6)
    c.time = CdG.Title(b, 18); c.time:SetPoint("TOPRIGHT", 0, -2)
    c.timeLbl = CdG.Label(b, "", "muted"); c.timeLbl:SetPoint("TOPRIGHT", c.time, "BOTTOMRIGHT", 0, -2)
    c.title = CdG.Title(b, 20); c.title:SetPoint("TOPLEFT", c.icon, "TOPRIGHT", 12, -2); c.title:SetPoint("RIGHT", c.time, "LEFT", -10, 0)
    c.title:SetJustifyH("LEFT")
    c.sub = CdG.Text(b, 11, "muted"); c.sub:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 0, -3); c.sub:SetPoint("RIGHT", c.time, "LEFT", -10, 0)
    c.sub:SetJustifyH("LEFT")
    c.desc = CdG.Text(b, 11); c.desc:SetPoint("TOPLEFT", 0, -60); c.desc:SetPoint("RIGHT"); c.desc:SetJustifyH("LEFT")
    c.rules = CdG.Text(b, 10, "gold"); c.rules:SetPoint("TOPLEFT", c.desc, "BOTTOMLEFT", 0, -6); c.rules:SetPoint("RIGHT"); c.rules:SetJustifyH("LEFT")
    c.score = CdG.VersusBar(b, 16); c.score:SetPoint("BOTTOMLEFT", 22, 38); c.score:SetPoint("BOTTOMRIGHT", -22, 38)
    c.map = CdG.WarButton(b, "Ver en el mapa", "Interface\\Icons\\INV_Misc_Map_01", 160, 26); c.map:SetPoint("BOTTOMLEFT")
    c.map:SetScript("OnClick", function(self) if self.target then UI.Open("map", self.target) end end)
    c.foot = CdG.Text(b, 10, "muted"); c.foot:SetPoint("BOTTOMRIGHT", 0, 7)
    return c
end

function p:build(f)
    LW = math.floor((UI.CW - 10) / 2)
    local cap = EventCard(f, "Minievento de capital", "Interface\\Icons\\Spell_Holy_PowerWordBarrier", 372)
    cap:SetPoint("TOPLEFT"); cap:SetWidth(LW)
    cap.obj = {}
    for i = 1, 4 do
        local r = CreateFrame("Frame", nil, cap.body); r:SetHeight(22)
        r:SetPoint("TOPLEFT", 0, -150 - (i - 1) * 24); r:SetPoint("RIGHT")
        r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetTexture(CdG.FLAT); r.bg:SetVertexColor(1, 1, 1, 0.035)
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetWidth(16); r.icon:SetHeight(16); r.icon:SetPoint("LEFT", 6, 0)
        r.name = CdG.Text(r, 11); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.state = CdG.Text(r, 10, "muted"); r.state:SetPoint("RIGHT", -6, 0)
        cap.obj[i] = r
    end
    self.cap = cap

    local op = EventCard(f, "Operación de mundo", "Interface\\Icons\\INV_Misc_Map02", 0)
    op:SetPoint("TOPLEFT", cap, "BOTTOMLEFT", 0, -10); op:SetWidth(LW); op:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
    self.op = op

    local ctl = K.Card(f, "Control de las capitales", "Interface\\Icons\\INV_BannerPVP_01")
    ctl:SetPoint("TOPLEFT", cap, "TOPRIGHT", 10, 0); ctl:SetPoint("RIGHT", f, "RIGHT"); ctl:SetHeight(300)
    ctl.rows = {}
    for i, c in ipairs(CdG.CAPITALS) do
        local r = CreateFrame("Button", nil, ctl.body); r:SetHeight(24)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 26); r:SetPoint("RIGHT")
        r.hl = CdG.Row(r, "HIGHLIGHT")
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetWidth(20); r.icon:SetHeight(20); r.icon:SetPoint("LEFT")
        r.icon:SetTexture(c.icon); r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.crest = r:CreateTexture(nil, "ARTWORK"); r.crest:SetWidth(18); r.crest:SetHeight(18); r.crest:SetPoint("LEFT", r.icon, "RIGHT", 4, 0)
        r.name = CdG.Text(r, 11); r.name:SetPoint("LEFT", r.crest, "RIGHT", 4, 0); r.name:SetWidth(120); r.name:SetJustifyH("LEFT")
        r.name:SetText(c.name)
        r.bar = CdG.Progress(r, 10); r.bar:SetPoint("LEFT", 170, 0); r.bar:SetWidth(130)
        r.status = CdG.Text(r, 10, "muted"); r.status:SetPoint("LEFT", r.bar, "RIGHT", 8, 0); r.status:SetPoint("RIGHT"); r.status:SetJustifyH("LEFT")
        r.cap = c
        r:SetScript("OnClick", function(self) UI.Open("map", self.cap.map) end)
        CdG.Tip(r, c.name, function(self)
            local a, h = CdG.CityControl(self.cap.map)
            return { self.cap.owner == "N" and "Ciudad neutral" or ("Capital de la " .. CdG.FactionName(self.cap.owner)),
                format("Influencia: |cff4a8cff%.0f%% Alianza|r · |cffff4033%.0f%% Horda|r", a, h),
                "Cada minievento ganado en la ciudad da +25 de influencia a la facción ganadora. Se reinicia cada mes.",
                { "Clic: ver el mapa de la ciudad.", 0.6, 0.6, 0.6 } }
        end, "ANCHOR_LEFT")
        ctl.rows[i] = r
    end
    self.ctl = ctl

    local cal = K.Card(f, "Calendario de las próximas horas", "Interface\\Icons\\INV_Misc_PocketWatch_01")
    cal:SetPoint("TOPLEFT", ctl, "BOTTOMLEFT", 0, -10); cal:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT")
    cal.rows = {}
    for i = 1, 14 do
        local r = CreateFrame("Frame", nil, cal.body); r:SetHeight(20)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 21); r:SetPoint("RIGHT")
        r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetTexture(CdG.FLAT)
        r.bg:SetVertexColor(1, 1, 1, i % 2 == 0 and 0.025 or 0.05)
        r.when = CdG.Text(r, 11, "gold"); r.when:SetPoint("LEFT", 6, 0); r.when:SetWidth(60); r.when:SetJustifyH("LEFT")
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetWidth(15); r.icon:SetHeight(15); r.icon:SetPoint("LEFT", 68, 0)
        r.text = CdG.Text(r, 11); r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.text:SetPoint("RIGHT", -6, 0); r.text:SetJustifyH("LEFT")
        cal.rows[i] = r
    end
    self.cal = cal
end

function p:refresh()
    local t = time()
    local fk = CdG.myFK
    local Ev = CdG.EventState
    -- capital: el actual o el siguiente
    local cap = self.cap
    local ev, c, start, finish, active = CdG.CapitalEventAt()
    if not active then ev, c, start, finish = CdG.CapitalEventAt((c + 1) * CdG.CAPITAL_CYCLE) end
    local kind = CdG.EVENT_KIND[ev.kind]
    local city = CdG.CAPITAL_BY_MAP[ev.city] or CdG.CAPITAL_BY_MAP.Stormwind
    cap.icon:SetTexture(ev.city == "all" and "Interface\\Icons\\Ability_Hunter_MarkedForDeath" or city.icon)
    cap.kind:SetTexture(MEDIA .. kind.icon); cap.kind:SetVertexColor(rgba(C.gold))
    cap.title:SetText(ev.title)
    cap.sub:SetText(kind.label .. "  ·  " .. cityName(ev))
    if active then
        cap.time:SetText(CdG.Countdown(finish - t)); cap.time:SetTextColor(rgba(C.good)); cap.timeLbl:SetText(CdG.Upper("En curso · termina en"))
    else
        cap.time:SetText(CdG.Countdown(start - t)); cap.time:SetTextColor(rgba(C.text)); cap.timeLbl:SetText(CdG.Upper("Empieza en"))
    end
    cap.desc:SetText(ev.desc)
    local rules
    if ev.kind == "spy" then
        rules = city.owner == fk and "Tu bando defiende: patrulla los puntos (+1 cada 30 s) y abate a los espías (+3)."
            or "Tu bando espía: quédate 25 s en cada punto sin entrar en combate (+10 por punto)."
    elseif ev.kind == "cross" then rules = "Espía los puntos de la capital enemiga (+10) y defiende los de la tuya (+1 cada 30 s)."
    elseif ev.kind == "hunt" then rules = "Cada jugador enemigo abatido en una capital suma +5 para tu bando."
    else rules = kind.tip end
    cap.rules:SetText(rules .. "  El bando ganador suma influencia en la ciudad.")
    local e = CdG.EventEntry("c" .. c)
    for i, r in ipairs(cap.obj) do
        local o = ev.obj[i]
        if o then
            local spy = CdG.CanSpy(ev, o, fk)
            r.icon:SetTexture(MEDIA .. (spy and "eye" or "flag")); r.icon:SetVertexColor(rgba(spy and C.accent or C.gold))
            local where = o.map and o.map ~= ev.city and (" (" .. CdG.CAPITAL_BY_MAP[o.map].name .. ")") or ""
            r.name:SetText(o.name .. where)
            if spy then r.state:SetText(e.mine and e.mine[o.k] and "|cff5cdc7aInformación robada|r" or "Infiltrarse (25 s)")
            else r.state:SetText((ev.kind == "spy" or ev.kind == "cross") and "Patrullar" or "Ocupar") end
            r:Show()
        else r:Hide() end
    end
    if #ev.obj == 0 then
        local r = cap.obj[1]
        r.icon:SetTexture(MEDIA .. "skull"); r.icon:SetVertexColor(1, 1, 1)
        r.name:SetText("Cualquier lugar de una capital de bando"); r.state:SetText("+5 por baja"); r:Show()
    end
    cap.score:SetScore(e.A, e.H, "%d  -  %d")
    cap.foot:SetText(ev.city ~= "all" and ("Control: " .. select(2, CdG.CityStatus(ev.city))) or "")
    cap.map.target = ev.city ~= "all" and ev.city or nil
    cap.map:SetEnabledLook(cap.map.target ~= nil)
    -- operación
    local op = self.op
    local o, oc, ostart, ofinish, oactive = CdG.WorldOpAt()
    if not oactive then o, oc, ostart, ofinish = CdG.WorldOpAt((oc + 1) * CdG.OP_CYCLE) end
    op.icon:SetTexture(o.icon); op.kind:SetTexture(nil)
    op.title:SetText(o.title)
    op.sub:SetText(o.global and "En todos los frentes" or (o.zone .. ": " .. CdG.OpTargets(o)))
    if oactive then op.time:SetText(CdG.Countdown(ofinish - t)); op.time:SetTextColor(rgba(C.good)); op.timeLbl:SetText(CdG.Upper("En curso · termina en"))
    else op.time:SetText(CdG.Countdown(ostart - t)); op.time:SetTextColor(rgba(C.text)); op.timeLbl:SetText(CdG.Upper("Empieza en")) end
    op.desc:SetText(o.desc)
    op.rules:SetText(o.global and "Cada captura suma +3 para tu bando." or "Cada minuto en una subzona suma +1; el bando ganador gana +1% de dominación.")
    local oe = CdG.EventEntry("o" .. oc)
    op.score:SetScore(oe.A, oe.H, "%d  -  %d")
    op.map.target = not o.global and o.map or nil
    op.map:SetEnabledLook(op.map.target ~= nil)
    op.foot:SetText("")
    -- control de las capitales
    self.ctl.extra:SetText(CdG.MonthName())
    for _, r in ipairs(self.ctl.rows) do
        local a, h = CdG.CityControl(r.cap.map)
        r.bar:SetSplit(a / 100, C.alliance, C.horde)
        r.bar.text:SetText(format("%.0f%%", r.cap.owner == "H" and h or a))
        local lead, status = CdG.CityStatus(r.cap.map)
        if lead then CdG.SetEmblem(r.crest, lead); r.crest:Show() else r.crest:Hide() end
        r.status:SetText(status)
        r.status:SetTextColor(rgba(status:find("Infiltrada") and C.orange or (lead and CdG.FactionColor(lead) or C.muted)))
        if Ev.cap and Ev.cap.active then
            for _, m in ipairs(CdG.EventCities(Ev.cap.ev)) do if m == r.cap.map then r.status:SetText("|cffffcc55¡Evento en curso!|r") end end
        end
    end
    -- calendario
    local rows = {}
    for _, s in ipairs(CdG.CapitalSchedule(7)) do rows[#rows + 1] = { s.start, s.finish, MEDIA .. CdG.EVENT_KIND[s.ev.kind].icon, s.ev.title .. " |cff999999(" .. cityName(s.ev) .. ")|r", true } end
    for _, s in ipairs(CdG.OpSchedule(6)) do rows[#rows + 1] = { s.start, s.finish, s.op.icon, s.op.title, false } end
    for _, s in ipairs(CdG.RotationSchedule(6, t)) do
        rows[#rows + 1] = { s.start, s.start + CdG.ROT.WINDOW, "Interface\\Icons\\INV_BannerPVP_02", "Frente: " .. s.front.name .. " |cff999999(" .. s.group .. ")|r", false }
    end
    table.sort(rows, function(x, y) return x[1] < y[1] end)
    local n = 0
    for _, rr in ipairs(rows) do
        if rr[2] > t and n < #self.cal.rows then
            n = n + 1
            local r = self.cal.rows[n]
            r.when:SetText(rr[1] <= t and "|cff5cdc7aAHORA|r" or date("%H:%M", rr[1]))
            r.icon:SetTexture(rr[3])
            if rr[5] then r.icon:SetTexCoord(0, 1, 0, 1); r.icon:SetVertexColor(rgba(C.gold)) else r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); r.icon:SetVertexColor(1, 1, 1) end
            r.text:SetText(rr[4])
            r:Show()
        end
    end
    for i = n + 1, #self.cal.rows do self.cal.rows[i]:Hide() end
end

function p.badge()
    local s = CdG.EventState
    if (s.cap and s.cap.active) or (s.op and s.op.active) then return "|cff5cdc7a●|r" end
end
