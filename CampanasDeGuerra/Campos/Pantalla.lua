-- ============================================================================
-- Campañas de Guerra 8.1 - Piezas de Blizzard en los campos
--   * Mapa pequeño del campo (CdG.FieldMap): tamaño, versión estrecha, sin borde y que recuerde el sitio
--   * Marcador, barra de captura y asientos de vehículo: se pueden mover (CdG.Move)
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Bars = CdG.Bars
local function db() return Bars.DB() end
local round = function(x) return math.floor(x + 0.5) end

-- ---------------------------------------------------------------------------
-- Mapa pequeño del campo
-- ---------------------------------------------------------------------------
local Map = {}
CdG.FieldMap = Map
local orig, kind = {}, nil
local function remember(f) if not orig[f] then orig[f] = { w = f:GetWidth(), h = f:GetHeight(), p = { f:GetPoint() } } end return orig[f] end
local function put(f, dx, w)
    local o = remember(f)
    f:ClearAllPoints(); f:SetPoint(o.p[1], o.p[2], o.p[3], (o.p[4] or 0) + dx, o.p[5] or 0); f:SetWidth(w or o.w)
end
function Map.Apply()
    local map = BattlefieldMinimap; if not map then return end
    map:SetScale(db().mapscale)
    -- estrecho: fuera la primera y la última de las cuatro columnas de piezas (64 puntos cada una)
    local narrow = db().narrow and kind == "pvp"
    for i = 1, 12 do local t = _G["BattlefieldMinimap" .. i]; if t then if narrow and (i % 4 == 1 or i % 4 == 0) then t:Hide() else t:Show() end end end
    if BattlefieldMinimapBackground then put(BattlefieldMinimapBackground, narrow and 64 or 0, narrow and remember(BattlefieldMinimapBackground).w / 2 or nil) end
    for _, n in ipairs({ "BattlefieldMinimapCorner", "BattlefieldMinimapCloseButton" }) do local f = _G[n]; if f then put(f, narrow and -52 or 0) end end
    for _, n in ipairs({ "BattlefieldMinimapBackground", "BattlefieldMinimapCorner" }) do local f = _G[n]; if f then if db().hidemapborder then f:Hide() else f:Show() end end end
    if BattlefieldMinimapTab then map:ClearAllPoints(); map:SetPoint("TOPLEFT", BattlefieldMinimapTab, "BOTTOMLEFT", narrow and db().narrowanchorleft and -64 or 0, db().hidemapborder and 0 or -5) end
end
local function setup()
    local tab = BattlefieldMinimapTab
    if Map.ready or not tab then return end
    Map.ready = true
    if db().bgmapx then tab:ClearAllPoints(); tab:SetPoint("CENTER", UIParent, "BOTTOMLEFT", db().bgmapx, db().bgmapy) end
    hooksecurefunc(tab, "StopMovingOrSizing", function() local x, y = tab:GetCenter(); if x then db().bgmapx, db().bgmapy = round(x), round(y) end end)
end
function Map.Reset() db().bgmapx, db().bgmapy = nil, nil; if BattlefieldMinimapTab then BattlefieldMinimapTab:ClearAllPoints(); BattlefieldMinimapTab:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end end
function Map.Update(where, zone)
    kind = where
    local mode, inside = GetCVar("showBattlefieldMinimap"), where == "pvp" or zone == "LakeWintergrasp"
    if inside and mode ~= "0" then
        if not BattlefieldMinimap then LoadAddOn("Blizzard_BattlefieldMinimap") end
        if BattlefieldMinimap then setup(); BattlefieldMinimap:Show() end
        Map.opened = true
    elseif Map.opened then
        Map.opened = nil
        if BattlefieldMinimap and mode ~= "2" then BattlefieldMinimap:Hide() end
    end
    Map.Apply()
end

-- ---------------------------------------------------------------------------
-- Mover piezas: un cartel del tamaño de la pieza que se arrastra
-- ---------------------------------------------------------------------------
local PIECES = {
    score = { label = "Marcador", w = 220, h = 48, x = "sbx", y = "sby", frame = function() return WorldStateAlwaysUpFrame end, point = "TOP" },
    capture = { label = "Barra de captura", w = 173, h = 27, x = "cbx", y = "cby", point = "TOPRIGHT" },
    seat = { label = "Asientos del vehículo", w = 128, h = 128, x = "seatx", y = "seaty", frame = function() return VehicleSeatIndicator end, point = "TOPRIGHT" },
}
local busy
local function fix(p)
    if busy or not Bars.ready or not db()[p.x] then return end
    busy = true
    local x, y = db()[p.x], db()[p.y]
    if p == PIECES.score then local f = p.frame(); f:ClearAllPoints(); f:SetPoint("TOP", UIParent, "TOPLEFT", x, y)       -- desde arriba, para que no baje al cambiar de resolución
    elseif p == PIECES.seat then local f = p.frame(); f:ClearAllPoints(); f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x, y)
    else
        for i = 1, NUM_EXTENDED_UI_FRAMES or 0 do
            local f = _G["WorldStateCaptureBar" .. i]
            if f and f:IsShown() then f:ClearAllPoints(); f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x, y); y = y - f:GetHeight() end
        end
    end
    busy = nil
end
hooksecurefunc(WorldStateAlwaysUpFrame, "SetPoint", function() fix(PIECES.score) end)
hooksecurefunc(VehicleSeatIndicator, "SetPoint", function() fix(PIECES.seat) end)
hooksecurefunc("WorldStateAlwaysUpFrame_Update", function() fix(PIECES.capture) end)

--- Muestra el cartel para mover una pieza: score, capture o seat.
function CdG.Move(which)
    local p = PIECES[which]
    if not p.sign then
        local s = CreateFrame("Frame", nil, UIParent); p.sign = s
        s:SetWidth(p.w); s:SetHeight(p.h); s:SetFrameStrata("DIALOG"); s:SetMovable(true); s:EnableMouse(true); s:SetClampedToScreen(true); s:RegisterForDrag("LeftButton")
        s.bg = s:CreateTexture(nil, "BACKGROUND"); s.bg:SetAllPoints(); s.bg:SetTexture(0, 0, 0, 0.75)
        s.t = s:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); s.t:SetPoint("CENTER"); s.t:SetText(p.label .. "\nArrastra · clic derecho: listo")
        s:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then s:Hide() end end)
        s:SetScript("OnDragStart", s.StartMoving)
        s:SetScript("OnDragStop", function()
            s:StopMovingOrSizing()
            if which == "score" then db().sbx, db().sby = round((s:GetLeft() + s:GetRight()) / 2), round(s:GetTop() - UIParent:GetHeight()) else db()[p.x], db()[p.y] = round(s:GetRight()), round(s:GetTop()) end
            fix(p)
        end)
    end
    local s, f = p.sign, p.frame and p.frame()
    s:ClearAllPoints()
    if db()[p.x] then if which == "score" then s:SetPoint("TOP", UIParent, "TOPLEFT", db()[p.x], db()[p.y]) else s:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", db()[p.x], db()[p.y]) end
    elseif f and f:GetTop() then s:SetPoint(p.point, f, p.point) else s:SetPoint("CENTER", UIParent, "CENTER", 250, 0) end
    s:Show()
end
--- Devuelve las tres a su sitio de siempre (al recargar).
function CdG.MoveReset() for _, p in pairs(PIECES) do db()[p.x], db()[p.y] = nil, nil; if p.sign then p.sign:Hide() end end CdG.Print("Las piezas vuelven a su sitio al recargar (/reload).") end

-- ---------------------------------------------------------------------------
-- Arranque y ficha en Opciones de interfaz
-- ---------------------------------------------------------------------------
local ev = CreateFrame("Frame"); ev:RegisterEvent("PLAYER_LOGIN"); ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then if name == "Blizzard_BattlefieldMinimap" and Bars.ready then setup(); Map.Apply() end return end
    Bars.DB(); Bars.ready = true
    for _, k in ipairs({ "score", "seat", "capture" }) do fix(PIECES[k]) end
    if BattlefieldMinimap then setup() end
end)
local panel = CreateFrame("Frame"); panel.name = "Campañas de Guerra"
panel:SetScript("OnShow", function(s)
    s:SetScript("OnShow", nil)
    local t = s:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge"); t:SetPoint("TOPLEFT", 16, -16); t:SetText("Campañas de Guerra " .. (GetAddOnMetadata("CampanasDeGuerra", "Version") or ""))
    local d = s:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); d:SetPoint("TOPLEFT", 16, -44); d:SetText("Todo se ajusta en el Cuartel de Guerra (/campanas).")
    local b = CreateFrame("Button", nil, s, "UIPanelButtonTemplate"); b:SetWidth(160); b:SetHeight(24); b:SetPoint("TOPLEFT", 14, -72); b:SetText("Abrir los ajustes")
    b:SetScript("OnClick", function() HideUIPanel(InterfaceOptionsFrame); HideUIPanel(GameMenuFrame); CdG.OpenCommand() end)
end)
InterfaceOptions_AddCategory(panel)
CONFIGMODE_CALLBACKS = CONFIGMODE_CALLBACKS or {}
CONFIGMODE_CALLBACKS["Campañas de Guerra"] = function(action) if action == "ON" then Bars:Test(); if Bars.DB().loosebars then Bars:ToggleAnchor() end elseif action == "OFF" then Bars:Drop(function(t) return t.id:find("^prueba") end) end end
