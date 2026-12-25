-- ============================================================================
-- Campañas de Guerra 8 - Guía
-- Índice de capítulos a la izquierda y el capítulo a la derecha, como un manual.
-- Se abre sola al entrar al juego hasta que la desactivas.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C = CdG.C
local K, UI = CdG.K, CdG.UI

local p = UI.Page({ key = "guide", group = "cuartel", order = 1, title = "Guía", icon = "Interface\\Icons\\INV_Misc_Book_07",
    sub = "Todo lo que hay que saber para luchar por tu bando, capítulo a capítulo." })

local LW = 270

function p:build(f)
    self.idx = self.idx or 1
    local toc = K.Card(f, "Capítulos", "Interface\\Icons\\INV_Misc_Book_07")
    toc:SetPoint("TOPLEFT"); toc:SetPoint("BOTTOMLEFT"); toc:SetWidth(LW)
    self.rows = K.Rows(toc.body, #CdG.GUIDE, 24, 2)
    self.rows.onClick = function(d) self.idx = d.i; UI.Refresh() end
    local login = CdG.Toggle(toc.body, "Abrir la guía al entrar", function() return CdG.db.guidelogin ~= false end,
        function(v) CdG.db.guidelogin = v and true or false end)
    login:SetPoint("BOTTOMLEFT"); login:SetWidth(LW - 20)
    self.login = login

    local page = K.Card(f, "", "Interface\\Icons\\INV_Scroll_03")
    page:SetPoint("TOPLEFT", toc, "TOPRIGHT", 10, 0); page:SetPoint("BOTTOMRIGHT")
    local b = page.body
    b.mark = b:CreateTexture(nil, "BACKGROUND"); b.mark:SetWidth(220); b.mark:SetHeight(220); b.mark:SetPoint("BOTTOMRIGHT", 10, 30); b.mark:SetAlpha(0.06)
    CdG.Skin(b.mark, function(t) t:SetTexture(CdG.theme.medal) end)
    self.num = CdG.Label(b, "", "muted"); self.num:SetPoint("TOPLEFT", 14, -10)
    self.title = CdG.Title(b, 28); self.title:SetPoint("TOPLEFT", self.num, "BOTTOMLEFT", 0, -6); self.title:SetPoint("RIGHT", -14, 0); self.title:SetJustifyH("LEFT")
    local line = CdG.Line(b); line:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 0, -10); line:SetWidth(300)
    local sc = K.Scroll(b); sc:SetPoint("TOPLEFT", 14, -86); sc:SetPoint("BOTTOMRIGHT", -26, 44)
    self.text = CdG.Text(sc.child, 13); self.text:SetPoint("TOPLEFT"); self.text:SetPoint("RIGHT", sc.child, "RIGHT", -4, 0)
    self.text:SetJustifyH("LEFT"); self.text:SetJustifyV("TOP"); self.text:SetSpacing(4)
    self.sc = sc
    self.prev = CdG.WarButton(b, "Anterior", "Interface\\Icons\\INV_Misc_ArrowLeft", 130, 28); self.prev:SetPoint("BOTTOMLEFT", 14, 4)
    self.prev:SetScript("OnClick", function() self.idx = math.max(1, self.idx - 1); UI.Refresh() end)
    self.nxt = CdG.WarButton(b, "Siguiente", "Interface\\Icons\\INV_Misc_ArrowRight", 130, 28); self.nxt:SetPoint("BOTTOMRIGHT", -14, 4)
    self.nxt:SetScript("OnClick", function() self.idx = math.min(#CdG.GUIDE, self.idx + 1); UI.Refresh() end)
    self.pg = CdG.Text(b, 11, "muted"); self.pg:SetPoint("BOTTOM", 0, 12)
    self.page = page
end

function p:refresh()
    local G = CdG.GUIDE
    local rows = {}
    for i, ch in ipairs(G) do
        rows[#rows + 1] = { i = i, name = format("|cff8a8070%2d|r   %s", i, ch[1]), selected = i == self.idx,
            nameColor = i == self.idx and C.gold or (ch[1]:find("Novedades") and C.good or C.text), edge = i == self.idx and C.gold or nil }
    end
    self.rows:Fill(rows)
    local ch = G[self.idx]
    self.page:SetTitle("Capítulo " .. self.idx)
    self.num:SetText(CdG.Upper(format("Capítulo %d de %d", self.idx, #G)))
    self.title:SetText(ch[1])
    self.text:SetText(ch[2])
    self.sc:SetChildHeight((self.text:GetHeight() or 200) + 10)
    if self.shown ~= self.idx then self.shown = self.idx; self.sc:SetVerticalScroll(0) end
    self.pg:SetText(format("%d / %d", self.idx, #G))
    self.prev:SetEnabledLook(self.idx > 1); self.nxt:SetEnabledLook(self.idx < #G)
    self.login:Refresh()
end
