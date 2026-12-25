-- ============================================================================
-- Campañas de Guerra 8.1 - Barras de tiempo (CdG.Bars)
-- Cada temporizador es una ficha { id, text, left, total, color, icon... }; los marcos se reciclan y se ordenan
-- por lo que falta. Viven dentro del «Seguimiento de guerra» o sueltas, colgadas de su propia ancla.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local LSM = LibStub("LibSharedMedia-3.0")
local FLAT, SKIN = "Interface\\Buttons\\WHITE8X8", "Interface\\AddOns\\CampanasDeGuerra\\media\\skin\\"
LSM:Register("statusbar", "Campañas Plano", FLAT)
LSM:Register("statusbar", "Campañas Relieve", SKIN .. "barra")

local Bars = { live = {}, order = {}, pool = {} }
CdG.Bars = Bars
local floor, max, min, sort = math.floor, math.max, math.min, table.sort
local db

local DEFAULTS = {
    av = true, avquest = true, ab = true, wsg = true, arena = true, eots = true, winter = true, ioc = true, sota = true,
    port = true, wait = true, healers = true, callouts = true, needs = true, board = true,
    mapscale = 1.3, narrow = true, hidemapborder = false,
    texture = "Campañas Plano", border = true, fontflags = "OUTLINE", bgalpha = 0.55, width = 220, height = 18, inset = 1, spacing = 2,
    mainup = false, reverse = false, fill = false, iconpos = "<-", timepos = "<-", font = "Friz Quadrata TT", fontsize = 10,
    colors = { alliance = { r = 0.25, g = 0.55, b = 1, a = 1 }, horde = { r = 1, g = 0.25, b = 0.20, a = 1 }, info1 = { r = 0.55, g = 0.55, b = 0.60, a = 1 },
        info2 = { r = 0.98, g = 0.78, b = 0.30, a = 1 }, font = { r = 1, g = 1, b = 1, a = 1 }, spark = { r = 1, g = 1, b = 1, a = 1 } },
}
local function fillIn(t, def)
    for k, v in pairs(def) do
        if type(v) == "table" then if type(t[k]) ~= "table" then t[k] = {} end; fillIn(t[k], v) elseif t[k] == nil then t[k] = v end
    end
    return t
end
--- Los ajustes: los de la cuenta o los de este personaje si los tiene propios.
function Bars.DB()
    if not db then CampanasDB = CampanasDB or {}; db = fillIn(CampanasCharDB or CampanasDB, DEFAULTS) end
    return db
end

-- ---------------------------------------------------------------------------
-- Ancla propia (solo si las barras van sueltas)
-- ---------------------------------------------------------------------------
local anchor = CreateFrame("Frame", "CdGBarAnchor", UIParent)
Bars.anchor = anchor
anchor:SetWidth(220); anchor:SetHeight(16); anchor:SetPoint("CENTER", 200, -100); anchor:SetMovable(true); anchor:SetClampedToScreen(true)
local grip = CreateFrame("Frame", nil, anchor); grip:SetAllPoints(); grip:EnableMouse(true); grip:RegisterForDrag("LeftButton"); grip:Hide()
grip.bg = grip:CreateTexture(nil, "BACKGROUND"); grip.bg:SetAllPoints(); grip.bg:SetTexture(0, 0, 0, 0.75)
grip.text = grip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); grip.text:SetPoint("CENTER"); grip.text:SetText("Barras: arrástrame")
grip:SetScript("OnDragStart", function() anchor:StartMoving() end)
grip:SetScript("OnDragStop", function()
    anchor:StopMovingOrSizing()
    local p, _, rp, x, y = anchor:GetPoint()
    db.barpos = { p, rp, floor(x + 0.5), floor(y + 0.5) }
end)
function Bars:ToggleAnchor() if grip:IsShown() then grip:Hide() else grip:Show() end end
--- Cuelga las barras de un marco (el seguimiento) o, sin marco, de su sitio propio.
function Bars:Attach(frame, x, y)
    anchor:ClearAllPoints()
    if frame then anchor:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y + anchor:GetHeight()); grip:Hide()
    else local p = self.DB().barpos; if p then anchor:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else anchor:SetPoint("CENTER", UIParent, "CENTER", 200, -100) end end
end

-- ---------------------------------------------------------------------------
-- El marco de una barra
-- ---------------------------------------------------------------------------
local function clock(s)
    if s < 60 then return ("%d"):format(max(0, s)) elseif s < 600 then return ("%d:%02d"):format(s / 60, s % 60)
    elseif s < 3600 then return ("%d m"):format(s / 60) end
    return ("|cffb0b0b0%d:%02d h|r"):format(s / 3600, (s % 3600) / 60)
end
local function paint(b, left)
    local t = b.timer
    local part = max(0, min(1, left / t.total)); if db.fill then part = 1 - part end
    local w = max(0.01, part * b.room)
    b.fill:SetWidth(w)
    if db.reverse then b.fill:SetTexCoord(1 - part, 1, 0, 1) else b.fill:SetTexCoord(0, part, 0, 1) end
    b.time:SetText(clock(left))
    -- últimos segundos: late; acabada: se apaga
    if left > 10 then b:SetAlpha(1) elseif left > 0 then b:SetAlpha((left % 1 > 0.5) and 1 or 0.65) else b:SetAlpha(t.keep and 0.7 or max(0.1, 1 + left / 1.5)) end
end
local function tick(b, el)
    b.wait = b.wait - el
    if b.wait > 0 then return end
    local t = b.timer
    local left = t.finish - GetTime()
    b.wait = left < 10 and 0.05 or t.total < 300 and 0.1 or 0.4
    paint(b, left)
    if t.each then t.each(left) end
    if left > 0 then return end
    if not t.ended then t.ended = true; if t.done then t.done() end end
    if Bars.live[t.id] == t and left < -(t.keep or 1.5) then Bars:Stop(t.id) end
end
local function click(b, button)
    local t = b.timer
    if button == "RightButton" and not IsControlKeyDown() then CdG.ShowBarMenu(t.id)
    elseif button == "RightButton" then Bars:Act("cancel", t.id)
    elseif IsShiftKeyDown() then Bars:Act("say", t.id)
    elseif IsControlKeyDown() then Bars:Act(t.queue and "enter" or "bg", t.id) end
end
local function build()
    local b = CreateFrame("Button", nil, UIParent); b:Hide(); b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", click); b:SetScript("OnUpdate", tick)
    b.back = b:CreateTexture(nil, "BACKGROUND"); b.fill = b:CreateTexture(nil, "BORDER"); b.icon = b:CreateTexture(nil, "ARTWORK")
    b.gloss = b:CreateTexture(nil, "ARTWORK"); b.gloss:SetTexture(FLAT); b.gloss:SetPoint("TOPLEFT", b.back); b.gloss:SetPoint("TOPRIGHT", b.back)
    b.gloss:SetGradientAlpha("VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.12)
    b.spark = b:CreateTexture(nil, "OVERLAY"); b.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark"); b.spark:SetBlendMode("ADD"); b.spark:SetWidth(16)
    b.edge = CreateFrame("Frame", nil, b); b.edge:SetPoint("TOPLEFT", -1, 1); b.edge:SetPoint("BOTTOMRIGHT", 1, -1); b.edge:SetBackdrop({ edgeFile = FLAT, edgeSize = 1 })
    b.words = CreateFrame("Frame", nil, b); b.words:SetAllPoints(); b.words:SetFrameLevel(b:GetFrameLevel() + 2)
    b.name = b.words:CreateFontString(nil, "OVERLAY"); b.name:SetJustifyH("LEFT"); b.time = b.words:CreateFontString(nil, "OVERLAY"); b.time:SetJustifyH("RIGHT")
    return b
end
local function place(tex, point, rel, relPoint, x, y) tex:ClearAllPoints(); tex:SetPoint(point, rel, relPoint, x or 0, y or 0) end
local function dress(b)
    local t, w, h, gap = b.timer, db.width, db.height, db.inset
    local thick = db.altstyle and max(3, floor(h / 4)) or h
    local iw = db.iconpos == "X" and 0 or h
    local right = db.iconpos == "->"
    b:SetWidth(w); b:SetHeight(h); b:EnableMouse(not db.lockbar)
    -- carril, relleno e icono
    b.back:SetWidth(w - iw); b.back:SetHeight(thick); place(b.back, right and "BOTTOMLEFT" or "BOTTOMRIGHT", b, right and "BOTTOMLEFT" or "BOTTOMRIGHT")
    b.gloss:SetHeight(max(1, thick / 2))
    if iw > 0 then b.icon:Show(); b.icon:SetWidth(h); b.icon:SetHeight(h); place(b.icon, right and "RIGHT" or "LEFT", b, right and "RIGHT" or "LEFT") else b.icon:Hide() end
    b.room = max(1, w - iw - 2 * gap)
    b.fill:SetHeight(max(0.5, thick - 2 * gap)); b.spark:SetHeight(thick * 2.2)
    if db.reverse then place(b.fill, "RIGHT", b.back, "RIGHT", -gap); place(b.spark, "CENTER", b.fill, "LEFT") else place(b.fill, "LEFT", b.back, "LEFT", gap); place(b.spark, "CENTER", b.fill, "RIGHT") end
    -- textos
    local e = CdG.Letra and CdG.Letra.DB() or {}      -- lo elegido para todo el addon manda; si no, lo de las barras
    local size = db.fontsize * (e.letra or 1)
    local font, lift, tw = (e.font or "") ~= "" and e.font or LSM:Fetch("font", db.font), db.altstyle and h / 2 or 0, size * 3.4
    for _, s in ipairs({ b.name, b.time }) do s:SetFont(font, size, db.fontflags or ""); s:SetTextColor(db.colors.font.r, db.colors.font.g, db.colors.font.b, db.colors.font.a); s:SetShadowOffset(1, -1); s:SetShadowColor(0, 0, 0) end
    b.time:SetWidth(tw); b.name:SetHeight(size + 4); b.name:SetWidth(max(10, w - iw - tw - 12))
    if db.timepos == "->" then place(b.name, "LEFT", b.back, "LEFT", 4, lift); place(b.time, "RIGHT", b.back, "RIGHT", -4, lift)
    else place(b.time, "LEFT", b.back, "LEFT", 0, lift); place(b.name, "LEFT", b.back, "LEFT", tw + 6, lift) end
    -- colores
    local tex, c, s = (e.barra or "") ~= "" and e.barra or LSM:Fetch("statusbar", db.texture), db.colors[t.color] or db.colors.info1, db.colors.spark
    b.back:SetTexture(tex); b.fill:SetTexture(tex); b.fill:SetVertexColor(c.r, c.g, c.b, c.a or 1); b.back:SetVertexColor(c.r * 0.3, c.g * 0.3, c.b * 0.3, db.bgalpha); b.spark:SetVertexColor(s.r, s.g, s.b, (s.a or 1) * 0.8)
    if db.border then local e = CdG.C and CdG.C.border or { 0, 0, 0 }; b.edge:Show(); b.edge:SetBackdropBorderColor(e[1], e[2], e[3], 1) else b.edge:Hide() end
    -- icono: una textura o el número de un icono del mapa
    if type(t.icon) == "number" then b.icon:SetTexture("Interface\\Minimap\\POIIcons"); b.icon:SetTexCoord(WorldMap_GetPOITextureCoords(t.icon))
    else b.icon:SetTexture(t.icon or "Interface\\Icons\\INV_Misc_PocketWatch_01"); b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
    b.name:SetText(t.text); b.wait = 0
end
local function stack()
    wipe(Bars.order)
    for _, t in pairs(Bars.live) do Bars.order[#Bars.order + 1] = t end
    sort(Bars.order, function(a, b) if a.finish ~= b.finish then return a.finish < b.finish end return a.id < b.id end)
    local up = db.mainup and db.loosebars
    for i, t in ipairs(Bars.order) do
        local step = (i - 1) * (db.height + db.spacing)
        t.bar:ClearAllPoints()
        if up then t.bar:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, step + db.spacing) else t.bar:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -step) end
    end
    if CdG.DockUpdate then CdG.DockUpdate() end
end

-- ---------------------------------------------------------------------------
-- Uso
-- ---------------------------------------------------------------------------
--- t: id, text, left, total, color (alliance, horde, info1, info2), icon, queue (nº de cola), group ("reloj": lo enseña ya la lista), field (se borra al
--- salir del campo), keep (segundos que se queda al acabar), done(), each(falta)
function Bars:Start(t)
    self.DB()
    if not t.left or t.left <= 0 then return end
    if t.group == "reloj" and CdG.TrackerShowsTimers and CdG.TrackerShowsTimers() then return end
    local old = self.live[t.id]
    t.text, t.total, t.finish = t.text or t.id, max(t.total or t.left, t.left), GetTime() + t.left
    t.bar = old and old.bar or table.remove(self.pool) or build()
    t.bar.timer = t; self.live[t.id] = t
    dress(t.bar); t.bar:Show(); stack()
    return t
end
function Bars:Stop(id)
    local t = self.live[id]; if not t then return end
    self.live[id] = nil; t.bar:Hide(); table.insert(self.pool, t.bar); stack()
end
function Bars:Get(id) return self.live[id] end
function Bars:Left(id) local t = self.live[id]; return t and max(0, t.finish - GetTime()) end
function Bars:Count() return #self.order end
--- Quita las que cumplan la condición.
function Bars:Drop(test) for id, t in pairs(self:Copy()) do if test(t) then self:Stop(id) end end end
function Bars:Copy() local c = {}; for k, v in pairs(self.live) do c[k] = v end return c end
--- Repinta todo con los ajustes de ahora.
function Bars:Restyle() self.DB(); anchor:SetWidth(db.width); for _, t in pairs(self.live) do dress(t.bar) end stack() end

--- Lo que se puede hacer con una barra: enter, cancel, bg, say
function Bars:Act(what, id)
    local t = self.live[id]; if not t then return end
    if t.queue then
        if what == "enter" then AcceptBattlefieldPort(t.queue, 1) elseif what == "cancel" then AcceptBattlefieldPort(t.queue, nil) end
        return
    end
    if what == "cancel" then return self:Stop(id) end
    if not t.field then return end
    local side = t.color == "alliance" and FACTION_ALLIANCE .. ": " or t.color == "horde" and FACTION_HORDE .. ": " or ""
    local s = self:Left(id)
    SendChatMessage(("%s%s - %d:%02d"):format(side, t.text, s / 60, s % 60), what == "say" and "SAY" or "BATTLEGROUND")
end
function Bars:Test()
    local icon = "Interface\\Icons\\Ability_ThunderBolt"
    for i, x in ipairs({ { FACTION_ALLIANCE, 45, "alliance" }, { FACTION_HORDE, 100, "horde" }, { "Aviso", 75, "info2" }, { "Información", 130, "info1" } }) do
        self:Start({ id = "prueba" .. i, text = "Prueba: " .. x[1], left = x[2], color = x[3], icon = icon })
    end
end
