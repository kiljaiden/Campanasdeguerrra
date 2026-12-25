-- ============================================================================
-- Campañas de Guerra 8 - Piezas de las páginas del Cuartel de Guerra
-- Tarjetas, listas con desplazamiento, pestañas, cajas de texto y filas.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local FLAT = CdG.FLAT
local K = {}
CdG.K = K

-- ---------------------------------------------------------------------------
-- Tarjeta: caja con rótulo, icono opcional y cuerpo (.body)
-- ---------------------------------------------------------------------------
function K.Card(parent, title, icon)
    local c = CreateFrame("Frame", nil, parent)
    CdG.Inset(c)
    c.head = CreateFrame("Frame", nil, c)
    c.head:SetPoint("TOPLEFT", 1, -1); c.head:SetPoint("TOPRIGHT", -1, -1); c.head:SetHeight(26)
    c.headBg = c.head:CreateTexture(nil, "BACKGROUND")
    c.headBg:SetAllPoints()
    CdG.Gradient(c.headBg, "HORIZONTAL", 1, 1, 1, 0.05, 0)
    if icon then
        c.icon = c.head:CreateTexture(nil, "ARTWORK"); c.icon:SetWidth(16); c.icon:SetHeight(16); c.icon:SetPoint("LEFT", 9, 0)
        c.icon:SetTexture(icon); c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    c.title = c.head:CreateFontString(nil, "OVERLAY")
    c.title:SetFont(CdG.FONT_BOLD, 10); c.title:SetShadowOffset(1, -1); c.title:SetShadowColor(0, 0, 0, 1)
    c.title:SetTextColor(rgba(C.gold))
    c.title:SetPoint("LEFT", icon and c.icon or c.head, icon and "RIGHT" or "LEFT", icon and 7 or 10, 0)
    c.extra = CdG.Text(c.head, 10, "muted"); c.extra:SetPoint("RIGHT", -10, 0); c.extra:SetJustifyH("RIGHT")
    c.line = c.head:CreateTexture(nil, "ARTWORK"); c.line:SetHeight(1)
    c.line:SetPoint("BOTTOMLEFT"); c.line:SetPoint("BOTTOMRIGHT")
    CdG.Gradient(c.line, "HORIZONTAL", C.gold[1], C.gold[2], C.gold[3], 0.35, 0.03)
    c.body = CreateFrame("Frame", nil, c)
    c.body:SetPoint("TOPLEFT", 10, -34); c.body:SetPoint("BOTTOMRIGHT", -10, 10)
    function c:SetTitle(t) self.title:SetText(CdG.Upper(t or "")) end
    c:SetTitle(title)
    return c
end

-- ---------------------------------------------------------------------------
-- Zona con desplazamiento: .child es el contenido; SetChildHeight(h)
-- ---------------------------------------------------------------------------
local scrolls = 0
function K.Scroll(parent)
    scrolls = scrolls + 1
    local sf = CreateFrame("ScrollFrame", "CdGKScroll" .. scrolls, parent, "UIPanelScrollFrameTemplate")
    local child = CreateFrame("Frame", nil, sf)
    child:SetWidth(10); child:SetHeight(10)
    sf:SetScrollChild(child)
    sf.child = child
    CdG.SkinScroll(sf)
    sf:SetScript("OnSizeChanged", function(self, w) self.child:SetWidth(math.max(10, w or self:GetWidth())) end)
    function sf:SetChildHeight(h)
        self.child:SetWidth(math.max(10, self:GetWidth()))
        self.child:SetHeight(math.max(1, h))
        if self.UpdateScrollChildRect then self:UpdateScrollChildRect() end
        local bar = _G[self:GetName() .. "ScrollBar"]
        if bar then if h > self:GetHeight() + 1 then bar:Show() else bar:Hide(); self:SetVerticalScroll(0) end end
    end
    return sf
end

-- ---------------------------------------------------------------------------
-- Pestañas: list = { {key, texto, icono?}, ... }; get() / set(key)
-- ---------------------------------------------------------------------------
function K.Tabs(parent, list, get, set, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(h or 26)
    f.btns = {}
    local x = 0
    for i, it in ipairs(list) do
        local b = CdG.WarButton(f, it[2], it[3], w or 130, h or 26)
        b:SetPoint("LEFT", x, 0)
        x = x + (w or 130) + 4
        b.key = it[1]
        b:SetScript("OnClick", function(self) set(self.key); f:Refresh() end)
        if it[4] then b.tip = it[4] end
        f.btns[i] = b
    end
    f:SetWidth(math.max(1, x - 4))
    function f:Refresh() local cur = get(); for _, b in ipairs(self.btns) do b:SetRed(b.key == cur) end end
    f:Refresh()
    return f
end

-- ---------------------------------------------------------------------------
-- Caja de texto de una línea (con texto de ayuda dentro)
-- ---------------------------------------------------------------------------
function K.EditBox(parent, w, h, placeholder)
    local box = CreateFrame("Frame", nil, parent)
    box:SetWidth(w or 160); box:SetHeight(h or 24)
    CdG.Flat(box, "input")
    local eb = CreateFrame("EditBox", nil, box)
    eb:SetAutoFocus(false); eb:SetFont(CdG.FONT, 12); eb:SetTextColor(rgba(C.text))
    eb:SetPoint("TOPLEFT", 8, -2); eb:SetPoint("BOTTOMRIGHT", -8, 2)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if box.onEnter then box.onEnter(self:GetText()) end end)
    box.ph = CdG.Text(box, 11, "muted"); box.ph:SetPoint("LEFT", 9, 0); box.ph:SetText(placeholder or "")
    local function ph() if eb:GetText() == "" and not eb:HasFocus() then box.ph:Show() else box.ph:Hide() end end
    eb:SetScript("OnTextChanged", function(self) ph(); if box.onChange then box.onChange(self:GetText()) end end)
    eb:SetScript("OnEditFocusGained", function() box.ph:Hide(); box:SetBackdropBorderColor(rgba(C.gold)) end)
    eb:SetScript("OnEditFocusLost", function() ph(); box:SetBackdropBorderColor(rgba(C.border)) end)
    box:EnableMouse(true); box:SetScript("OnMouseDown", function() eb:SetFocus() end)
    box.edit = eb
    function box:GetText() return eb:GetText() end
    function box:SetText(t) eb:SetText(t or ""); ph() end
    return box
end

-- Caja de texto de varias líneas
function K.TextArea(parent, w, h, placeholder)
    local box = CreateFrame("Frame", nil, parent)
    box:SetWidth(w or 300); box:SetHeight(h or 80)
    CdG.Flat(box, "input")
    local eb = CreateFrame("EditBox", nil, box)
    eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetMaxLetters(2000)
    eb:SetFont(CdG.FONT, 12); eb:SetTextColor(rgba(C.text))
    eb:SetPoint("TOPLEFT", 9, -7); eb:SetPoint("BOTTOMRIGHT", -9, 7); eb:SetWidth((w or 300) - 18)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    box.ph = CdG.Text(box, 11, "muted"); box.ph:SetPoint("TOPLEFT", 10, -8); box.ph:SetPoint("RIGHT", -10, 0)
    box.ph:SetJustifyH("LEFT"); box.ph:SetText(placeholder or "")
    local function ph() if eb:GetText() == "" and not eb:HasFocus() then box.ph:Show() else box.ph:Hide() end end
    eb:SetScript("OnTextChanged", function(self) ph(); if box.onChange then box.onChange(self:GetText()) end end)
    eb:SetScript("OnEditFocusGained", function() box.ph:Hide() end)
    eb:SetScript("OnEditFocusLost", ph)
    box:EnableMouse(true); box:SetScript("OnMouseDown", function() eb:SetFocus() end)
    box:SetScript("OnSizeChanged", function(_, bw) if bw then eb:SetWidth(bw - 18) end end)
    box.edit = eb
    function box:GetText() return eb:GetText() end
    function box:SetText(t) eb:SetText(t or ""); ph() end
    return box
end

-- ---------------------------------------------------------------------------
-- Filas de lista: icono, nombre, texto central y derecho. K.Rows(parent, n, h)
-- Fill(list) con { icon, name, mid, right, color, data, tex = {coords}, emblem = "A" }
-- ---------------------------------------------------------------------------
function K.Rows(parent, n, h, gap)
    local box = { rows = {} }
    h, gap = h or 24, gap or 2
    for i = 1, n do
        local r = CreateFrame("Button", nil, parent)
        r:SetHeight(h)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * (h + gap)); r:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
        r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetTexture(FLAT)
        r.bg:SetVertexColor(1, 1, 1, i % 2 == 0 and 0.025 or 0.05)
        r.edge = r:CreateTexture(nil, "BORDER"); r.edge:SetTexture(FLAT); r.edge:SetWidth(2)
        r.edge:SetPoint("TOPLEFT"); r.edge:SetPoint("BOTTOMLEFT"); r.edge:Hide()
        r.hl = CdG.Row(r, "HIGHLIGHT")
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetWidth(h - 6); r.icon:SetHeight(h - 6)
        r.icon:SetPoint("LEFT", 6, 0)
        r.name = CdG.Text(r, 12); r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0); r.name:SetJustifyH("LEFT")
        r.right = CdG.Text(r, 11, "gold"); r.right:SetPoint("RIGHT", -8, 0); r.right:SetJustifyH("RIGHT")
        r.mid = CdG.Text(r, 10, "muted"); r.mid:SetPoint("RIGHT", r.right, "LEFT", -12, 0); r.mid:SetJustifyH("RIGHT")
        r.name:SetPoint("RIGHT", r.mid, "LEFT", -8, 0)
        r:SetScript("OnEnter", function(self)
            local d = self.data
            if not d or not d.tip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local t = type(d.tip) == "function" and d.tip(d) or d.tip
            if type(t) == "table" then
                for k, l in ipairs(t) do
                    if k == 1 then GameTooltip:AddLine(l, C.gold[1], C.gold[2], C.gold[3]) else GameTooltip:AddLine(l, 1, 1, 1, true) end
                end
            else GameTooltip:AddLine(t, 1, 1, 1, true) end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r:SetScript("OnClick", function(self, btn) if self.data and box.onClick then box.onClick(self.data, btn, self) end end)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:Hide()
        box.rows[i] = r
    end
    function box:Fill(list)
        for i, r in ipairs(self.rows) do
            local e = list[i]
            if e then
                r.data = e
                if e.emblem then CdG.SetEmblem(r.icon, e.emblem)
                elseif e.node then CdG.SetNodeIcon(r.icon, e.node, e.owner)
                elseif e.icon then
                    r.icon:SetTexture(e.icon); r.icon:SetVertexColor(1, 1, 1)
                    if e.coords then r.icon:SetTexCoord(unpack(e.coords)) else r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
                    r.icon:Show()
                else r.icon:Hide() end
                r.icon:SetDesaturated(e.dim and true or false)
                r.name:SetText(e.name or ""); r.mid:SetText(e.mid or ""); r.right:SetText(e.right or "")
                r.name:SetTextColor(rgba(e.nameColor or (e.dim and C.muted) or C.text))
                r.right:SetTextColor(rgba(e.color or C.gold))
                if e.edge then r.edge:SetVertexColor(rgba(e.edge)); r.edge:Show() else r.edge:Hide() end
                if e.selected then r.bg:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.22)
                else r.bg:SetVertexColor(1, 1, 1, i % 2 == 0 and 0.025 or 0.05) end
                r:Show()
            else r:Hide() end
        end
    end
    return box
end

-- Texto de «no hay nada» centrado
function K.Empty(parent, text)
    local fs = CdG.Text(parent, 12, "muted")
    fs:SetPoint("CENTER", 0, 0); fs:SetWidth(360); fs:SetJustifyH("CENTER")
    fs:SetText(text or "")
    return fs
end

-- Dato grande con rótulo (números de la hoja de servicio, cabeceras)
function K.Stat(parent, label, w)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w or 120); f:SetHeight(40)
    f.label = CdG.Label(f, label, "muted"); f.label:SetPoint("TOPLEFT", 0, 0)
    f.value = CdG.Title(f, 18, "text"); f.value:SetPoint("TOPLEFT", f.label, "BOTTOMLEFT", 0, -4)
    function f:Set(v, col) self.value:SetText(v); self.value:SetTextColor(rgba(col or C.text)) end
    return f
end

-- Menú emergente sencillo junto al cursor: items = { {texto, fn, icono?}, ... }
local menu
function K.Menu(items, title)
    if not menu then
        menu = CreateFrame("Frame", "CdGMenu", UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetClampedToScreen(true); menu:EnableMouse(true)
        CdG.Ornate(menu, 0.98)
        menu.title = CdG.Title(menu, 13); menu.title:SetPoint("TOPLEFT", 12, -10)
        menu.btns = {}
        table.insert(UISpecialFrames, "CdGMenu")
        menu:SetScript("OnUpdate", function(self, e)
            if MouseIsOver(self) then self.idle = 0 else self.idle = (self.idle or 0) + e end
            if self.idle > 1.5 then self:Hide() end
        end)
    end
    menu.title:SetText(title or "")
    local top = title and 32 or 10
    for i, it in ipairs(items) do
        local b = menu.btns[i]
        if not b then
            b = CdG.WarButton(menu, "", "Interface\\Icons\\INV_Misc_QuestionMark", 200, 24)
            menu.btns[i] = b
        end
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 10, -top - (i - 1) * 27)
        b:SetLabel(it[1])
        if it[3] then b.icon:SetTexture(it[3]); b.icon:Show() else b.icon:Hide() end
        b:SetScript("OnClick", function() menu:Hide(); it[2]() end)
        b:Show()
    end
    for i = #items + 1, #menu.btns do menu.btns[i]:Hide() end
    menu:SetWidth(220); menu:SetHeight(top + #items * 27 + 8)
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    menu:ClearAllPoints(); menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s + 4, y / s + 4)
    menu.idle = 0
    menu:Show()
end

-- Cuenta atrás corta en texto
function K.Left(t) return CdG.Countdown(math.max(0, (t or 0) - time())) end
-- color de facción en texto
function K.FC(fk, s) return "|cff" .. CdG.Hex(CdG.FactionColor(fk)) .. (s or CdG.FactionName(fk)) .. "|r" end
