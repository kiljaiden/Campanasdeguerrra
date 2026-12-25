-- ============================================================================
-- Campañas de Guerra - Mapa del mundo, minimapa y HUD de captura
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local MEDIA = CdG.MEDIA

local MIN_D = { point = 34, capital = 54, keep = 56, outpost = 30, mine = 30, lumber = 30 }
local ICON = { point = "banner", capital = "keep", keep = "keep", outpost = "tower", mine = "mine", lumber = "lumber" }

local function db() return CdG.db end

-- (6.1) dueño "visual": en un frente conquistado (cerrado u ocupado) todo el frente luce los colores del ganador
local function ShownOwner(n)
    if n.front and (n.kind == "point" or n.kind == "capital") and CdG.FrontState then
        local st, _, win = CdG.FrontState(n.front)
        if win and (st == "conquered" or st == "held") then return win end
    end
    return CdG.GetOwner(n.id)
end
CdG.ShownOwner = ShownOwner

local function NodeColor(n)
    if n.kind == "mine" then return C.mine end
    if n.kind == "lumber" then return C.lumber end
    if CdG.CaptureOn(n.id) then return C.orange end
    return CdG.FactionColor(ShownOwner(n))
end

local function StatusText(n)
    if n.kind == "mine" then
        local m = db().mines[n.id]
        local v = m and m.v or 100
        if m then v = math.min(100, v + math.floor((time() - (m.t or time())) / 180)) end
        return format("Reservas: %d / 100", v), C.mine
    end
    if n.kind == "lumber" then return "Aserradero", C.lumber end
    local cf, prog, total = CdG.CaptureOn(n.id)
    if cf then return CdG.Clock(total - prog), C.orange end
    local o = CdG.GetOwner(n.id)
    if n.kind == "capital" then
        return (o and o ~= n.home) and ("Capital · " .. CdG.FactionName(o)) or "Capital", CdG.FactionColor(o)
    end
    if n.kind == "keep" or n.kind == "outpost" then
        local _, _, _, g = CdG.GetOwner(n.id)
        if g then return "<" .. g .. ">", CdG.FactionColor(o) end
    end
    if o then return CdG.FactionName(o), CdG.FactionColor(o) end
    if CdG.CanAttack(n, CdG.myFK) then return "¡Disponible!", C.gold end
    return "Neutral", C.muted
end

-- ---------------------------------------------------------------------------
-- Capa sobre el mapa
-- ---------------------------------------------------------------------------
local layer = CreateFrame("Frame", "CdGMapLayer", WorldMapButton)
layer:SetAllPoints()
layer:SetFrameLevel(WorldMapButton:GetFrameLevel() + 3)

local pins, dots, contPins = {}, {}, {}
-- (5.1) el mismo dibujo sirve para el mapa de Blizzard y para el lienzo de la Mesa de Guerra
local curTT, curSelect = nil, nil
local function GetPin(i)
    local p = pins[i]
    if p then return p end
    p = CreateFrame("Button", nil, layer)
    p:SetFrameLevel(layer:GetFrameLevel() + 1)
    p.circle = p:CreateTexture(nil, "BACKGROUND"); p.circle:SetTexture(MEDIA .. "circle"); p.circle:SetAllPoints()
    p.glow = p:CreateTexture(nil, "BORDER"); p.glow:SetTexture(MEDIA .. "glow"); p.glow:SetBlendMode("ADD")
    p.glow:SetPoint("CENTER"); p.glow:Hide()
    p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetPoint("CENTER", 0, -2)
    -- (6.0) escudo de facción para fortalezas, capitales y avanzadas
    p.shield = p:CreateTexture(nil, "BORDER"); p.shield:SetTexture(MEDIA .. "shield"); p.shield:SetPoint("CENTER", 0, 0); p.shield:Hide()
    p.edge = p:CreateTexture(nil, "OVERLAY"); p.edge:SetTexture(MEDIA .. "shield_edge"); p.edge:SetAllPoints(p.shield); p.edge:Hide()
    p.ribbon = p:CreateTexture(nil, "OVERLAY"); p.ribbon:SetTexture(MEDIA .. "ribbon"); p.ribbon:SetHeight(22)
    p.name = p:CreateFontString(nil, "OVERLAY")
    p.name:SetFont(CdG.FONT_BOLD, 12); p.name:SetShadowOffset(1, -1); p.name:SetTextColor(1, 0.92, 0.75)
    p.state = CdG.Text(p, 10)
    p.tt = curTT or WorldMapTooltip
    p:SetScript("OnEnter", function(self)
        local WorldMapTooltip = self.tt
        local n = self.node
        WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
        WorldMapTooltip:AddLine(n.name, 1, 0.82, 0.3)
        WorldMapTooltip:AddLine(CdG.KIND[n.kind].label .. (n.front and (" · " .. n.front.name) or (n.zone and (" · " .. n.zone) or "")), 0.8, 0.8, 0.8)
        local o, t, who, g = CdG.GetOwner(n.id)
        if CdG.WAR[n.kind] then
            if o then
                local c = CdG.FactionColor(o)
                WorldMapTooltip:AddLine("Controlado por la " .. CdG.FactionName(o) .. (g and (" · <" .. g .. ">") or ""), c[1], c[2], c[3])
                if who then WorldMapTooltip:AddLine(who .. " · " .. CdG.Ago(t), 0.6, 0.6, 0.6) end
            else
                WorldMapTooltip:AddLine("Neutral", 0.7, 0.7, 0.7)
            end
            local cf, prog, total = CdG.CaptureOn(n.id)
            if cf then WorldMapTooltip:AddLine(format("¡La %s lo está capturando! %s / %s", CdG.FactionName(cf), CdG.Clock(prog), CdG.Clock(total)), 1, 0.55, 0.1) end
            local rf = CdG.Reinforcements(n.id)
            if rf > 0 then WorldMapTooltip:AddLine(format("Reforzado (+%d min)", rf), 0.4, 0.8, 1) end
            if CdG.TrapOn and CdG.TrapOn(n.id, CdG.myFK) then WorldMapTooltip:AddLine("Trampa de tu facción: el enemigo tarda 30 s más", 1, 0.55, 0.1) end
            local closed = CdG.FrontClosedReason and CdG.FrontClosedReason(n)
            if CdG.CanAttack(n, CdG.myFK) then
                WorldMapTooltip:AddLine("Puedes atacarlo: " .. CdG.Clock(CdG.CaptureTime(n, CdG.myFK, true)) .. " dentro del círculo", 0.3, 1, 0.3, true)
            elseif closed then
                WorldMapTooltip:AddLine(closed, 0.98, 0.78, 0.3, true)
            elseif o ~= CdG.myFK then
                WorldMapTooltip:AddLine("Bloqueado: toma antes un punto conectado", 0.6, 0.6, 0.6, true)
            end
        elseif n.kind == "mine" then
            WorldMapTooltip:AddLine("Quédate dentro para ganar monedas de guerra (1 cada 20 s). Minar mineral aquí da +2.", 1, 1, 1, true)
        else
            WorldMapTooltip:AddLine("Quédate dentro para reunir madera y donarla a la dominación de tu facción.", 1, 1, 1, true)
        end
        WorldMapTooltip:Show()
    end)
    p:SetScript("OnLeave", function(self) self.tt:Hide() end)
    pins[i] = p
    return p
end

local function GetDot(i)
    local d = dots[i]
    if not d then
        d = layer:CreateTexture(nil, "ARTWORK"); d:SetTexture(MEDIA .. "dot"); d:SetWidth(4); d:SetHeight(4)
        dots[i] = d
    end
    return d
end

local function GetContPin(i)
    local p = contPins[i]
    if p then return p end
    p = CreateFrame("Button", nil, layer)
    p:SetFrameLevel(layer:GetFrameLevel() + 2)
    p.glow = p:CreateTexture(nil, "BACKGROUND"); p.glow:SetTexture(MEDIA .. "glow"); p.glow:SetBlendMode("ADD")
    p.glow:SetPoint("CENTER"); p.glow:SetVertexColor(rgba(C.gold))
    p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetAllPoints()
    p.shield = p:CreateTexture(nil, "BORDER"); p.shield:SetTexture(MEDIA .. "shield"); p.shield:SetPoint("CENTER"); p.shield:Hide()
    p.edge = p:CreateTexture(nil, "OVERLAY"); p.edge:SetTexture(MEDIA .. "shield_edge"); p.edge:SetAllPoints(p.shield); p.edge:Hide()
    -- (6.0) escudo + emblema de la facción (fk = "A"/"H"/nil)
    function p:SetCrest(fk, size, dim)
        self.glow:Hide()
        if self.duo then for _, d in ipairs(self.duo) do d.sw:Hide(); d.em:Hide() end end
        self.icon:Show()
        self.shield:SetWidth(size); self.shield:SetHeight(size * 1.08)
        local c = fk and CdG.FactionColor(fk) or C.neutral
        self.shield:SetVertexColor(c[1] * 0.75, c[2] * 0.75, c[3] * 0.75, dim and 0.7 or 1)
        self.edge:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], dim and 0.6 or 1)
        self.shield:Show(); self.edge:Show()
        self.icon:ClearAllPoints(); self.icon:SetPoint("CENTER", self.shield, "CENTER", 1, 2)
        self.icon:SetWidth(size * 0.68); self.icon:SetHeight(size * 0.68)
        if fk then
            self.icon:SetTexture(CdG.EMBLEM[fk]); self.icon:SetTexCoord(0.02, 0.62, 0.02, 0.62); self.icon:SetVertexColor(1, 1, 1, dim and 0.7 or 1)
        else
            self.icon:SetTexture(MEDIA .. "swords"); self.icon:SetTexCoord(0, 1, 0, 1); self.icon:SetVertexColor(0.85, 0.85, 0.85, dim and 0.6 or 1)
        end
    end
    -- (7.1b) halo del color del bando detrás de la fortaleza o del conflicto, para que se lea sobre el mapa
    p.glow = p:CreateTexture(nil, "BACKGROUND"); p.glow:SetTexture("Interface\\GLUES\\Models\\UI_Draenei\\GenericGlow64")
    p.glow:SetBlendMode("ADD"); p.glow:SetPoint("CENTER"); p.glow:Hide()
    function p:Glow(fk, w, h)
        local c = (fk == "A" or fk == "H") and CdG.FactionColor(fk) or { 1, 0.82, 0.32 }
        self.glow:SetVertexColor(c[1], c[2], c[3], 0.85); self.glow:SetWidth(w); self.glow:SetHeight(h or w); self.glow:Show()
    end
    -- (7.1) conflicto: los dos emblemas, cada uno sobre unas espadas cruzadas
    p.duo = {}
    for k, fk in ipairs({ "A", "H" }) do
        local sw = p:CreateTexture(nil, "BORDER"); sw:SetTexture(CdG.POI); CdG.PoiCoords(sw, 101)
        local em = p:CreateTexture(nil, "OVERLAY"); em:SetTexture(CdG.EMBLEM[fk]); em:SetTexCoord(0.02, 0.62, 0.02, 0.62)
        em:SetPoint("CENTER", sw, "CENTER", 0, -1)
        sw:Hide(); em:Hide()
        p.duo[k] = { sw = sw, em = em }
    end
    function p:SetConflict(size)
        self.shield:Hide(); self.edge:Hide(); self.icon:Hide(); self:Glow(nil, size * 2.6, size * 1.7)
        for k, d in ipairs(self.duo) do
            d.sw:ClearAllPoints(); d.sw:SetPoint("CENTER", self, "CENTER", (k == 1 and -1 or 1) * size * 0.55, 0)
            d.sw:SetWidth(size); d.sw:SetHeight(size); d.em:SetWidth(size * 0.72); d.em:SetHeight(size * 0.72)
            d.sw:Show(); d.em:Show()
        end
    end
    -- (7.1) conquistado: la fortaleza de la facción que lo tiene
    function p:SetCastle(fk, size)
        self.shield:Hide(); self.edge:Hide()
        for _, d in ipairs(self.duo) do d.sw:Hide(); d.em:Hide() end
        self.icon:Show(); self.icon:ClearAllPoints(); self.icon:SetPoint("CENTER")
        self.icon:SetWidth(size); self.icon:SetHeight(size); self:Glow(fk, size * 1.9)
        self.icon:SetTexture(CdG.POI); CdG.PoiCoords(self.icon, fk == "A" and 80 or (fk == "H" and 77 or 74)); self.icon:SetVertexColor(1, 1, 1, 1)
    end
    function p:ClearCrest()
        self.shield:Hide(); self.edge:Hide(); self.glow:Hide()
        for _, d in ipairs(self.duo) do d.sw:Hide(); d.em:Hide() end
        self.icon:Show()
        self.icon:ClearAllPoints(); self.icon:SetAllPoints()
    end
    p.tt, p.select = curTT or WorldMapTooltip, curSelect
    p:SetScript("OnEnter", function(self)
        local WorldMapTooltip = self.tt
        WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
        for _, l in ipairs(self.lines) do WorldMapTooltip:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1, true) end
        WorldMapTooltip:Show()
    end)
    p:SetScript("OnLeave", function(self) self.tt:Hide() end)
    p:SetScript("OnClick", function(self)
        if not self.map then return end
        if self.select then self.select(self.map) else CdG.ShowMapFor(self.map) end
    end)
    contPins[i] = p
    return p
end

-- cartel "Siguiente objetivo" arriba del mapa
local function MakeBanner(layer)
local banner = CreateFrame("Frame", nil, layer)
banner:SetWidth(260); banner:SetHeight(50)
banner:SetPoint("BOTTOM", layer, "BOTTOM", 0, 8)   -- (6.0) abajo: arriba tapaba los nombres de las zonas vecinas
banner:SetFrameLevel(layer:GetFrameLevel() + 6)
banner.boxSize = 16
CdG.Inset(banner, 0.86)
for _, side in ipairs({ "LEFT", "RIGHT" }) do
    local g = banner:CreateTexture(nil, "OVERLAY"); g:SetWidth(32); g:SetHeight(32); g:SetPoint("CENTER", banner, side, 0, 0)
    if side == "RIGHT" then g:SetTexCoord(1, 0, 0, 1) end
    CdG.Skin(g, function(t) t:SetTexture(CdG.Art("gema")) end)
end
banner.t1 = CdG.Title(banner, 18); banner.t1:SetPoint("TOP", 0, -8)
banner.t2 = CdG.Text(banner, 11); banner.t2:SetPoint("TOP", banner.t1, "BOTTOM", 0, -2)
return banner
end
local banner = MakeBanner(layer)

local lastLayout, pulse = nil, 0
local function HideAll()
    for _, p in ipairs(pins) do p:Hide() end
    for _, d in ipairs(dots) do d:Hide() end
    for _, p in ipairs(contPins) do p:Hide() end
    banner:Hide()
end

local function DrawZone(map, allNodes)
    local w, h = layer:GetWidth(), layer:GetHeight()
    -- (7.1) los puntos de un frente que no está en guerra no se dibujan
    local nodes = {}
    for _, n in ipairs(allNodes) do if CdG.NodeVisible(n) then nodes[#nodes + 1] = n end end
    local zw = CdG.ZoneYards(map)
    local compact = db().mapmode == "compact"
    local alpha = db().mapalpha or 0.8
    local front = CdG.FRONT_BY_MAP[map]
    local obj = front and CdG.NextObjective(front)
    -- (6.1) estado de la rotación: en calma u ocupado, el frente se ve apagado
    local fstate = front and CdG.FrontState and CdG.FrontState(front)
    local dim = (fstate == "calm" or fstate == "held") and 0.6 or 1
    -- caminos punteados
    local di = 0
    if front and db().links and CdG.FrontOpen(front) then
        for _, a in ipairs(front.points) do
            for _, b in ipairs(a.links) do
                if a.id < b.id then
                    local ax, ay, bx, by = a.x * w, -a.y * h, b.x * w, -b.y * h
                    local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
                    local oa, ob = CdG.GetOwner(a.id), CdG.GetOwner(b.id)
                    local col = (oa and oa == ob) and CdG.FactionColor(oa) or C.text
                    local steps = math.floor(len / 9)
                    for s = 2, steps - 2 do
                        di = di + 1
                        local d = GetDot(di)
                        local t = s / steps
                        d:ClearAllPoints(); d:SetPoint("CENTER", layer, "TOPLEFT", ax + (bx - ax) * t, ay + (by - ay) * t)
                        d:SetVertexColor(col[1], col[2], col[3], (oa and oa == ob) and 0.85 * alpha or 0.45 * alpha)
                        d:Show()
                    end
                end
            end
        end
    end
    for i = di + 1, #dots do dots[i]:Hide() end
    -- círculos
    for i, n in ipairs(nodes) do
        local p = GetPin(i)
        p.node = n
        local real = zw and (2 * n.r / zw * w) or 0
        local d = math.max(real, MIN_D[n.kind] * (compact and 0.7 or 1))
        p:SetWidth(d); p:SetHeight(d)
        p:ClearAllPoints(); p:SetPoint("CENTER", layer, "TOPLEFT", n.x * w, -n.y * h)
        local col = NodeColor(n)
        local ndim = (n.front and (n.kind == "point" or n.kind == "capital")) and dim or 1
        p.circle:SetVertexColor(col[1], col[2], col[3], 0.55 * alpha * ndim)
        p:SetAlpha(ndim < 1 and 0.8 or 1)
        local isz = (n.kind == "capital" or n.kind == "keep") and 22 or 17
        if compact then isz = isz * 0.8 end
        local owner = ShownOwner(n)
        -- (7.1) icono de WoW sobre un aro de la facción
        p.shield:Hide()
        isz = isz * 1.35
        p.edge:SetTexture(CdG.SKIN .. "aro_mini"); p.edge:ClearAllPoints(); p.edge:SetPoint("CENTER", p.icon, "CENTER")
        p.edge:SetWidth(isz * 1.45); p.edge:SetHeight(isz * 1.45)
        local ec = owner and CdG.FactionColor(owner) or C.gold
        p.edge:SetVertexColor(ec[1], ec[2], ec[3], 0.95); p.edge:Show()
        if CdG.IsStronghold(n) then p.circle:SetVertexColor(col[1], col[2], col[3], 0.25 * alpha) end
        p.icon:ClearAllPoints(); p.icon:SetPoint("CENTER", 0, 0)
        CdG.SetNodeIcon(p.icon, n, owner)
        p.icon:SetWidth(isz); p.icon:SetHeight(isz)
        if n == obj then
            p.glow:SetWidth(d * 1.9); p.glow:SetHeight(d * 1.9); p.glow:SetVertexColor(rgba(C.gold)); p.glow:Show()
        elseif CdG.CaptureOn(n.id) then
            p.glow:SetWidth(d * 1.7); p.glow:SetHeight(d * 1.7); p.glow:SetVertexColor(rgba(C.orange)); p.glow:Show()
        else p.glow:Hide() end
        if db().labels and not compact then
            p.name:SetText(n.name)
            p.name:ClearAllPoints(); p.name:SetPoint("BOTTOM", p, "TOP", 0, -d * 0.32)
            p.ribbon:ClearAllPoints(); p.ribbon:SetPoint("CENTER", p.name, "CENTER", 0, 0)
            p.ribbon:SetWidth(p.name:GetStringWidth() + 34)
            local st, sc = StatusText(n)
            p.state:SetText(st); p.state:SetTextColor(rgba(sc))
            p.state:ClearAllPoints(); p.state:SetPoint("TOP", p.ribbon, "BOTTOM", 0, 2)
            p.name:Show(); p.ribbon:Show(); p.state:Show()
        else
            p.name:Hide(); p.ribbon:Hide(); p.state:Hide()
        end
        p:Show()
    end
    for i = #nodes + 1, #pins do pins[i]:Hide() end
    -- generales y recompensas en este frente
    local ci = 0
    if front then
        for _, g in pairs(CdG.generals) do
            if g.fk == front.key and g.x and g.x > 0 then
                ci = ci + 1
                local p = GetContPin(ci); p:ClearCrest()
                p:SetWidth(24); p:SetHeight(24); p.icon:SetTexture(MEDIA .. "swords"); p.icon:SetTexCoord(0, 1, 0, 1)
                p.icon:SetVertexColor(rgba(CdG.FactionColor(g.f))); p.glow:SetWidth(40); p.glow:SetHeight(40); p.glow:SetVertexColor(rgba(C.gold)); p.glow:Show()
                p.map = nil
                p.lines = { { "General " .. g.name, 1, 0.82, 0.3 }, { "Punto de reunión de la " .. CdG.FactionName(g.f) } }
                p:ClearAllPoints(); p:SetPoint("CENTER", layer, "TOPLEFT", g.x * w, -g.y * h); p:Show()
            end
        end
        for name, b in pairs(CdG.bounties) do
            if b.fk == front.key and b.x and b.x > 0 then
                ci = ci + 1
                local p = GetContPin(ci); p:ClearCrest()
                p:SetWidth(20); p:SetHeight(20)
                p.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons"); p.icon:SetTexCoord(0.75, 1, 0.25, 0.5)
                p.icon:SetVertexColor(1, 1, 1); p.glow:Hide(); p.map = nil
                p.lines = { { name, 1, 0.3, 0.3 }, { CdG.BountyText(b) .. " · " .. CdG.FactionName(b.f) } }
                p:ClearAllPoints(); p:SetPoint("CENTER", layer, "TOPLEFT", b.x * w, -b.y * h); p:Show()
            end
        end
    end
    for i = ci + 1, #contPins do contPins[i]:Hide() end
    -- cartel
    if front then
        banner:Show()
        -- (6.1) el cartel dice en qué punto de la rotación está el frente
        local stText, st, win = CdG.FrontStateText(front)
        local info = CdG.STATE_INFO[st] or CdG.STATE_INFO.war
        local hex = format("|cff%02x%02x%02x", info.color[1] * 255, info.color[2] * 255, info.color[3] * 255)
        if obj and (st == "war" or st == "counter") then
            banner.t1:SetText("Siguiente objetivo: " .. obj.name)
        elseif win then
            banner.t1:SetText(format("%s · |cff%s%s|r", front.short or front.name, win == "A" and "4a8cff" or "ff4033", "Frente de la " .. CdG.FactionName(win)))
        else
            banner.t1:SetText(front.name)
        end
        banner.t2:SetText(hex .. stText .. "|r")
        if CdG.IsFeatured(front) then local _, b = CdG.FrontBonus(front); banner.t2:SetText(banner.t2:GetText() .. "  ·  |cffffcc55" .. b.label .. "|r") end
        banner:SetWidth(math.max(260, banner.t2:GetStringWidth() + 60, banner.t1:GetStringWidth() + 60))
    else
        banner:Hide()
    end
end

local function DrawContinent(cont)
    local w, h = layer:GetWidth(), layer:GetHeight()
    local cmap = CdG.CONTINENT_MAPS[cont].map
    local feat = CdG.Featured()
    local i = 0
    local function Add(map, x, y)
        local cx, cy, which = CdG.ToContinent(map, x, y)
        if not cx or which ~= cmap or cx < 0 or cx > 1 or cy < 0 or cy > 1 then return end
        i = i + 1
        local p = GetContPin(i)
        p:ClearAllPoints(); p:SetPoint("CENTER", layer, "TOPLEFT", cx * w, -cy * h)
        p:ClearCrest()
        p.icon:SetTexCoord(0, 1, 0, 1)
        p.map = map
        return p
    end
    for _, f in ipairs(CdG.FRONTS) do
        -- (7.1) solo los frentes activos (en conflicto) y los conquistados (con la fortaleza del ganador)
        if not f.nocontinent and (CdG.FrontOpen(f) or CdG.FrontWinner(f)) then
            local p = Add(f.map, f.cx, f.cy)
            if p then
                local a, hh, n = CdG.FrontScore(f)
                local win = CdG.FrontWinner(f)
                local lead = win or (a > hh and "A") or (hh > a and "H") or nil
                -- (6.1) en guerra: grande y con brillo; conquistado: escudo del ganador; en calma: apagado
                local stText, st = CdG.FrontStateText(f)
                local isFeat = st == "war" or st == "counter"
                local sz = isFeat and 28 or 30
                p:SetWidth(isFeat and sz * 2.1 or sz); p:SetHeight(sz)
                if isFeat then p:SetConflict(sz) else p:SetCastle(win or lead, sz) end
                if isFeat then
                    p.glow:SetWidth(64); p.glow:SetHeight(64)
                    p.glow:SetVertexColor(rgba(st == "counter" and C.orange or C.gold)); p.glow:Show()
                else p.glow:Hide() end
                local info = CdG.STATE_INFO[st]
                p.lines = { { f.name, 1, 0.82, 0.3 }, { stText, info.color[1], info.color[2], info.color[3] }, { f.desc, 0.8, 0.8, 0.8 },
                    { format("Puntos: |cff4a8cff%d Alianza|r · |cffff4033%d Horda|r · %d en total", a, hh, n) } }
                if win then table.insert(p.lines, { "Frente ganado por la " .. CdG.FactionName(win), rgba(CdG.FactionColor(win)) }) end
                if isFeat then
                    local _, bonus = CdG.FrontBonus(f)
                    if bonus then table.insert(p.lines, { bonus.label .. " — " .. bonus.tip, 1, 0.82, 0.3 }) end
                end
                local obj = CdG.NextObjective(f)
                if obj then table.insert(p.lines, { "Siguiente objetivo: " .. obj.name, 0.3, 1, 0.3 }) end
                table.insert(p.lines, { "Clic: abrir el mapa de la zona", 0.6, 0.6, 0.6 })
                p:Show()
            end
        end
    end
    for _, k in ipairs(CdG.KEEP_LIST) do
        local p = Add(k.map, k.x, k.y)
        if p then
            local o, t, who, g = CdG.GetOwner(k.id)
            p:SetWidth(30); p:SetHeight(32)
            p:SetCastle(o, 28)   -- (7.1) fortaleza de hermandad: el castillo de su facción
            p.glow:Hide()
            p.lines = { { k.name, 1, 0.82, 0.3 }, { "Fortaleza de hermandad · " .. (k.zone or ""), 0.8, 0.8, 0.8 },
                { g and ("<" .. g .. ">  (" .. CdG.FactionName(o) .. ")") or "Sin dueño: ¡tómala para tu hermandad!", rgba(CdG.FactionColor(o)) } }
            p:Show()
        end
    end
    for _, k in ipairs(CdG.OUTPOST_LIST) do
        if not (k.front and (k.front.nocontinent or not CdG.FrontOpen(k.front))) then
            local p = Add(k.map, k.x, k.y)
            if p then
                local o, _, _, g = CdG.GetOwner(k.id)
                p:SetWidth(18); p:SetHeight(19)
                p:SetCrest(o, 18, not o)
                if not o then CdG.SetNodeIcon(p.icon, k, nil) end
                p.glow:Hide()
                p.lines = { { k.name, 1, 0.82, 0.3 }, { "Avanzada de hermandad · " .. (k.zone or ""), 0.8, 0.8, 0.8 },
                    { g and ("<" .. g .. ">") or "Libre", rgba(CdG.FactionColor(o)) } }
                p:Show()
            end
        end
    end
    for _, g in pairs(CdG.generals) do
        local f = CdG.FRONT_BY_KEY[g.fk]
        if f and g.x and g.x > 0 then
            local p = Add(f.map, g.x, g.y)
            if p then
                p:SetWidth(22); p:SetHeight(22); p.icon:SetTexture(MEDIA .. "swords"); p.icon:SetVertexColor(rgba(CdG.FactionColor(g.f)))
                p.glow:Hide(); p.lines = { { "General " .. g.name, 1, 0.82, 0.3 }, { f.name } }
                p:Show()
            end
        end
    end
    for name, b in pairs(CdG.bounties) do
        local f = CdG.FRONT_BY_KEY[b.fk or ""]
        if f and b.x and b.x > 0 then
            local p = Add(f.map, b.x, b.y)
            if p then
                p:SetWidth(18); p:SetHeight(18)
                p.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons"); p.icon:SetTexCoord(0.75, 1, 0.25, 0.5); p.icon:SetVertexColor(1, 1, 1)
                p.glow:Hide(); p.lines = { { name, 1, 0.3, 0.3 }, { CdG.BountyText(b) .. " · " .. f.name } }
                p:Show()
            end
        end
    end
    for j = i + 1, #contPins do contPins[j]:Hide() end
end

local function UpdateMap()
    if not CdG.db or not WorldMapFrame:IsShown() then return end
    if not db().markers or db().mapmode == "hidden" then HideAll() return end
    local map = GetMapInfo()
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    if not map or level > 0 then HideAll() return end
    local nodes = CdG.BY_MAP[map]
    if nodes then
        for _, p in ipairs(contPins) do p:Hide() end
        DrawZone(map, nodes)
    elseif CdG.CONT_BY_MAP[map] and db().continent then
        for _, p in ipairs(pins) do p:Hide() end
        for _, d in ipairs(dots) do d:Hide() end
        banner:Hide()
        DrawContinent(CdG.CONT_BY_MAP[map])
    else
        HideAll()
    end
end
CdG.UpdateMapPins = UpdateMap

-- (5.1) Lienzo propio (Mesa de Guerra): c = CdG.NewMapCanvas(marco); CdG.DrawMapOn(c, "Mapa", alElegir)
function CdG.NewMapCanvas(frame)
    local c = { layer = frame, pins = {}, dots = {}, contPins = {}, banner = MakeBanner(frame) }
    -- el mismo latido que en el mapa de Blizzard
    local beat = CreateFrame("Frame", nil, frame)
    beat:SetScript("OnUpdate", function(self, e)
        self.t = (self.t or 0) + e
        local a = 0.55 + 0.45 * math.sin(self.t * 3)
        for _, p in ipairs(c.pins) do if p.glow:IsShown() then p.glow:SetAlpha(a) end end
        for _, p in ipairs(c.contPins) do if p.glow:IsShown() then p.glow:SetAlpha(a) end end
    end)
    return c
end

function CdG.DrawMapOn(c, map, onSelect)
    local sl, sp, sd, sc, sb, st, ss = layer, pins, dots, contPins, banner, curTT, curSelect
    layer, pins, dots, contPins, banner, curTT, curSelect = c.layer, c.pins, c.dots, c.contPins, c.banner, GameTooltip, onSelect
    local ok, err = pcall(function()
        local nodes = CdG.db and map and CdG.BY_MAP[map]
        if nodes then DrawZone(map, nodes)
        elseif CdG.db and map and CdG.CONT_BY_MAP[map] then
            for _, p in ipairs(pins) do p:Hide() end
            for _, d in ipairs(dots) do d:Hide() end
            banner:Hide()
            DrawContinent(CdG.CONT_BY_MAP[map])
        else HideAll() end
    end)
    layer, pins, dots, contPins, banner, curTT, curSelect = sl, sp, sd, sc, sb, st, ss
    if not ok then geterrorhandler()(err) end
end

local mapWatch = CreateFrame("Frame")
mapWatch:RegisterEvent("WORLD_MAP_UPDATE")
mapWatch:SetScript("OnEvent", UpdateMap)
WorldMapFrame:HookScript("OnShow", UpdateMap)
CdG.OnChange(UpdateMap)
-- latido del objetivo
layer:SetScript("OnUpdate", function(_, e)
    pulse = pulse + e
    local a = 0.55 + 0.45 * math.sin(pulse * 3)
    for _, p in ipairs(pins) do if p:IsShown() and p.glow:IsShown() then p.glow:SetAlpha(a) end end
end)

-- abrir el mapa de una zona por su nombre interno
function CdG.ShowMapFor(map)
    if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
    for c = 1, 4 do
        local zones = { GetMapZones(c) }
        for z = 1, #zones do
            SetMapZoom(c, z)
            if GetMapInfo() == map then UpdateMap() return end
        end
    end
    SetMapToCurrentZone()
end

-- ---------------------------------------------------------------------------
-- Minimapa
-- ---------------------------------------------------------------------------
local MM_OUT = { [0] = 466.6667, 400, 333.3333, 266.6667, 200, 133.3333 }
local MM_IN = { [0] = 300, 240, 180, 120, 80, 50 }
local mmPins = {}
local function MMPin(i)
    local p = mmPins[i]
    if p then return p end
    p = CreateFrame("Frame", nil, Minimap)
    p:SetFrameLevel(Minimap:GetFrameLevel() + 4)
    p:SetWidth(12); p:SetHeight(12)
    -- (7.0) el círculo es la zona real de captura: si tu flecha está dentro, estás capturando
    p.zone = p:CreateTexture(nil, "BACKGROUND"); p.zone:SetTexture(MEDIA .. "circle"); p.zone:SetPoint("CENTER")
    p.edge = p:CreateTexture(nil, "BORDER"); p.edge:SetTexture(CdG.SKIN .. "aro_mini"); p.edge:SetPoint("CENTER")
    p.ring = p:CreateTexture(nil, "ARTWORK"); p.ring:SetTexture(MEDIA .. "glow"); p.ring:SetBlendMode("ADD"); p.ring:SetPoint("CENTER")
    p.dot = p:CreateTexture(nil, "OVERLAY"); p.dot:SetPoint("CENTER")
    mmPins[i] = p
    return p
end

local mmAcc = 0
local mmFrame = CreateFrame("Frame")
mmFrame:SetScript("OnUpdate", function(_, e)
    mmAcc = mmAcc + e
    if mmAcc < 0.04 then return end
    mmAcc = 0
    local used = 0
    local map, px, py = CdG.PlayerPos()
    -- posición al instante (la del motor se refresca cada segundo y el círculo iría a saltos)
    if map and px and not WorldMapFrame:IsShown() and GetMapInfo() == map then
        local x, y = GetPlayerMapPosition("player")
        if x and (x > 0 or y > 0) then px, py = x, y end
    end
    if CdG.db and db().minimap and map and px and CdG.BY_MAP[map] then
        local zw, zh = CdG.ZoneYards(map)
        local zoom = Minimap:GetZoom()
        local indoor = tonumber(GetCVar("minimapInsideZoom")) == zoom and tonumber(GetCVar("minimapZoom")) ~= zoom
        local radius = (indoor and MM_IN[zoom] or MM_OUT[zoom] or 466) / 2
        local half = Minimap:GetWidth() / 2
        local rot = GetCVar("rotateMinimap") == "1"
        local facing = rot and GetPlayerFacing() or 0
        local cs, sn = math.cos(facing), math.sin(facing)
        local obj = CdG.current and CdG.NextObjective(CdG.current)
        for _, n in ipairs(CdG.BY_MAP[map]) do
          if CdG.NodeVisible(n) then
            local dx, dy = (n.x - px) * zw, (n.y - py) * zh
            if rot then dx, dy = dx * cs - dy * sn, dx * sn + dy * cs end
            local dist = math.sqrt(dx * dx + dy * dy)
            local edge = dist > radius * 0.92
            if not edge or n == obj then
                used = used + 1
                local p = MMPin(used)
                local k = edge and (radius * 0.92 / dist) or 1
                p:ClearAllPoints()
                p:SetPoint("CENTER", Minimap, "CENTER", dx * k / radius * half, -dy * k / radius * half)
                local col = NodeColor(n)
                local big = n.kind == "capital" or n.kind == "keep"
                local sz = (big and 20 or 16) * (db().minisize or 1)
                local cap = CdG.CaptureOn(n.id)
                if p.node ~= n or p.sz ~= sz or p.own ~= CdG.GetOwner(n.id) or p.cap ~= cap then
                    p.node, p.sz, p.own, p.cap = n, sz, CdG.GetOwner(n.id), cap
                    CdG.SetNodeIcon(p.dot, n, p.own, cap or false)
                    p.dot:SetWidth(sz); p.dot:SetHeight(sz)
                    p.ring:SetWidth(sz * 2.4); p.ring:SetHeight(sz * 2.4)
                end
                p.dot:SetAlpha(edge and 0.8 or 1)
                -- cuanto del círculo cabe dentro del minimapa (no hay recorte en la 3.3.5)
                local d = 2 * n.r / radius * half
                local fits = not edge and (dist + n.r * 0.86) < radius
                local inside = dist <= n.r
                if (fits or inside) and db().minizone ~= false then
                    -- con mucho zoom el círculo no cabe: si estás dentro, rodea el minimapa entero
                    local whole = not fits
                    if whole ~= p.whole then
                        p.whole = whole
                        p.zone:ClearAllPoints(); p.edge:ClearAllPoints()
                        p.zone:SetPoint("CENTER", whole and Minimap or p); p.edge:SetPoint("CENTER", whole and Minimap or p)
                    end
                    if whole then d = half * 1.86 end
                    d = math.max(d, sz * 1.7)
                    p.zone:SetWidth(d); p.zone:SetHeight(d); p.zone:SetVertexColor(col[1], col[2], col[3], whole and 0.15 or (inside and 0.45 or 0.28))
                    p.edge:SetWidth(d * 1.06); p.edge:SetHeight(d * 1.06)
                    if inside then p.edge:SetVertexColor(1, 1, 1, 1) else p.edge:SetVertexColor(col[1], col[2], col[3], 0.95) end
                    p.zone:Show(); p.edge:Show()
                else p.zone:Hide(); p.edge:Hide() end
                if n == obj then
                    p.ring:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 0.6 + 0.35 * math.sin(GetTime() * 4)); p.ring:Show()
                else p.ring:Hide() end
                p:Show()
            end
          end
        end
    end
    for i = used + 1, #mmPins do if mmPins[i]:IsShown() then mmPins[i]:Hide() end end
end)

-- ---------------------------------------------------------------------------
-- HUD de captura (aparece al entrar en un círculo)
-- ---------------------------------------------------------------------------
local hud = CreateFrame("Frame", "CdGCaptureHUD", UIParent)
hud:SetWidth(310); hud:SetHeight(84)
hud:SetPoint("TOP", UIParent, "TOP", 0, -120)
hud:SetMovable(true); hud:EnableMouse(true); hud:SetClampedToScreen(true)
hud:RegisterForDrag("LeftButton")
hud:SetScript("OnDragStart", hud.StartMoving)
hud:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db().hudpos = { p, rp, x, y }
end)
CdG.Ornate(hud, 0.92)
hud:Hide()
hud.icon = hud:CreateTexture(nil, "ARTWORK"); hud.icon:SetWidth(34); hud.icon:SetHeight(34); hud.icon:SetPoint("TOPLEFT", 16, -14)
hud.name = CdG.Title(hud, 15); hud.name:SetPoint("TOPLEFT", hud.icon, "TOPRIGHT", 8, 0)
hud.time = CdG.Text(hud, 11); hud.time:SetPoint("TOPRIGHT", -18, -17)
hud.status = CdG.Text(hud, 10); hud.status:SetPoint("TOPLEFT", hud.name, "BOTTOMLEFT", 0, -2); hud.status:SetWidth(220); hud.status:SetJustifyH("LEFT")
hud.bar = CdG.Progress(hud, 12); hud.bar:SetPoint("BOTTOMLEFT", 16, 14); hud.bar:SetPoint("BOTTOMRIGHT", -16, 14)
CdG.HUD = hud

CdG.OnChange(function()
    if not CdG.db then return end
    local S = CdG.Engine.state
    if not db().hud or not S.node then hud:Hide() return end
    if not hud.placed then
        hud.placed = true
        local p = db().hudpos
        if p then hud:ClearAllPoints(); hud:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
    end
    local n = S.node
    CdG.SetNodeIcon(hud.icon, n, CdG.GetOwner(n.id))   -- (6.0) emblema de facción en fortalezas
    local col = NodeColor(n)
    hud.name:SetText(n.name)
    hud.status:SetText(S.status)
    if S.mode == "capture" or S.mode == "req" then
        hud.time:SetText(format("%s / %s", CdG.Clock(S.prog), CdG.Clock(S.total)))
        hud.bar:SetValue(S.pct, S.mode == "req" and C.muted or CdG.FactionColor(CdG.myFK)); hud.bar.text:SetText(format("%d%%", S.pct * 100))
    elseif S.mode == "mine" then
        hud.time:SetText(format("%d / %d monedas", CdG.char.coins, CdG.MAX_COINS))
        hud.bar:SetValue(S.pct, C.mine); hud.bar.text:SetText(format("Reservas %d / 100", S.prog))
    elseif S.mode == "lumber" then
        hud.time:SetText("")
        hud.bar:SetValue(S.pct, C.lumber); hud.bar.text:SetText(format("Madera %d / %d", S.prog, S.total))
    elseif S.mode == "hold" then
        hud.time:SetText(CdG.FactionName(CdG.myFK))
        hud.bar:SetValue(1, CdG.FactionColor(CdG.myFK)); hud.bar.text:SetText("Bajo tu control")
    else
        hud.time:SetText("")
        hud.bar:SetValue(0); hud.bar.text:SetText("")
    end
    hud:SetScale(db().scale or 1)
    hud:Show()
end)
