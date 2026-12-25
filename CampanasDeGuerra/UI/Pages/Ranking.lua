-- ============================================================================
-- Campañas de Guerra 8 - Clasificación y Salón de la Fama
-- El podio del mes arriba (cazador, conquistador y hermandad), y debajo las tablas:
-- jugadores, capturas por bando, hermandades, fortalezas y avanzadas, y los campeones
-- de los meses pasados. Con buscador por nombre o hermandad.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI
local MEDIA = CdG.MEDIA

local p = UI.Page({ key = "ranking", group = "honor", order = 1, title = "Clasificación", icon = "Interface\\Icons\\INV_Misc_Book_09",
    sub = "Quién manda este mes. Se reinicia el día 1 a las 04:00 y los campeones pasan al Salón de la Fama.", tick = 5 })

local TABS = {
    { "players", "Jugadores", "Interface\\Icons\\Ability_DualWield" },
    { "guilds", "Hermandades", "Interface\\Icons\\INV_Shirt_GuildTabard_01" },
    { "keeps", "Fortalezas", "Interface\\Icons\\INV_BannerPVP_02" },
    { "fame", "Salón de la Fama", "Interface\\Icons\\INV_Misc_Trophy_03" },
}
local RACE_TC = {
    Human = { 0, 0.125, 0, 0.25 }, Dwarf = { 0.125, 0.25, 0, 0.25 }, Gnome = { 0.25, 0.375, 0, 0.25 },
    NightElf = { 0.375, 0.5, 0, 0.25 }, Draenei = { 0.5, 0.625, 0, 0.25 },
    Tauren = { 0, 0.125, 0.25, 0.5 }, Scourge = { 0.125, 0.25, 0.25, 0.5 }, Troll = { 0.25, 0.375, 0.25, 0.5 },
    Orc = { 0.375, 0.5, 0.25, 0.5 }, BloodElf = { 0.5, 0.625, 0.25, 0.5 },
}
local function ClassIcon(class)
    local tc = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if tc then return "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes", { tc[1], tc[2], tc[3], tc[4] } end
end
local function RaceIcon(race, sex)
    local tc = RACE_TC[race or ""]
    if not tc then return nil end
    local off = (sex == 3) and 0.5 or 0
    return "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Races", { tc[1], tc[2], tc[3] + off, tc[4] + off }
end
local function ClassColor(class, f)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return { c.r, c.g, c.b, 1 } end
    return CdG.FactionColor(f)
end
local function Match(q, ...)
    if q == "" then return true end
    for i = 1, select("#", ...) do
        local s = select(i, ...)
        if s and s:lower():find(q, 1, true) then return true end
    end
end

-- ---------------------------------------------------------------------------
local function Podium(parent, title, icon)
    local c = CreateFrame("Frame", nil, parent)
    CdG.Inset(c, 0.9)
    c.glow = c:CreateTexture(nil, "BORDER"); c.glow:SetPoint("TOPLEFT", 1, -1); c.glow:SetPoint("BOTTOMRIGHT", -1, 1)
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetWidth(44); c.icon:SetHeight(44); c.icon:SetPoint("LEFT", 14, 0)
    c.icon:SetTexture(icon); c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    c.label = CdG.Label(c, title, "gold"); c.label:SetPoint("TOPLEFT", c.icon, "TOPRIGHT", 12, -1)
    c.name = CdG.Title(c, 18); c.name:SetPoint("TOPLEFT", c.label, "BOTTOMLEFT", 0, -3); c.name:SetPoint("RIGHT", -10, 0); c.name:SetJustifyH("LEFT")
    c.val = CdG.Text(c, 11, "muted"); c.val:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -3)
    function c:Set(name, col, val, fk)
        self.name:SetText(name or "—"); self.name:SetTextColor(rgba(col or C.muted))
        self.val:SetText(val or "")
        local fc = fk and CdG.FactionColor(fk) or C.goldDark
        CdG.Gradient(self.glow, "HORIZONTAL", fc[1], fc[2], fc[3], 0.22, 0)
    end
    return c
end

function p:build(f)
    self.tab = self.tab or "players"
    local PW = math.floor((UI.CW - 20) / 3)
    self.pod = {
        Podium(f, "Cazador del mes", "Interface\\Icons\\Ability_Hunter_MarkedForDeath"),
        Podium(f, "Conquistador del mes", "Interface\\Icons\\INV_BannerPVP_02"),
        Podium(f, "Hermandad del mes", "Interface\\Icons\\INV_Shirt_GuildTabard_01"),
    }
    for i, c in ipairs(self.pod) do c:SetWidth(PW); c:SetHeight(72); c:SetPoint("TOPLEFT", (i - 1) * (PW + 10), 0) end

    self.tabs = K.Tabs(f, TABS, function() return self.tab end, function(v) self.tab = v; self:Layout(); UI.Refresh() end, 150, 28)
    self.tabs:SetPoint("TOPLEFT", 0, -84)
    self.search = K.EditBox(f, 230, 28, "Buscar jugador u hermandad...")
    self.search:SetPoint("TOPRIGHT", 0, -84)
    self.search.onChange = function() UI.Refresh() end

    local area = CreateFrame("Frame", nil, f); area:SetPoint("TOPLEFT", 0, -122); area:SetPoint("BOTTOMRIGHT")
    local HW = math.floor((UI.CW - 10) / 2)
    -- jugadores: bajas (izquierda) y capturas por bando (derecha, dos columnas)
    local pl = K.Card(area, "Bajas del mes", "Interface\\Icons\\Ability_DualWield")
    pl:SetPoint("TOPLEFT"); pl:SetPoint("BOTTOMLEFT"); pl:SetWidth(HW)
    self.plRows = K.Rows(pl.body, 20, 24, 2)
    self.pl = pl
    local caps = K.Card(area, "Capturas del mes por bando", "Interface\\Icons\\INV_BannerPVP_01")
    caps:SetPoint("TOPLEFT", pl, "TOPRIGHT", 10, 0); caps:SetPoint("BOTTOMRIGHT")
    local cw = math.floor((UI.CW - HW - 10 - 20 - 10) / 2)
    local ca = CreateFrame("Frame", nil, caps.body); ca:SetPoint("TOPLEFT", 0, -22); ca:SetWidth(cw); ca:SetPoint("BOTTOM")
    local ch = CreateFrame("Frame", nil, caps.body); ch:SetPoint("TOPLEFT", cw + 10, -22); ch:SetWidth(cw); ch:SetPoint("BOTTOM")
    local la = CdG.Label(caps.body, "Alianza"); la:SetPoint("TOPLEFT", 0, -2); la:SetTextColor(rgba(C.alliance))
    local lh = CdG.Label(caps.body, "Horda"); lh:SetPoint("TOPLEFT", cw + 10, -2); lh:SetTextColor(rgba(C.horde))
    self.capA = K.Rows(ca, 18, 23, 2); self.capH = K.Rows(ch, 18, 23, 2)
    self.caps = caps
    -- hermandades
    local gl = K.Card(area, "Hermandades", "Interface\\Icons\\INV_Shirt_GuildTabard_01")
    gl:SetPoint("TOPLEFT"); gl:SetPoint("BOTTOMRIGHT")
    gl.extra:SetText("Puntos = bajas + capturas x5")
    self.gRows = K.Rows(gl.body, 20, 24, 2)
    self.gl = gl
    -- fortalezas y avanzadas
    local kp = K.Card(area, "Fortalezas: victorias por hermandad", "Interface\\Icons\\INV_BannerPVP_02")
    kp:SetPoint("TOPLEFT"); kp:SetPoint("BOTTOMLEFT"); kp:SetWidth(HW)
    self.kRows = K.Rows(kp.body, 20, 24, 2)
    local op = K.Card(area, "Avanzadas: capturas por hermandad", "Interface\\Icons\\Achievement_BG_winWSG")
    op:SetPoint("TOPLEFT", kp, "TOPRIGHT", 10, 0); op:SetPoint("BOTTOMRIGHT")
    self.oRows = K.Rows(op.body, 20, 24, 2)
    self.kp, self.op = kp, op
    -- Salón de la Fama
    local fm = K.Card(area, "Campeones de cada mes", "Interface\\Icons\\INV_Misc_Trophy_03")
    fm:SetPoint("TOPLEFT"); fm:SetPoint("BOTTOMRIGHT")
    self.fmScroll = K.Scroll(fm.body); self.fmScroll:SetPoint("TOPLEFT"); self.fmScroll:SetPoint("BOTTOMRIGHT", -14, 0)
    self.fmRows = {}
    self.fmEmpty = K.Empty(fm.body, "Aún no ha terminado ninguna campaña. Los campeones de cada mes aparecerán aquí tras el reinicio del día 1.")
    self.fm = fm
    self:Layout()
end

function p:Layout()
    local t = self.tab
    local function vis(fr, on) if on then fr:Show() else fr:Hide() end end
    vis(self.pl, t == "players"); vis(self.caps, t == "players")
    vis(self.gl, t == "guilds")
    vis(self.kp, t == "keeps"); vis(self.op, t == "keeps")
    vis(self.fm, t == "fame")
    if self.search then vis(self.search, t ~= "fame") end
    self.tabs:Refresh()
end
function p:open(tab) if tab and self.tabs then self.tab = tab; self:Layout() end end

local function FameRow(parent, i)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(76); r:SetPoint("TOPLEFT", 0, -(i - 1) * 82); r:SetPoint("RIGHT")
    CdG.Inset(r, 0.6)
    r.side = r:CreateTexture(nil, "BORDER"); r.side:SetTexture(CdG.FLAT); r.side:SetWidth(3); r.side:SetPoint("TOPLEFT", 1, -1); r.side:SetPoint("BOTTOMLEFT", 1, 1)
    r.month = CdG.Title(r, 17); r.month:SetPoint("TOPLEFT", 14, -10)
    r.dom = CdG.VersusBar(r, 12); r.dom:SetPoint("TOPLEFT", 36, -44); r.dom:SetWidth(200)
    local x = 300
    r.cols = {}
    for j, lbl in ipairs({ "Cazador", "Conquistador", "Hermandad" }) do
        local l = CdG.Label(r, lbl, "muted"); l:SetPoint("TOPLEFT", x + (j - 1) * 200, -14)
        local v = CdG.Text(r, 13); v:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -4); v:SetWidth(190); v:SetJustifyH("LEFT")
        local n = CdG.Text(r, 10, "muted"); n:SetPoint("TOPLEFT", v, "BOTTOMLEFT", 0, -3)
        r.cols[j] = { v, n }
    end
    return r
end

function p:refresh()
    local db = CdG.db
    local q = (self.search:GetText() or ""):lower()
    -- podio
    local players = {}
    for name, e in pairs(db.board.players) do players[#players + 1] = { name = name, e = e } end
    table.sort(players, function(a, b) return (a.e.k or 0) > (b.e.k or 0) end)
    local top = players[1]
    if top and (top.e.k or 0) > 0 then self.pod[1]:Set(top.name, ClassColor(top.e.cl, top.e.f), format("%d bajas", top.e.k), top.e.f)
    else self.pod[1]:Set(nil, nil, "Nadie ha abatido a nadie este mes") end
    local capT
    for _, x in ipairs(players) do if (x.e.c or 0) > 0 and (not capT or x.e.c > capT.e.c) then capT = x end end
    if capT then self.pod[2]:Set(capT.name, ClassColor(capT.e.cl, capT.e.f), format("%d capturas", capT.e.c), capT.e.f)
    else self.pod[2]:Set(nil, nil, "Sin capturas este mes") end
    local guilds = CdG.GuildRanking()
    local g1 = guilds[1]
    if g1 then self.pod[3]:Set("<" .. g1.name .. ">", CdG.FactionColor(g1.f), format("%d puntos", g1.score), g1.f)
    else self.pod[3]:Set(nil, nil, "Sin hermandades todavía") end

    local t = self.tab
    if t == "players" then
        local rows, pos = {}, 0
        for i, x in ipairs(players) do
            if (x.e.k or 0) > 0 and Match(q, x.name, x.e.g) then
                pos = pos + 1
                local ic, tc = ClassIcon(x.e.cl)
                local rk = x.e.rk or 1
                rows[#rows + 1] = { icon = ic or "Interface\\Icons\\INV_Misc_QuestionMark", coords = tc,
                    name = format("|cff%s%2d.|r  %s%s", i <= 3 and "ffcc55" or "8a8070", i, x.name, rk >= 11 and "  |cffffcc55★|r" or ""),
                    nameColor = ClassColor(x.e.cl, x.e.f), mid = x.e.g and ("<" .. CdG.Cut(x.e.g, 22) .. ">") or "", right = tostring(x.e.k),
                    selected = x.name == CdG.myName, edge = CdG.FactionColor(x.e.f),
                    tip = { x.name, format("%s · rango %d (%s)", CdG.FactionName(x.e.f), rk, (CdG.RANKS[rk] or CdG.RANKS[1])[2]),
                        format("%d bajas · %d capturas este mes", x.e.k or 0, x.e.c or 0), x.e.g and ("Hermandad: <" .. x.e.g .. ">") or "" } }
                local _ = RaceIcon
            end
        end
        if #rows == 0 then rows[1] = { name = "Nadie ha abatido a nadie este mes", dim = true } end
        self.plRows:Fill(rows)
        for _, side in ipairs({ "A", "H" }) do
            local list = {}
            for _, x in ipairs(players) do if x.e.f == side and (x.e.c or 0) > 0 and Match(q, x.name, x.e.g) then list[#list + 1] = x end end
            table.sort(list, function(a, b) return (a.e.c or 0) > (b.e.c or 0) end)
            local r = {}
            for _, x in ipairs(list) do
                local ic, tc = ClassIcon(x.e.cl)
                r[#r + 1] = { icon = ic, coords = tc, name = CdG.Cut(x.name, 14), nameColor = ClassColor(x.e.cl, x.e.f), right = tostring(x.e.c), selected = x.name == CdG.myName }
            end
            if #r == 0 then r[1] = { name = "Nadie todavía", dim = true } end
            ;(side == "A" and self.capA or self.capH):Fill(r)
        end
    elseif t == "guilds" then
        local rows = {}
        for i, g in ipairs(guilds) do
            if Match(q, g.name) then
                rows[#rows + 1] = { emblem = g.f, name = format("|cff%s%2d.|r  <%s>", i <= 3 and "ffcc55" or "8a8070", i, g.name), nameColor = CdG.FactionColor(g.f),
                    mid = format("%d bajas · %d capturas", g.k, g.c), right = tostring(g.score), edge = CdG.FactionColor(g.f),
                    selected = IsInGuild() and GetGuildInfo("player") == g.name,
                    tip = { "<" .. g.name .. ">", format("%d bajas · %d capturas (x5) = %d puntos", g.k, g.c, g.score) } }
            end
        end
        if #rows == 0 then rows[1] = { name = "Sin hermandades todavía", dim = true } end
        self.gRows:Fill(rows)
    elseif t == "keeps" then
        for _, spec in ipairs({ { self.kRows, db.board.keeps, "keep" }, { self.oRows, db.board.outposts, "tower" } }) do
            local list = {}
            for _, e in pairs(spec[2]) do
                local n = CdG.NODES[e.id]
                if n and Match(q, e.g, n.name) then list[#list + 1] = { n = n, e = e } end
            end
            table.sort(list, function(a, b) return a.e.n > b.e.n end)
            local rows = {}
            for _, it in ipairs(list) do
                local _, _, _, curG = CdG.GetOwner(it.n.id)
                local holds = curG == it.e.g
                rows[#rows + 1] = { icon = MEDIA .. spec[3], coords = { 0, 1, 0, 1 }, name = CdG.Cut(it.n.name, 24), dim = not holds,
                    mid = "|cff" .. CdG.Hex(CdG.FactionColor(it.e.f)) .. "<" .. CdG.Cut(it.e.g or "?", 20) .. ">|r", right = tostring(it.e.n),
                    tip = { it.n.name, "<" .. (it.e.g or "?") .. ">", holds and "La tiene ahora." or "Ya no la tiene." } }
            end
            if #rows == 0 then rows[1] = { name = "Nadie todavía", dim = true } end
            spec[1]:Fill(rows)
        end
    else
        local fame = db.fame
        local FC = function(fk, s) return K.FC(fk, s or "—") end
        for i, w in ipairs(fame) do
            local r = self.fmRows[i] or FameRow(self.fmScroll.child, i)
            self.fmRows[i] = r
            local ws = CdG.WeekStart(w.week)
            r.month:SetText(CdG.IsMonthId(w.week) and CdG.MonthName(w.week) or ("Semana del " .. date("%d/%m", ws)))
            r.dom:SetScore(w.domA or 50, w.domH or 50, "%d%%  -  %d%%")
            local win = (w.domA or 50) >= (w.domH or 50) and "A" or "H"
            r.side:SetVertexColor(rgba(CdG.FactionColor(win)))
            r.cols[1][1]:SetText(FC(w.pf, w.player)); r.cols[1][2]:SetText(format("%d bajas", w.kills or 0))
            r.cols[2][1]:SetText(FC(w.cf, w.capturer)); r.cols[2][2]:SetText(format("%d capturas", w.caps or 0))
            r.cols[3][1]:SetText(FC(w.gf, w.guild and ("<" .. w.guild .. ">"))); r.cols[3][2]:SetText(format("%d puntos", w.gscore or 0))
            r:Show()
        end
        for i = #fame + 1, #self.fmRows do self.fmRows[i]:Hide() end
        self.fmScroll:SetChildHeight(#fame * 82)
        if fame[1] then self.fmEmpty:Hide() else self.fmEmpty:Show() end
    end
end
