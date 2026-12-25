-- ============================================================================
-- Campañas de Guerra 6.0 - Interfaz de eventos
--   * HUD del evento (aparece en la ciudad o zona del evento).
--   * Pines de objetivos en el mapa de Blizzard y en el mapa de campaña del Cuartel.
--   (8.0: la página de eventos es ahora «Operaciones», en UI/Pages/Ops.lua)
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local MEDIA = CdG.MEDIA
local function db() return CdG.db end
local function cityName(ev)
    if ev.city == "all" then return "Todas las capitales" end
    if ev.cities then
        local n = {}
        for _, m in ipairs(ev.cities) do n[#n + 1] = CdG.CAPITAL_BY_MAP[m].name end
        return table.concat(n, " y ")
    end
    return (CdG.CAPITAL_BY_MAP[ev.city] or {}).name or "?"
end
CdG.EventCityName = cityName

-- barra doble con emblemas: Alianza a la izquierda, Horda a la derecha
local function ScoreBar(parent, h)
    local b = CdG.Progress(parent, h or 14)
    b.ea = b:CreateTexture(nil, "OVERLAY"); b.ea:SetTexture(CdG.EMBLEM.A); b.ea:SetTexCoord(0.02, 0.62, 0.02, 0.62)
    b.ea:SetWidth((h or 14) + 6); b.ea:SetHeight((h or 14) + 6); b.ea:SetPoint("RIGHT", b, "LEFT", 2, 0)
    b.eh = b:CreateTexture(nil, "OVERLAY"); b.eh:SetTexture(CdG.EMBLEM.H); b.eh:SetTexCoord(0.02, 0.62, 0.02, 0.62)
    b.eh:SetWidth((h or 14) + 6); b.eh:SetHeight((h or 14) + 6); b.eh:SetPoint("LEFT", b, "RIGHT", -2, 0)
    function b:SetScore(a, hh)
        local t = (a or 0) + (hh or 0)
        self:SetSplit(t > 0 and a / t or 0.5, C.alliance, C.horde)
        self.text:SetText(format("%d  —  %d", a or 0, hh or 0))
    end
    return b
end
CdG.ScoreBar = ScoreBar

-- ---------------------------------------------------------------------------
-- HUD del evento
-- ---------------------------------------------------------------------------
local hud = CreateFrame("Frame", "CdGEventHUD", UIParent)
hud:SetWidth(310); hud:SetHeight(100)
hud:SetPoint("TOP", UIParent, "TOP", 0, -200)
hud:SetMovable(true); hud:EnableMouse(true); hud:SetClampedToScreen(true)
hud:RegisterForDrag("LeftButton")
hud:SetScript("OnDragStart", hud.StartMoving)
hud:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db().evhudpos = { p, rp, x, y }
end)
hud.noCorners = true
CdG.Ornate(hud, 0.92)
hud:Hide()
hud.icon = hud:CreateTexture(nil, "ARTWORK"); hud.icon:SetWidth(32); hud.icon:SetHeight(32); hud.icon:SetPoint("TOPLEFT", 16, -14)
hud.kind = CdG.Text(hud, 9, "gold"); hud.kind:SetPoint("TOPLEFT", hud.icon, "TOPRIGHT", 8, 0)
hud.title = CdG.Title(hud, 14, "text"); hud.title:SetPoint("TOPLEFT", hud.kind, "BOTTOMLEFT", 0, -1)
hud.time = CdG.Text(hud, 10); hud.time:SetPoint("TOPRIGHT", -18, -16)
hud.status = CdG.Text(hud, 10); hud.status:SetPoint("TOPLEFT", 16, -52); hud.status:SetPoint("TOPRIGHT", -16, -52); hud.status:SetJustifyH("LEFT")
hud.bar = CdG.Progress(hud, 6); hud.bar:SetPoint("TOPLEFT", 16, -67); hud.bar:SetPoint("TOPRIGHT", -16, -67)
hud.score = ScoreBar(hud, 10); hud.score:SetPoint("BOTTOMLEFT", 34, 14); hud.score:SetPoint("BOTTOMRIGHT", -34, 14)

local function UpdateHUD()
    if not CdG.db then return end
    local Ev = CdG.EventState
    if db().eventhud == false then hud:Hide() return end
    local cap, op = Ev.cap, Ev.op
    local show, title, kind, icon, status, bar, finish, id
    if cap and cap.active and cap.here then
        local k = CdG.EVENT_KIND[cap.ev.kind]
        show, title, kind, icon = true, cap.ev.title, CdG.Upper(k.label) .. " · " .. CdG.Upper(cityName(cap.ev)), MEDIA .. k.icon
        status, bar, finish, id = cap.status, cap.bar, cap.finish, cap.id
        if not status then
            status = cap.ev.kind == "hunt" and "Abate jugadores enemigos dentro de la ciudad." or "Ve a un punto marcado en el mapa (tecla M)."
        end
    elseif op and op.active and op.here then
        show, title, kind, icon = true, op.op.title, "OPERACIÓN DE MUNDO", op.op.icon
        status, bar, finish, id = op.status or ("Ocupa: " .. CdG.OpTargets(op.op)), op.bar, op.finish, op.id
    end
    if not show then hud:Hide() return end
    if not hud.placed then
        hud.placed = true
        local p = db().evhudpos
        if p then hud:ClearAllPoints(); hud:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
    end
    hud.icon:SetTexture(icon); hud.icon:SetVertexColor(1, 1, 1)
    if icon:find("CampanasDeGuerra") then hud.icon:SetTexCoord(0, 1, 0, 1); hud.icon:SetVertexColor(rgba(C.gold)) else hud.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    hud.kind:SetText(kind); hud.title:SetText(title)
    hud.time:SetText(CdG.Countdown(finish - time()))
    hud.status:SetText(status)
    hud.bar:SetValue(bar or 0, C.accent)
    local e = CdG.EventEntry(id)
    hud.score:SetScore(e.A, e.H)
    hud:SetScale(db().scale or 1)
    hud:Show()
end
CdG.OnChange(UpdateHUD)
CdG.EventHUD = hud

-- ---------------------------------------------------------------------------
-- Pines de objetivos de evento sobre un mapa
-- ---------------------------------------------------------------------------
local function EventPin(store, frame, i, tt)
    store.pins = store.pins or {}
    local p = store.pins[i]
    if p then return p end
    p = CreateFrame("Button", nil, frame)
    p:SetWidth(30); p:SetHeight(30)
    p:SetFrameLevel(frame:GetFrameLevel() + 8)
    p.glow = p:CreateTexture(nil, "BACKGROUND"); p.glow:SetTexture(MEDIA .. "glow"); p.glow:SetBlendMode("ADD")
    p.glow:SetPoint("CENTER"); p.glow:SetWidth(56); p.glow:SetHeight(56)
    p.bg = p:CreateTexture(nil, "BORDER"); p.bg:SetTexture(MEDIA .. "circle"); p.bg:SetAllPoints(); p.bg:SetVertexColor(0.05, 0.04, 0.03, 0.9)
    p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetPoint("TOPLEFT", 5, -5); p.icon:SetPoint("BOTTOMRIGHT", -5, 5)
    p.ring = p:CreateTexture(nil, "OVERLAY"); p.ring:SetTexture(MEDIA .. "ring"); p.ring:SetAllPoints()
    p.label = CdG.Text(p, 10); p.label:SetPoint("TOP", p, "BOTTOM", 0, -1)
    p.tt = tt
    p:SetScript("OnEnter", function(self)
        local T = self.tt or GameTooltip
        T:SetOwner(self, "ANCHOR_RIGHT")
        for _, l in ipairs(self.lines or {}) do T:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1, true) end
        T:Show()
    end)
    p:SetScript("OnLeave", function(self) (self.tt or GameTooltip):Hide() end)
    store.pins[i] = p
    return p
end

--- Dibuja los objetivos de los eventos activos (o que empiezan en menos de 30 min) del mapa dado.
function CdG.DrawEventPins(store, frame, map, tt)
    local used = 0
    local w, h = frame:GetWidth(), frame:GetHeight()
    local t = time()
    if CdG.db and db().eventpins ~= false and map then
        -- minievento de capital (actual o el siguiente)
        local ev, c, start, finish, active = CdG.CapitalEventAt()
        if not active then
            local nstart = (c + 1) * CdG.CAPITAL_CYCLE
            if nstart - t <= 1800 then
                local _; ev, _, start, finish = CdG.CapitalEventAt(nstart)
            else
                ev = nil
            end
        end
        if ev then
            local kind = CdG.EVENT_KIND[ev.kind]
            local e = CdG.EventEntry("c" .. math.floor(start / CdG.CAPITAL_CYCLE))
            for _, o in ipairs(ev.obj) do
                if o.x and (o.map or ev.city) == map then
                    used = used + 1
                    local p = EventPin(store, frame, used, tt)
                    p:ClearAllPoints(); p:SetPoint("CENTER", frame, "TOPLEFT", o.x * w, -o.y * h)
                    p.icon:SetTexture(MEDIA .. kind.icon); p.icon:SetVertexColor(rgba(C.gold))
                    p.ring:SetVertexColor(rgba(C.gold))
                    local live = t >= start and t < finish
                    p:SetAlpha(live and 1 or 0.55)
                    if live then p.glow:SetVertexColor(rgba(C.accent)); p.glow:Show() else p.glow:Hide() end
                    p.label:SetText(o.name)
                    local spy = CdG.CanSpy(ev, o, CdG.myFK)
                    local mine = e.mine and e.mine[o.k]
                    p.lines = { { ev.title, 1, 0.82, 0.3 }, { kind.label .. " · " .. o.name, 0.85, 0.85, 0.85 } }
                    if not live then table.insert(p.lines, { "Empieza en " .. CdG.Countdown(start - t), 0.6, 0.6, 0.6 }) end
                    if ev.kind == "spy" or ev.kind == "cross" then
                        table.insert(p.lines, spy and (mine and { "Ya has robado la información de aquí.", 0.3, 1, 0.3 } or { "Quédate 25 s sin entrar en combate para robar la información (+10).", 1, 1, 1 })
                            or { "Patrulla aquí (+1 cada 30 s) y abate a los espías enemigos (+3).", 1, 1, 1 })
                    else
                        table.insert(p.lines, { kind.tip, 1, 1, 1 })
                    end
                    p:Show()
                end
            end
        end
        -- operación de mundo
        local op, oc, ostart, ofinish, oactive = CdG.WorldOpAt()
        if not oactive then
            local nstart = (oc + 1) * CdG.OP_CYCLE
            if nstart - t <= 1800 then local _; op, _, ostart, ofinish = CdG.WorldOpAt(nstart); oactive = false else op = nil end
        end
        if op and not op.global and op.map == map then
            local live = t >= ostart and t < ofinish
            local e = CdG.EventEntry("o" .. math.floor(ostart / CdG.OP_CYCLE))
            for _, pt in ipairs(op.pts or {}) do
                if pt.x then
                    used = used + 1
                    local p = EventPin(store, frame, used, tt)
                    p:ClearAllPoints(); p:SetPoint("CENTER", frame, "TOPLEFT", pt.x * w, -pt.y * h)
                    p.icon:SetTexture(MEDIA .. "flag"); p.icon:SetVertexColor(rgba(C.gold))
                    p.ring:SetVertexColor(rgba(C.gold))
                    p:SetAlpha(live and 1 or 0.55)
                    if live then p.glow:SetVertexColor(rgba(C.accent)); p.glow:Show() else p.glow:Hide() end
                    p.label:SetText(pt.name)
                    p.lines = { { op.title, 1, 0.82, 0.3 }, { pt.name, 0.85, 0.85, 0.85 },
                        { pt.sub and "Quédate en la subzona o junto al objetivo: +1 cada minuto para tu facción."
                            or format("Quédate a menos de %d metros: +1 cada minuto para tu facción.", pt.r or 45), 1, 1, 1 } }
                    if e.mine and e.mine[pt.name] then table.insert(p.lines, { "Ya lo has controlado en esta operación.", 0.3, 1, 0.3 }) end
                    if not live then table.insert(p.lines, { "Empieza en " .. CdG.Countdown(ostart - t), 0.6, 0.6, 0.6 }) end
                    p:Show()
                end
            end
        end
    end
    if store.pins then for i = used + 1, #store.pins do store.pins[i]:Hide() end end
end

-- capa sobre el mapa de Blizzard
local wmStore = {}
local wmLayer = CreateFrame("Frame", "CdGEventMapLayer", WorldMapButton)
wmLayer:SetAllPoints()
wmLayer:SetFrameLevel(WorldMapButton:GetFrameLevel() + 6)
local function UpdateWM()
    if not WorldMapFrame:IsShown() then return end
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local map = GetMapInfo()
    -- (6.1) Dalaran es un mapa por pisos: el piso 1 es la ciudad
    if level > 0 and not (map == "Dalaran" and level == 1) then map = nil end
    CdG.DrawEventPins(wmStore, wmLayer, map, WorldMapTooltip)
    if CdG.DrawActionPins then CdG.DrawActionPins(wmStore, wmLayer, map, WorldMapTooltip) end
end
local wmEv = CreateFrame("Frame")
wmEv:RegisterEvent("WORLD_MAP_UPDATE")
wmEv:SetScript("OnEvent", UpdateWM)
WorldMapFrame:HookScript("OnShow", UpdateWM)
CdG.OnChange(UpdateWM)   -- (6.1) bengalas y órdenes aparecen sin tener que mover el mapa
local pulse = 0
wmLayer:SetScript("OnUpdate", function(_, e)
    pulse = pulse + e
    local a = 0.5 + 0.5 * math.sin(pulse * 3)
    for _, p in ipairs(wmStore.pins or {}) do if p:IsShown() then p.glow:SetAlpha(a) end end
end)
