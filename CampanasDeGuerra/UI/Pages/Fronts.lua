-- ============================================================================
-- Campañas de Guerra 8 - Frentes
-- Los frentes de la 3.3.5 por continente: estado de la rotación, marcador y, del
-- elegido, cada punto con quién lo tiene, desde cuándo y cuándo vuelve a la guerra.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI

local p = UI.Page({ key = "fronts", group = "guerra", order = 3, title = "Frentes", icon = "Interface\\Icons\\INV_Misc_Map02",
    sub = "Todas las zonas de exterior son un frente: un camino de puntos entre dos capitales.", tick = 2 })

local CONTS = { { "Reinos del Este", "Reinos del Este" }, { "Kalimdor", "Kalimdor" }, { "Terrallende", "Terrallende" }, { "Rasganorte", "Rasganorte" } }
local LW = 330
local ORDER = { war = 1, counter = 2, conquered = 3, held = 4, calm = 5 }

function p:build(f)
    self.cont = (CdG.current and CdG.current.continent) or "Reinos del Este"
    self.tabs = K.Tabs(f, CONTS, function() return self.cont end, function(v) self.cont = v; self.sel = nil; UI.Refresh() end, 130, 26)
    self.tabs:SetPoint("TOPLEFT")
    self.onlyWar = CdG.Toggle(f, "Solo los que están en guerra", function() return self.only end, function(v) self.only = v; UI.Refresh() end)
    self.onlyWar:SetWidth(220); self.onlyWar:SetPoint("TOPRIGHT", 0, -2)

    local list = K.Card(f, "Frentes", "Interface\\Icons\\INV_BannerPVP_02")
    list:SetPoint("TOPLEFT", 0, -36); list:SetWidth(LW); list:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
    self.scroll = K.Scroll(list.body); self.scroll:SetPoint("TOPLEFT"); self.scroll:SetPoint("BOTTOMRIGHT", -12, 0)
    self.rows = K.Rows(self.scroll.child, 30, 24, 2)
    self.rows.onClick = function(d) self.sel = d.front; UI.Refresh() end
    self.listCard = list

    local det = K.Card(f, "Frente", "Interface\\Icons\\INV_Sword_27")
    det:SetPoint("TOPLEFT", list, "TOPRIGHT", 10, 0); det:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    local b = det.body
    self.img = CdG.ZoneImage(b, 270, 180); self.img:SetPoint("TOPRIGHT")
    local edge = CreateFrame("Frame", nil, b); edge:SetPoint("TOPLEFT", self.img, -1, 1); edge:SetPoint("BOTTOMRIGHT", self.img, 1, -1)
    CdG.Box(edge); edge:SetBackdropColor(0, 0, 0, 0); edge:SetBackdropBorderColor(rgba(C.goldDark))
    self.name = CdG.Title(b, 22); self.name:SetPoint("TOPLEFT"); self.name:SetPoint("RIGHT", self.img, "LEFT", -12, 0); self.name:SetJustifyH("LEFT")
    self.state = CdG.Text(b, 11); self.state:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, -4); self.state:SetPoint("RIGHT", self.img, "LEFT", -12, 0)
    self.state:SetJustifyH("LEFT")
    self.score = CdG.VersusBar(b, 14); self.score:SetPoint("TOPLEFT", 22, -60); self.score:SetPoint("RIGHT", self.img, "LEFT", -34, 0)
    self.next = CdG.Text(b, 10, "muted"); self.next:SetPoint("TOPLEFT", 0, -86); self.next:SetPoint("RIGHT", self.img, "LEFT", -12, 0); self.next:SetJustifyH("LEFT")
    self.desc = CdG.Text(b, 11); self.desc:SetPoint("TOPLEFT", 0, -112); self.desc:SetPoint("RIGHT", self.img, "LEFT", -12, 0); self.desc:SetJustifyH("LEFT")
    local hdr = CdG.Header(b, "Puntos, minas y fortalezas"); hdr:SetPoint("TOPLEFT", -6, -194); hdr:SetPoint("RIGHT", 6, 0)
    local nodes = CreateFrame("Frame", nil, b); nodes:SetPoint("TOPLEFT", 0, -214); nodes:SetPoint("BOTTOMRIGHT", 0, 34)
    self.nscroll = K.Scroll(nodes); self.nscroll:SetPoint("TOPLEFT"); self.nscroll:SetPoint("BOTTOMRIGHT", -12, 0)
    self.nodes = K.Rows(self.nscroll.child, 24, 22, 1)
    local open = CdG.WarButton(b, "Ver en el mapa de campaña", "Interface\\Icons\\INV_Misc_Map_01", 220, 26); open:SetPoint("BOTTOMLEFT")
    open:SetScript("OnClick", function() if self.sel then UI.Open("map", self.sel.map) end end)
end

function p:refresh()
    self.tabs:Refresh(); self.onlyWar:Refresh()
    local t = time()
    local list = {}
    for _, fr in ipairs(CdG.FRONTS) do
        if fr.continent == self.cont then
            local st = CdG.FrontState(fr, t)
            if not self.only or st == "war" or st == "counter" then list[#list + 1] = { fr, st } end
        end
    end
    table.sort(list, function(a, b)
        if ORDER[a[2]] ~= ORDER[b[2]] then return ORDER[a[2]] < ORDER[b[2]] end
        return a[1].name < b[1].name
    end)
    if not self.sel or self.sel.continent ~= self.cont then self.sel = (CdG.current and CdG.current.continent == self.cont and CdG.current) or (list[1] and list[1][1]) end
    local rows = {}
    for _, it in ipairs(list) do
        local fr, st = it[1], it[2]
        local info = CdG.STATE_INFO[st] or CdG.STATE_INFO.calm
        local a, h = CdG.FrontScore(fr)
        local w = CdG.FrontWinner(fr)
        rows[#rows + 1] = { front = fr, icon = "Interface\\Icons\\INV_BannerPVP_02", name = fr.name, edge = info.color,
            mid = info.label, right = w and K.FC(w, "Ganado") or format("|cff4a8cff%d|r - |cffff4033%d|r", a, h),
            nameColor = fr == CdG.current and C.good or (fr == self.sel and C.gold) or C.text, selected = fr == self.sel,
            tip = { fr.name, (CdG.FrontStateText(fr, t)) } }
    end
    self.rows:Fill(rows)
    self.scroll:SetChildHeight(#rows * 26)
    self.listCard.extra:SetText(#rows .. " frentes")
    local fr = self.sel
    if not fr then return end
    self.name:SetText(fr.name)
    local text, st = CdG.FrontStateText(fr, t)
    local col = (CdG.STATE_INFO[st] or CdG.STATE_INFO.calm).color
    self.state:SetText(text); self.state:SetTextColor(col[1], col[2], col[3])
    local a, h, n = CdG.FrontScore(fr)
    self.score:SetScore(a, h)
    local ns = CdG.FrontNextStart and CdG.FrontNextStart(fr, t)
    self.next:SetText(format("%d puntos de control · %s", n, (st ~= "war" and ns) and ("vuelve a la guerra el " .. date("%d/%m a las %H:%M", ns)) or "capturables ahora"))
    self.desc:SetText(fr.desc or "")
    self.img:SetMap(fr.map)
    local nrows = {}
    for _, nd in ipairs(CdG.BY_MAP[fr.map] or {}) do
        local o, tt, who, g = CdG.GetOwner(nd.id)
        local right = ""
        if CdG.WAR[nd.kind] then
            right = o and (K.FC(o) .. (tt and tt > 0 and ("  |cff999999" .. CdG.Ago(tt) .. "|r") or "")) or "|cff999999Neutral|r"
        end
        nrows[#nrows + 1] = { node = nd, owner = o, name = nd.name, mid = CdG.KIND[nd.kind].label, right = right,
            tip = { nd.name, CdG.KIND[nd.kind].label, who and format("Tomado por %s%s", who, g and (" <" .. g .. ">") or "") or nil } }
    end
    self.nodes:Fill(nrows)
    self.nscroll:SetChildHeight(#nrows * 23)
end
