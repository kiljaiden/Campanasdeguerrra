-- ============================================================================
-- Campañas de Guerra 8 - Hoja de servicio
-- Tu carrera: el rango con su insignia y la escalera de los 15 rangos, la gloria,
-- tus números de toda la vida y del mes, los más buscados del bando enemigo
-- (némesis) y el texto para compartir tus estadísticas.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI

local p = UI.Page({ key = "service", group = "honor", order = 2, title = "Hoja de servicio", icon = "Interface\\Icons\\Achievement_PVP_A_A",
    sub = "Tu carrera en la guerra. El rango se gana con gloria y nunca baja; desde el rango 11 los demás lo ven.", tick = 3 })

local LW = 330

local function ExportText()
    local ch, e = CdG.char, CdG.db.board.players[CdG.myName] or {}
    local a, h = CdG.Domination()
    return format("Campañas de Guerra · %s (%s)\nRango %d: %s · Gloria %d\nToda la vida: %d bajas, %d capturas, %d defensas, %d fortalezas, %d avanzadas, mejor racha %d\nEste mes: %d bajas, %d capturas\nDominación del mes: Alianza %.1f%% · Horda %.1f%%",
        CdG.myName, CdG.FactionName(CdG.myFK), ch.rank or 1, CdG.RANKS[ch.rank or 1][2], ch.glory or 0,
        ch.kills, ch.captures, ch.defends, ch.keeps, ch.outposts, ch.best, e.k or 0, e.c or 0, a, h)
end

function p:build(f)
    -- insignia y rango
    local badge = K.Card(f, "Tu rango", "Interface\\Icons\\Achievement_PVP_A_A")
    badge:SetPoint("TOPLEFT"); badge:SetWidth(LW); badge:SetHeight(300)
    local b = badge.body
    b.banner = b:CreateTexture(nil, "BACKGROUND"); b.banner:SetWidth(140); b.banner:SetHeight(250); b.banner:SetPoint("TOP", 0, 10); b.banner:SetAlpha(0.16)
    CdG.Skin(b.banner, function(t) t:SetTexture(CdG.theme.banner) end)
    self.crest = CdG.Crest(b, 86); self.crest:SetPoint("TOP", 0, -6)
    self.rankNum = CdG.Label(b, "", "muted"); self.rankNum:SetPoint("TOP", self.crest, "BOTTOM", 0, -6)
    self.rankName = CdG.Title(b, 26); self.rankName:SetPoint("TOP", self.rankNum, "BOTTOM", 0, -4)
    self.glory = CdG.Progress(b, 14); self.glory:SetPoint("TOPLEFT", 10, -170); self.glory:SetPoint("TOPRIGHT", -10, -170)
    self.next = CdG.Text(b, 11, "muted"); self.next:SetPoint("TOP", self.glory, "BOTTOM", 0, -6)
    self.how = CdG.Text(b, 10, "muted"); self.how:SetPoint("BOTTOMLEFT"); self.how:SetPoint("RIGHT"); self.how:SetJustifyH("LEFT")
    self.how:SetText("Gloria: +10 por baja, +15 por defensa, +25 por punto, +50 por avanzada, +60 por capital y +100 por fortaleza; más con los bonos de los frentes y los eventos.")

    -- escalera de rangos
    local ladder = K.Card(f, "Escalera de rangos", "Interface\\Icons\\INV_Misc_Note_02")
    ladder:SetPoint("TOPLEFT", badge, "BOTTOMLEFT", 0, -10); ladder:SetWidth(LW); ladder:SetPoint("BOTTOM")
    self.ladder = K.Rows(ladder.body, 15, 19, 1)

    -- números
    local MW = UI.CW - LW - 10
    local nums = K.Card(f, "Toda la vida", "Interface\\Icons\\INV_Misc_Book_11")
    nums:SetPoint("TOPLEFT", badge, "TOPRIGHT", 10, 0); nums:SetWidth(MW); nums:SetHeight(150)
    local SW = math.floor((MW - 20) / 4)
    self.stats = {}
    for i, lbl in ipairs({ "Bajas", "Capturas", "Defensas", "Muertes", "Fortalezas", "Avanzadas", "Mejor racha", "Bajas por muerte" }) do
        local s = K.Stat(nums.body, lbl, SW); s:SetPoint("TOPLEFT", ((i - 1) % 4) * SW, -math.floor((i - 1) / 4) * 52)
        self.stats[i] = s
    end
    local month = K.Card(f, "Este mes", "Interface\\Icons\\INV_Misc_PocketWatch_01")
    month:SetPoint("TOPLEFT", nums, "BOTTOMLEFT", 0, -10); month:SetWidth(MW); month:SetHeight(140)
    self.mstats = {}
    for i, lbl in ipairs({ "Bajas", "Capturas", "Puesto", "Monedas" }) do
        local s = K.Stat(month.body, lbl, SW); s:SetPoint("TOPLEFT", (i - 1) * SW, 0)
        self.mstats[i] = s
    end
    self.season = CdG.Text(month.body, 10, "muted"); self.season:SetPoint("BOTTOMLEFT"); self.season:SetPoint("RIGHT"); self.season:SetJustifyH("LEFT")

    -- némesis y exportar
    local HW = math.floor((MW - 10) / 2)
    local nem = K.Card(f, "Los más buscados", "Interface\\Icons\\Ability_Hunter_MarkedForDeath")
    nem:SetPoint("TOPLEFT", month, "BOTTOMLEFT", 0, -10); nem:SetWidth(HW); nem:SetPoint("BOTTOM")
    nem.extra:SetText("bando enemigo")
    self.nemRows = K.Rows(nem.body, 5, 26, 3)
    local nt = CdG.Text(nem.body, 10, "muted"); nt:SetPoint("BOTTOMLEFT"); nt:SetPoint("RIGHT"); nt:SetJustifyH("LEFT")
    nt:SetText("Los 5 enemigos con más bajas del mes. Si te cruzas con uno, te avisa (se quita en Ajustes).")
    local ex = K.Card(f, "Compartir mis estadísticas", "Interface\\Icons\\INV_Letter_15")
    ex:SetPoint("TOPLEFT", nem, "TOPRIGHT", 10, 0); ex:SetPoint("BOTTOMRIGHT")
    self.export = K.TextArea(ex.body, HW - 20, 10, "")
    self.export:SetPoint("TOPLEFT"); self.export:SetPoint("BOTTOMRIGHT", 0, 32)
    local sel = CdG.WarButton(ex.body, "Seleccionar todo", "Interface\\Icons\\INV_Misc_Note_01", 150, 26); sel:SetPoint("BOTTOMLEFT")
    sel:SetScript("OnClick", function() self.export.edit:SetFocus(); self.export.edit:HighlightText() end)
    local hint = CdG.Text(ex.body, 10, "muted"); hint:SetPoint("LEFT", sel, "RIGHT", 10, 0); hint:SetText("y Ctrl+C para copiar")
end

function p:open(what)
    if what == "export" and self.export then
        self.export:SetText(ExportText()); self.export.edit:SetFocus(); self.export.edit:HighlightText()
    end
end

function p:refresh()
    local ch = CdG.char
    local idx, _, nextAt = CdG.RankFor(ch.glory or 0)
    local rk = ch.rank or idx
    self.crest:SetFaction(CdG.myFK)
    self.rankNum:SetText(CdG.Upper(format("Rango %d de %d", rk, #CdG.RANKS)))
    self.rankName:SetText(CdG.RANKS[rk][2])
    local cur = CdG.RANKS[idx][1]
    if nextAt then
        self.glory:SetValue(((ch.glory or 0) - cur) / (nextAt - cur), C.gold)
        self.glory.text:SetText(format("%d / %d de gloria", ch.glory or 0, nextAt))
        self.next:SetText(format("Te faltan %d para %s", nextAt - (ch.glory or 0), CdG.RANKS[idx + 1][2]))
    else
        self.glory:SetValue(1, C.gold); self.glory.text:SetText(format("%d de gloria", ch.glory or 0)); self.next:SetText("Has llegado al rango máximo.")
    end
    local rows = {}
    for i = #CdG.RANKS, 1, -1 do
        local r = CdG.RANKS[i]
        rows[#rows + 1] = { name = format("%2d.  %s", i, r[2]), right = tostring(r[1]), selected = i == rk, dim = i > rk,
            nameColor = i == rk and C.gold or (i < rk and C.text or C.muted), color = i <= rk and C.gold or C.muted,
            edge = i == 11 and C.goldDark or nil, tip = i == 11 and { r[2], "Desde este rango los demás jugadores lo ven en tu ficha." } or nil }
    end
    self.ladder:Fill(rows)
    local kd = (ch.deaths or 0) > 0 and format("%.2f", (ch.kills or 0) / ch.deaths) or tostring(ch.kills or 0)
    local vals = { ch.kills, ch.captures, ch.defends, ch.deaths, ch.keeps, ch.outposts, ch.best, kd }
    for i, s in ipairs(self.stats) do s:Set(tostring(vals[i] or 0), i == 1 and C.gold or C.text) end
    local e = CdG.db.board.players[CdG.myName] or {}
    local list = {}
    for name, x in pairs(CdG.db.board.players) do if (x.k or 0) > 0 then list[#list + 1] = { name, x.k } end end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    local pos
    for i, x in ipairs(list) do if x[1] == CdG.myName then pos = i end end
    self.mstats[1]:Set(tostring(e.k or 0), C.gold)
    self.mstats[2]:Set(tostring(e.c or 0))
    self.mstats[3]:Set(pos and ("#" .. pos) or "-")
    self.mstats[4]:Set(format("%d/%d", ch.coins or 0, CdG.MAX_COINS))
    self.season:SetText(format("Campaña de %s · reinicio en %s", CdG.MonthName(CdG.db.board.week), CdG.Countdown(CdG.SeasonLeft())))
    -- némesis
    local nem, nrows = CdG.Nemesis(), {}
    local ordered = {}
    for name, i in pairs(nem) do ordered[i] = name end
    for i = 1, 5 do
        local name = ordered[i]
        if name then
            local x = CdG.db.board.players[name] or {}
            local cc = x.cl and RAID_CLASS_COLORS and RAID_CLASS_COLORS[x.cl]
            nrows[#nrows + 1] = { icon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath", name = format("%d. %s", i, name),
                nameColor = cc and { cc.r, cc.g, cc.b, 1 } or CdG.FactionColor(x.f), mid = x.g and ("<" .. CdG.Cut(x.g, 16) .. ">") or "",
                right = format("%d bajas", x.k or 0), color = C.bad }
        end
    end
    if #nrows == 0 then nrows[1] = { name = "Nadie del otro bando ha abatido a nadie este mes", dim = true } end
    self.nemRows:Fill(nrows)
    if not self.export.edit:HasFocus() then self.export:SetText(ExportText()) end
end
