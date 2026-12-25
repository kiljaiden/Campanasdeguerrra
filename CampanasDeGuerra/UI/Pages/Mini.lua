-- ============================================================================
-- Campañas de Guerra 8.3 - Ventana «MiniEventos»: todos los que hay, los de las capitales y el caso de la semana
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mini, Mail, Myst = CdG.Mini, CdG.Courier, CdG.Myst
local C = CdG.C
local K, UI = CdG.K, CdG.UI
local LW = 452
local p = UI.Page({ key = "mini", group = "guerra", order = 1.5, title = "MiniEventos", icon = "Interface\\Icons\\INV_Misc_Dice_01",
    sub = "Todo lo que puedes jugar ahora mismo, lo que empieza pronto y el caso de esta semana.", tick = 1 })

local function good(s) return "|cff5cdc7a" .. s .. "|r" end
local function grey(s) return "|cff999999" .. s .. "|r" end
local function para(parent, size, role) local t = CdG.Text(parent, size, role); t:SetJustifyH("LEFT"); t:SetJustifyV("TOP"); return t end

function p:build(f)
    self.tab = self.tab or "todos"
    self.tabs = K.Tabs(f, { { "todos", "Minieventos", "Interface\\Icons\\INV_Misc_Dice_01" }, { "ciudad", "Capitales y mundo", "Interface\\Icons\\Ability_Warrior_BattleShout" }, { "caso", "El caso", "Interface\\Icons\\INV_Misc_Spyglass_03" } },
        function() return self.tab end, function(k) self.tab = k; UI.Refresh() end, 190, 28)
    self.tabs:SetPoint("TOPLEFT")
    -- ===== lista + ficha =====
    local a = CreateFrame("Frame", nil, f); a:SetPoint("TOPLEFT", 0, -38); a:SetPoint("BOTTOMRIGHT"); self.a = a
    local list = K.Card(a, "Disponibles", "Interface\\Icons\\INV_Misc_PocketWatch_01"); list:SetPoint("TOPLEFT"); list:SetPoint("BOTTOM"); list:SetWidth(LW); self.list = list
    self.rows = K.Rows(list.body, 16, 30, 3)
    self.rows.onClick = function(d) if d.open then UI.Open(d.open) return end self.sel[self.tab] = d.id; UI.Refresh() end
    self.sel = self.sel or {}
    local card = K.Card(a, "Ficha", "Interface\\Icons\\INV_Misc_Note_01"); card:SetPoint("TOPLEFT", list, "TOPRIGHT", 10, 0); card:SetPoint("BOTTOMRIGHT"); self.card = card
    local b = card.body
    card.icon = b:CreateTexture(nil, "ARTWORK"); card.icon:SetWidth(54); card.icon:SetHeight(54); card.icon:SetPoint("TOPLEFT"); card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    card.name = CdG.Title(b, 22); card.name:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 12, -2); card.name:SetPoint("RIGHT"); card.name:SetJustifyH("LEFT")
    card.when = para(b, 12); card.when:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -5); card.when:SetPoint("RIGHT")
    card.how = para(b, 12); card.how:SetPoint("TOPLEFT", 0, -72); card.how:SetPoint("RIGHT")
    card.go = CdG.WarButton(b, "Empezar", "Interface\\Icons\\Ability_Warrior_Charge", 200, 32); card.go:SetPoint("TOPLEFT", card.how, "BOTTOMLEFT", 0, -14)
    card.go:SetScript("OnClick", function(s) if s.fn then s.fn(); UI.Refresh() end end)
    card.map = CdG.WarButton(b, "Ver en el mapa", "Interface\\Icons\\INV_Misc_Map_01", 160, 32); card.map:SetPoint("LEFT", card.go, "RIGHT", 8, 0)
    card.map:SetScript("OnClick", function(s) if s.map then UI.Open("map", s.map) end end)
    card.mine = para(b, 11, "muted"); card.mine:SetPoint("TOPLEFT", card.go, "BOTTOMLEFT", 0, -12); card.mine:SetPoint("RIGHT")
    card.topLbl = CdG.Label(b, "Los mejores del mes", "muted"); card.topLbl:SetPoint("BOTTOMLEFT", 0, 170)
    local tf = CreateFrame("Frame", nil, b); tf:SetPoint("BOTTOMLEFT"); tf:SetPoint("BOTTOMRIGHT"); tf:SetHeight(164); card.tf = tf
    card.top = K.Rows(tf, 6, 24, 3); card.none = K.Empty(tf, "Todavía nadie tiene marca este mes. ¡Sé el primero!")
    -- ===== el caso =====
    local m = CreateFrame("Frame", nil, f); m:SetPoint("TOPLEFT", 0, -38); m:SetPoint("BOTTOMRIGHT"); self.m = m
    local cs = K.Card(m, "El caso de la semana", "Interface\\Icons\\INV_Misc_Spyglass_03"); cs:SetPoint("TOPLEFT"); cs:SetPoint("BOTTOM"); cs:SetWidth(LW); self.cs = cs
    b = cs.body
    cs.icon = b:CreateTexture(nil, "ARTWORK"); cs.icon:SetWidth(54); cs.icon:SetHeight(54); cs.icon:SetPoint("TOPLEFT"); cs.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    cs.name = CdG.Title(b, 22); cs.name:SetPoint("TOPLEFT", cs.icon, "TOPRIGHT", 12, -4); cs.name:SetPoint("RIGHT"); cs.name:SetJustifyH("LEFT")
    cs.time = para(b, 11, "muted"); cs.time:SetPoint("TOPLEFT", cs.name, "BOTTOMLEFT", 0, -5); cs.time:SetPoint("RIGHT")
    cs.intro = para(b, 12); cs.intro:SetPoint("TOPLEFT", 0, -66); cs.intro:SetPoint("RIGHT")
    local l1 = CdG.Label(b, "Lo que sabes", "muted"); l1:SetPoint("TOPLEFT", 0, -122)
    local tr = CreateFrame("Frame", nil, b); tr:SetPoint("TOPLEFT", 0, -138); tr:SetPoint("RIGHT"); tr:SetHeight(120); cs.traits = K.Rows(tr, 5, 21, 2)
    local l2 = CdG.Label(b, "Pistas encontradas", "muted"); l2:SetPoint("TOPLEFT", 0, -262)
    cs.clues = para(b, 11); cs.clues:SetPoint("TOPLEFT", 0, -278); cs.clues:SetPoint("RIGHT"); cs.clues:SetHeight(160)
    local l3 = CdG.Label(b, "Archivo de casos", "muted"); l3:SetPoint("BOTTOMLEFT", 0, 98)
    cs.old = para(b, 11, "muted"); cs.old:SetPoint("BOTTOMLEFT"); cs.old:SetPoint("RIGHT"); cs.old:SetHeight(92)
    local su = K.Card(m, "Los ocho sospechosos", "Interface\\Icons\\Ability_Hunter_MarkedForDeath"); su:SetPoint("TOPLEFT", cs, "TOPRIGHT", 10, 0); su:SetPoint("BOTTOMRIGHT"); self.su = su
    su.rows = K.Rows(su.body, 8, 38, 4); su.rows.onClick = function(d) self.pick = d.i; UI.Refresh() end
    su.bio = para(su.body, 12); su.bio:SetPoint("BOTTOMLEFT", 0, 46); su.bio:SetPoint("RIGHT"); su.bio:SetHeight(92)
    su.go = CdG.WarButton(su.body, "Acusar", "Interface\\Icons\\Ability_Hunter_MarkedForDeath", 260, 32); su.go:SetPoint("BOTTOMLEFT")
    su.go:SetScript("OnClick", function(s) if s.fn then s.fn() end end)
end
function p:open(tab, id) if tab == "todos" or tab == "ciudad" or tab == "caso" then self.tab = tab end if id then self.sel = self.sel or {}; self.sel[self.tab] = id end if self.tabs then self.tabs:Refresh() end end

-- ---------------------------------------------------------------------------
local function status(e)
    if Mini.run and Mini.run.e == e then return "|cffffcc55Jugando|r", 0 end
    if not e.sched then return "Jugar", 3 end
    local s, t = Mini.Clock(e), time()
    if s.active then return good("¡AHORA! " .. CdG.Clock(s.finish - t)), 1 end
    return grey("en " .. CdG.Countdown(s.start - t)), 2
end
local function all(self)
    local items, book = {}, Mini.Book()
    for i, e in ipairs(Mini.list) do
        if not e.hidden then
            local st, ord = status(e)
            items[#items + 1] = { id = e.key, icon = e.icon, name = e.name, mid = (Myst.Book().clues[e.key] and "" or not Myst.Book().solved and "|cffd8c8a0pista|r" or ""), right = st, sort = ord * 100 + i, tip = { e.name, e.short .. "." } }
        end
    end
    table.sort(items, function(a, b) return a.sort < b.sort end)
    items[#items + 1] = { open = "mail", icon = Mail.LETTER, name = "Correo de Guerra", mid = grey("Cuatro cartas por frente"), right = "Abrir", tip = { "Correo de Guerra", "Lleva cartas selladas contra el reloj. Tiene su propia página." } }
    self.sel.todos = self.sel.todos or items[1].id
    for _, q in ipairs(items) do q.selected = q.id and q.id == self.sel.todos end
    self.rows:Fill(items); self.list.extra:SetText("Premio completo " .. Mini.FULL .. " veces al día cada uno")
    local e, c = Mini.by[self.sel.todos], self.card
    c.icon:SetTexture(e.icon); c.name:SetText(e.name)
    local s = e.sched and Mini.Clock(e)
    c.when:SetText(s and (s.active and good("En marcha en " .. s.front.name) or "Empieza a las " .. date("%H:%M", s.start) .. " en |cffffcc55" .. s.front.name .. "|r") or e.need == "frente" and "Cuando quieras, en cualquier zona de frente" or e.need and "Cuando quieras, en cualquier zona de exterior" or "Cuando quieras y donde quieras")
    c.how:SetText("|cffffcc55" .. e.short .. ".|r\n" .. e.how)
    local mine = Mini.run and Mini.run.e == e
    c.go.label:SetText(mine and "Dejarlo" or s and (s.active and "Unirme" or "Aún no ha empezado") or "Empezar")
    c.go.fn = mine and function() Mini.Quit() end or function() Mini.Start(e.key) end
    c.go:Show(); c.go:SetEnabledLook(mine or not s or s.active)
    c.map.map = s and s.front.map; if s then c.map:Show() else c.map:Hide() end
    local n = book.today[e.key] or 0
    c.mine:SetText(("Tu mejor marca: %s\nPremios completos hoy: %d de %d    Conseguido o jugado: %d veces"):format(book.best[e.key] and "|cffffcc55" .. Mini.Value(e, book.best[e.key]) .. "|r" or "ninguna", math.min(n, Mini.FULL), Mini.FULL, book.plays[e.key] or 0))
    local t = {}; for i, q in ipairs(Mini.Top(e.key)) do if i <= 6 then t[i] = { emblem = q.f, name = i .. ". " .. q.who, right = Mini.Value(e, q.v), selected = q.who == CdG.myName } end end
    c.top:Fill(t); c.topLbl:Show(); c.tf:Show(); if #t == 0 then c.none:Show() else c.none:Hide() end
end
local function city(self)
    local items, t = {}, time()
    for _, s in ipairs(CdG.CapitalSchedule(9)) do if s.finish > t then local k = CdG.EVENT_KIND[s.ev.kind]; local cap = CdG.CAPITAL_BY_MAP[s.ev.city]
        items[#items + 1] = { id = "c" .. s.start, icon = cap and cap.icon or "Interface\\Icons\\Ability_Warrior_BattleShout", name = s.ev.title, mid = grey(CdG.EventCityName(s.ev)), start = s.start, finish = s.finish, map = cap and cap.map, how = s.ev.desc .. "\n\n|cffffcc55" .. k.label .. ".|r " .. k.tip, where = CdG.EventCityName(s.ev), eid = "c" .. math.floor(s.start / CdG.CAPITAL_CYCLE) } end end
    for _, s in ipairs(CdG.OpSchedule(8)) do if s.finish > t then local o = s.op
        items[#items + 1] = { id = "o" .. s.start, icon = o.icon, name = o.title, mid = grey(o.global and "Todos los frentes" or o.zone or ""), start = s.start, finish = s.finish, map = not o.global and o.map or nil, how = o.desc .. "\n\n" .. (o.global and "Cada captura suma +3 para tu bando." or "Ocupa: " .. CdG.OpTargets(o) .. ". Cada minuto dentro suma un punto."), where = o.global and "Todos los frentes" or o.zone or "", eid = "o" .. math.floor(s.start / CdG.OP_CYCLE) } end end
    table.sort(items, function(a, b) return a.start < b.start end)
    local sel
    for _, q in ipairs(items) do q.right = q.start <= t and good("¡AHORA! " .. CdG.Countdown(q.finish - t)) or date("%H:%M", q.start); if q.id == self.sel.ciudad then sel = q end end
    sel = sel or items[1]; if sel then sel.selected = true end
    self.rows:Fill(items); self.list.extra:SetText("Capitales cada 90 min · operaciones cada hora")
    local c = self.card; if not sel then return end
    c.icon:SetTexture(sel.icon); c.name:SetText(sel.name)
    c.when:SetText(sel.start <= t and good("En marcha en " .. sel.where) .. ", quedan " .. CdG.Countdown(sel.finish - t) or "Empieza a las " .. date("%H:%M", sel.start) .. " en |cffffcc55" .. sel.where .. "|r")
    c.how:SetText(sel.how); c.go.label:SetText("Ver Operaciones"); c.go.fn = function() UI.Open("ops") end; c.go:Show(); c.go:SetEnabledLook(true)
    c.map.map = sel.map; if sel.map then c.map:Show() else c.map:Hide() end
    local on, e = sel.start <= t, nil; if on then e = CdG.EventEntry(sel.eid) end
    c.mine:SetText(("Para participar basta con ir allí: empieza solo, sin pulsar nada.%s"):format(e and ("\nMarcador: |cff4a8cff%d Alianza|r - |cffff4033%d Horda|r"):format(e.A or 0, e.H or 0) or ""))
    c.topLbl:Hide(); c.tf:Hide()
end
local function case(self)
    local b, cs, su = Myst.Book(), self.cs, self.su
    local c = Myst.Case(b.w); local known, n = Myst.Known()
    cs.icon:SetTexture(c.icon); cs.name:SetText(c.name); cs.time:SetText((b.solved and good(b.caught and "Resuelto y atrapado" or "Resuelto: falta atraparlo") or "Sin resolver") .. "    El próximo caso, en " .. CdG.Countdown(Myst.Ends(b.w) - time()))
    cs.intro:SetText(c.intro)
    local t = {}
    for i, tr in ipairs(Myst.TRAITS) do t[i] = { icon = "Interface\\Icons\\" .. (known[tr] and "INV_Misc_Note_01" or "INV_Misc_QuestionMark"), name = Myst.LABEL[tr], right = known[tr] or "?", dim = not known[tr] } end
    cs.traits:Fill(t)
    local lines, left = {}, 0
    for _, key in ipairs(Myst.Sources()) do if b.clues[key] then if #lines < 9 then lines[#lines + 1] = "· " .. select(3, Myst.Clue(key, b.w)) end else left = left + 1 end end
    cs.clues:SetText(#lines == 0 and grey("Ninguna. Consigue cualquier minievento, o entrega una carta, y encontrarás la primera. Cada uno da una pista distinta a la semana.") or table.concat(lines, "\n"))
    cs.extra:SetText(("Pistas: %d de %d"):format(#Myst.Sources() - left, #Myst.Sources()))
    local o = {}; for i, q in ipairs(b.archive) do if i <= 6 then o[i] = (q.mine and good("Resuelto") or "|cffff6040Se escapó|r") .. "  " .. q.name .. ": " .. q.who end end
    cs.old:SetText(#o == 0 and "Aún no has cerrado ningún caso." or table.concat(o, "\n"))
    local r, fits = {}, 0
    for i, s in ipairs(c.list) do
        local ok = Myst.Fits(s, known) and not (b.wrong and b.wrong[i]); if ok then fits = fits + 1 end
        r[i] = { i = i, icon = s.icon, name = s.name, mid = s.job, right = b.solved and i == c.who and "|cffffcc55Culpable|r" or ok and "Encaja" or "|cff888888Descartado|r", dim = not ok, selected = self.pick == i, edge = b.solved and i == c.who and C.gold or nil }
    end
    su.rows:Fill(r); su.extra:SetText(("Encajan %d"):format(fits))
    local s = self.pick and c.list[self.pick]
    su.bio:SetText(s and ("|cffffcc55%s|r, %s. %s\n\nMano %s · Andar %s · Huele a %s\nTinta %s · Voz %s"):format(s.name, s.job, s.bio, s.mano, s.paso, s.olor, s.tinta, s.voz) or "Pulsa un sospechoso para ver su ficha. Compárala con lo que sabes y acusa: una acusación al día, y hacen falta tres datos.")
    if b.solved then
        su.go.label:SetText(b.caught and "Caso cerrado" or "La captura"); su.go:SetEnabledLook(not b.caught)
        su.go.fn = not b.caught and function() Mini.Start("captura") end or nil
    else
        su.go.label:SetText(s and "Acusar a " .. s.name or "Elige a un sospechoso"); su.go:SetEnabledLook(s ~= nil and n >= 3)
        su.go.fn = s and function() Myst.Accuse(self.pick) end or nil
    end
end
function p:refresh()
    if self.tab == "caso" then self.a:Hide(); self.m:Show(); return case(self) end
    self.m:Hide(); self.a:Show(); self.list:SetTitle(self.tab == "ciudad" and "Ahora y en las próximas horas" or "Disponibles")
    if self.tab == "ciudad" then city(self) else all(self) end
end
function p.badge() local n = 0; for _, e in ipairs(Mini.list) do if e.sched and Mini.Clock(e).active then n = n + 1 end end if n > 0 then return good(tostring(n)) end end
