-- ============================================================================
-- Campañas de Guerra 8 - Mapa de campaña
-- El mapa de la zona (o del continente) con los puntos, minas, fortalezas, caminos,
-- objetivos de eventos, marcas del Arsenal, tu grupo y los aliados con el addon.
-- A la derecha, la ficha del frente que ves: estado, marcador y cada punto.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI

local p = UI.Page({ key = "map", group = "guerra", order = 2, title = "Mapa de campaña", icon = "Interface\\Icons\\INV_Misc_Map_01",
    sub = "Clic en un frente del continente para abrir su zona. La rueda del ratón no hace falta: usa las flechas.", tick = 2 })

local RW = 280
local MW = UI.CW - RW - 10
local MH = math.floor(MW * 668 / 1002)
local CONT = { { "Azeroth", "Reinos del Este" }, { "Kalimdor", "Kalimdor" }, { "Expansion01", "Terrallende" }, { "Northrend", "Rasganorte" } }

local fronts = {}
local function SortedFronts()
    if #fronts > 0 then return fronts end
    for _, f in ipairs(CdG.FRONTS) do fronts[#fronts + 1] = f end
    table.sort(fronts, function(a, b)
        if (a.cont or 0) ~= (b.cont or 0) then return (a.cont or 0) < (b.cont or 0) end
        return a.name < b.name
    end)
    return fronts
end

local function CurrentZoneMap()
    if WorldMapFrame:IsShown() then return nil end
    SetMapToCurrentZone()
    return GetMapInfo()
end

local function Rotate(t, a)
    local c, s = math.cos(a), math.sin(a)
    local function pt(x, y) return 0.5 + (x - 0.5) * c - (y - 0.5) * s, 0.5 + (x - 0.5) * s + (y - 0.5) * c end
    local ulx, uly = pt(0, 0); local llx, lly = pt(0, 1); local urx, ury = pt(1, 0); local lrx, lry = pt(1, 1)
    t:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

function p:build(f)
    -- barra de arriba
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT"); bar:SetWidth(MW); bar:SetHeight(28)
    self.prev = CdG.GlyphButton(bar, "izq", 28); self.prev:SetPoint("LEFT")
    self.nxt = CdG.GlyphButton(bar, "der", 28); self.nxt:SetPoint("LEFT", self.prev, "RIGHT", 4, 0)
    self.prev.tip, self.nxt.tip = "Frente anterior", "Frente siguiente"
    self.prev:SetScript("OnClick", function() self:Step(-1) end)
    self.nxt:SetScript("OnClick", function() self:Step(1) end)
    self.title = CdG.Title(bar, 18); self.title:SetPoint("LEFT", self.nxt, "RIGHT", 10, 0); self.title:SetWidth(190); self.title:SetJustifyH("LEFT")
    self.title:SetHeight(22)
    self.contBtns = {}
    local x = MW
    for i = #CONT, 1, -1 do
        local b = CdG.WarButton(bar, CONT[i][2], nil, 96, 26)
        x = x - 98
        b:SetPoint("LEFT", x, 0)
        b.map = CONT[i][1]
        b:SetScript("OnClick", function(me) self:ShowMap(me.map) end)
        self.contBtns[#self.contBtns + 1] = b
    end
    local here = CdG.WarButton(bar, "Mi zona", "Interface\\Icons\\Ability_Hunter_Pathfinding", 92, 26)
    here:SetPoint("LEFT", x - 96, 0)
    here.tip = "Vuelve al mapa de la zona en la que estás."
    here:SetScript("OnClick", function() local m = CurrentZoneMap(); if m then self:ShowMap(m, CdG.CurrentFloor(m)) end end)

    -- mapa
    local box = CreateFrame("Frame", nil, f)
    box:SetPoint("TOPLEFT", 0, -34); box:SetWidth(MW); box:SetHeight(MH + 2)
    CdG.Inset(box, 1)
    self.zone = CdG.ZoneImage(box, MW - 2, MH); self.zone:SetPoint("TOPLEFT", 1, -1)
    local cf = CreateFrame("Frame", nil, box)
    cf:SetAllPoints(self.zone); cf:SetFrameLevel(box:GetFrameLevel() + 3)
    self.cf = cf
    self.canvas = CdG.NewMapCanvas(cf)
    self.store = {}
    self.arrow = cf:CreateTexture(nil, "OVERLAY")
    self.arrow:SetTexture("Interface\\Minimap\\MinimapArrow"); self.arrow:SetWidth(30); self.arrow:SetHeight(30); self.arrow:Hide()
    self.group = CdG.GroupLayer(cf, GameTooltip)
    self.allies = CdG.AlliesLayer and CdG.AlliesLayer(cf, GameTooltip)
    -- instancias y pisos (arriba a la derecha, sobre el mapa)
    local top = CreateFrame("Frame", nil, box); top:SetAllPoints(box); top:SetFrameLevel(cf:GetFrameLevel() + 20)
    local inst = CdG.WarButton(top, "Instancias", "Interface\\Icons\\INV_Misc_Map02", 112, 24); inst:SetPoint("TOPRIGHT", -8, -8)
    inst.tip = "Mapas de mazmorras, bandas y campos de batalla."
    inst:SetScript("OnClick", function(me) CdG.InstanceMenu(me, function(i) self:ShowMap(i[2], i[4], i) end) end)
    self.up = CdG.GlyphButton(top, "der", 24); self.up:SetPoint("RIGHT", inst, "LEFT", -6, 0)
    self.floor = CdG.Text(top, 11, "gold"); self.floor:SetWidth(70); self.floor:SetPoint("RIGHT", self.up, "LEFT", -2, 0)
    self.down = CdG.GlyphButton(top, "izq", 24); self.down:SetPoint("RIGHT", self.floor, "LEFT", -2, 0)
    local function Floor(d)
        local i = self.inst
        if i then self:ShowMap(i[2], math.max(i[4], math.min(i[5], (self.floorN or i[4]) + d)), i) end
    end
    self.up:SetScript("OnClick", function() Floor(1) end); self.down:SetScript("OnClick", function() Floor(-1) end)
    self.up.tip, self.down.tip = "Piso siguiente", "Piso anterior"

    -- debajo del mapa: leyenda y coordenadas
    local legend = K.Card(f, "Cómo leer el mapa", "Interface\\Icons\\INV_Misc_Spyglass_03")
    legend:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -10); legend:SetWidth(MW); legend:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
    local items = {
        { "point", "Punto de control" }, { "capital", "Capital del frente" }, { "keep", "Fortaleza de hermandad" },
        { "outpost", "Avanzada de hermandad" }, { "mine", "Mina (monedas)" }, { "lumber", "Aserradero (madera)" },
    }
    local cw = math.floor((MW - 20) / 3)
    for i, it in ipairs(items) do
        local ic = legend.body:CreateTexture(nil, "ARTWORK"); ic:SetWidth(18); ic:SetHeight(18)
        ic:SetPoint("TOPLEFT", ((i - 1) % 3) * cw, -math.floor((i - 1) / 3) * 22)
        CdG.SetNodeIcon(ic, { kind = it[1], id = "" }, nil, false)
        local t = CdG.Text(legend.body, 11); t:SetPoint("LEFT", ic, "RIGHT", 6, 0); t:SetText(it[2])
    end
    local note = CdG.Text(legend.body, 10, "muted"); note:SetPoint("TOPLEFT", 0, -50); note:SetPoint("RIGHT"); note:SetJustifyH("LEFT")
    note:SetText("Azul: Alianza · Rojo: Horda · Gris: neutral. Los puntos solo se ven en los frentes en guerra; en el continente, los escudos con brillo son los frentes en guerra.")
    self.coords = CdG.Text(legend.body, 11, "gold"); self.coords:SetPoint("BOTTOMLEFT", 0, 0)

    -- ficha del frente (derecha)
    local card = K.Card(f, "Frente", "Interface\\Icons\\INV_BannerPVP_02")
    card:SetPoint("TOPLEFT", bar, "TOPRIGHT", 10, 0); card:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    local b = card.body
    self.fName = CdG.Title(b, 20); self.fName:SetPoint("TOPLEFT"); self.fName:SetPoint("RIGHT"); self.fName:SetJustifyH("LEFT")
    self.fState = CdG.Text(b, 11); self.fState:SetPoint("TOPLEFT", self.fName, "BOTTOMLEFT", 0, -3); self.fState:SetPoint("RIGHT"); self.fState:SetJustifyH("LEFT")
    self.fScore = CdG.VersusBar(b, 14); self.fScore:SetPoint("TOPLEFT", 22, -58); self.fScore:SetPoint("TOPRIGHT", -22, -58)
    self.fBonus = CdG.Text(b, 10); self.fBonus:SetPoint("TOPLEFT", 0, -82); self.fBonus:SetPoint("RIGHT"); self.fBonus:SetJustifyH("LEFT")
    self.fDesc = CdG.Text(b, 10, "muted"); self.fDesc:SetPoint("TOPLEFT", self.fBonus, "BOTTOMLEFT", 0, -6); self.fDesc:SetPoint("RIGHT"); self.fDesc:SetJustifyH("LEFT")
    self.ptsHdr = CdG.Header(b, "Puntos del frente"); self.ptsHdr:SetPoint("TOPLEFT", -6, -150); self.ptsHdr:SetPoint("RIGHT", 6, 0)
    local list = CreateFrame("Frame", nil, b); list:SetPoint("TOPLEFT", 0, -170); list:SetPoint("BOTTOMRIGHT", 0, 34)
    self.rows = K.Rows(list, 16, 22, 1)
    self.rows.onClick = function(d) if d.node and d.node.map then self:ShowMap(d.node.map) end end
    self.other = CdG.Text(b, 11, "muted"); self.other:SetPoint("TOPLEFT", 0, -150); self.other:SetPoint("RIGHT"); self.other:SetJustifyH("LEFT")
    self.blizz = CdG.WarButton(b, "Mapa de Blizzard", "Interface\\Icons\\INV_Misc_Map02", RW - 20, 26); self.blizz:SetPoint("BOTTOMLEFT")
    self.blizz.tip = "Abre el mapa del mundo de siempre (los frentes también se ven ahí)."
    self.blizz:SetScript("OnClick", function() CdG.OpenBlizzardMap(); if self.map and CdG.ShowMapFor then CdG.ShowMapFor(self.map) end end)
    self.card = card

    -- tu posición, compañeros y coordenadas (cada décima de segundo)
    local acc, slow = 0, 0
    f:SetScript("OnUpdate", function(_, e)
        acc = acc + e
        if acc < 0.1 then return end
        slow = slow + acc; acc = 0
        if slow > 1 then slow = 0; CurrentZoneMap() end
        local m = not WorldMapFrame:IsShown() and GetMapInfo()
        local i = self.inst
        local mine = m and m == self.map and (not i or i[5] == 0 or CdG.CurrentFloor(m) == self.floorN)
        self.group:Update(mine)
        if self.allies then self.allies:Update(not i and self.map or nil) end
        self.coords:SetText(CdG.db and CdG.db.coords and CdG.CoordString(cf, mine) or "")
        if mine then
            local px, py = GetPlayerMapPosition("player")
            if px and (px > 0 or py > 0) then
                local sz = 30 * (CdG.db.arrowsize or 1); self.arrow:SetWidth(sz); self.arrow:SetHeight(sz)
                self.arrow:ClearAllPoints(); self.arrow:SetPoint("CENTER", cf, "TOPLEFT", px * cf:GetWidth(), -py * cf:GetHeight())
                if GetPlayerFacing then Rotate(self.arrow, GetPlayerFacing() or 0) end
                self.arrow:Show()
                return
            end
        end
        self.arrow:Hide()
    end)
end

function p:Step(dir)
    local list = SortedFronts()
    local cur = CdG.FRONT_BY_MAP[self.map or ""] or CdG.current or CdG.Featured()
    local idx = 1
    for i, fr in ipairs(list) do if fr == cur then idx = i end end
    idx = (idx - 1 + dir) % #list + 1
    self:ShowMap(list[idx].map)
end

function p:ShowMap(map, floor, i)
    if not map then return end
    i = i or CdG.INSTANCE_BY_MAP[map]
    self.map, self.inst, self.floorN = map, i, i and math.max(i[4], math.min(i[5], floor or i[4])) or nil
    self:Draw()
end

function p:open(map, floor)
    if map then self:ShowMap(map, floor)
    elseif not self.map then
        local fr = CdG.current
        self:ShowMap((fr and fr.map) or CurrentZoneMap() or "Azeroth")
    end
end

function p:Draw()
    if not self.frame or not self.frame:IsVisible() or not self.map then return end
    self.zone:SetMap(self.map, self.floorN)
    local i = self.inst
    if i and i[5] > i[4] then
        self.floor:SetText(format("Piso %d / %d", self.floorN - i[4] + 1, i[5] - i[4] + 1)); self.floor:Show(); self.up:Show(); self.down:Show()
    else self.floor:Hide(); self.up:Hide(); self.down:Hide() end
    local front = CdG.FRONT_BY_MAP[self.map]
    local cap = CdG.CAPITAL_BY_MAP[self.map]
    local title = self.map
    if front then title = front.name
    elseif CdG.CONT_BY_MAP[self.map] then for _, c in ipairs(CONT) do if c[1] == self.map then title = c[2] end end
    elseif cap then title = cap.name
    else
        for _, o in ipairs(CdG.WORLD_OPS) do if o.map == self.map then title = o.zone end end
        if title == self.map then title = (i and i[3]) or (GetMapInfo() == self.map and GetRealZoneText()) or self.map end
    end
    self.title:SetText(title)
    for _, b in ipairs(self.contBtns) do b:SetRed(b.map == self.map) end
    CdG.DrawMapOn(self.canvas, self.map, function(m) self:ShowMap(m) end)
    CdG.DrawEventPins(self.store, self.cf, self.map, GameTooltip)
    if CdG.DrawActionPins then CdG.DrawActionPins(self.store, self.cf, self.map, GameTooltip) end
    self:FillCard(front, cap)
end
function CdG.RefreshWarMap() if p.zone then p.zone.map = nil; p:Draw() end end

function p:FillCard(front, cap)
    local fk = CdG.myFK
    if front then
        self.card:SetTitle(front.continent or "Frente")
        self.fName:SetText(front.name)
        local text, st = CdG.FrontStateText(front)
        local col = (CdG.STATE_INFO[st] or CdG.STATE_INFO.calm).color
        self.fState:SetText(text); self.fState:SetTextColor(col[1], col[2], col[3])
        local a, h = CdG.FrontScore(front)
        self.fScore:SetScore(a, h); self.fScore:Show()
        local key, bonus = CdG.FrontBonus(front)
        self.fBonus:SetText(key and format("|T%s:14|t |cffffcc55%s|r: %s", bonus.icon, bonus.label, bonus.tip or "") or "")
        self.fDesc:SetText(front.desc or "")
        local obj = CdG.NextObjective(front)
        local rows = {}
        local nodes = {}
        for _, n in ipairs(front.points) do nodes[#nodes + 1] = n end
        if front.outpost then nodes[#nodes + 1] = front.outpost end
        for _, n in ipairs(nodes) do
            local o, t, who, g = CdG.GetOwner(n.id)
            local cf, cprog, ctotal = CdG.CaptureOn(n.id)
            local right, color
            if cf then right, color = CdG.Clock(ctotal - cprog), C.orange
            elseif n == obj then right, color = "objetivo", C.gold
            elseif CdG.CanAttack(n, fk) then right, color = "¡ataca!", C.gold
            else right = "" end
            rows[#rows + 1] = { node = n, owner = o, name = n.name, nameColor = o and CdG.FactionColor(o) or C.text, right = right, color = color,
                tip = { n.name, CdG.KIND[n.kind].label,
                    o and format("Controlado por la %s%s", CdG.FactionName(o), who and format(" (%s%s, %s)", who, g and (" <" .. g .. ">") or "", CdG.Ago(t)) or "") or "Neutral",
                    (CdG.Reinforcements(n.id) > 0) and format("Reforzado: +%d min para el atacante", CdG.Reinforcements(n.id)) or nil } }
        end
        self.rows:Fill(rows)
        self.ptsHdr:Show(); self.other:SetText("")
    else
        self.fScore:Hide(); self.fBonus:SetText(""); self.fDesc:SetText("")
        self.rows:Fill({}); self.ptsHdr:Hide()
        if CdG.CONT_BY_MAP[self.map] then
            self.card:SetTitle("Continente")
            self.fName:SetText(self.title:GetText())
            self.fState:SetText("Elige un frente en el mapa."); self.fState:SetTextColor(rgba(C.muted))
            local lines = {}
            for _, e in ipairs(CdG.FeaturedList()) do
                if e.state == "war" or e.state == "counter" then
                    lines[#lines + 1] = format("|cffffcc55%s|r · %s · %s", e.front.short or e.front.name, (CdG.STATE_INFO[e.state] or {}).label or "",
                        CdG.Countdown((e.finish or time()) - time()))
                end
            end
            self.other:SetText("En guerra ahora:\n" .. table.concat(lines, "\n"))
        elseif cap then
            self.card:SetTitle("Capital")
            self.fName:SetText(cap.name)
            local a, h = CdG.CityControl(cap.map)
            local _, status = CdG.CityStatus(cap.map)
            self.fState:SetText(status or ""); self.fState:SetTextColor(rgba(C.text))
            self.fScore:SetScore(a, h, "%.0f%%  -  %.0f%%"); self.fScore:Show()
            self.other:SetText("Influencia del mes en la ciudad. Cada minievento ganado aquí da influencia al bando ganador.")
        else
            self.card:SetTitle("Zona")
            self.fName:SetText(self.title:GetText())
            self.fState:SetText("Esta zona no es un frente de guerra."); self.fState:SetTextColor(rgba(C.muted))
            self.other:SetText("")
        end
    end
end

function p:refresh() self:Draw() end
