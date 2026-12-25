-- ============================================================================
-- Campañas de Guerra 7.1 - Aliados con el addon en el mapa
--   Cada jugador con Campañas de Guerra envía su posición cada 15 s por el canal
--   de sincronía (mensaje Z). Solo se dibujan los de tu facción (UltimoWoW es
--   crossfaction: el canal lo comparten las dos), en el mapa del mundo de Blizzard
--   y en la Mesa de Guerra. Los de tu grupo ya salen con su color de clase.
--   Se apaga en el Mando: "Aliados con el addon en el mapa" (db.allies).
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local S = CdG.SKIN

local EVERY, EXPIRE = 15, 75
local allies = {}            -- [nombre] = { map, x, y, cl, lv, t }
CdG.Allies = allies

local function on() return CdG.db and CdG.db.allies ~= false and CdG.db.sync end

local function InGroup(name)
    for i = 1, GetNumRaidMembers() do if UnitName("raid" .. i) == name then return true end end
    for i = 1, GetNumPartyMembers() do if UnitName("party" .. i) == name then return true end end
end

-- recibir: Z ^ mapa ^ x ^ y ^ clase ^ facción ^ nivel   (x, y en milésimas)
CdG.PayloadHandlers = CdG.PayloadHandlers or {}
CdG.PayloadHandlers.Z = function(p, sender)
    if p[6] ~= CdG.myFK then return end
    local x, y = tonumber(p[3]), tonumber(p[4])
    if not p[2] or p[2] == "" or not x or not y then allies[sender] = nil return end
    allies[sender] = { map = p[2], x = x / 1000, y = y / 1000, cl = p[5], lv = tonumber(p[7]), t = time() }
end

-- enviar
local acc = EVERY - 3
local sender = CreateFrame("Frame")
sender:SetScript("OnUpdate", function(_, e)
    acc = acc + e
    if acc < EVERY then return end
    acc = 0
    if not on() or not CdG.Send or not CdG.myFK then return end
    local inst = IsInInstance()
    local map, x, y = CdG.PlayerPos()
    if inst or not map or not x or (x == 0 and y == 0) then return end
    local _, cl = UnitClass("player")
    CdG.Send(format("Z^%s^%d^%d^%s^%s^%d", map, x * 1000, y * 1000, cl or "", CdG.myFK, UnitLevel("player")))
end)

-- ---------------------------------------------------------------------------
-- Capa de dibujo: L = CdG.AlliesLayer(marco, ficha); L:Update(mapa)
-- ---------------------------------------------------------------------------
function CdG.AlliesLayer(frame, tooltip)
    local L = CreateFrame("Frame", nil, frame)
    L:SetAllPoints(); L:SetFrameLevel(frame:GetFrameLevel() + 11)
    L.icons = {}
    local function Icon(i)
        local p = L.icons[i]
        if p then return p end
        p = CreateFrame("Frame", nil, L)
        p.back = p:CreateTexture(nil, "BACKGROUND"); p.back:SetTexture(S .. "grupo"); p.back:SetPoint("CENTER")
        p.tex = p:CreateTexture(nil, "ARTWORK"); p.tex:SetTexture(S .. "grupo"); p.tex:SetAllPoints()
        p.mark = p:CreateTexture(nil, "OVERLAY"); p.mark:SetPoint("CENTER", p, "TOPRIGHT", -1, -1)
        p:EnableMouse(true)
        p:SetScript("OnEnter", function(self)
            tooltip:SetOwner(self, "ANCHOR_RIGHT")
            tooltip:AddLine("Aliados con Campañas de Guerra", 1, 0.82, 0.3)
            for _, o in ipairs(L.icons) do
                if o:IsShown() and MouseIsOver(o) and o.name then
                    local a = allies[o.name]
                    local c = RAID_CLASS_COLORS[a and a.cl or ""] or { r = 1, g = 1, b = 1 }
                    tooltip:AddDoubleLine(o.name, a and a.lv and ("Nivel " .. a.lv) or "", c.r, c.g, c.b, 0.7, 0.7, 0.7)
                end
            end
            tooltip:Show()
        end)
        p:SetScript("OnLeave", function() tooltip:Hide() end)
        L.icons[i] = p
        return p
    end
    function L:Update(map)
        local used = 0
        if map and on() then
            local w, h = self:GetWidth(), self:GetHeight()
            local sz = ((CdG.db.groupsize or 16) - 2) * UIParent:GetEffectiveScale() / self:GetEffectiveScale()
            local fc = CdG.FactionColor(CdG.myFK)
            local t = time()
            for name, a in pairs(allies) do
                if t - a.t > EXPIRE then
                    allies[name] = nil
                elseif a.map == map and not InGroup(name) then
                    used = used + 1
                    local p = Icon(used)
                    p.name = name
                    p:SetWidth(sz); p:SetHeight(sz)
                    p.back:SetWidth(sz * 1.35); p.back:SetHeight(sz * 1.35); p.back:SetVertexColor(fc[1], fc[2], fc[3], 0.9)
                    local c = RAID_CLASS_COLORS[a.cl or ""] or { r = 0.8, g = 0.8, b = 0.8 }
                    p.tex:SetVertexColor(c.r, c.g, c.b)
                    p.mark:SetTexture(CdG.EMBLEM[CdG.myFK]); p.mark:SetTexCoord(0.02, 0.62, 0.02, 0.62)
                    p.mark:SetWidth(sz * 0.7); p.mark:SetHeight(sz * 0.7)
                    p:SetAlpha(t - a.t > EVERY * 2.5 and 0.5 or 1)
                    p:ClearAllPoints(); p:SetPoint("CENTER", self, "TOPLEFT", a.x * w, -a.y * h)
                    p:Show()
                end
            end
        end
        for i = used + 1, #self.icons do self.icons[i]:Hide() end
    end
    return L
end

-- en el mapa del mundo de Blizzard
local wm = CdG.AlliesLayer(WorldMapButton, WorldMapTooltip)
local wacc = 0
wm:SetScript("OnUpdate", function(self, e)
    wacc = wacc + e
    if wacc < 0.5 then return end
    wacc = 0
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    self:Update(level == 0 and GetMapInfo() or nil)
end)

--- Cuántos aliados con el addon hay ahora mismo (para el panel)
function CdG.AlliesCount()
    local n, t = 0, time()
    for _, a in pairs(allies) do if t - a.t <= EXPIRE then n = n + 1 end end
    return n
end
