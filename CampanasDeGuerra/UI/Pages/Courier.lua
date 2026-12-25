-- ============================================================================
-- Campañas de Guerra 8.2 - Página «Correo de Guerra»
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mail = CdG.Courier
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI
local p = UI.Page({ key = "mail", group = "guerra", order = 5, title = "Correo de Guerra", icon = "Interface\\Icons\\INV_Letter_15",
    sub = "Lleva una carta por los sellos del frente, contra el reloj, contra el enemigo y contra el fantasma del mejor.", tick = 1 })

local LW, MW, MH = 268, nil, nil
function p:build(f)
    MW = UI.CW - LW - 10; MH = math.floor(MW * 668 / 1002)
    if MH > UI.CH - 250 then MH = UI.CH - 250; MW = math.floor(MH * 1002 / 668) end
    local list = K.Card(f, "Elige un frente", "Interface\\Icons\\INV_Misc_Map_01"); list:SetPoint("TOPLEFT"); list:SetWidth(LW); list:SetPoint("BOTTOM", f, "BOTTOM")
    self.scroll = K.Scroll(list.body); self.scroll:SetPoint("TOPLEFT"); self.scroll:SetPoint("BOTTOMRIGHT", -12, 0)
    self.fronts = {}
    for _, fr in ipairs(CdG.FRONTS) do self.fronts[#self.fronts + 1] = fr end
    self.rows = K.Rows(self.scroll.child, #self.fronts, 24, 2)
    self.rows.onClick = function(d) self.sel = d.front; UI.Refresh() end

    self.v = self.v or 1
    local tabs = {}; for i, L in ipairs(Mail.LETTERS) do tabs[i] = { i, L.name, nil, L.text } end
    self.tabs = K.Tabs(f, tabs, function() return self.v end, function(v) self.v = v; UI.Refresh() end, 154, 26); self.tabs:SetPoint("TOPLEFT", LW + 10, 0)
    -- mapa con la ruta
    local box = CreateFrame("Frame", nil, f); box:SetPoint("TOPLEFT", LW + 10, -32); box:SetWidth(MW + 2); box:SetHeight(MH + 2); CdG.Inset(box, 1)
    self.zone = CdG.ZoneImage(box, MW, MH); self.zone:SetPoint("TOPLEFT", 1, -1)
    self.cf = CreateFrame("Frame", nil, box); self.cf:SetAllPoints(self.zone); self.cf:SetFrameLevel(box:GetFrameLevel() + 4)
    self.store = {}
    self.name = CdG.Title(self.cf, 20); self.name:SetPoint("TOPLEFT", 10, -8)
    self.urgent = CdG.Text(self.cf, 11, "gold"); self.urgent:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, -3)

    -- la carta
    local card = K.Card(f, "Tu carta", "Interface\\Icons\\INV_Letter_15"); card:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -10); card:SetPoint("BOTTOM", f, "BOTTOM"); card:SetWidth(math.floor((UI.CW - LW - 20) / 2))
    local b = card.body
    self.path = CdG.Text(b, 11); self.path:SetPoint("TOPLEFT"); self.path:SetPoint("RIGHT"); self.path:SetJustifyH("LEFT")
    self.par = CdG.Text(b, 11); self.par:SetPoint("TOPLEFT", self.path, "BOTTOMLEFT", 0, -8); self.par:SetPoint("RIGHT"); self.par:SetJustifyH("LEFT")
    self.today = CdG.Text(b, 10, "muted"); self.today:SetPoint("BOTTOMLEFT", 0, 34); self.today:SetPoint("RIGHT"); self.today:SetJustifyH("LEFT")
    self.go = CdG.WarButton(b, "Llevar esta carta", "Interface\\Icons\\INV_Letter_15", 170, 28); self.go:SetPoint("BOTTOMLEFT")
    self.go:SetScript("OnClick", function() if Mail.run then Mail.Abandon() elseif self.sel then Mail.Take(self.sel, self.v) end UI.Refresh() end)
    local tell = CdG.WarButton(b, "¿Cómo va?", nil, 100, 28); tell:SetPoint("LEFT", self.go, "RIGHT", 6, 0); tell:SetScript("OnClick", function() for i, g in ipairs(CdG.GUIDE) do if g[1] == "El Correo de Guerra" then UI.pages.guide.idx = i end end UI.Open("guide") end)
    CdG.Tip(tell, "El Correo de Guerra", function() return {
        "1. Elige carta: cada una se recoge y se entrega en sitios distintos. Tres cambian cada día.",
        "2. El reloj empieza al salir del círculo. Pasa por los sellos en orden.",
        "3. Si caes, la carta queda 2 minutos en el suelo: la puede seguir un compañero, o robar un enemigo.",
        "4. Con JcJ activo todo el camino: la mitad más de gloria.",
        "Vuelos, teletransportes y salir de la zona anulan la carta." } end)

    local top = K.Card(f, "Los más rápidos", "Interface\\Icons\\INV_Misc_PocketWatch_01"); top:SetPoint("TOPLEFT", card, "TOPRIGHT", 10, 0); top:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT")
    self.top = K.Rows(top.body, 5, 22, 2); self.topCard = top
    self.none = K.Empty(top.body, "Nadie ha entregado esta carta todavía."); self.none:SetWidth(240)
end
function p:open(front) if front then self.sel = front elseif Mail.run then self.sel, self.v = Mail.run.front, Mail.run.v; if self.tabs then self.tabs:Refresh() end elseif not self.sel then self.sel = Mail.Urgent() or CdG.current or CdG.FRONTS[1] end end

local function medal(m, s) local c = Mail.COLOR[m or "bronce"]; return ("|cff%02x%02x%02x%s|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, s or m) end
function p:refresh()
    local my, v = CdG.myFK, self.v or 1
    local stamp = Mail.Stamp(v)
    local urgent, ends = Mail.Urgent()
    local book, mine, items = Mail.Book(), Mail.Mine(), {}
    for _, fr in ipairs(self.fronts) do
        local route = Mail.Route(fr, my, stamp, v)
        if route then
            local best, open = mine.best[Mail.Token(fr, v) .. ":" .. my], CdG.FrontOpen(fr)
            items[#items + 1] = { front = fr, icon = fr == urgent and Mail.LETTER or "Interface\\Icons\\INV_Misc_Map_01", name = fr.short or fr.name, right = best and medal(best.m, CdG.Clock(best.t)) or "", nameColor = fr == urgent and C.gold or open and C.good or nil,
                selected = fr == self.sel, sort = fr == urgent and 0 or open and 1 or 2, tip = { fr.name, fr == urgent and "Correo urgente: paga el doble durante esta hora." or open and "En guerra: entregar la carta acelera las capturas de tu bando 15 minutos." or "En calma: la carta da gloria y cuenta para el récord." } }
        end
    end
    table.sort(items, function(a, b) if a.sort ~= b.sort then return a.sort < b.sort end return a.name < b.name end)
    self.rows:Fill(items); self.scroll:SetChildHeight(#items * 26)
    local fr = self.sel; if not fr then return end
    if self.shown ~= fr then self.shown = fr; self.zone:SetMap(fr.map) end
    local route = Mail.Route(fr, my, stamp, v)
    Mail.DrawPins(self.store, self.cf, fr.map, GameTooltip, fr, route)
    self.name:SetText(fr.name)
    self.urgent:SetText(fr == urgent and "¡Correo urgente! Paga el doble. Quedan " .. CdG.Countdown(ends - time()) or (Mail.boost[fr.key .. ":" .. my] or 0) > time() and "Correo entregado: capturáis un 10% más rápido" or "")
    self.go.label:SetText(Mail.run and "Abandonar la carta" or "Llevar esta carta")
    if not route then self.path:SetText("En este frente no hay correo para tu bando."); self.par:SetText(""); self.top:Fill({}); return end
    local names = {}; for i, n in ipairs(route) do names[i] = (i == 1 and "" or "|cffffcc55" .. (i - 1) .. ".|r ") .. n.name end
    self.path:SetText(table.concat(names, "  "))
    local g, s = Mail.Par(fr, route)
    self.par:SetText(("%s %s     %s %s     %.1f km"):format(medal("oro", "Oro"), CdG.Clock(g), medal("plata", "Plata"), CdG.Clock(s), Mail.Length(fr, route) / 1000))
    local today = mine.day == date("%Y%m%d") and mine.today or 0
    self.today:SetText(("Hoy: %d de %d cartas con premio completo · Este mes: %d entregadas, %d robadas"):format(math.min(today, Mail.DAILY), Mail.DAILY, mine.runs, mine.stolen))
    local t = {}
    for i, e in ipairs(book.top[Mail.Token(fr, v) .. ":" .. my] or {}) do if i <= 5 then t[i] = { icon = Mail.LETTER, name = i .. ". " .. e.who, mid = medal(e.m), right = CdG.Clock(e.t) } end end
    self.top:Fill(t); if #t == 0 then self.none:Show() else self.none:Hide() end
    self.topCard.extra:SetText(("Entregas  |cff4a8cff%d|r - |cffff4033%d|r     Robos  |cff4a8cff%d|r - |cffff4033%d|r"):format(book.done.A, book.done.H, book.stolen.A, book.stolen.H))
end
function p.badge() if Mail.run then return "|cffffcc55!|r" end end
