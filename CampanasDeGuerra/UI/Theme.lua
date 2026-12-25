-- ============================================================================
-- Campañas de Guerra 8 - Tema «Cuartel de Guerra»
-- Una sala de mando de noche: hierro oscuro, oro viejo en títulos y filos, y el
-- color de tu bando (azul de la Alianza, rojo de la Horda) en lo que está vivo:
-- el elemento elegido, las barras, el filo de arriba de cada marco.
-- Todo plano y limpio, con la letra de guerra (Morpheus) solo en los títulos.
-- Las mismas funciones de siempre (CdG.Text, CdG.Ornate, CdG.WarButton...) para
-- que el mapa, los avisos y la lista de seguimiento se vean igual que la ventana.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
CdG = CdG or {}
local CdG = CdG

CdG.Letra = select(2, ...).Letra      -- letra, barras y escala comunes (UI/Letra.lua)
local FLAT = "Interface\\Buttons\\WHITE8X8"
local MEDIA = "Interface\\AddOns\\CampanasDeGuerra\\media\\"
local S = MEDIA .. "skin\\"
local FONT = MEDIA .. "fonts\\FiraSans-Medium.ttf"
local FONT_BOLD = MEDIA .. "fonts\\FiraSans-Heavy.ttf"
local TITLE_FONT = "Fonts\\MORPHEUS.TTF"
CdG.FLAT, CdG.FONT, CdG.FONT_BOLD, CdG.MEDIA, CdG.SKIN, CdG.TITLE_FONT = FLAT, FONT, FONT_BOLD, MEDIA, S, TITLE_FONT

-- ---------------------------------------------------------------------------
-- Colores (los nombres de siempre: el resto del addon los usa)
-- ---------------------------------------------------------------------------
local C = {
    bg       = { 0.043, 0.046, 0.054, 0.97 },   -- fondo de las ventanas: hierro casi negro
    panel    = { 0.060, 0.064, 0.074, 1 },      -- barra lateral y cabecera
    card     = { 0.078, 0.082, 0.094, 0.94 },   -- tarjetas
    input    = { 0.022, 0.024, 0.030, 0.96 },
    button   = { 0.105, 0.108, 0.122, 1 },
    border   = { 0.240, 0.228, 0.205, 1 },      -- filo de hierro
    accent   = { 0.28, 0.56, 1.00, 1 },         -- color del bando (se cambia con la facción)
    gold     = { 0.95, 0.78, 0.40, 1 },         -- oro viejo
    goldDark = { 0.46, 0.37, 0.20, 1 },
    plate    = { 0.06, 0.13, 0.32, 1 },
    text     = { 0.93, 0.91, 0.87, 1 },         -- pergamino
    muted    = { 0.60, 0.59, 0.57, 1 },
    good     = { 0.36, 0.86, 0.48, 1 },
    goodBg   = { 0.12, 0.34, 0.18, 1 },
    red      = { 0.45, 0.10, 0.10, 1 },
    bad      = { 0.95, 0.36, 0.30, 1 },
    orange   = { 1.00, 0.56, 0.14, 1 },
    mine     = { 0.95, 0.78, 0.15, 1 },
    lumber   = { 0.45, 0.75, 0.30, 1 },
    alliance = { 0.29, 0.55, 1.00, 1 },
    horde    = { 1.00, 0.27, 0.21, 1 },
    neutral  = { 0.60, 0.60, 0.60, 1 },
}
CdG.C = C
local function rgba(c) return c[1], c[2], c[3], c[4] or 1 end
CdG.rgba = rgba
local function hex(c) return format("%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end
CdG.Hex = hex

-- ---------------------------------------------------------------------------
-- Bandos. Los marcos se apuntan y se repintan si la facción se conoce tarde.
-- ---------------------------------------------------------------------------
CdG.THEMES = {
    A = { key = "A", art = "fa", name = "Alianza", accent = { 0.29, 0.56, 1.00 }, plate = { 0.06, 0.13, 0.32 },
        tint = { 0.06, 0.10, 0.20 }, banner = S .. "estandarte_a", medal = S .. "medalla_fa",
        emblem = "Interface\\TargetingFrame\\UI-PVP-Alliance", icon = "Interface\\Icons\\INV_BannerPVP_02", motto = "¡Por la Alianza!" },
    H = { key = "H", art = "fh", name = "Horda", accent = { 0.92, 0.24, 0.14 }, plate = { 0.32, 0.06, 0.04 },
        tint = { 0.20, 0.06, 0.04 }, banner = S .. "estandarte_h", medal = S .. "medalla_fh",
        emblem = "Interface\\TargetingFrame\\UI-PVP-Horde", icon = "Interface\\Icons\\INV_BannerPVP_01", motto = "¡Por la Horda!" },
}
CdG.THEMES.FA, CdG.THEMES.FH = CdG.THEMES.A, CdG.THEMES.H
function CdG.ForeverOn() return true end
local skins = {}
CdG.theme = CdG.THEMES.A
function CdG.RegisterSkin(f, fn) skins[#skins + 1] = { f, fn } end
local function Skin(f, fn) fn(f); CdG.RegisterSkin(f, fn) end      -- pinta ahora y cada vez que cambia el bando
CdG.Skin = Skin
--- Textura del bando: CdG.Art("gema") -> ...\gema_fa o ...\gema_fh
function CdG.Art(name) return S .. name .. "_" .. CdG.theme.art end
CdG.OnThemeChanged = {}
function CdG.OnTheme(fn) table.insert(CdG.OnThemeChanged, fn) end
local function setc(dst, src) dst[1], dst[2], dst[3] = src[1], src[2], src[3] end
function CdG.ApplyTheme(fk)
    local T = CdG.THEMES[(fk == "H") and "H" or "A"]
    CdG.theme = T
    setc(C.accent, T.accent); setc(C.plate, T.plate)
    for _, s in ipairs(skins) do s[2](s[1]) end
    for _, fn in ipairs(CdG.OnThemeChanged) do fn(T) end
end

-- ---------------------------------------------------------------------------
-- Texto
-- ---------------------------------------------------------------------------
function CdG.Text(parent, size, role, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFont(FONT, size or 11)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetTextColor(rgba(C[role or "text"] or C.text))
    if role == "accent" then CdG.RegisterSkin(fs, function(s) s:SetTextColor(rgba(C.accent)) end) end
    return fs
end
-- títulos: los grandes con la letra de guerra, los pequeños con una que se lea bien
function CdG.Title(parent, size, role)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    size = size or 16
    fs:SetFont(size >= 19 and TITLE_FONT or FONT_BOLD, size >= 19 and size or size - 2)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetTextColor(rgba(C[role or "gold"] or C.gold))
    return fs
end
-- rótulo pequeño en versalitas (cabeceras de tarjeta)
function CdG.Label(parent, text, role)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT_BOLD, 9)
    fs:SetShadowOffset(1, -1); fs:SetShadowColor(0, 0, 0, 1)
    fs:SetTextColor(rgba(C[role or "gold"] or C.gold))
    fs:SetText(text and CdG.Upper(text) or "")
    return fs
end

-- mayúsculas con tildes (string.upper solo conoce el ASCII)
local UP = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ü"] = "Ü", ["ñ"] = "Ñ" }
function CdG.Upper(s) return (string.upper(s or ""):gsub("\195[\160-\191]", UP)) end
-- recorta por letras, no por bytes
function CdG.Cut(s, n)
    s = s or ""
    local count = 0
    for pos in s:gmatch("()[%z\1-\127\194-\244][\128-\191]*") do
        count = count + 1
        if count > n then return s:sub(1, pos - 1) .. "..." end
    end
    return s
end

-- ---------------------------------------------------------------------------
-- Cajas planas con filo de 1 px
-- ---------------------------------------------------------------------------
local EDGE = { bgFile = FLAT, edgeFile = FLAT, tile = false, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
local function Box(f)
    local had = f.boxed
    local r, g, b, a, br, bg, bb, ba
    if had then r, g, b, a = f:GetBackdropColor(); br, bg, bb, ba = f:GetBackdropBorderColor() end
    f:SetBackdrop(EDGE)
    f.boxed = true
    if had then f:SetBackdropColor(r, g, b, a); f:SetBackdropBorderColor(br, bg, bb, ba) end
end
CdG.Box = Box

function CdG.Flat(f, bg, border)
    local cb, ce = type(bg) == "table" and bg or C[bg or "panel"], type(border) == "table" and border or C[border or "border"]
    Skin(f, function(self)
        Box(self)
        self:SetBackdropColor(rgba(self.flatBg or cb)); self:SetBackdropBorderColor(rgba(ce))
    end)
end

local function Gradient(t, dir, r, g, b, a1, a2)
    t:SetTexture(FLAT)
    if t.SetGradientAlpha then t:SetGradientAlpha(dir, r, g, b, a1, r, g, b, a2) else t:SetVertexColor(r, g, b, (a1 + a2) / 2) end
end
CdG.Gradient = Gradient

-- marco de ventana o de aviso: hierro, filo de oro viejo y una franja del color del bando arriba
function CdG.SkinOrnate(f)
    Box(f)
    f:SetBackdropColor(C.bg[1], C.bg[2], C.bg[3], f.ornateAlpha or 0.97)
    f:SetBackdropBorderColor(C.goldDark[1], C.goldDark[2], C.goldDark[3], 0.95)
    if not f.cdgTop then
        f.cdgTop = f:CreateTexture(nil, "BORDER")
        f.cdgTop:SetPoint("TOPLEFT", 1, -1); f.cdgTop:SetPoint("TOPRIGHT", -1, -1); f.cdgTop:SetHeight(2)
        f.cdgGlow = f:CreateTexture(nil, "BACKGROUND", nil, 1)
        f.cdgGlow:SetPoint("TOPLEFT", 1, -3); f.cdgGlow:SetPoint("TOPRIGHT", -1, -3); f.cdgGlow:SetHeight(46)
    end
    f.cdgTop:SetTexture(FLAT); f.cdgTop:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.9)
    Gradient(f.cdgGlow, "VERTICAL", C.accent[1], C.accent[2], C.accent[3], 0, 0.10)
end
function CdG.Ornate(f, alpha)
    f.ornateAlpha = alpha or 0.97
    Skin(f, CdG.SkinOrnate)
end

-- tarjeta o caja hundida
function CdG.SkinInset(f)
    Box(f)
    f:SetBackdropColor(C.card[1], C.card[2], C.card[3], f.insetAlpha or 0.9)
    f:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 0.9)
end
function CdG.Inset(f, alpha)
    f.insetAlpha = alpha or 0.9
    Skin(f, CdG.SkinInset)
end

-- logo del addon (proporción 1,6)
function CdG.Logo(parent, w, layer)
    local t = parent:CreateTexture(nil, layer or "OVERLAY")
    t:SetTexture(S .. "logo"); t:SetWidth(w); t:SetHeight(w * 0.625)
    return t
end

-- ---------------------------------------------------------------------------
-- Ajuste a la pantalla: ninguna ventana se sale, con cualquier resolución o escala
-- ---------------------------------------------------------------------------
local fitted = {}
function CdG.Fit(f, base, top)
    if base then f.fitBase = base end
    if top then f.fitTop = top end
    if not f.fitKnown then f.fitKnown = true; fitted[#fitted + 1] = f end
    if f:GetParent() ~= UIParent then return end
    local uw, uh = UIParent:GetWidth(), UIParent:GetHeight()
    local want = type(f.fitBase) == "function" and f.fitBase() or f.fitBase or 1
    local s = math.min(want, (uw - 16) / f:GetWidth(), (uh - 12 - (f.fitBottom or 0)) / (f:GetHeight() + (f.fitTop or 0)))
    f:SetScale(math.max(0.4, s))
end
function CdG.FitAll()
    for _, f in ipairs(fitted) do if f.OnFit then f.OnFit(f) else CdG.Fit(f) end end
end
do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    pcall(ev.RegisterEvent, ev, "UI_SCALE_CHANGED")
    ev:SetScript("OnEvent", function() CdG.FitAll() end)
    if UIParent.HookScript then UIParent:HookScript("OnSizeChanged", function() CdG.FitAll() end) end
end

-- ---------------------------------------------------------------------------
-- Ayudas (tooltip)
-- ---------------------------------------------------------------------------
--- Pone una ayuda a un marco. tip: texto, función que lo devuelve, o tabla de líneas.
function CdG.Tip(f, title, tip, anchor)
    f.tipTitle, f.tip = title, tip
    f:HookScript("OnEnter", function(self)
        local t = type(self.tip) == "function" and self.tip(self) or self.tip
        local head = type(self.tipTitle) == "function" and self.tipTitle(self) or self.tipTitle
        if not t and not head then return end
        GameTooltip:SetOwner(self, anchor or "ANCHOR_TOP")
        if head then GameTooltip:AddLine(head, C.gold[1], C.gold[2], C.gold[3]) end
        if type(t) == "table" then
            for _, l in ipairs(t) do
                if type(l) == "table" then GameTooltip:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1, true) else GameTooltip:AddLine(l, 1, 1, 1, true) end
            end
        elseif t then GameTooltip:AddLine(t, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    f:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- ---------------------------------------------------------------------------
-- Botones
-- ---------------------------------------------------------------------------
local function Face(b)
    b.shine = b:CreateTexture(nil, "BORDER")
    b.shine:SetPoint("TOPLEFT", 1, -1); b.shine:SetPoint("TOPRIGHT", -1, -1); b.shine:SetHeight(math.max(4, (b:GetHeight() or 24) * 0.5))
    Gradient(b.shine, "VERTICAL", 1, 1, 1, 0, 0.05)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetPoint("TOPLEFT", 1, -1); b.hl:SetPoint("BOTTOMRIGHT", -1, 1)
    b.hl:SetTexture(FLAT); b.hl:SetBlendMode("ADD")
    b:SetScript("OnMouseDown", function(self) if self.label then self.label:SetAlpha(0.65) end end)
    b:SetScript("OnMouseUp", function(self) if self.label then self.label:SetAlpha(1) end end)
end

-- botón de guerra: placa de hierro, icono a la izquierda; «rojo» = elegido o principal (color del bando)
function CdG.WarButton(parent, label, icon, w, h)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w or 120); b:SetHeight(h or 24)
    Face(b)
    function b:Paint()
        if self.red then
            self:SetBackdropColor(C.accent[1] * 0.42, C.accent[2] * 0.42, C.accent[3] * 0.42, 1)
            self:SetBackdropBorderColor(C.accent[1], C.accent[2], C.accent[3], 0.95)
        else
            self:SetBackdropColor(rgba(C.button))
            self:SetBackdropBorderColor(rgba(self.hot and C.gold or C.border))
        end
    end
    Skin(b, function(self)
        Box(self); self:Paint()
        self.hl:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.16)
        if self.label and not self.dim then self.label:SetTextColor(rgba(self.red and C.text or C.gold)) end
    end)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    local isz = math.min((h or 24) - 8, 26)
    b.icon:SetWidth(isz); b.icon:SetHeight(isz)
    b.icon:SetPoint("LEFT", 6, 0)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.label = CdG.Text(b, 11, "gold")
    if icon then
        b.icon:SetTexture(icon)
        b.label:SetPoint("LEFT", b.icon, "RIGHT", 6, 0); b.label:SetPoint("RIGHT", -6, 0)
    else
        b.icon:Hide()
        b.label:SetPoint("LEFT", 4, 0); b.label:SetPoint("RIGHT", -4, 0)
    end
    b.label:SetJustifyH(icon and "LEFT" or "CENTER")
    b.label:SetText(label or "")
    b:SetScript("OnEnter", function(self)
        self.hot = true; self:Paint()
        if self.tip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(self.name or self.label:GetText() or "", C.gold[1], C.gold[2], C.gold[3])
            GameTooltip:AddLine(type(self.tip) == "function" and self.tip() or self.tip, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self) self.hot = nil; self:Paint(); GameTooltip:Hide() end)
    function b:SetLabel(t) self.label:SetText(t) end
    function b:SetEnabledLook(on)
        self.dim = not on
        self.label:SetTextColor(rgba(on and (self.red and C.text or C.gold) or C.muted))
        self.icon:SetDesaturated(not on)
        self.icon:SetAlpha(on and 1 or 0.55)
    end
    function b:SetRed(on) self.red = on; self:Paint(); if not self.dim then self.label:SetTextColor(rgba(on and C.text or C.gold)) end end
    return b
end
function CdG.Button(parent, label, w, h) return CdG.WarButton(parent, label, nil, w, h) end

-- botón cuadrado con un glifo ("cerrar", "izq", "der")
function CdG.GlyphButton(parent, glyph, size)
    local b = CdG.WarButton(parent, "", S .. glyph, size, size)
    b.icon:SetTexCoord(0, 1, 0, 1); b.icon:ClearAllPoints(); b.icon:SetPoint("CENTER")
    b.icon:SetWidth(size * 0.58); b.icon:SetHeight(size * 0.58)
    b.icon:SetVertexColor(rgba(C.gold))
    return b
end

-- Interruptor (casilla con texto). get()/set(v)
function CdG.Toggle(parent, label, get, set, tip)
    local f = CreateFrame("Button", nil, parent)
    f:SetHeight(22); f:SetWidth(260)
    f.box = CreateFrame("Frame", nil, f)
    f.box:SetWidth(16); f.box:SetHeight(16); f.box:SetPoint("LEFT", 0, 0)
    Box(f.box)
    f.fill = f.box:CreateTexture(nil, "ARTWORK"); f.fill:SetTexture(FLAT)
    f.fill:SetPoint("TOPLEFT", 3, -3); f.fill:SetPoint("BOTTOMRIGHT", -3, 3)
    f.check = f.box:CreateTexture(nil, "OVERLAY"); f.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    f.check:SetPoint("CENTER", 1, 0); f.check:SetWidth(22); f.check:SetHeight(22)
    f.text = CdG.Text(f, 11); f.text:SetPoint("LEFT", f.box, "RIGHT", 8, 0); f.text:SetPoint("RIGHT"); f.text:SetJustifyH("LEFT"); f.text:SetText(label)
    f.tip = tip
    function f:Paint(hot)
        self.box:SetBackdropColor(rgba(C.input))
        self.box:SetBackdropBorderColor(rgba((hot or self.on) and C.gold or C.border))
        self.fill:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], self.on and 0.55 or 0)
    end
    function f:Refresh()
        self.on = get() and true or false
        if self.on then self.check:Show() else self.check:Hide() end
        self.text:SetTextColor(rgba(self.on and C.text or C.muted))
        self:Paint()
    end
    Skin(f, function(self) self:Paint() end)
    f:SetScript("OnClick", function(self) set(not get()); self:Refresh() end)
    f:SetScript("OnEnter", function(self)
        self:Paint(true)
        if self.tip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(self.tip, 1, 1, 1, true); GameTooltip:Show() end
    end)
    f:SetScript("OnLeave", function(self) self:Paint(); GameTooltip:Hide() end)
    f:Refresh()
    return f
end

-- Deslizador. get()/set(v)
local sliderCount = 0
function CdG.Slider(parent, label, minv, maxv, step, get, set, fmt)
    sliderCount = sliderCount + 1
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(260); f:SetHeight(40)
    f.label = CdG.Text(f, 11); f.label:SetPoint("TOPLEFT", 0, 0); f.label:SetText(label)
    f.value = CdG.Text(f, 11, "gold"); f.value:SetPoint("TOPRIGHT", 0, 0)
    local s = CreateFrame("Slider", "CdGSlider" .. sliderCount, f)
    s:SetOrientation("HORIZONTAL")
    s:SetHeight(16)
    s:SetPoint("BOTTOMLEFT", 0, 2); s:SetPoint("BOTTOMRIGHT", 0, 2)
    s.track = s:CreateTexture(nil, "BACKGROUND"); s.track:SetTexture(FLAT); s.track:SetHeight(4)
    s.track:SetPoint("LEFT", 0, 0); s.track:SetPoint("RIGHT", 0, 0); s.track:SetVertexColor(0, 0, 0, 0.8)
    s:SetThumbTexture(FLAT)
    local thumb = s:GetThumbTexture()
    thumb:SetWidth(8); thumb:SetHeight(16)
    s.fill = s:CreateTexture(nil, "BORDER"); s.fill:SetTexture(FLAT); s.fill:SetHeight(4)
    s.fill:SetPoint("LEFT", s.track, "LEFT"); s.fill:SetPoint("RIGHT", thumb, "CENTER")
    Skin(s, function(self) self:GetThumbTexture():SetVertexColor(rgba(C.gold)); self.fill:SetVertexColor(rgba(C.accent)) end)
    f.lock = true                        -- poner los límites también dispara OnValueChanged
    s:SetMinMaxValues(minv, maxv)
    s:SetValueStep(step)
    s:EnableMouseWheel(true)
    f.slider = s
    local function show(v)
        f.value:SetText(fmt and format(fmt, v) or (step < 1 and format("%.2f", v) or tostring(math.floor(v + 0.5))))
    end
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / step + 0.5) * step
        show(v)
        if not f.lock then set(v) end
    end)
    s:SetScript("OnMouseWheel", function(self, d) self:SetValue(self:GetValue() + d * step) end)
    function f:Refresh() self.lock = true; local v = get() or minv; s:SetValue(v); show(v); self.lock = nil end
    f:Refresh()
    return f
end

-- Selector cíclico ( < valor > ). list = { {value, text}, ... } o función que la devuelve
function CdG.Cycle(parent, label, list, get, set)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(260); f:SetHeight(24)
    f.label = CdG.Text(f, 11); f.label:SetPoint("LEFT", 0, 0); f.label:SetText(label)
    f.next = CdG.GlyphButton(f, "der", 22); f.next:SetPoint("RIGHT", 0, 0)
    f.box = CreateFrame("Frame", nil, f); f.box:SetHeight(22); f.box:SetWidth(130)
    f.box:SetPoint("RIGHT", f.next, "LEFT", -2, 0); CdG.Flat(f.box, "input")
    f.val = CdG.Text(f.box, 11, "gold"); f.val:SetPoint("LEFT", 4, 0); f.val:SetPoint("RIGHT", -4, 0)
    f.prev = CdG.GlyphButton(f, "izq", 22); f.prev:SetPoint("RIGHT", f.box, "LEFT", -2, 0)
    local function items() return type(list) == "function" and list() or list end
    local function idx()
        local cur = get()
        for i, it in ipairs(items()) do if it[1] == cur then return i end end
        return 1
    end
    function f:Refresh() local it = items()[idx()]; self.val:SetText(it and it[2] or "?") end
    local function step(d)
        local l = items()
        if #l == 0 then return end
        set(l[((idx() - 1 + d) % #l) + 1][1]); f:Refresh()
    end
    f.next:SetScript("OnClick", function() step(1) end)
    f.prev:SetScript("OnClick", function() step(-1) end)
    f:Refresh()
    return f
end

-- Muestra de color con el selector de Blizzard. getc() -> {r,g,b,a}
function CdG.Swatch(parent, label, getc, onchange)
    local f = CreateFrame("Button", nil, parent)
    f:SetWidth(260); f:SetHeight(22)
    f.sw = CreateFrame("Frame", nil, f); f.sw:SetWidth(34); f.sw:SetHeight(18); f.sw:SetPoint("LEFT")
    CdG.Flat(f.sw, "input")
    f.col = f.sw:CreateTexture(nil, "ARTWORK"); f.col:SetTexture(FLAT)
    f.col:SetPoint("TOPLEFT", 3, -3); f.col:SetPoint("BOTTOMRIGHT", -3, 3)
    f.text = CdG.Text(f, 11); f.text:SetPoint("LEFT", f.sw, "RIGHT", 8, 0); f.text:SetText(label)
    function f:Refresh() local c = getc(); self.col:SetVertexColor(c.r, c.g, c.b, 1) end
    f:SetScript("OnClick", function(self)
        local c = getc()
        local prev = { r = c.r, g = c.g, b = c.b, a = c.a }
        ColorPickerFrame:Hide()
        ColorPickerFrame.func, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc = nil, nil, nil
        ColorPickerFrame.hasOpacity = true
        ColorPickerFrame.opacity = 1 - (c.a or 1)
        ColorPickerFrame.previousValues = prev
        ColorPickerFrame:SetColorRGB(c.r, c.g, c.b)
        ColorPickerFrame.func = function()
            c.r, c.g, c.b = ColorPickerFrame:GetColorRGB(); c.a = 1 - OpacitySliderFrame:GetValue()
            self:Refresh(); onchange()
        end
        ColorPickerFrame.opacityFunc = ColorPickerFrame.func
        ColorPickerFrame.cancelFunc = function()
            c.r, c.g, c.b, c.a = prev.r, prev.g, prev.b, prev.a
            self:Refresh(); onchange()
        end
        ColorPickerFrame:SetFrameStrata("FULLSCREEN_DIALOG")
        ShowUIPanel(ColorPickerFrame)
    end)
    f:Refresh()
    return f
end

-- ---------------------------------------------------------------------------
-- Iconos de los puntos (iconos de WoW de los campos de batalla)
-- ---------------------------------------------------------------------------
local EMBLEM = { A = "Interface\\TargetingFrame\\UI-PVP-Alliance", H = "Interface\\TargetingFrame\\UI-PVP-Horde" }
CdG.EMBLEM = EMBLEM
function CdG.IsStronghold(n) return n.kind == "capital" or n.kind == "keep" or n.kind == "outpost" end
-- hoja Interface\Minimap\POIIcons: { neutral, Alianza, Alianza en disputa, Horda, Horda en disputa }
local POI = "Interface\\Minimap\\POIIcons"
local POI_SET = {
    point   = { 45, 43, 43, 44, 44 },     -- estandarte
    mine    = { 16, 18, 17, 20, 19 },     -- mina
    lumber  = { 21, 23, 22, 25, 24 },     -- aserradero
    outpost = { 6, 11, 9, 10, 12 },       -- torre
    keep    = { 74, 80, 81, 77, 78 },     -- fortaleza
    capital = { 47, 46, 46, 48, 48 },     -- escudo de la facción
}
CdG.POI, CdG.POI_SET = POI, POI_SET
-- el recorte lo hace la función del propio juego (la hoja del cliente es de 14 columnas y casillas de 18 px)
function CdG.PoiCoords(tex, i)
    if WorldMap_GetPOITextureCoords then
        tex:SetTexCoord(WorldMap_GetPOITextureCoords(i))
    else
        local x, y = (i % 14) * 18 + 1, math.floor(i / 14) * 18 + 1
        tex:SetTexCoord(x / 256, (x + 16) / 256, y / 256, (y + 16) / 256)
    end
end
--- Pone en la textura el icono adecuado. owner: "A", "H" o nil; contested: facción que lo está capturando
function CdG.SetNodeIcon(tex, n, owner, contested)
    local set = POI_SET[n.kind] or POI_SET.point
    if contested == nil and CdG.CaptureOn then contested = CdG.CaptureOn(n.id) end
    local i
    if contested == "A" then i = set[3] elseif contested == "H" then i = set[5]
    elseif owner == "A" then i = set[2] elseif owner == "H" then i = set[4] else i = set[1] end
    tex:SetTexture(POI); CdG.PoiCoords(tex, i); tex:SetVertexColor(1, 1, 1)
    return true
end
-- solo se ven los puntos de los frentes en guerra (o en contraofensiva); las fortalezas de hermandad, siempre
function CdG.NodeVisible(n)
    if not n or not n.front or n.kind == "keep" or n.kind == "outpost" then return true end
    return not CdG.FrontOpen or CdG.FrontOpen(n.front)
end
--- Emblema de facción recortado en una textura
function CdG.SetEmblem(tex, fk)
    if fk == "A" or fk == "H" then
        tex:SetTexture(EMBLEM[fk]); tex:SetTexCoord(0.02, 0.62, 0.02, 0.62); tex:SetVertexColor(1, 1, 1); tex:Show()
    else tex:Hide() end
end

-- ---------------------------------------------------------------------------
-- Adornos
-- ---------------------------------------------------------------------------
-- línea fina de oro viejo (se apaga hacia la derecha)
function CdG.Line(parent, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetHeight(1)
    Gradient(t, "HORIZONTAL", C.gold[1], C.gold[2], C.gold[3], 0.45, 0.04)
    return t
end
-- fondo de fila (o resaltado si layer = "HIGHLIGHT")
function CdG.Row(parent, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetTexture(FLAT); t:SetAllPoints()
    if layer == "HIGHLIGHT" then
        Skin(t, function(s) s:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.16) end)
    else
        t:SetVertexColor(1, 1, 1, 0.035)
    end
    return t
end

-- cabecera de sección: rótulo dorado y una línea que se apaga hacia la derecha
function CdG.Header(parent, text)
    local h = CreateFrame("Frame", nil, parent)
    h:SetHeight(14)
    h.text = h:CreateFontString(nil, "OVERLAY")
    h.text:SetFont(FONT_BOLD, 9); h.text:SetShadowOffset(1, -1); h.text:SetShadowColor(0, 0, 0, 1)
    h.text:SetTextColor(rgba(C.gold))
    h.text:SetPoint("LEFT", 6, 0)
    h.line = h:CreateTexture(nil, "ARTWORK"); h.line:SetHeight(1)
    h.line:SetPoint("LEFT", h.text, "RIGHT", 8, 0); h.line:SetPoint("RIGHT", -6, 0)
    Gradient(h.line, "HORIZONTAL", C.gold[1], C.gold[2], C.gold[3], 0.40, 0.02)
    function h:SetText(t) self.text:SetText(CdG.Upper(t or "")) end
    h:SetText(text or "")
    return h
end

-- medallón de facción
function CdG.Crest(parent, size)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(size); f:SetHeight(size)
    f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetAllPoints()
    function f:SetFaction(fk) self.icon:SetTexture(S .. "medalla_f" .. (fk == "H" and "h" or "a")) end
    f:SetFaction(CdG.theme.key)
    return f
end

-- barra de progreso con texto centrado (SetValue / SetSplit para Alianza contra Horda)
function CdG.Progress(parent, h)
    h = h or 12
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(h)
    Box(f); f:SetBackdropColor(0, 0, 0, 0.7); f:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 0.9)
    local i = 1
    f.fill = f:CreateTexture(nil, "ARTWORK"); f.fill:SetTexture(FLAT)
    f.fill:SetPoint("TOPLEFT", i, -i); f.fill:SetPoint("BOTTOMLEFT", i, i)
    f.fill2 = f:CreateTexture(nil, "ARTWORK"); f.fill2:SetTexture(FLAT)
    f.fill2:SetPoint("TOPRIGHT", -i, -i); f.fill2:SetPoint("BOTTOMRIGHT", -i, i); f.fill2:Hide()
    if CdG.Letra then CdG.Letra:Barra(f.fill); CdG.Letra:Barra(f.fill2) end
    f.gloss = f:CreateTexture(nil, "OVERLAY")
    f.gloss:SetPoint("TOPLEFT", i, -i); f.gloss:SetPoint("TOPRIGHT", -i, -i); f.gloss:SetHeight(math.max(1, (h - 2) / 2))
    Gradient(f.gloss, "VERTICAL", 1, 1, 1, 0, 0.14)
    f.spark = f:CreateTexture(nil, "OVERLAY"); f.spark:SetTexture(FLAT); f.spark:SetWidth(1)
    f.spark:SetPoint("TOP", f.fill, "TOPRIGHT", 0, 0); f.spark:SetPoint("BOTTOM", f.fill, "BOTTOMRIGHT", 0, 0)
    f.spark:SetVertexColor(1, 1, 1, 0.8); f.spark:Hide()
    f.text = CdG.Text(f, math.max(8, math.min(12, h - 3))); f.text:SetPoint("CENTER", 0, 0)
    if h < 9 then f.text:Hide() end
    function f:SetValue(v, col)
        v = math.max(0, math.min(1, v or 0))
        self.v, self.split = v, nil
        self.fill:SetWidth(math.max(0.01, (self:GetWidth() - 2 * i) * v))
        if col then self.fill:SetVertexColor(rgba(col)) end
        if v > 0 then self.fill:Show() else self.fill:Hide() end
        if v > 0.01 and v < 0.995 then self.spark:Show() else self.spark:Hide() end
        self.fill2:Hide()
    end
    function f:SetSplit(a, colA, colB)
        a = math.max(0, math.min(1, a or 0.5))
        self.split = a
        local full = self:GetWidth() - 2 * i
        self.fill:Show(); self.fill:SetWidth(math.max(0.01, full * a)); self.fill:SetVertexColor(rgba(colA))
        self.fill2:SetWidth(math.max(0.01, full * (1 - a))); self.fill2:SetVertexColor(rgba(colB)); self.fill2:Show()
        self.spark:Show()
    end
    f:SetScript("OnSizeChanged", function(self)
        local full = self:GetWidth() - 2 * i
        if self.split then
            self.fill:SetWidth(math.max(0.01, full * self.split)); self.fill2:SetWidth(math.max(0.01, full * (1 - self.split)))
        elseif self.v then self.fill:SetWidth(math.max(0.01, full * self.v)) end
    end)
    return f
end

-- barra de Alianza contra Horda con los emblemas a los lados
function CdG.VersusBar(parent, h)
    local b = CdG.Progress(parent, h or 14)
    local s = (h or 14) + 8
    b.ea = b:CreateTexture(nil, "OVERLAY"); CdG.SetEmblem(b.ea, "A"); b.ea:SetWidth(s); b.ea:SetHeight(s); b.ea:SetPoint("RIGHT", b, "LEFT", 1, 0)
    b.eh = b:CreateTexture(nil, "OVERLAY"); CdG.SetEmblem(b.eh, "H"); b.eh:SetWidth(s); b.eh:SetHeight(s); b.eh:SetPoint("LEFT", b, "RIGHT", -1, 0)
    function b:SetScore(a, hh, fmt)
        local t = (a or 0) + (hh or 0)
        self:SetSplit(t > 0 and a / t or 0.5, C.alliance, C.horde)
        self.text:SetText(format(fmt or "%d  -  %d", a or 0, hh or 0))
    end
    return b
end

-- barra de desplazamiento fina
function CdG.SkinScroll(scroll)
    local n = scroll:GetName()
    local bar = n and _G[n .. "ScrollBar"]
    if not bar then return end
    for _, suf in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
        local b = _G[n .. "ScrollBar" .. suf]
        if b then b:SetAlpha(0); b:EnableMouse(false) end
    end
    bar:ClearAllPoints()
    bar:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 14, -2); bar:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 14, 2)
    bar:SetWidth(8)
    local track = bar:CreateTexture(nil, "BACKGROUND"); track:SetTexture(FLAT); track:SetWidth(2)
    track:SetPoint("TOP"); track:SetPoint("BOTTOM"); track:SetVertexColor(1, 1, 1, 0.06)
    local thumb = bar:GetThumbTexture()
    if thumb then
        thumb:SetTexture(FLAT); thumb:SetWidth(4); thumb:SetHeight(36)
        Skin(thumb, function(t) t:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 0.55) end)
    end
end

-- ventana sencilla (diálogos)
function CdG.Window(name, w, h, titleText)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetWidth(w); f:SetHeight(h)
    f:SetPoint("CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true); f:SetClampedToScreen(true)
    f:SetMovable(true); f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    CdG.Ornate(f)
    f.title = CdG.Title(f, 20); f.title:SetPoint("TOPLEFT", 16, -14); f.title:SetText(titleText or "")
    f.close = CdG.GlyphButton(f, "cerrar", 22)
    f.close:SetPoint("TOPRIGHT", -10, -10)
    f.close:SetScript("OnClick", function() f:Hide() end)
    f:Hide()
    if name then table.insert(UISpecialFrames, name) end
    return f
end

-- formato de tiempo m:ss
function CdG.Clock(s)
    s = math.max(0, math.floor(s or 0))
    if s >= 3600 then return format("%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60) end
    return format("%d:%02d", s / 60, s % 60)
end
function CdG.Ago(t)
    local d = time() - (t or time())
    if d < 45 then return "ahora mismo" end
    if d < 3600 then return format("hace %d min", math.max(1, d / 60)) end
    if d < 86400 then return format("hace %d h", d / 3600) end
    return format("hace %d d", d / 86400)
end

-- bando inicial: suele conocerse ya al cargar; al entrar al mundo se confirma
do
    local f0 = UnitFactionGroup and UnitFactionGroup("player")
    CdG.ApplyTheme(f0 == "Horde" and "H" or "A")
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:SetScript("OnEvent", function() CdG.ApplyTheme(UnitFactionGroup("player") == "Horde" and "H" or "A") end)
end
