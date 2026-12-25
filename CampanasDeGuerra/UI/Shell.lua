-- ============================================================================
-- Campañas de Guerra 8 - El Cuartel de Guerra
-- Una sola ventana para todo el addon, ordenada como se juega:
--   GUERRA   Parte de guerra · Mapa de campaña · Frentes · Operaciones
--   ACCIÓN   Arsenal · Campos y arenas
--   HONOR    Clasificación · Hoja de servicio
--   CUARTEL  Guía · Ajustes
-- A la izquierda, el estandarte de tu bando con la navegación y tu ficha de soldado;
-- arriba, el título de la página y el pulso de la guerra (dominación del mes y red).
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K = CdG.K
local FLAT = CdG.FLAT

local W, H, SIDE, HEAD = 1180, 740, 224, 74
local UI = { pages = {}, list = {} }
CdG.UI = UI
CdG.AUTHOR = "Creado por Don Arequipa - Líder de la Comunidad Wargames"

local GROUPS = {
    { "guerra", "Guerra" },
    { "accion", "Acción" },
    { "honor", "Honor" },
    { "cuartel", "Cuartel" },
}

local function db() return CdG.db end

-- ---------------------------------------------------------------------------
-- Ventana
-- ---------------------------------------------------------------------------
local M = CreateFrame("Frame", "CdGCuartel", UIParent)
UI.main = M
CdG.WarTable = M            -- nombre antiguo: la bandera del mundo se esconde con la ventana abierta
M:SetWidth(W); M:SetHeight(H)
M:SetPoint("CENTER")
M:SetFrameStrata("HIGH")
M:SetToplevel(true); M:SetClampedToScreen(true)
M:SetMovable(true); M:EnableMouse(true)
M:Hide()
table.insert(UISpecialFrames, "CdGCuartel")
CdG.Ornate(M, 0.97)

-- ---------------------------------------------------------------------------
-- Barra lateral: estandarte del bando, navegación y ficha del soldado
-- ---------------------------------------------------------------------------
local side = CreateFrame("Frame", nil, M)
side:SetPoint("TOPLEFT", 1, -3); side:SetPoint("BOTTOMLEFT", 1, 1); side:SetWidth(SIDE)
side.bg = side:CreateTexture(nil, "BACKGROUND"); side.bg:SetAllPoints(); side.bg:SetTexture(FLAT)
side.bg:SetVertexColor(C.panel[1], C.panel[2], C.panel[3], 0.96)
side.tint = side:CreateTexture(nil, "BORDER"); side.tint:SetAllPoints()
side.edge = side:CreateTexture(nil, "BORDER"); side.edge:SetTexture(FLAT); side.edge:SetWidth(1)
side.edge:SetPoint("TOPRIGHT"); side.edge:SetPoint("BOTTOMRIGHT")
side.edge:SetVertexColor(C.goldDark[1], C.goldDark[2], C.goldDark[3], 0.8)
-- el estandarte de tu bando, enorme y apagado detrás de la navegación
side.banner = side:CreateTexture(nil, "BORDER", nil, 1)
side.banner:SetWidth(170); side.banner:SetHeight(340); side.banner:SetPoint("BOTTOM", 0, 120)
side.banner:SetAlpha(0.10)
CdG.Skin(side, function(s)
    s.banner:SetTexture(CdG.theme.banner)
    CdG.Gradient(s.tint, "VERTICAL", CdG.theme.tint[1], CdG.theme.tint[2], CdG.theme.tint[3], 0.0, 0.55)
end)

local logo = CdG.Logo(side, 196); logo:SetPoint("TOP", 0, -4)
local motto = CdG.Text(side, 10, "muted"); motto:SetPoint("TOP", logo, "BOTTOM", 0, 8)
CdG.Skin(motto, function(t) t:SetText(CdG.theme.motto) end)

-- navegación
local nav = CreateFrame("Frame", nil, side)
nav:SetPoint("TOPLEFT", 0, -150); nav:SetPoint("RIGHT", 0, 0); nav:SetHeight(420)
UI.navBtns = {}
local function NavButton(p)
    local b = CreateFrame("Button", nil, nav)
    b:SetHeight(28); b:SetPoint("LEFT", 8, 0); b:SetPoint("RIGHT", -8, 0)
    b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetAllPoints()
    b.bar = b:CreateTexture(nil, "BORDER"); b.bar:SetTexture(FLAT); b.bar:SetWidth(3)
    b.bar:SetPoint("TOPLEFT"); b.bar:SetPoint("BOTTOMLEFT")
    b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetTexture(FLAT); b.hl:SetVertexColor(1, 1, 1, 0.05)
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetWidth(18); b.icon:SetHeight(18); b.icon:SetPoint("LEFT", 12, 0)
    b.icon:SetTexture(p.icon); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.text = CdG.Text(b, 12); b.text:SetPoint("LEFT", b.icon, "RIGHT", 9, 0); b.text:SetText(p.title)
    b.badge = CdG.Text(b, 10, "gold"); b.badge:SetPoint("RIGHT", -8, 0)
    b.page = p
    function b:Paint(on)
        if on then
            CdG.Gradient(self.sel, "HORIZONTAL", C.accent[1], C.accent[2], C.accent[3], 0.32, 0)
            self.bar:SetVertexColor(rgba(C.gold)); self.bar:Show()
            self.text:SetTextColor(rgba(C.gold))
        else
            self.sel:SetTexture(nil); self.bar:Hide()
            self.text:SetTextColor(rgba(C.text))
        end
    end
    b:SetScript("OnClick", function(self) UI.Open(self.page.key) end)
    if p.tip then CdG.Tip(b, p.title, p.tip, "ANCHOR_RIGHT") end
    return b
end

-- ficha del soldado (abajo)
local me = CreateFrame("Button", nil, side)
me:SetPoint("BOTTOMLEFT", 10, 34); me:SetPoint("BOTTOMRIGHT", -10, 34); me:SetHeight(92)
CdG.Inset(me, 0.75)
me.crest = CdG.Crest(me, 40); me.crest:SetPoint("TOPLEFT", 8, -8)
me.name = CdG.Text(me, 12); me.name:SetPoint("TOPLEFT", me.crest, "TOPRIGHT", 7, -3); me.name:SetPoint("RIGHT", -6, 0); me.name:SetJustifyH("LEFT")
me.rank = CdG.Text(me, 10, "gold"); me.rank:SetPoint("TOPLEFT", me.name, "BOTTOMLEFT", 0, -3)
me.glory = CdG.Progress(me, 6); me.glory:SetPoint("TOPLEFT", 8, -54); me.glory:SetPoint("TOPRIGHT", -8, -54)
me.res = CdG.Text(me, 10); me.res:SetPoint("BOTTOMLEFT", 8, 9); me.res:SetPoint("RIGHT", -8, 0); me.res:SetJustifyH("LEFT")
me:SetScript("OnClick", function() UI.Open("service") end)
CdG.Tip(me, "Tu hoja de servicio", function()
    local ch = CdG.char
    if not ch then return nil end
    local _, _, nextAt = CdG.RankFor(ch.glory or 0)
    return {
        format("Gloria: %d%s", ch.glory or 0, nextAt and format("  (siguiente rango con %d)", nextAt) or "  (rango máximo)"),
        "Monedas de guerra: minas, minar mineral allí y bajas. Sirven para el Arsenal.",
        "Madera: aserraderos. Con 500 donas +1% de dominación a tu bando.",
        { "Clic: abrir la hoja de servicio", 0.6, 0.6, 0.6 },
    }
end, "ANCHOR_RIGHT")

local credit = CdG.Text(side, 9, "muted"); credit:SetPoint("BOTTOM", 0, 12); credit:SetWidth(SIDE - 16)
credit:SetText("Creado por Don Arequipa\nLíder de la Comunidad Wargames")

-- ---------------------------------------------------------------------------
-- Cabecera: título de la página y pulso de la guerra
-- ---------------------------------------------------------------------------
local head = CreateFrame("Frame", nil, M)
head:SetPoint("TOPLEFT", SIDE + 1, -3); head:SetPoint("TOPRIGHT", -1, -3); head:SetHeight(HEAD)
head:EnableMouse(true)
head:RegisterForDrag("LeftButton")
head:SetScript("OnDragStart", function() M:StartMoving() end)
head:SetScript("OnDragStop", function() M:StopMovingOrSizing(); UI.SavePos() end)
head.line = head:CreateTexture(nil, "ARTWORK"); head.line:SetHeight(1)
head.line:SetPoint("BOTTOMLEFT", 16, 0); head.line:SetPoint("BOTTOMRIGHT", -16, 0)
CdG.Gradient(head.line, "HORIZONTAL", C.gold[1], C.gold[2], C.gold[3], 0.45, 0.05)
head.icon = head:CreateTexture(nil, "ARTWORK"); head.icon:SetWidth(36); head.icon:SetHeight(36); head.icon:SetPoint("LEFT", 20, 2)
head.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
head.iconBox = CreateFrame("Frame", nil, head); head.iconBox:SetPoint("TOPLEFT", head.icon, -1, 1); head.iconBox:SetPoint("BOTTOMRIGHT", head.icon, 1, -1)
CdG.Box(head.iconBox); head.iconBox:SetBackdropColor(0, 0, 0, 0); head.iconBox:SetBackdropBorderColor(rgba(C.goldDark))
head.title = CdG.Title(head, 26); head.title:SetPoint("TOPLEFT", head.icon, "TOPRIGHT", 12, 4)
head.sub = CdG.Text(head, 11, "muted"); head.sub:SetPoint("TOPLEFT", head.title, "BOTTOMLEFT", 1, -1)

local close = CdG.GlyphButton(head, "cerrar", 24); close:SetPoint("TOPRIGHT", -12, -10)
close:SetScript("OnClick", function() M:Hide() end)

-- dominación del mes
local dom = CreateFrame("Frame", nil, head)
dom:SetWidth(260); dom:SetHeight(44); dom:SetPoint("RIGHT", close, "LEFT", -26, -10)
dom.label = CdG.Label(dom, "Dominación del mes", "gold"); dom.label:SetPoint("TOPLEFT", 14, 0)
dom.left = CdG.Text(dom, 9, "muted"); dom.left:SetPoint("TOPRIGHT", -14, 0)
dom.bar = CdG.VersusBar(dom, 14); dom.bar:SetPoint("TOPLEFT", 16, -16); dom.bar:SetPoint("TOPRIGHT", -16, -16)
dom:EnableMouse(true)
CdG.Tip(dom, "Dominación territorial", {
    "Cada punto, fortaleza y frente ganado suma dominación a su bando. Se reinicia el día 1 de cada mes y los campeones pasan al Salón de la Fama.",
    "También se gana donando madera y ganando operaciones de mundo." })

-- red de jugadores con el addon
local net = CreateFrame("Frame", nil, head)
net:SetWidth(110); net:SetHeight(16); net:SetPoint("RIGHT", dom, "LEFT", -10, -8)
net.dot = net:CreateTexture(nil, "ARTWORK"); net.dot:SetTexture(CdG.MEDIA .. "dot"); net.dot:SetWidth(9); net.dot:SetHeight(9); net.dot:SetPoint("RIGHT")
net.text = CdG.Text(net, 10, "muted"); net.text:SetPoint("RIGHT", net.dot, "LEFT", -5, 0); net.text:SetJustifyH("RIGHT")
net:EnableMouse(true)
CdG.Tip(net, "Red de Campañas de Guerra", function()
    return { format("%d jugadores con el addon en los últimos 10 min.", CdG.Peers()),
        CdG.SyncChannelId() and "Canal oculto conectado." or "Canal oculto sin conectar (solo hermandad y grupo).",
        { "Si ves datos viejos, pulsa «Sincronizar» en el Parte de guerra.", 0.6, 0.6, 0.6 } }
end)

-- ---------------------------------------------------------------------------
-- Contenido y páginas
-- ---------------------------------------------------------------------------
local content = CreateFrame("Frame", nil, M)
content:SetPoint("TOPLEFT", SIDE + 18, -HEAD - 14); content:SetPoint("BOTTOMRIGHT", -18, 16)
UI.content = content
UI.CW, UI.CH = W - SIDE - 36, H - HEAD - 30

--- Registra una página: { key, group, order, title, icon, sub, tip, build(p, f), refresh(p), tick, open(p, ...) }
function UI.Page(def)
    UI.pages[def.key] = def
    table.insert(UI.list, def)
    function def:Action(text, icon, fn, w)
        self.actions = self.actions or {}
        local b = CdG.WarButton(head, text, icon, w or 130, 26)
        b:Hide()
        b:SetScript("OnClick", fn)
        table.insert(self.actions, b)
        return b
    end
    return def
end

local function LayoutNav()
    table.sort(UI.list, function(a, b)
        local ga, gb = 0, 0
        for i, g in ipairs(GROUPS) do if g[1] == a.group then ga = i end; if g[1] == b.group then gb = i end end
        if ga ~= gb then return ga < gb end
        return (a.order or 0) < (b.order or 0)
    end)
    local y, last = 0, nil
    for _, p in ipairs(UI.list) do
        if p.group ~= last then
            last = p.group
            local name
            for _, g in ipairs(GROUPS) do if g[1] == p.group then name = g[2] end end
            local h = CdG.Header(nav, name or "")
            h:SetPoint("TOPLEFT", 8, -y - 6); h:SetPoint("RIGHT", -8, 0)
            y = y + (y == 0 and 22 or 30)
        end
        local b = NavButton(p)
        b:SetPoint("TOP", 0, -y)
        UI.navBtns[p.key] = b
        y = y + 29
    end
end

local function Build(p)
    if p.frame then return end
    p.frame = CreateFrame("Frame", nil, content)
    p.frame:SetAllPoints()
    p.frame:Hide()
    if p.build then
        local ok, err = pcall(p.build, p, p.frame)
        if not ok then CdG.Print("|cffff5555Error al crear la página " .. p.title .. ":|r " .. tostring(err)) end
    end
end

function UI.Refresh()
    local p = UI.current
    if not p or not M:IsShown() or not CdG.db then return end
    if p.refresh then
        local ok, err = pcall(p.refresh, p)
        if not ok and not p.warned then p.warned = true; CdG.Print("|cffff5555Error en " .. p.title .. ":|r " .. tostring(err)) end
    end
end

function UI.Open(key, ...)
    local p = UI.pages[key or ""] or UI.pages[UI.last or "war"] or UI.list[1]
    if not p then return end
    if not M:IsShown() then UI.opening = true; M:Show(); UI.opening = nil end
    if UI.current and UI.current ~= p then
        if UI.current.frame then UI.current.frame:Hide() end
        for _, b in ipairs(UI.current.actions or {}) do b:Hide() end
        if UI.current.close then pcall(UI.current.close, UI.current) end
    end
    UI.current, UI.last = p, p.key
    Build(p)
    head.title:SetText(p.title)
    head.sub:SetText(p.sub or "")
    head.icon:SetTexture(p.icon)
    for k, b in pairs(UI.navBtns) do b:Paint(k == p.key) end
    -- botones de la página en la cabecera, a la izquierda del indicador de red
    local x = nil
    for i = #(p.actions or {}), 1, -1 do
        local b = p.actions[i]
        b:ClearAllPoints()
        if x then b:SetPoint("RIGHT", x, "LEFT", -6, 0) else b:SetPoint("RIGHT", net, "LEFT", -16, 8) end
        x = b
        b:Show()
    end
    if p.actions and #p.actions > 0 then net:Hide() else net:Show() end
    p.frame:Show()
    if p.open then pcall(p.open, p, ...) end
    UI.Refresh()
end
function UI.Toggle(key)
    if M:IsShown() and (not key or (UI.current and UI.current.key == key)) then M:Hide() else UI.Open(key) end
end
CdG.OpenCuartel = UI.Open
CdG.ToggleCuartel = UI.Toggle

-- ---------------------------------------------------------------------------
-- Pulso: cabecera y ficha cada segundo; la página si lo pide
-- ---------------------------------------------------------------------------
local function Pulse()
    if not CdG.db or not CdG.char then return end
    local a, h = CdG.Domination()
    dom.bar:SetScore(a, h, "%.1f%%  -  %.1f%%")
    dom.left:SetText("reinicio en " .. CdG.Countdown(CdG.SeasonLeft()))
    local peers = CdG.Peers()
    net.dot:SetVertexColor(rgba(peers > 0 and C.good or (CdG.SyncChannelId() and C.gold or C.bad)))
    net.text:SetText(peers > 0 and format("%d en red", peers) or (db().sync and "buscando red..." or "sin sincronía"))
    local ch = CdG.char
    me.crest:SetFaction(CdG.myFK)
    local _, class = UnitClass("player")
    local cc = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    me.name:SetText(CdG.myName or UnitName("player") or "")
    if cc then me.name:SetTextColor(cc.r, cc.g, cc.b) end
    local idx, _, nextAt = CdG.RankFor(ch.glory or 0)
    me.rank:SetText(format("Rango %d · %s", ch.rank or idx, CdG.RANKS[ch.rank or idx][2]))
    local cur = CdG.RANKS[idx][1]
    me.glory:SetValue(nextAt and ((ch.glory or 0) - cur) / (nextAt - cur) or 1, C.gold)
    me.res:SetText(format("|TInterface\\Icons\\INV_Misc_Coin_02:12:12:0:0:64:64:5:59:5:59|t %d/%d    |TInterface\\Icons\\INV_TradeskillItem_01:12:12:0:0:64:64:5:59:5:59|t %d",
        ch.coins or 0, CdG.MAX_COINS, ch.wood or 0))
    for k, b in pairs(UI.navBtns) do
        local p = UI.pages[k]
        local v = p.badge and p.badge(p)
        b.badge:SetText(v or "")
    end
end
UI.Pulse = Pulse

local acc, slow = 0, 0
M:SetScript("OnUpdate", function(_, e)
    acc = acc + e
    if acc < 1 then return end
    slow = slow + acc; acc = 0
    Pulse()
    local p = UI.current
    if p and p.tick and slow >= p.tick then slow = 0; UI.Refresh() end
end)
local throttle = 0
CdG.OnChange(function()
    if not M:IsShown() then return end
    local t = GetTime()
    if t - throttle < 0.5 then return end
    throttle = t
    UI.Refresh()
end)

-- ---------------------------------------------------------------------------
-- Tamaño, sitio y transparencia (se recuerdan; nunca se sale de la pantalla)
-- ---------------------------------------------------------------------------
function UI.SavePos()
    local k = M:GetEffectiveScale() / UIParent:GetEffectiveScale()
    db().wtpos = { M:GetLeft() * k, M:GetTop() * k }
end
function UI.Place()
    if not CdG.db then return end
    CdG.Fit(M, function() return db().wtscale or 1 end, 0)
    local p, s = db().wtpos, M:GetScale()
    M:ClearAllPoints()
    if p then M:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1] / s, p[2] / s) else M:SetPoint("CENTER", 0, 10) end
    M:SetAlpha(db().wtalpha or 1)
end
CdG.PlaceWarTable = UI.Place
M.OnFit = UI.Place
local grip = CdG.Grip and CdG.Grip(M, 0.5, 1.6, function() return db().wtscale or 1 end, function(s)
    if not db().wtpos then UI.SavePos() end
    db().wtscale = s; UI.Place()
end)
if grip then grip:SetPoint("BOTTOMRIGHT", -4, 4); grip:SetFrameLevel(M:GetFrameLevel() + 60) end

M:SetScript("OnShow", function()
    if not CdG.db then M:Hide(); return end
    UI.Place()
    Pulse()
    if not UI.opening then UI.Open(UI.last or "war") end
    PlaySound("igCharacterInfoOpen")
end)
M:SetScript("OnHide", function()
    if UI.current and UI.current.close then pcall(UI.current.close, UI.current) end
    PlaySound("igCharacterInfoClose")
end)

-- ---------------------------------------------------------------------------
-- Nombres antiguos (otros módulos y macros de los jugadores los usan)
-- ---------------------------------------------------------------------------
local OLD_TABS = { campaign = "map", events = "mini", quests = "war" }
function CdG.ToggleWarTable(tab) UI.Toggle(OLD_TABS[tab or ""] or tab) end
function CdG.TogglePanel() UI.Toggle() end
CdG.OnLogin = function() end
function CdG.ShowLeaderboard() UI.Toggle("ranking") end
function CdG.ShowFame() UI.Open("ranking", "fame") end
function CdG.ShowGuide() UI.Toggle("guide") end
function CdG.ShowExport() UI.Open("service", "export") end
function CdG.ToggleArsenal() UI.Toggle("arsenal") end
function CdG.TogglePvP(cat) if cat then UI.Open("pvp", cat) else UI.Toggle("pvp") end end

-- el mapa del mundo de Blizzard se sigue pudiendo abrir a mano
function CdG.OpenBlizzardMap() M:Hide(); ShowUIPanel(WorldMapFrame) end
CdG.AllowBlizzardMap = function() end

-- ---------------------------------------------------------------------------
-- Botón del minimapa
-- ---------------------------------------------------------------------------
local mm = CreateFrame("Button", "CdGMinimapButton", Minimap)
mm:SetWidth(31); mm:SetHeight(31)
mm:SetFrameStrata("MEDIUM"); mm:SetFrameLevel(8)
mm:RegisterForClicks("LeftButtonUp", "RightButtonUp")
mm:RegisterForDrag("LeftButton")
mm:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local mmIcon = mm:CreateTexture(nil, "BACKGROUND")
mmIcon:SetWidth(24); mmIcon:SetHeight(24); mmIcon:SetPoint("CENTER", -1, 1)
CdG.Skin(mmIcon, function(t) t:SetTexture(CdG.theme.medal) end)
local mmBorder = mm:CreateTexture(nil, "OVERLAY")
mmBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
mmBorder:SetWidth(53); mmBorder:SetHeight(53); mmBorder:SetPoint("TOPLEFT")
local function PlaceMM()
    local a = math.rad((CampanasDB and CampanasDB.mmangle) or 200)
    mm:ClearAllPoints()
    mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
end
mm:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local s = Minimap:GetEffectiveScale()
        CampanasDB = CampanasDB or {}
        CampanasDB.mmangle = math.deg(math.atan2(cy / s - my, cx / s - mx))
        PlaceMM()
    end)
end)
mm:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
mm:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
        K.Menu({
            { "Parte de guerra", function() UI.Open("war") end, "Interface\\Icons\\INV_BannerPVP_02" },
            { "Mapa de campaña", function() UI.Open("map") end, "Interface\\Icons\\INV_Misc_Map_01" },
            { "Arsenal", function() UI.Open("arsenal") end, "Interface\\Icons\\INV_Misc_Bomb_05" },
            { "Campos y arenas", function() UI.Open("pvp") end, "Interface\\Icons\\Achievement_BG_winWSG" },
            { "Clasificación", function() UI.Open("ranking") end, "Interface\\Icons\\INV_Misc_Book_09" },
            { "Ajustes", function() UI.Open("settings") end, "Interface\\Icons\\INV_Misc_Gear_01" },
        }, "Campañas de Guerra")
    else
        UI.Toggle()
    end
end)
mm:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Campañas de Guerra", C.gold[1], C.gold[2], C.gold[3])
    if CdG.db then
        local a, h = CdG.Domination()
        GameTooltip:AddLine(format("Dominación: |cff4a8cff%.0f%%|r - |cffff4033%.0f%%|r", a, h), 1, 1, 1)
        local names = {}
        for _, e in ipairs(CdG.FeaturedList()) do if e.state == "war" then names[#names + 1] = e.front.short or e.front.name end end
        if #names > 0 then GameTooltip:AddLine("En guerra: " .. table.concat(names, ", "), 0.36, 0.86, 0.48, true) end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Clic: Cuartel de Guerra", 1, 1, 1)
    GameTooltip:AddLine("Clic derecho: ir a una sección", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Arrastrar: mover el botón", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end)
mm:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- botón en el mapa de Blizzard: abre el mapa de campaña en la zona que estás mirando
local wmBtn = CdG.WarButton(WorldMapFrame, "Cuartel de Guerra", "Interface\\Icons\\INV_Sword_27", 160, 26)
wmBtn:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame, "BOTTOMRIGHT", -8, 8)
wmBtn:SetFrameLevel(WorldMapDetailFrame:GetFrameLevel() + 20)
wmBtn.tip = "Abre el mapa de campaña de Campañas de Guerra en esta zona."
wmBtn:SetScript("OnClick", function()
    local map = GetMapInfo()
    local level = map and CdG.CurrentFloor and CdG.CurrentFloor(map)
    HideUIPanel(WorldMapFrame)
    UI.Open("map", map, level)
end)

-- ---------------------------------------------------------------------------
-- Comandos
-- ---------------------------------------------------------------------------
local function Status()
    local fr = CdG.current
    if not fr then
        local names = {}
        for _, e in ipairs(CdG.FeaturedList()) do if e.state == "war" or e.state == "counter" then names[#names + 1] = e.front.name end end
        return CdG.Print("No estás en ningún frente. En guerra ahora: |cffffcc55" .. table.concat(names, ", ") .. "|r.")
    end
    local a, h, n = CdG.FrontScore(fr)
    local obj, dist = CdG.NextObjective(fr)
    CdG.Print(format("%s: |cff4a8cff%d Alianza|r · |cffff4033%d Horda|r · %d puntos. %s", fr.name, a, h, n, (CdG.FrontStateText(fr))))
    if obj then CdG.Print(format("Siguiente objetivo: |cffffcc55%s|r%s", obj.name, dist and format(" (~%d metros)", dist) or "")) end
    local S = CdG.Engine.state
    if S.node then CdG.Print(format("Estás en %s: %s", S.node.name, S.status)) end
end

local PAGES = {
    [""] = "toggle", show = "war", panel = "war", parte = "war", mapa = "map", map = "map", frentes = "fronts",
    eventos = "mini", minieventos = "mini", minis = "mini", operaciones = "ops", arsenal = "arsenal", acciones = "arsenal", jcj = "pvp", campos = "pvp",
    lb = "ranking", clasificacion = "ranking", ["clasificación"] = "ranking", fama = "ranking",
    hoja = "service", servicio = "service", exportar = "service", export = "service",
    guia = "guide", ["guía"] = "guide", guide = "guide",
    mando = "settings", ajustes = "settings", config = "settings", opciones = "settings", mapas = "settings",
}
local function Slash(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local cmd = msg:match("^(%S*)")
    local page = PAGES[cmd]
    if page == "toggle" then UI.Toggle()
    elseif cmd == "caso" then UI.Open("mini", "caso")
    elseif cmd == "fama" then UI.Open("ranking", "fame")
    elseif cmd == "exportar" or cmd == "export" then UI.Open("service", "export")
    elseif cmd == "mapas" then UI.Open("settings", "maps")
    elseif page then UI.Open(page)
    elseif cmd == "estado" or cmd == "status" then Status()
    elseif cmd == "sync" then CdG.RequestSync(); CdG.Print("Pidiendo el estado de la campaña...")
    elseif cmd == "general" then CdG.ToggleGeneral()
    elseif cmd == "llamada" then CdG.CallToArms()
    elseif cmd == "bengala" then CdG.UseAction("flare")
    elseif cmd == "ruta" then CdG.UseAction("route")
    elseif cmd == "paga" then CdG.UseAction("pay")
    elseif cmd == "parte" then CdG.UseAction("report")
    elseif cmd == "bandera" or cmd == "circulo" or cmd == "círculo" then CdG.ToggleFlag()
    elseif cmd == "barras" then CdG.Bars:Test()
    elseif cmd == "aviso" then CdG.Field.Call(msg:match("^%S+%s+(%S+)") or "ayuda")
    elseif cmd == "correo" then
        local what = msg:match("^%S+%s+(%S+)")
        if what == "soltar" then CdG.Courier.Drop() elseif what == "abandonar" then CdG.Courier.Abandon() else UI.Open("mail") end
    elseif cmd == "sanadores" then CdG.Field.TellHealers()
    elseif cmd == "vista" then
        local order = { full = "compact", compact = "hidden", hidden = "full" }
        CdG.db.mapmode = order[CdG.db.mapmode] or "full"
        local names = { full = "completo", compact = "compacto", hidden = "oculto" }
        CdG.Print("Campaña en el mapa de Blizzard: " .. names[CdG.db.mapmode] .. ".")
        CdG.UpdateMapPins()
    elseif cmd == "pos" then
        local map, x, y = CdG.PlayerPos()
        if map and x then CdG.Print(format("Mapa |cffffcc55%s|r  x = %.3f  y = %.3f  (%s)", map, x, y, GetSubZoneText() ~= "" and GetSubZoneText() or GetZoneText()))
        else CdG.Print("Sin posición (¿estás en una instancia o con el mapa abierto en otra zona?).") end
    else
        CdG.Print("|cffffcc55/campanas|r abre el Cuartel de Guerra. Secciones: parte, mapa, frentes, minieventos, caso, operaciones, arsenal, jcj, lb, fama, hoja, guia, ajustes. "
            .. "Otros: estado, sync, general, llamada, bengala, ruta, paga, parte, bandera, barras, correo, aviso 3, sanadores, vista, pos.")
    end
end

-- letra, barras y escala de todo el addon (UI/Letra.lua): CampanasDB.letra. Se elige en Ajustes > Mapa y pantalla
local LT = CdG.Letra
if LT then
    LT.hayBarras = true
    LT:Init(function() CampanasDB = CampanasDB or {}; CampanasDB.letra = CampanasDB.letra or {}; return CampanasDB.letra end)
    LT.escalaPropia = { leer = function() return CdG.db and CdG.db.wtscale or 1 end, poner = function(v) if CdG.db then CdG.db.wtscale = v; UI.Place() end end }
    LT.onChange = function() if CdG.Bars then CdG.Bars:Restyle() end end
    for _, n in ipairs({ "CdGCuartel", "CdGFrontStatus", "CdGEventHUD", "CdGCaptureHUD", "CdGMiniHUD", "CdGCourierHUD", "CdGCallouts", "CdGBoard", "CdGBarDock", "CdGMenu", "CdGRouteArrow", "CdGRelato" }) do LT:Add(n) end
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function()
    PlaceMM()
    LayoutNav()
    SlashCmdList.CDGCUARTEL = Slash
    SLASH_CDGCUARTEL1, SLASH_CDGCUARTEL2, SLASH_CDGCUARTEL3 = "/campanas", "/cdg", "/cuartel"
    SlashCmdList.CDGCAMPANAS = Slash
    SLASH_CDGCAMPANAS1 = "/ov"
    SlashCmdList.CDGMINI = function(m) if (m or ""):lower():find("dejar") then CdG.Mini.Quit() else UI.Toggle("mini") end end
    SLASH_CDGMINI1, SLASH_CDGMINI2 = "/minieventos", "/mini"
    if CdG.DockUpdate then CdG.DockUpdate() end
end)

-- la guía al entrar al juego (se quita en la propia guía o en Ajustes)
do
    local f, wait = CreateFrame("Frame"), nil
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function() wait = 6 end)
    f:SetScript("OnUpdate", function(self, e)
        if not wait then return end
        wait = wait - e
        if wait > 0 then return end
        wait = nil
        self:SetScript("OnUpdate", nil)
        if CdG.db and CdG.db.guidelogin ~= false and not M:IsShown() then UI.Open("guide") end
    end)
end
