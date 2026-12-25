-- ============================================================================
-- Campañas de Guerra 8 - Campos y arenas (sustituye al «Panel JcJ» y a la tecla H)
--   Campos de batalla: ficha de cada campo con su mapa, apuntarse solo o con el grupo y tus tácticas
--   Arena: tus equipos, tus grupos de arena anotados y marcar la cola de arena
--   Temporizadores: Conquista del Invierno, colas y qué enseña la lista de seguimiento
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI

local p = UI.Page({ key = "pvp", group = "accion", order = 2, title = "Campos y arenas", icon = "Interface\\Icons\\Achievement_BG_winWSG",
    sub = "Apúntate a un campo de batalla desde cualquier sitio, prepara la arena y lleva tus tácticas. También con la tecla H.", tick = 1 })

local TABS = {
    { "bg", "Campos de batalla", "Interface\\Icons\\Achievement_BG_winWSG" },
    { "arena", "Arena", "Interface\\Icons\\Achievement_Arena_2v2_7" },
    { "timers", "Temporizadores", "Interface\\Icons\\INV_Misc_PocketWatch_01" },
}
local INFO = {
    { "WarsongGulch", "Garganta Grito de Guerra", "Warsong Gulch", "10 contra 10", 10, "Captura la bandera: gana el primero que se lleve 3 banderas a su base." },
    { "ArathiBasin", "Cuenca de Arathi", "Arathi Basin", "15 contra 15", 20, "Toma y defiende 5 bases: gana el primero en llegar a 1600 recursos." },
    { "AlteracValley", "Valle de Alterac", "Alterac Valley", "40 contra 40", 51, "Acaba con el general enemigo o deja a su ejército sin refuerzos." },
    { "NetherstormArena", "Ojo de la Tormenta", "Eye of the Storm", "15 contra 15", 61, "Controla las 4 torres y lleva la bandera del centro: 1600 recursos." },
    { "StrandoftheAncients", "Playa de los Ancestros", "Strand of the Ancients", "15 contra 15", 71, "Ataca la fortaleza con vehículos y luego defiéndela: gana quien llegue antes a la reliquia." },
    { "IsleofConquest", "Isla de la Conquista", "Isle of Conquest", "40 contra 40", 71, "Toma talleres, muelles y el hangar, rompe la muralla y acaba con el jefe enemigo." },
}
local BY = {}
for _, e in ipairs(INFO) do BY[e[2]] = e; BY[e[3]] = e end

local Q
local function GroupOK() return CdG.GroupLeaderOK() end
local LW = 250

-- ---------------------------------------------------------------------------
function p:build(f)
    Q = CdG.Queue
    self.tab = self.tab or "bg"
    self.tabs = K.Tabs(f, TABS, function() return self.tab end, function(v) self:Show(v) end, 170, 28)
    self.tabs:SetPoint("TOPLEFT")
    local classic = p:Action("Ventana clásica", "Interface\\Icons\\Achievement_BG_winAB", function() CdG.OpenClassicPvP() end, 150)
    classic.tip = "Abre la ventana JcJ de Blizzard de siempre."
    -- barra de colas (común a todas las pestañas)
    local qb = CreateFrame("Frame", nil, f)
    qb:SetPoint("BOTTOMLEFT"); qb:SetPoint("BOTTOMRIGHT"); qb:SetHeight(34)
    CdG.Inset(qb, 0.8)
    qb.icon = qb:CreateTexture(nil, "ARTWORK"); qb.icon:SetWidth(20); qb.icon:SetHeight(20); qb.icon:SetPoint("LEFT", 10, 0)
    qb.icon:SetTexture("Interface\\Icons\\Ability_Warrior_Charge"); qb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    qb.text = CdG.Text(qb, 11); qb.text:SetPoint("LEFT", qb.icon, "RIGHT", 8, 0); qb.text:SetPoint("RIGHT", -150, 0); qb.text:SetJustifyH("LEFT")
    local leave = CdG.WarButton(qb, "Salir de las colas", "Interface\\Icons\\Spell_ChargeNegative", 140, 24); leave:SetPoint("RIGHT", -5, 0)
    leave:SetScript("OnClick", function() Q.LeaveAll(); UI.Refresh() end)
    self.qb = qb
    self.panes = {}
    for _, t in ipairs(TABS) do
        local pane = CreateFrame("Frame", nil, f)
        pane:SetPoint("TOPLEFT", 0, -38); pane:SetPoint("BOTTOMRIGHT", 0, 44)
        pane:Hide()
        self.panes[t[1]] = pane
    end
    self:BuildBG(self.panes.bg)
    self:BuildArena(self.panes.arena)
    self:BuildTimers(self.panes.timers)
    local ev = CreateFrame("Frame"); ev:RegisterEvent("ARENA_TEAM_ROSTER_UPDATE"); ev:RegisterEvent("ARENA_TEAM_UPDATE")
    ev:SetScript("OnEvent", function() if self.panes.arena:IsVisible() then UI.Refresh() end end)
end

function p:Show(tab)
    self.tab = tab
    for k, pane in pairs(self.panes) do if k == tab then pane:Show() else pane:Hide() end end
    self.tabs:Refresh()
    if tab == "bg" then self.bgDirty = true end
    UI.Refresh()
end
function p:open(tab)
    if tab and self.panes[tab] then self:Show(tab) else self:Show(self.tab or "bg") end
end

-- ---------------------------------------------------------------------------
-- Campos de batalla
-- ---------------------------------------------------------------------------
-- el mapa de un campo recortado a la medida (las 12 piezas del mapa del mundo con desplazamiento)
local function MapView(parent, w, h)
    local sf = CreateFrame("ScrollFrame", nil, parent); sf:SetWidth(w); sf:SetHeight(h)
    local c = CreateFrame("Frame", nil, sf); local s = w / 1002
    c:SetWidth(w); c:SetHeight(668 * s); sf:SetScrollChild(c)
    sf.tiles = {}
    for i = 1, 12 do
        local t = c:CreateTexture(nil, "ARTWORK"); t:SetWidth(256 * s); t:SetHeight(256 * s)
        t:SetPoint("TOPLEFT", ((i - 1) % 4) * 256 * s, -math.floor((i - 1) / 4) * 256 * s)
        sf.tiles[i] = t
    end
    function sf:SetMap(file)
        for i, t in ipairs(self.tiles) do t:SetTexture("Interface\\WorldMap\\" .. file .. "\\" .. file .. i); t:SetVertexColor(0.92, 0.88, 0.80) end
        if self.UpdateScrollChildRect then self:UpdateScrollChildRect() end
        self:SetVerticalScroll(math.max(0, (668 * s - h) / 2))
    end
    return sf
end

function p:BuildBG(pane)
    local list = K.Card(pane, "Campos", "Interface\\Icons\\Achievement_BG_winWSG")
    list:SetPoint("TOPLEFT"); list:SetPoint("BOTTOMLEFT"); list:SetWidth(LW)
    self.bgRows = K.Rows(list.body, 12, 26, 2)
    self.bgRows.onClick = function(d) self:Choose(d.name) end

    local card = K.Card(pane, "Ficha del campo", "Interface\\Icons\\INV_Misc_Map_01")
    card:SetPoint("TOPLEFT", list, "TOPRIGHT", 10, 0); card:SetPoint("BOTTOMRIGHT")
    local b = card.body
    local CW = UI.CW - LW - 10 - 20
    local BH = 190
    local banner = MapView(b, CW, BH); banner:SetPoint("TOPLEFT")
    local shade = b:CreateTexture(nil, "OVERLAY"); shade:SetPoint("BOTTOMLEFT", banner); shade:SetPoint("BOTTOMRIGHT", banner); shade:SetHeight(70)
    CdG.Gradient(shade, "VERTICAL", 0, 0, 0, 0.92, 0)
    local over = CreateFrame("Frame", nil, b); over:SetAllPoints(banner); over:SetFrameLevel(banner:GetFrameLevel() + 3)
    self.bgName = CdG.Title(over, 22); self.bgName:SetPoint("BOTTOMLEFT", 12, 26); self.bgName:SetJustifyH("LEFT")
    self.bgSub = CdG.Text(over, 11, "gold"); self.bgSub:SetPoint("BOTTOMLEFT", 12, 9); self.bgSub:SetJustifyH("LEFT")
    local edge = b:CreateTexture(nil, "OVERLAY"); edge:SetHeight(1); edge:SetPoint("TOPLEFT", banner, "BOTTOMLEFT"); edge:SetPoint("TOPRIGHT", banner, "BOTTOMRIGHT")
    CdG.Gradient(edge, "HORIZONTAL", C.gold[1], C.gold[2], C.gold[3], 0.7, 0.1)
    -- para «aleatorio»: los seis campos en miniatura
    local mosaic = CreateFrame("Frame", nil, b); mosaic:SetAllPoints(banner); mosaic:SetFrameLevel(banner:GetFrameLevel() + 2)
    local TW, TH = math.floor((CW - 8) / 3), math.floor((BH - 4) / 2)
    mosaic.tiles = {}
    for i, e in ipairs(INFO) do
        local t = CreateFrame("Button", nil, mosaic); t:SetWidth(TW); t:SetHeight(TH)
        t:SetPoint("TOPLEFT", ((i - 1) % 3) * (TW + 4), -math.floor((i - 1) / 3) * (TH + 4))
        t.map = MapView(t, TW, TH); t.map:SetPoint("TOPLEFT"); t.map:SetMap(e[1]); t.map:EnableMouse(false)
        local o = CreateFrame("Frame", nil, t); o:SetAllPoints(); o:SetFrameLevel(t.map:GetFrameLevel() + 2)
        local sh = o:CreateTexture(nil, "ARTWORK"); sh:SetPoint("BOTTOMLEFT"); sh:SetPoint("BOTTOMRIGHT"); sh:SetHeight(24)
        CdG.Gradient(sh, "VERTICAL", 0, 0, 0, 0.85, 0)
        t.label = CdG.Text(o, 10); t.label:SetPoint("BOTTOM", 0, 6); t.label:SetWidth(TW - 4); t.label:SetText(e[2])
        t.hl = o:CreateTexture(nil, "OVERLAY"); t.hl:SetTexture(CdG.FLAT); t.hl:SetAllPoints(); t.hl:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 0.16); t.hl:Hide()
        t:SetScript("OnEnter", function(me) me.hl:Show() end)
        t:SetScript("OnLeave", function(me) me.hl:Hide() end)
        t:SetScript("OnClick", function(me)
            for _, r in ipairs(self.bgRows.rows) do if r.data and BY[r.data.name] == me.info then self:Choose(r.data.name) return end end
            self:Choose(me.info[2])
        end)
        t.info = e
        mosaic.tiles[i] = t
    end
    self.banner, self.shade, self.mosaic = banner, shade, mosaic
    self.bgGoal = CdG.Text(b, 12); self.bgGoal:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", 0, -10); self.bgGoal:SetPoint("RIGHT"); self.bgGoal:SetJustifyH("LEFT")
    self.bgState = CdG.Text(b, 11, "muted"); self.bgState:SetPoint("TOPLEFT", self.bgGoal, "BOTTOMLEFT", 0, -6); self.bgState:SetJustifyH("LEFT")
    self.join = CdG.WarButton(b, "Apuntarme", "Interface\\Icons\\Achievement_BG_winWSG", 150, 28); self.join:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", 0, -64)
    self.join:SetScript("OnClick", function() if self.sel then Q.JoinBG(self.sel, false); UI.Refresh() end end)
    self.gjoin = CdG.WarButton(b, "Apuntar al grupo", "Interface\\Icons\\Achievement_BG_winAB", 170, 28); self.gjoin:SetPoint("LEFT", self.join, "RIGHT", 6, 0)
    self.gjoin.tip = "Tienes que ser el líder del grupo."
    self.gjoin:SetScript("OnClick", function() if self.sel then Q.JoinBG(self.sel, true); UI.Refresh() end end)
    self.honor = CdG.Text(b, 11, "gold"); self.honor:SetPoint("LEFT", self.gjoin, "RIGHT", 14, 0); self.honor:SetPoint("RIGHT"); self.honor:SetJustifyH("RIGHT")
    -- tácticas
    local hdr = CdG.Header(b, "Mis tácticas"); hdr:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", -6, -104); hdr:SetPoint("RIGHT", 6, 0)
    local note = K.TextArea(b, CW, 10, "Escribe aquí tus tácticas o rutas. La primera línea sale en la lista de seguimiento cuando estás dentro.")
    note:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", 0, -126); note:SetPoint("BOTTOMRIGHT")
    note.onChange = function(text) if self.sel then CdG.PvPNotes()[self.sel] = text end end
    self.note = note
end

function p:Choose(nm)
    self.sel = nm
    self.note:SetText(nm and CdG.PvPNotes()[nm] or "")
    local e = nm and BY[nm]
    self.bgName:SetText(nm or "")
    if e then
        self.mosaic:Hide(); self.banner:Show(); self.banner:SetMap(e[1]); self.shade:Show()
        self.bgSub:SetText(e[4] .. "  ·  nivel " .. e[5] .. "+")
        self.bgGoal:SetText(e[6])
    else
        self.banner:Hide(); self.shade:Hide(); self.mosaic:Show(); self.bgName:SetText(""); self.bgSub:SetText("")
        self.bgGoal:SetText("|cffffcc55" .. (nm or "") .. "|r: te toca uno al azar entre los de tu nivel, y la primera victoria del día da honor y puntos de arena de más. Pulsa un campo para ver su ficha.")
    end
    UI.Refresh()
end

function p:RefreshBG()
    local items = {}
    local notes = CdG.PvPNotes()
    for i = 1, (GetNumBattlegroundTypes and GetNumBattlegroundTypes() or 0) do
        local n, _, isHoliday = GetBattlegroundInfo(i)
        if n then
            local st = Q.StatusOf(n)
            items[#items + 1] = { name = n, icon = isHoliday and "Interface\\Icons\\Achievement_BG_winAB" or "Interface\\Icons\\Achievement_BG_winWSG",
                mid = st == "queued" and "|cffffcc55en cola|r" or st == "active" and "|cff5cdc7adentro|r" or "",
                right = (notes[n] or "") ~= "" and "nota" or "", color = C.muted, selected = n == self.sel,
                edge = isHoliday and C.gold or nil, tip = isHoliday and { n, "Fin de semana festivo: más honor." } or nil }
        end
    end
    if #items == 0 then
        for _, e in ipairs(INFO) do
            items[#items + 1] = { name = e[2], icon = "Interface\\Icons\\Achievement_BG_winWSG", right = (notes[e[2]] or "") ~= "" and "nota" or "", color = C.muted,
                selected = e[2] == self.sel }
        end
    end
    self.bgRows:Fill(items)
    if not self.sel and items[1] then self.sel = items[1].name; self:Choose(self.sel) return end
    local st = self.sel and Q.StatusOf(self.sel)
    local can = true
    for i = 1, (GetNumBattlegroundTypes and GetNumBattlegroundTypes() or 0) do
        local n, canEnter = GetBattlegroundInfo(i)
        if n == self.sel then can = canEnter and true or false end
    end
    if st == "queued" then self.bgState:SetText("|cffffcc55Estás en cola para este campo.|r")
    elseif st == "active" then self.bgState:SetText("|cff5cdc7aEstás dentro de este campo.|r")
    elseif not can then self.bgState:SetText("|cffff6650No puedes entrar con tu nivel.|r")
    else self.bgState:SetText("Puedes apuntarte solo o con tu grupo (si eres el líder).") end
    local rec = self.sel and CdG.Field.Record(self.sel)
    if rec then self.bgState:SetText((self.bgState:GetText() or "") .. "\n|cffffcc55Tu historial:|r " .. rec) end
    self.join:SetEnabledLook(can and st ~= "queued" and st ~= "active")
    self.gjoin:SetEnabledLook(can and GroupOK())
    local hon = GetHonorCurrency and GetHonorCurrency() or 0
    local ar = GetArenaCurrency and GetArenaCurrency() or 0
    self.honor:SetText(format("Honor |cffffffff%d|r   Arena |cffffffff%d|r", hon, ar))
end

-- ---------------------------------------------------------------------------
-- Arena
-- ---------------------------------------------------------------------------
function p:BuildArena(pane)
    local LWA = math.floor((UI.CW - 10) / 2)
    local teams = K.Card(pane, "Tus equipos", "Interface\\Icons\\Achievement_Arena_2v2_7")
    teams:SetPoint("TOPLEFT"); teams:SetWidth(LWA); teams:SetHeight(170)
    self.teamRows = K.Rows(teams.body, 3, 34, 4)

    local q = K.Card(pane, "Apuntarse a arena", "Interface\\Icons\\Achievement_Arena_3v3_7")
    q:SetPoint("TOPLEFT", teams, "BOTTOMLEFT", 0, -10); q:SetWidth(LWA); q:SetPoint("BOTTOM")
    local rated = false
    local rt = CdG.Toggle(q.body, "Puntuada (con tu equipo)", function() return rated end, function(v) rated = v and true or false end,
        "Sin marcar: escaramuza. Puntuada: tienes que ser el líder de un grupo de tu equipo de arena.")
    rt:SetPoint("TOPLEFT"); rt:SetWidth(240)
    local x = 0
    for _, sz in ipairs({ 2, 3, 5 }) do
        local bt = CdG.WarButton(q.body, sz .. "c" .. sz, "Interface\\Icons\\Achievement_Arena_" .. sz .. "v" .. sz .. "_7", 110, 32)
        bt:SetPoint("TOPLEFT", x, -32); x = x + 116
        bt:SetScript("OnClick", function() Q.MarkArena(sz, rated, GroupOK()); UI.Refresh() end)
        bt.tip = "Marca la arena " .. sz .. "c" .. sz .. ": al hablar con un maestro de batalla de arena entras en cola sola."
    end
    local how = CdG.Text(q.body, 11, "muted"); how:SetPoint("TOPLEFT", 0, -76); how:SetPoint("RIGHT"); how:SetJustifyH("LEFT")
    how:SetText("En la 3.3.5 la cola de arena solo se puede pedir hablando con un maestro de batalla de arena. Márcala aquí y, en cuanto hables con él, Campañas de Guerra te apunta sola.")

    local grp = K.Card(pane, "Mis grupos de arena", "Interface\\Icons\\INV_Misc_GroupNeedMore")
    grp:SetPoint("TOPLEFT", teams, "TOPRIGHT", 10, 0); grp:SetPoint("BOTTOMRIGHT")
    local gl = CreateFrame("Frame", nil, grp.body); gl:SetPoint("TOPLEFT"); gl:SetPoint("RIGHT"); gl:SetHeight(240)
    self.grpRows = K.Rows(gl, 8, 26, 2)
    self.grpRows.onClick = function(d, btn)
        if btn == "RightButton" then table.remove(CdG.ArenaGroups(), d.idx); UI.Refresh()
        else for n in (d.members or ""):gmatch("[^,%s]+") do InviteUnit(n) end end
    end
    local size = 2
    local hdr = CdG.Header(grp.body, "Nuevo grupo"); hdr:SetPoint("BOTTOMLEFT", -6, 92); hdr:SetPoint("RIGHT", 6, 0)
    local sizeBtn = CdG.WarButton(grp.body, "2c2", nil, 56, 26); sizeBtn:SetPoint("BOTTOMLEFT", 0, 58)
    sizeBtn:SetScript("OnClick", function(me) size = size == 2 and 3 or (size == 3 and 5 or 2); me:SetLabel(size .. "c" .. size) end)
    local nameEB = K.EditBox(grp.body, LWA - 20 - 62, 26, "Nombre del grupo"); nameEB:SetPoint("BOTTOMLEFT", 62, 58)
    local memEB = K.EditBox(grp.body, LWA - 20 - 112, 26, "Compañeros, separados por comas"); memEB:SetPoint("BOTTOMLEFT", 0, 26)
    local add = CdG.WarButton(grp.body, "Añadir", "Interface\\Icons\\Spell_ChargePositive", 106, 26); add:SetPoint("BOTTOMRIGHT", 0, 26)
    add:SetScript("OnClick", function()
        local n, m = nameEB:GetText(), memEB:GetText()
        if n == "" then CdG.Print("Ponle un nombre al grupo.") return end
        table.insert(CdG.ArenaGroups(), { size = size, name = n, members = m })
        nameEB:SetText(""); memEB:SetText("")
        UI.Refresh()
    end)
    local tip = CdG.Text(grp.body, 10, "muted"); tip:SetPoint("BOTTOMLEFT"); tip:SetText("Clic en un grupo: invitar a todos · Clic derecho: borrarlo")
end

function p:RefreshArena()
    local items = {}
    for i = 1, 3 do
        local name, sz, rating, played, wins = GetArenaTeam(i)
        if name then
            local members = {}
            for j = 1, (GetNumArenaTeamMembers(i) or 0) do
                local mn, _, _, _, online = GetArenaTeamRosterInfo(i, j)
                if mn then members[#members + 1] = online and mn or ("|cff888888" .. mn .. "|r") end
            end
            items[#items + 1] = { icon = "Interface\\Icons\\Achievement_Arena_" .. sz .. "v" .. sz .. "_7", name = format("%dc%d · %s", sz, sz, name),
                mid = format("%d/%d esta semana", wins or 0, played or 0), right = tostring(rating),
                tip = { name, "Miembros: " .. (#members > 0 and table.concat(members, ", ") or "-") } }
            if not self.rosterAsked then if ArenaTeamRoster then ArenaTeamRoster(i) end end
        end
    end
    self.rosterAsked = true
    if #items == 0 then items[1] = { icon = "Interface\\Icons\\Achievement_Arena_2v2_7", name = "No estás en ningún equipo de arena", dim = true } end
    self.teamRows:Fill(items)
    local gi = {}
    for i, g in ipairs(CdG.ArenaGroups()) do
        gi[#gi + 1] = { icon = "Interface\\Icons\\Achievement_Arena_" .. g.size .. "v" .. g.size .. "_7", name = format("%dc%d · %s", g.size, g.size, g.name),
            mid = CdG.Cut(g.members or "", 34), members = g.members, idx = i, tip = { g.name, g.members or "", "Clic: invitar a todos · Clic derecho: borrar" } }
    end
    self.grpRows:Fill(gi)
end

-- ---------------------------------------------------------------------------
-- Temporizadores y lista de seguimiento
-- ---------------------------------------------------------------------------
function p:BuildTimers(pane)
    local LWT = math.floor((UI.CW - 10) / 2)
    local wg = K.Card(pane, "Conquista del Invierno", "Interface\\Icons\\INV_Misc_Rune_07")
    wg:SetPoint("TOPLEFT"); wg:SetWidth(LWT); wg:SetHeight(120)
    local wi = wg.body:CreateTexture(nil, "ARTWORK"); wi:SetWidth(56); wi:SetHeight(56); wi:SetPoint("TOPLEFT")
    wi:SetTexture("Interface\\Icons\\INV_Misc_Rune_07"); wi:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    self.wgTime = CdG.Title(wg.body, 30, "text"); self.wgTime:SetPoint("TOPLEFT", wi, "TOPRIGHT", 14, -4)
    self.wgLbl = CdG.Text(wg.body, 11, "muted"); self.wgLbl:SetPoint("TOPLEFT", self.wgTime, "BOTTOMLEFT", 0, -4)
    self.wgLbl:SetText("para la próxima batalla · aviso a falta de 1 minuto")

    local qs = K.Card(pane, "Colas", "Interface\\Icons\\Ability_Warrior_Charge")
    qs:SetPoint("TOPLEFT", wg, "BOTTOMLEFT", 0, -10); qs:SetWidth(LWT); qs:SetPoint("BOTTOM")
    self.queueRows = K.Rows(qs.body, 4, 28, 3)
    local test = CdG.WarButton(qs.body, "Probar barras", "Interface\\Icons\\INV_Misc_PocketWatch_01", 150, 26); test:SetPoint("BOTTOMLEFT")
    test:SetScript("OnClick", function() CdG.Bars:Test() end)
    local opt = CdG.WarButton(qs.body, "Aspecto de las barras", "Interface\\Icons\\INV_Misc_Wrench_01", 180, 26); opt:SetPoint("LEFT", test, "RIGHT", 6, 0)
    opt:SetScript("OnClick", function() UI.Open("settings", "bars") end)

    local tr = K.Card(pane, "Lista de seguimiento en pantalla", "Interface\\Icons\\INV_Misc_Spyglass_02")
    tr:SetPoint("TOPLEFT", wg, "TOPRIGHT", 10, 0); tr:SetPoint("BOTTOMRIGHT")
    local intro = CdG.Text(tr.body, 11, "muted"); intro:SetPoint("TOPLEFT"); intro:SetPoint("RIGHT"); intro:SetJustifyH("LEFT")
    intro:SetText("Un único marco en pantalla con tu objetivo, las cuentas atrás y las barras de los campos de batalla. Se mueve arrastrándolo; clic derecho abre el Cuartel.")
    self.trackToggles = {}
    local function add(label, get, set, tip, y)
        local t = CdG.Toggle(tr.body, label, get, set, tip); t:SetPoint("TOPLEFT", 0, y); t:SetWidth(LWT - 30)
        self.trackToggles[#self.trackToggles + 1] = t
    end
    local d = function() return CdG.db end
    add("Mostrar la lista de seguimiento", function() return d().pvptracker ~= false end, function(v) d().pvptracker = v; CdG.DockUpdate() end, nil, -46)
    add("Tu siguiente objetivo en el frente", function() return d().trackobj ~= false end, function(v) d().trackobj = v; CdG.DockUpdate() end,
        "La línea de arriba: el punto al que ir (o el que estás capturando) y a qué distancia.", -72)
    local y = -98
    for _, c in ipairs(CdG.PVP_CATS) do
        if c.key ~= "bg" or true then
            add(c.label, function() return CdG.PvPTrack()[c.key] end, function(v) CdG.PvPTrack()[c.key] = v; CdG.DockUpdate() end, nil, y)
            y = y - 26
        end
    end
    add("Abrir «Campos y arenas» con la tecla H", function() return d().pvpkey ~= false end, function(v) d().pvpkey = v and true or false end,
        "Si lo quitas, la tecla H vuelve a abrir la ventana JcJ de Blizzard de siempre.", y - 14)
    add("Botón propio en el minimapa (espadas)", function() return d().pvpbutton ~= false end, function(v) d().pvpbutton = v and true or false; CdG.UpdatePvPButton() end,
        nil, y - 40)
end

function p:RefreshTimers()
    local w = CdG.WGWait()
    if w and w > 0 then self.wgTime:SetText(CdG.Countdown(w)); self.wgTime:SetTextColor(rgba(C.text))
    elseif w == nil and GetWintergraspWaitTime then self.wgTime:SetText("¡En curso!"); self.wgTime:SetTextColor(rgba(C.orange))
    else self.wgTime:SetText("-") end
    local items = {}
    for i = 1, (MAX_BATTLEFIELD_QUEUES or 3) do
        local status, name = GetBattlefieldStatus(i)
        if status and status ~= "none" then
            local mid, right, col = "", "", C.gold
            if status == "queued" then
                mid = "estimado " .. CdG.Clock((GetBattlefieldEstimatedWaitTime(i) or 0) / 1000)
                right = CdG.Clock((GetBattlefieldTimeWaited(i) or 0) / 1000)
            elseif status == "confirm" then right, col = "¡Listo para entrar!", C.good
            elseif status == "active" then right = "Dentro" end
            items[#items + 1] = { icon = "Interface\\Icons\\Ability_Warrior_Charge", name = name or "?", mid = mid, right = right, color = col }
        end
    end
    if #items == 0 then items[1] = { icon = "Interface\\Icons\\Ability_Warrior_Charge", name = "No estás en ninguna cola", dim = true } end
    self.queueRows:Fill(items)
    for _, t in ipairs(self.trackToggles) do t:Refresh() end
end

function p:refresh()
    self.qb.text:SetText(Q.StatusText())
    if self.tab == "bg" then self:RefreshBG()
    elseif self.tab == "arena" then self:RefreshArena()
    else self:RefreshTimers() end
end

function p.badge()
    if not CdG.Queue then return end
    for i = 1, (MAX_BATTLEFIELD_QUEUES or 3) do
        local st = GetBattlefieldStatus(i)
        if st == "confirm" then return "|cff5cdc7a¡entra!|r" end
        if st == "queued" then return "|cffffcc55cola|r" end
    end
end
