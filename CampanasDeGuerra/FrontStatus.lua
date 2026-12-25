-- ============================================================================
-- Campañas de Guerra 7.1 - Estado del frente (aparece al entrar en un punto del frente)
--   Escudos de los dos bandos, nombre del frente y su estado de la rotación,
--   retratos (tú y el enemigo) con los enemigos que hay cerca, barra de control
--   del frente (puntos de cada bando) y dominación territorial del mes.
--   Se mueve arrastrándolo; se apaga en el Mando ("Estado del frente", db.frontstatus).
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local S = CdG.SKIN

local F = CreateFrame("Frame", "CdGFrontStatus", UIParent)
F:SetWidth(330); F:SetHeight(196)
F:SetPoint("TOP", UIParent, "TOP", 0, -212)
F:SetMovable(true); F:EnableMouse(true); F:SetClampedToScreen(true)
F:RegisterForDrag("LeftButton")
F:SetScript("OnDragStart", F.StartMoving)
F:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    CdG.db.fspos = { p, rp, x, y }
end)
F.noCorners = true
CdG.Ornate(F, 0.94)
F:Hide()
CdG.FrontStatus = F

-- escudos de los bandos a los lados del título (como el león y el lobo)
local crestA = F:CreateTexture(nil, "OVERLAY"); crestA:SetWidth(40); crestA:SetHeight(40); crestA:SetPoint("TOPLEFT", 10, -8)
local crestH = F:CreateTexture(nil, "OVERLAY"); crestH:SetWidth(40); crestH:SetHeight(40); crestH:SetPoint("TOPRIGHT", -10, -8)
local function Crests()
    local f = CdG.ForeverOn() and "f" or ""
    crestA:SetTexture(S .. "medalla_" .. f .. "a"); crestH:SetTexture(S .. "medalla_" .. f .. "h")
end
CdG.Skin(F, Crests)

local title = CdG.Title(F, 16); title:SetPoint("TOP", 0, -14); title:SetWidth(220)
local state = CdG.Text(F, 10); state:SetPoint("TOP", title, "BOTTOM", 0, -2); state:SetWidth(230)

-- retratos
local function Portrait()
    local p = CreateFrame("Frame", nil, F); p:SetWidth(46); p:SetHeight(46)
    p.tex = p:CreateTexture(nil, "ARTWORK"); p.tex:SetPoint("TOPLEFT", 3, -3); p.tex:SetPoint("BOTTOMRIGHT", -3, 3)
    p.box = CreateFrame("Frame", nil, p); p.box:SetAllPoints(); p.box.boxSize = 12
    CdG.Skin(p.box, function(b) CdG.Box(b); b:SetBackdropColor(0, 0, 0, 0); b:SetBackdropBorderColor(rgba(C.gold)) end)
    return p
end
local pA, pH = Portrait(), Portrait()
pA:SetPoint("TOPRIGHT", F, "TOP", -4, -52); pH:SetPoint("TOPLEFT", F, "TOP", 4, -52)
local nearby = CdG.Text(F, 11); nearby:SetPoint("TOP", F, "TOP", 0, -102)

-- barras
local ctlLabel = CdG.Text(F, 10, "gold"); ctlLabel:SetPoint("TOPLEFT", 20, -120)
local ctl = CdG.Progress(F, 12); ctl:SetPoint("TOPLEFT", 20, -134); ctl:SetPoint("TOPRIGHT", -20, -134)
local domLabel = CdG.Text(F, 10, "gold"); domLabel:SetPoint("TOPLEFT", 20, -152); domLabel:SetText("Dominación territorial del mes")
local dom = CdG.Progress(F, 12); dom:SetPoint("TOPLEFT", 20, -166); dom:SetPoint("TOPRIGHT", -20, -166)
local obj = CdG.Text(F, 9, "muted"); obj:SetPoint("BOTTOM", 0, 8)

local portraitsFor
local function Update()
    local d = CdG.db
    local f = CdG.current
    -- (8.3) solo dentro de un punto del frente; en el resto de la zona estorbaba (Ajustes: «también fuera de los puntos»)
    if not d or d.frontstatus == false or not f or not CdG.myFK or not (CdG.Engine.state.node or d.frontstatusall) or CdG.Mini.run or CdG.Courier.run then F:Hide() return end
    if not F.placed then
        F.placed = true
        local p = d.fspos
        if p then F:ClearAllPoints(); F:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
    end
    local fk = CdG.myFK
    if portraitsFor ~= fk then
        portraitsFor = fk
        if fk == "A" then SetPortraitTexture(pA.tex, "player"); pH.tex:SetTexture("Interface\\CharacterFrame\\TemporaryPortrait-Male-Orc")
        else SetPortraitTexture(pH.tex, "player"); pA.tex:SetTexture("Interface\\CharacterFrame\\TemporaryPortrait-Female-Human") end
    end
    title:SetText(f.name)
    local txt, st = CdG.FrontStateText(f)
    local info = CdG.STATE_INFO[st] or CdG.STATE_INFO.calm
    state:SetText(txt); state:SetTextColor(info.color[1], info.color[2], info.color[3])
    local ne = CdG.CountEnemies()
    local enemyName = fk == "A" and "Horda" or "Alianza"
    nearby:SetText(format("%d de la %s cerca", ne, enemyName))
    nearby:SetTextColor(rgba(ne > 0 and (fk == "A" and C.horde or C.alliance) or C.text))
    -- control del frente: puntos de cada bando (los neutrales a partes iguales)
    local a, h, n = CdG.FrontScore(f)
    local free = math.max(0, n - a - h)
    local pa = n > 0 and (a + free / 2) / n or 0.5
    ctlLabel:SetText(format("Control del frente  ·  %d Alianza · %d Horda · %d libres", a, h, free))
    ctl:SetSplit(pa, C.alliance, C.horde)
    ctl.text:SetText(format("%.0f%%  —  %.0f%%", pa * 100, (1 - pa) * 100))
    local da, dh = CdG.Domination()
    dom:SetSplit(da / 100, C.alliance, C.horde)
    dom.text:SetText(format("%.2f%%  —  %.2f%%", da, dh))
    local o = CdG.NextObjective(f)
    obj:SetText(o and ("Siguiente objetivo: |cffffcc55" .. o.name .. "|r") or "")
    F:SetScale(d.scale or 1)
    F:Show()
end
CdG.UpdateFrontStatus = Update
CdG.OnChange(Update)
local acc = 0
F:SetScript("OnUpdate", function(_, e)
    acc = acc + e
    if acc < 1 then return end
    acc = 0
    Update()
end)
-- también al cambiar de zona (el OnUpdate no corre con el marco oculto)
local ev = CreateFrame("Frame")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA"); ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function() if CdG.db then Update() end end)
