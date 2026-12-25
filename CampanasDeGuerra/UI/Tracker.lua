-- ============================================================================
-- Campañas de Guerra 8 - Seguimiento de guerra (el único marco fijo en pantalla)
-- Arriba, si estás en un frente: tu siguiente objetivo y la captura en curso.
-- Después, lo que sigues desde «Campos y arenas» (frentes en guerra, minieventos,
-- Conquista del Invierno, colas, nota del campo...) con su cuenta atrás.
-- Debajo, las barras de tiempo (Campos\Barras.lua) dentro del mismo marco.
-- Clic derecho en la cabecera: abre el Cuartel de Guerra. Se arrastra para moverlo.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local FLAT = CdG.FLAT
local Bars = CdG.Bars

-- ---------------------------------------------------------------------------
-- Marco
-- ---------------------------------------------------------------------------
local dock = CreateFrame("Frame", "CdGBarDock", UIParent)
CdG.BarDock = dock
dock:SetWidth(260); dock:SetHeight(60)
dock:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 300, -200)
dock:SetMovable(true); dock:EnableMouse(true); dock:SetClampedToScreen(true)
dock:RegisterForDrag("LeftButton")
dock:SetScript("OnDragStart", dock.StartMoving)
dock:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    CdG.db.dockpos = { p, rp, x, y }
end)
CdG.Ornate(dock, 0.88)
dock:Hide()
dock.crest = CdG.Crest(dock, 30); dock.crest:SetPoint("TOPLEFT", 8, -7)
dock.title = CdG.Title(dock, 14); dock.title:SetPoint("TOPLEFT", dock.crest, "TOPRIGHT", 6, -2)
dock.title:SetText("Seguimiento de guerra")
dock.sub = CdG.Text(dock, 9, "muted"); dock.sub:SetPoint("TOPLEFT", dock.title, "BOTTOMLEFT", 0, -1)
dock.line = CdG.Line(dock); dock.line:SetPoint("TOPLEFT", 8, -42); dock.line:SetPoint("TOPRIGHT", -8, -42)
dock:SetScript("OnMouseUp", function(_, btn) if btn == "RightButton" and CdG.UI then CdG.UI.Toggle("war") end end)

-- objetivo del frente en el que estás (con la captura en curso)
local obj = CreateFrame("Button", nil, dock)
obj:SetHeight(34)
obj.bg = obj:CreateTexture(nil, "BACKGROUND"); obj.bg:SetAllPoints()
obj.icon = obj:CreateTexture(nil, "ARTWORK"); obj.icon:SetWidth(22); obj.icon:SetHeight(22); obj.icon:SetPoint("TOPLEFT", 4, -2)
obj.label = CdG.Label(obj, "Objetivo", "muted"); obj.label:SetPoint("TOPLEFT", obj.icon, "TOPRIGHT", 6, 0)
obj.name = CdG.Text(obj, 12, "gold"); obj.name:SetPoint("TOPLEFT", obj.label, "BOTTOMLEFT", 0, -1); obj.name:SetPoint("RIGHT", -60, 0)
obj.name:SetJustifyH("LEFT")
obj.dist = CdG.Text(obj, 11); obj.dist:SetPoint("RIGHT", -6, 4); obj.dist:SetJustifyH("RIGHT")
obj.bar = CdG.Progress(obj, 4); obj.bar:SetPoint("BOTTOMLEFT", 4, 0); obj.bar:SetPoint("BOTTOMRIGHT", -4, 0)
obj:SetScript("OnClick", function() if CdG.UI then CdG.UI.Open("map") end end)
CdG.Tip(obj, "Tu siguiente objetivo", "Ve al punto y quédate dentro del círculo para capturarlo. Clic: abrir el mapa de campaña.")

local ROW_H = 20
dock.rows = {}
local function TRow(i)
    local r = dock.rows[i]
    if r then return r end
    r = CreateFrame("Frame", nil, dock)
    r:SetHeight(ROW_H)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetTexture(FLAT); r.bg:SetAllPoints()
    r.edge = r:CreateTexture(nil, "BORDER"); r.edge:SetTexture(FLAT); r.edge:SetWidth(2)
    r.edge:SetPoint("TOPLEFT"); r.edge:SetPoint("BOTTOMLEFT")
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetWidth(ROW_H - 4); r.icon:SetHeight(ROW_H - 4); r.icon:SetPoint("LEFT", 6, 0)
    r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.time = CdG.Text(r, 11, "gold"); r.time:SetPoint("RIGHT", -6, 0); r.time:SetJustifyH("RIGHT")
    r.name = CdG.Text(r, 11); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.name:SetPoint("RIGHT", r.time, "LEFT", -6, 0)
    r.name:SetJustifyH("LEFT"); r.name:SetHeight(ROW_H)
    dock.rows[i] = r
    return r
end

local docked
-- ¿Qué enseñar en la línea del objetivo?
local function Objective()
    local S = CdG.Engine and CdG.Engine.state
    if S and S.node and (S.mode == "capture" or S.mode == "req") then
        return S.node, S.status, S.pct, CdG.FactionColor(CdG.myFK), "Capturando"
    end
    if S and S.node and (S.mode == "mine" or S.mode == "lumber") then
        return S.node, S.status, S.pct, S.mode == "mine" and C.mine or C.lumber, S.mode == "mine" and "Mina" or "Aserradero"
    end
    local f = CdG.current
    if not f or not CdG.FrontOpen or not CdG.FrontOpen(f) then return nil end
    local n, dist = CdG.NextObjective(f)
    if not n then return nil end
    return n, dist and format("~%d m", dist) or "", nil, nil, "Objetivo · " .. (f.short or f.name)
end

function CdG.DockUpdate()
    if not CdG.db then return end
    local d = Bars.DB()
    local show = CdG.db.pvptracker ~= false
    local useBars = not d.loosebars
    if docked ~= useBars then docked = useBars; if not useBars then Bars:Attach() end end
    if not dock.placed then
        dock.placed = true
        local p = CdG.db.dockpos
        if p then dock:ClearAllPoints(); dock:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
    end
    local rows = show and CdG.PvPRows and CdG.PvPRows() or {}
    local nb = useBars and Bars:Count() or 0
    local _, itype = IsInInstance()
    local node, info, pct, col, label
    if show and CdG.db.trackobj ~= false and itype ~= "pvp" and itype ~= "arena" then node, info, pct, col, label = Objective() end
    if #rows == 0 and nb == 0 and not node then dock:Hide() return end
    local width = math.max(260, d.width + 24)
    dock:SetWidth(width)
    local y = -48
    if node then
        obj:ClearAllPoints(); obj:SetPoint("TOPLEFT", 8, y); obj:SetPoint("TOPRIGHT", -8, y)
        CdG.SetNodeIcon(obj.icon, node, CdG.GetOwner(node.id))
        obj.label:SetText(CdG.Upper(label or "Objetivo"))
        obj.name:SetText(node.name)
        obj.dist:SetText(info or "")
        CdG.Gradient(obj.bg, "HORIZONTAL", C.accent[1], C.accent[2], C.accent[3], 0.20, 0)
        if pct then obj.bar:Show(); obj.bar:SetValue(pct, col or C.gold) else obj.bar:Hide() end
        obj:Show()
        y = y - 38
    else obj:Hide() end
    local fc = CdG.FactionColor and CdG.FactionColor(CdG.myFK) or C.accent
    for i, e in ipairs(rows) do
        local r = TRow(i)
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 8, y); r:SetPoint("TOPRIGHT", -8, y)
        r.icon:SetTexture(e[1]); r.name:SetText(e[2])
        local v = e[3]
        r.time:SetText(type(v) == "number" and CdG.Countdown(math.max(0, v)) or (v or ""))
        r.time:SetTextColor(rgba(e[4] or C.gold))
        local live = type(v) ~= "number" and e[4] == C.orange
        r.bg:SetVertexColor(1, 1, 1, (i % 2 == 0) and 0.03 or 0.06)
        local ec = live and C.orange or fc
        r.edge:SetVertexColor(ec[1], ec[2], ec[3], 0.95)
        r.name:SetTextColor(rgba(live and C.orange or C.text))
        r:Show()
        y = y - ROW_H - 1
    end
    for i = #rows + 1, #dock.rows do dock.rows[i]:Hide() end
    if useBars and nb > 0 then
        Bars:Attach(dock, 12, y - 4)
        y = y - 4 - nb * (d.height + d.spacing)
    end
    dock:SetHeight(-y + 10)
    dock.crest:SetFaction(CdG.myFK)
    if itype == "pvp" then dock.sub:SetText(GetRealZoneText() or "Campo de batalla")
    elseif itype == "arena" then dock.sub:SetText("Arena")
    elseif CdG.current then dock.sub:SetText(CdG.current.name .. " · " .. (CdG.STATE_INFO[(CdG.FrontState(CdG.current))] or {}).label)
    else dock.sub:SetText("Clic derecho: Cuartel de Guerra") end
    dock:SetScale(CdG.db.scale or 1)
    dock:Show()
end
-- la cuenta atrás corre sola
local tick = CreateFrame("Frame")
local tacc = 0
tick:SetScript("OnUpdate", function(_, e)
    tacc = tacc + e
    if tacc < 1 then return end
    tacc = 0
    if CdG.db then CdG.DockUpdate() end
end)

-- ---------------------------------------------------------------------------
-- Menú de una barra (clic derecho)
-- ---------------------------------------------------------------------------
function CdG.ShowBarMenu(id)
    local t = Bars:Get(id)
    if not t then return end
    local items = {}
    local function add(label, icon, what) items[#items + 1] = { label, type(what) == "function" and what or function() Bars:Act(what, id) end, "Interface\\Icons\\" .. icon } end
    if t.queue then
        if id:find("^entrar") then add("Entrar en la batalla", "Ability_Warrior_Charge", "enter") end
        add("Salir de la cola", "Spell_ChargeNegative", "cancel")
    else
        if t.field then add("Avisar al campo de batalla", "Ability_Warrior_BattleShout", "bg"); add("Avisar en /decir", "Spell_Holy_Silence", "say") end
        add("Quitar esta barra", "Spell_ChargeNegative", "cancel")
    end
    add("Aspecto de las barras", "INV_Misc_PocketWatch_01", function() CdG.UI.Open("settings", "bars") end)
    add("Campos de batalla", "Achievement_BG_winWSG", function() CdG.UI.Open("settings", "bgs") end)
    CdG.K.Menu(items, t.text)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:SetScript("OnEvent", function() if CdG.db then CdG.DockUpdate() end end)
