-- ============================================================================
-- Campañas de Guerra 7 - Herramientas de mapa
-- Coordenadas, iconos de grupo, mapas de instancias, niebla, mapa en ventana,
-- escala y opacidad, para la Mesa de Guerra y para el mapa de Blizzard.
-- Si el addon Mapster está activo, él manda en el mapa de Blizzard: aquí solo se
-- cubre lo que tenga desactivado y no se toca nada suyo. Código propio.
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local S = CdG.SKIN
local function db() return CdG.db end

-- ---------------------------------------------------------------------------
-- ¿Está Mapster?
-- ---------------------------------------------------------------------------
function CdG.Mapster()
    local ace = LibStub and LibStub("AceAddon-3.0", true)
    local m = ace and ace:GetAddon("Mapster", true)
    return m and m:IsEnabled() and m or nil
end
-- mod: "Coords", "GroupIcons", "FogClear", "InstanceMaps"
local function MapsterDoes(mod)
    local m = CdG.Mapster()
    local x = m and m:GetModule(mod, true)
    return x and x:IsEnabled() and true or false
end
CdG.MapsterDoes = MapsterDoes
function CdG.OpenMapster()
    if not CdG.Mapster() then return end
    InterfaceOptionsFrame_OpenToCategory("Mapster"); InterfaceOptionsFrame_OpenToCategory("Mapster")
end

-- ---------------------------------------------------------------------------
-- Instancias: { id para SetMapByID, carpeta del mapa, nombre, primer piso, último piso, usa el terreno como piso 1 }
-- ---------------------------------------------------------------------------
CdG.INSTANCES = {
    { "Campos de batalla", {
        { 461, "ArathiBasin", "Cuenca de Arathi", 0, 0 }, { 443, "WarsongGulch", "Garganta Grito de Guerra", 0, 0 },
        { 540, "IsleofConquest", "Isla de la Conquista", 0, 0 }, { 482, "NetherstormArena", "Ojo de la Tormenta", 0, 0 },
        { 512, "StrandoftheAncients", "Playa de los Ancestros", 0, 0 }, { 401, "AlteracValley", "Valle de Alterac", 0, 0 } } },
    { "Mazmorras", {
        { 522, "Ahnkahet", "Ahn'kahet", 1, 1 }, { 533, "AzjolNerub", "Azjol-Nerub", 1, 3 }, { 536, "VioletHold", "Bastión Violeta", 1, 1 },
        { 526, "Ulduar77", "Cámaras de Piedra", 1, 1 }, { 525, "HallsofLightning", "Cámaras de Relámpagos", 1, 2 },
        { 603, "HallsofReflection", "Cámaras de Reflexión", 1, 1 }, { 528, "Nexus80", "El Oculus", 1, 4 }, { 520, "TheNexus", "El Nexo", 1, 1 },
        { 602, "PitofSaron", "Foso de Saron", 0, 0 }, { 534, "DrakTharonKeep", "Fortaleza de Drak'Tharon", 1, 2 },
        { 523, "UtgardeKeep", "Fortaleza de Utgarde", 1, 3 }, { 530, "Gundrak", "Gundrak", 1, 1 }, { 601, "TheForgeofSouls", "La Forja de Almas", 1, 1 },
        { 521, "CoTStratholme", "La Matanza de Stratholme", 0, 1, true }, { 524, "UtgardePinnacle", "Pináculo de Utgarde", 1, 2 },
        { 542, "TheArgentColiseum", "Prueba del Campeón", 1, 1 } } },
    { "Bandas", {
        { 532, "VaultofArchavon", "Cámara de Archavon", 1, 1 }, { 604, "IcecrownCitadel", "Ciudadela de la Corona de Hielo", 1, 8 },
        { 527, "TheEyeofEternity", "El Ojo de la Eternidad", 1, 1 }, { 609, "TheRubySanctum", "El Sagrario Rubí", 0, 0 },
        { 531, "TheObsidianSanctum", "El Sagrario Obsidiana", 0, 0 }, { 535, "Naxxramas", "Naxxramas", 1, 6 },
        { 543, "TheArgentColiseum", "Prueba del Cruzado", 1, 2 }, { 529, "Ulduar", "Ulduar", 0, 5, true } } },
}
local INST = {}
for _, g in ipairs(CdG.INSTANCES) do for _, i in ipairs(g[2]) do INST[i[2]] = INST[i[2]] or i end end
CdG.INSTANCE_BY_MAP = INST
-- piso (según los archivos del mapa) que tiene abierto el juego
function CdG.CurrentFloor(map)
    local i, level = INST[map], GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    return i and (level - (i[6] and 1 or 0)) or nil
end

local menu
--- Menú con todas las instancias. pick(inst) recibe la ficha elegida.
function CdG.InstanceMenu(anchor, pick)
    if not menu then
        menu = CreateFrame("Frame", "CdGInstanceMenu", UIParent)
        menu:SetWidth(634); menu:SetHeight(432)
        menu.noCorners = true
        CdG.Ornate(menu); menu:EnableMouse(true); menu:SetClampedToScreen(true)
        menu:Hide()
        for gi, g in ipairs(CdG.INSTANCES) do
            local h = CdG.Header(menu, CdG.Upper(g[1])); h:SetWidth(200); h:SetPoint("TOPLEFT", 16 + (gi - 1) * 202, -18)
            for i, inst in ipairs(g[2]) do
                local b = CdG.WarButton(menu, inst[3], nil, 194, 21)
                b:SetPoint("TOPLEFT", 18 + (gi - 1) * 202, -40 - (i - 1) * 23)
                b:SetScript("OnClick", function() menu:Hide(); menu.pick(inst) end)
            end
        end
        table.insert(UISpecialFrames, "CdGInstanceMenu")
        menu:SetScript("OnUpdate", function(self, e)
            if MouseIsOver(self) or (self.anchor and MouseIsOver(self.anchor)) then self.idle = 0 else self.idle = (self.idle or 0) + e end
            if self.idle > 1.2 or not self.anchor:IsVisible() then self:Hide() end
        end)
    end
    if menu:IsVisible() and menu.anchor == anchor then menu:Hide() return end
    menu.anchor, menu.pick, menu.idle = anchor, pick, 0
    menu:SetParent(anchor)
    menu:SetScale(1)
    menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetFrameLevel(anchor:GetFrameLevel() + 40)
    menu:ClearAllPoints(); menu:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -4)
    menu:Show()
end

-- ---------------------------------------------------------------------------
-- Piezas que comparten los dos mapas
-- ---------------------------------------------------------------------------
-- posición del cursor sobre un marco, de 0 a 1 (nil si está fuera)
local function CursorOn(f)
    local s = f:GetEffectiveScale()
    local x, y = GetCursorPosition()
    local l, t, w, h = f:GetLeft(), f:GetTop(), f:GetWidth(), f:GetHeight()
    if not l or w == 0 then return end
    x, y = (x / s - l) / w, (t - y / s) / h
    if x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
end
local function XY(x, y)
    local d = db().coorddec or 1
    return format("%." .. d .. "f, %." .. d .. "f", x * 100, y * 100)
end
--- "Cursor 45.2, 33.1 · Tú 44.0, 30.1". showMe: el mapa dibujado es el que tiene abierto el juego
function CdG.CoordString(f, showMe)
    local out
    local cx, cy = CursorOn(f)
    if cx then out = "|cffaaaaaaCursor|r " .. XY(cx, cy) end
    if showMe then
        local px, py = GetPlayerMapPosition("player")
        if px and (px > 0 or py > 0) then out = (out and out .. "   " or "") .. "|cffaaaaaaTú|r " .. XY(px, py) end
    end
    return out or ""
end

--- Compañeros de grupo o banda con su color de clase. Layer:Update(visible)
function CdG.GroupLayer(frame, tooltip)
    local L = CreateFrame("Frame", nil, frame)
    L:SetAllPoints(); L:SetFrameLevel(frame:GetFrameLevel() + 12)
    L.icons = {}
    local function Icon(i)
        local p = L.icons[i]
        if p then return p end
        p = CreateFrame("Frame", nil, L)
        p.back = p:CreateTexture(nil, "BACKGROUND"); p.back:SetTexture(S .. "grupo"); p.back:SetPoint("CENTER"); p.back:SetVertexColor(0, 0, 0, 0.85)
        p.tex = p:CreateTexture(nil, "ARTWORK"); p.tex:SetTexture(S .. "grupo"); p.tex:SetAllPoints()
        p.num = CdG.Text(p, 9); p.num:SetPoint("CENTER", 0, 0)
        if tooltip then
            p:EnableMouse(true)
            p:SetScript("OnEnter", function(self)
                tooltip:SetOwner(self, "ANCHOR_RIGHT")
                for _, o in ipairs(L.icons) do          -- varios en el mismo sitio: todos en la ficha
                    if o:IsShown() and MouseIsOver(o) and o.unit and UnitName(o.unit) then
                        local c = RAID_CLASS_COLORS[select(2, UnitClass(o.unit)) or ""] or { r = 1, g = 1, b = 1 }
                        tooltip:AddDoubleLine(UnitName(o.unit), UnitIsDeadOrGhost(o.unit) and "Muerto" or (UnitAffectingCombat(o.unit) and "En combate" or ""), c.r, c.g, c.b, 1, 0.5, 0.4)
                    end
                end
                tooltip:Show()
            end)
            p:SetScript("OnLeave", function() tooltip:Hide() end)
        end
        L.icons[i] = p
        return p
    end
    function L:Update(visible)
        local used = 0
        if visible and db() and db().groupicons then
            local raid = GetNumRaidMembers()
            local n = raid > 0 and raid or GetNumPartyMembers()
            local w, h = self:GetWidth(), self:GetHeight()
            local sz = (db().groupsize or 16) * UIParent:GetEffectiveScale() / self:GetEffectiveScale()
            local beat = 0.5 + 0.5 * math.sin(GetTime() * 7)
            for i = 1, n do
                local unit = (raid > 0 and "raid" or "party") .. i
                local x, y = GetPlayerMapPosition(unit)
                if x and (x > 0 or y > 0) and not UnitIsUnit(unit, "player") then
                    used = used + 1
                    local p = Icon(used)
                    p.unit = unit
                    p:SetWidth(sz); p:SetHeight(sz); p.back:SetWidth(sz * 1.25); p.back:SetHeight(sz * 1.25)
                    p:ClearAllPoints(); p:SetPoint("CENTER", self, "TOPLEFT", x * w, -y * h)
                    local c = RAID_CLASS_COLORS[select(2, UnitClass(unit)) or ""] or { r = 0.8, g = 0.8, b = 0.8 }
                    local r, g, b = c.r, c.g, c.b
                    if UnitIsDeadOrGhost(unit) then r, g, b = 0.35, 0.35, 0.35
                    elseif UnitAffectingCombat(unit) then r, g, b = r + (1 - r) * beat, g * (1 - 0.7 * beat), b * (1 - 0.7 * beat) end
                    p.tex:SetVertexColor(r, g, b)
                    p:SetAlpha((GetPlayerMapPosition(unit) and UnitIsConnected(unit)) and 1 or 0.45)
                    if raid > 0 then local _, _, grp = GetRaidRosterInfo(i); p.num:SetText(grp or ""); else p.num:SetText("") end
                    p:Show()
                end
            end
        end
        for i = used + 1, #self.icons do self.icons[i]:Hide() end
    end
    return L
end

--- Tirador de la esquina: arrastrar cambia el tamaño. get()/set(escala)
function CdG.Grip(f, lo, hi, get, set)
    local g = CreateFrame("Button", nil, f)
    g:SetWidth(22); g:SetHeight(22)
    g.t = g:CreateTexture(nil, "OVERLAY"); g.t:SetAllPoints(); g.t:SetTexture(S .. "tirador")
    CdG.Skin(g.t, function(t) t:SetVertexColor(rgba(C.gold)) end)
    g:SetScript("OnEnter", function(self)
        self.t:SetVertexColor(1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT"); GameTooltip:AddLine("Arrastra para cambiar el tamaño", 1, 1, 1); GameTooltip:Show()
    end)
    g:SetScript("OnLeave", function(self) self.t:SetVertexColor(rgba(C.gold)); GameTooltip:Hide() end)
    g:SetScript("OnMouseDown", function(self)
        local s0, x0 = get(), GetCursorPosition()
        local w0 = f:GetWidth() * f:GetEffectiveScale()
        self:SetScript("OnUpdate", function(me)
            if not IsMouseButtonDown("LeftButton") then me:SetScript("OnUpdate", nil) return end
            local s = math.max(lo, math.min(hi, s0 * (1 + (GetCursorPosition() - x0) / w0)))
            if math.abs(s - get()) >= 0.01 then set(s) end
        end)
    end)
    g:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    return g
end

-- ---------------------------------------------------------------------------
-- Mapa de Blizzard
-- ---------------------------------------------------------------------------
local WM = WorldMapFrame
local function Windowed() return WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE end
local function Mine() return db() and db().wm and not CdG.Mapster() end

local over = CreateFrame("Frame", "CdGMapTools", WorldMapButton)
over:SetAllPoints(); over:SetFrameLevel(WorldMapButton:GetFrameLevel() + 2)
local group = CdG.GroupLayer(WorldMapButton)
local coordFrame = CreateFrame("Frame", nil, WM)
coordFrame:SetWidth(10); coordFrame:SetHeight(10); coordFrame:SetFrameLevel(WorldMapButton:GetFrameLevel() + 14)
coordFrame:SetPoint("TOP", WorldMapDetailFrame, "BOTTOM", 0, -4)
local coords = CdG.Text(coordFrame, 12, "gold"); coords:SetPoint("TOP")

local fog = CdG.ZoneImage(over, 1002, 668, WorldMapDetailFrame)
fog:SetPoint("TOPLEFT", WorldMapDetailFrame, "TOPLEFT")
local function Fog()
    if not db() or not WM:IsVisible() then return end
    local map = GetMapInfo()
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local on = db().wm and db().nofog and not MapsterDoes("FogClear") and map and level == 0
    fog:DrawOverlays(on and map or nil)
end
CdG.RefreshFog = function() Fog(); if CdG.RefreshWarMap then CdG.RefreshWarMap() end end

-- los iconos de Blizzard siguen ahí (hacen falta para su ficha), pero invisibles bajo los nuestros
local blizzAlpha = 1
local function BlizzIcons(a)
    if a == blizzAlpha then return end
    blizzAlpha = a
    for i = 1, 4 do local f = _G["WorldMapParty" .. i]; if f then f:SetAlpha(a) end end
    for i = 1, 40 do local f = _G["WorldMapRaid" .. i]; if f then f:SetAlpha(a) end end
end
local acc = 0
over:SetScript("OnUpdate", function(_, e)
    acc = acc + e
    if acc < 0.05 or not db() then return end
    acc = 0
    local showGroup = db().wm and db().groupicons and not MapsterDoes("GroupIcons")
    group:Update(showGroup)
    BlizzIcons(showGroup and 0 or 1)
    coords:SetText((db().wm and db().coords and not MapsterDoes("Coords")) and CdG.CoordString(WorldMapButton, true) or "")
end)

-- botón de instancias en el mapa de Blizzard
local instBtn = CdG.WarButton(WM, "Instancias", "Interface\\Icons\\INV_Misc_Map02", 116, 26)
instBtn:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame, "BOTTOMRIGHT", -164, 8)
instBtn:SetFrameLevel(WorldMapDetailFrame:GetFrameLevel() + 20)
instBtn.tip = "Mapas de mazmorras, bandas y campos de batalla."
instBtn:SetScript("OnClick", function(self) CdG.InstanceMenu(self, function(i) SetMapByID(i[1]) end) end)

-- tamaño de los iconos de misión
hooksecurefunc("WorldMapFrame_DisplayQuestPOI", function(qf)
    local s = Mine() and db().poiscale or 1
    if not Mine() or not qf or not qf.poiIcon or (s == 1 and not qf.poiIcon.cdgScaled) then return end
    local _, x, y = QuestPOIGetIconInfo(qf.questId)
    if not x or not y then return end
    local w, h = WorldMapDetailFrame:GetWidth() * WORLDMAP_SETTINGS.size, WorldMapDetailFrame:GetHeight() * WORLDMAP_SETTINGS.size
    x, y = math.max(12, math.min(w - 12, x * w)), math.max(12, math.min(h - 12, y * h))
    qf.poiIcon.cdgScaled = s ~= 1
    qf.poiIcon:SetScale(s)
    qf.poiIcon:SetPoint("CENTER", "WorldMapPOIFrame", "TOPLEFT", x / s, -y / s)
end)

-- ventana, escala, opacidad, fondo negro y borde
local wmGrip
local arrowTouched
local function Looks()
    if not Mine() then if wmGrip then wmGrip:Hide() end return end
    local win = Windowed()
    if win then
        WM:SetScale(db().wmscale or 1)
        WORLDMAP_SETTINGS.opacity = 1 - (db().wmalpha or 1)
        WORLDMAP_SETTINGS.locked = not db().wmmove
        WorldMapFrame_SetOpacity(WORLDMAP_SETTINGS.opacity)
        local a = db().wmnoborder and 0 or 1
        if a == 0 then WorldMapFrameMiniBorderLeft:SetAlpha(0); WorldMapFrameMiniBorderRight:SetAlpha(0) end
        if not wmGrip then
            wmGrip = CdG.Grip(WM, 0.6, 2, function() return db().wmscale or 1 end, function(s) db().wmscale = s; Looks() end)
            wmGrip:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame, "BOTTOMRIGHT", 0, 0)
            wmGrip:SetFrameLevel(WorldMapButton:GetFrameLevel() + 30)
        end
        wmGrip:Show()
    else
        if wmGrip then wmGrip:Hide() end
        if db().wmnoblack then BlackoutWorld:Hide() else BlackoutWorld:Show() end
    end
    WorldMapButton:EnableMouse(not (win and db().wmnomouse))
    if PlayerArrowFrame and PlayerArrowFrame.SetModelScale and (db().arrowsize ~= 1 or arrowTouched) then
        arrowTouched = true
        PlayerArrowFrame:SetModelScale(db().arrowsize or 1)
    end
end

local switching
--- Aplica los ajustes del mapa de Blizzard. Fuera de combate: es un marco protegido.
function CdG.ApplyBlizzardMap()
    if not db() then return end
    Fog()
    if not Mine() then return end
    if InCombatLockdown() then CdG.mapPending = true return end
    CdG.mapPending = nil
    if db().wmwindow ~= Windowed() then
        local shown = WM:IsShown()
        if shown then HideUIPanel(WM) end
        switching = true
        if db().wmwindow then
            SetCVar("advancedWorldMap", 1); WorldMapFrame_ToggleAdvanced()
            SetCVar("miniWorldMap", 1); WorldMap_ToggleSizeDown()
        else
            SetCVar("miniWorldMap", 0); WorldMap_ToggleSizeUp()
        end
        switching = nil
        if shown then CdG.OpenBlizzardMap() end
    end
    Looks()
end
-- si el jugador usa el botón de Blizzard para agrandar o encoger, se respeta
local function SizeChanged()
    if switching or not Mine() then return end
    db().wmwindow = Windowed()
    Looks()
end
hooksecurefunc("WorldMap_ToggleSizeUp", SizeChanged)
hooksecurefunc("WorldMap_ToggleSizeDown", SizeChanged)
WM:HookScript("OnShow", function()
    if db() and db().wm and not MapsterDoes("InstanceMaps") then instBtn:Show() else instBtn:Hide() end
    if not InCombatLockdown() then Looks() end; Fog() end)

-- En combate, el marco de zonas de misión de Blizzard está protegido y arrastra a todo el mapa: abrirlo desde
-- un addon daría «acción bloqueada». Se aparta al empezar el combate y vuelve al terminar.
local blob = WorldMapBlobFrame
local away, wantShown, newScale
local function BlobAway()
    if away or CdG.Mapster() then return end
    away, wantShown, newScale = true, blob:IsShown() and true or false, nil
    blob:SetParent(nil); blob:ClearAllPoints(); blob:SetPoint("TOP", UIParent, "BOTTOM"); blob:Hide()
    blob.Show = function() wantShown = true end
    blob.Hide = function() wantShown = false end
    blob.SetScale = function(_, s) newScale = s end
end
local function BlobBack()
    if not away then return end
    away = nil
    blob.Show, blob.Hide, blob.SetScale = nil, nil, nil
    blob:SetParent(WM); blob:ClearAllPoints(); blob:SetPoint("TOPLEFT", WorldMapDetailFrame)
    blob:SetScale(newScale or WORLDMAP_SETTINGS.size)
    blob:SetFrameLevel(WorldMapDetailFrame:GetFrameLevel() + 1)
    blob.xRatio = nil
    if wantShown then blob:Show() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("WORLD_MAP_UPDATE")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(self, event)
    if event == "WORLD_MAP_UPDATE" then Fog()
    elseif event == "PLAYER_REGEN_DISABLED" then BlobAway()
    elseif event == "PLAYER_REGEN_ENABLED" then
        BlobBack()
        if CdG.mapPending then CdG.ApplyBlizzardMap() end
    elseif not self.done then
        -- un instante después de entrar: Mapster y los ajustes guardados de Blizzard ya están en su sitio
        self.wait = 1
        self:SetScript("OnUpdate", function(me, e)
            me.wait = me.wait - e
            if me.wait > 0 or not db() then return end
            me.done = true; me:SetScript("OnUpdate", nil)
            if db().wmwindow == nil then
                db().wmwindow = Windowed() and true or false
                if db().wmwindow then db().wmalpha = 1 - (WORLDMAP_SETTINGS.opacity or 0) end
            end
            CdG.ApplyBlizzardMap()
        end)
    end
end)
