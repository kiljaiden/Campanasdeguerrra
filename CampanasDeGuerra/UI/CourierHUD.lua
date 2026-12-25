-- ============================================================================
-- Campañas de Guerra 8.2 - El Correo de Guerra en pantalla: panel de carrera, mapas, minimapa y mundo
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mail = CdG.Courier
local C, rgba = CdG.C, CdG.rgba
local LETTER, GHOST = "Interface\\Icons\\INV_Letter_15", "Interface\\Icons\\Spell_Shadow_Twilight"
local MEDAL = { oro = { 1, 0.82, 0.3 }, plata = { 0.8, 0.84, 0.9 }, bronce = { 0.8, 0.5, 0.25 } }
Mail.LETTER, Mail.GHOSTICON, Mail.COLOR = LETTER, GHOST, MEDAL

-- ---------------------------------------------------------------------------
-- Panel de carrera
-- ---------------------------------------------------------------------------
local h = CreateFrame("Frame", "CdGCourierHUD", UIParent)
h:SetWidth(290); h:SetHeight(104); h:SetPoint("TOP", UIParent, "TOP", 0, -210); h:SetMovable(true); h:EnableMouse(true); h:SetClampedToScreen(true); h:RegisterForDrag("LeftButton")
CdG.Ornate(h, 0.92); h:Hide()
h:SetScript("OnDragStart", h.StartMoving)
h:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); local p, _, rp, x, y = s:GetPoint(); CdG.db.mailpos = { p, rp, x, y } end)
h.icon = h:CreateTexture(nil, "ARTWORK"); h.icon:SetWidth(30); h.icon:SetHeight(30); h.icon:SetPoint("TOPLEFT", 16, -14); h.icon:SetTexture(LETTER); h.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
h.time = CdG.Title(h, 20); h.time:SetPoint("TOPRIGHT", -16, -14)
h.name = CdG.Title(h, 14); h.name:SetPoint("TOPLEFT", h.icon, "TOPRIGHT", 8, 0); h.name:SetWidth(156); h.name:SetHeight(16); h.name:SetJustifyH("LEFT")
h.info = CdG.Text(h, 10); h.info:SetPoint("TOPLEFT", h.name, "BOTTOMLEFT", 0, -2); h.info:SetWidth(156); h.info:SetHeight(12); h.info:SetJustifyH("LEFT")
h.diff = CdG.Text(h, 11); h.diff:SetPoint("TOPRIGHT", h.time, "BOTTOMRIGHT", 0, -2)
h.bar = CdG.Progress(h, 8); h.bar:SetPoint("TOPLEFT", 16, -52); h.bar:SetPoint("TOPRIGHT", -16, -52)
h.gmark = h.bar:CreateTexture(nil, "OVERLAY"); h.gmark:SetWidth(14); h.gmark:SetHeight(14); h.gmark:SetTexture(GHOST); h.gmark:SetTexCoord(0.08, 0.92, 0.08, 0.92); h.gmark:Hide()
h.drop = CdG.WarButton(h, "Soltar la carta", nil, 124, 22); h.drop:SetPoint("BOTTOMLEFT", 16, 14); h.drop:SetScript("OnClick", function() Mail.Drop() end)
h.drop.tip = "La deja en el suelo para que un compañero con el addon la recoja y siga la ruta. Sirve para hacer relevos."
h.quit = CdG.WarButton(h, "Abandonar", nil, 124, 22); h.quit:SetPoint("BOTTOMRIGHT", -16, 14); h.quit:SetScript("OnClick", function() Mail.Abandon() end)

-- cuánto de la ruta lleva hecho quien está en (x, y) y va hacia el sello i: de 0 a 1
local function progress(r, i, x, y)
    local len, done = Mail.Length(r.front, r.route), 0
    for k = 2, i do done = done + CdG.Yards(r.front.map, r.route[k - 1].x, r.route[k - 1].y, r.route[k].x, r.route[k].y) end
    return math.max(0, math.min(1, (done - CdG.Yards(r.front.map, x, y, r.route[i].x, r.route[i].y)) / len))
end
local function hud()
    local r = Mail.run
    if not r then h:Hide() return end
    if not h:IsShown() then local p = CdG.db.mailpos; if p then h:ClearAllPoints(); h:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end h:SetScale(CdG.db.scale or 1); h:Show() end
    local n = r.route[r.i]
    h.name:SetText(n.name)
    if r.state ~= "correr" then
        h.time:SetText("0:00"); h.time:SetTextColor(rgba(C.muted)); h.diff:SetText(r.ghost and "récord " .. CdG.Clock(r.ghost.t) or "")
        h.info:SetText(r.state == "ir" and "Recoge ahí la carta" or "|cff5cdc7a¡Carta en mano! Sal del círculo|r"); h.bar:SetValue(0, C.gold); h.gmark:Hide(); h.drop:Hide(); return
    end
    h.drop:Show()
    local t = GetTime() - r.t0
    local gold, silver = Mail.Par(r.front, r.route)
    local m = Mail.Medal(r.front, r.route, t)
    h.time:SetText(CdG.Clock(t)); h.time:SetTextColor(rgba(MEDAL[m]))
    h.info:SetText(("Sello %d de %d · %s"):format(r.i - 1, #r.route - 1, m == "bronce" and "bronce" or m .. " hasta " .. CdG.Clock(m == "oro" and gold or silver)))
    h.diff:SetText(r.diff and (r.diff <= 0 and "|cff5cdc7a%.0f s|r" or "|cffff6040+%.0f s|r"):format(r.diff) or r.ghost and "fantasma" or "")
    local map, x, y = Mail.Pos()
    if map == r.front.map then h.bar:SetValue(progress(r, r.i, x, y), MEDAL[m]) end
    local gx, gy = Mail.GhostPos()
    if gx then
        local gi = 2; while r.gsplit[gi] and r.gsplit[gi] <= t and gi < #r.route do gi = gi + 1 end
        h.gmark:ClearAllPoints(); h.gmark:SetPoint("CENTER", h.bar, "LEFT", progress(r, gi, gx, gy) * h.bar:GetWidth(), 0); h.gmark:Show()
    else h.gmark:Hide() end
end

-- ---------------------------------------------------------------------------
-- Pines de los mapas (el de Blizzard y el de campaña usan el mismo aviso: CdG.DrawActionPins)
-- ---------------------------------------------------------------------------
local function pin(store, frame, i, tt)
    store.mail = store.mail or {}
    local p = store.mail[i]; if p then return p end
    p = CreateFrame("Frame", nil, frame); store.mail[i] = p; p:SetFrameLevel(frame:GetFrameLevel() + 10); p:EnableMouse(true)
    p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetAllPoints()
    p.ring = p:CreateTexture(nil, "OVERLAY"); p.ring:SetTexture(CdG.MEDIA .. "ring"); p.ring:SetPoint("TOPLEFT", -3, 3); p.ring:SetPoint("BOTTOMRIGHT", 3, -3)
    p.n = p:CreateFontString(nil, "OVERLAY"); p.n:SetFont(CdG.FONT_BOLD, 13, "OUTLINE"); p.n:SetPoint("CENTER")
    p:SetScript("OnEnter", function(s) local T = tt or GameTooltip; T:SetOwner(s, "ANCHOR_RIGHT"); T:AddLine(s.title, 1, 0.82, 0.3); if s.text then T:AddLine(s.text, 1, 1, 1, true) end T:Show() end)
    p:SetScript("OnLeave", function() (tt or GameTooltip):Hide() end)
    return p
end
--- Dibuja una ruta y lo que se sepa del correo en un mapa. route: la que se está mirando en la página (o nil).
function Mail.DrawPins(store, frame, map, tt, front, route)
    local used, dots, w, hh = 0, 0, frame:GetWidth(), frame:GetHeight()
    local function add(x, y, size, icon, col, num, title, text)
        used = used + 1
        local p = pin(store, frame, used, tt); p:SetWidth(size); p:SetHeight(size); p:ClearAllPoints(); p:SetPoint("CENTER", frame, "TOPLEFT", x * w, -y * hh)
        if icon then p.icon:SetTexture(icon); p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); p.icon:SetVertexColor(1, 1, 1) else p.icon:SetTexture(CdG.MEDIA .. "circle"); p.icon:SetTexCoord(0, 1, 0, 1); p.icon:SetVertexColor(0.08, 0.06, 0.04) end
        if p.special then p.special = nil; p:EnableMouse(true); p:SetFrameLevel(frame:GetFrameLevel() + 10) end
        p.ring:SetVertexColor(rgba(col)); p.n:SetText(num or ""); p.title, p.text = title, text; p:Show()
    end
    store.maildots = store.maildots or {}
    local r = Mail.run
    if r and not route then front, route = r.front, r.route end
    if CdG.db and route and front.map == map then
        for i = 2, #route do
            local a, b = route[i - 1], route[i]
            local px = math.sqrt(((b.x - a.x) * w) ^ 2 + ((b.y - a.y) * hh) ^ 2)
            local n = math.floor(px / 9)
            for k = 1, n - 1 do
                dots = dots + 1
                local d = store.maildots[dots]; if not d then d = frame:CreateTexture(nil, "OVERLAY"); d:SetTexture(CdG.MEDIA .. "circle"); d:SetWidth(4); d:SetHeight(4); store.maildots[dots] = d end
                d:SetPoint("CENTER", frame, "TOPLEFT", (a.x + (b.x - a.x) * k / n) * w, -(a.y + (b.y - a.y) * k / n) * hh)
                if r and r.route[i] == b and r.i > i then d:SetVertexColor(0.4, 0.8, 0.45, 0.9) else d:SetVertexColor(1, 0.82, 0.3, 0.9) end
                d:Show()
            end
        end
        for i, n in ipairs(route) do add(n.x, n.y, i == 1 and 24 or 20, i == 1 and LETTER or nil, i == #route and C.good or C.gold, i > 1 and i - 1 or "", n.name, i == 1 and "Aquí se recoge la carta." or i == #route and "Entrega: último sello." or "Sello " .. (i - 1) .. ".") end
    end
    if CdG.db and map then
        for uid, l in pairs(Mail.letters) do
            if l.front.map == map then add(l.x, l.y, 24, LETTER, CdG.FactionColor(l.f), nil, "Carta de la " .. CdG.FactionName(l.f), (l.f == CdG.myFK and "Pasa por encima para recogerla y seguir la ruta." or "Pasa por encima para robarla.") .. " Quedan " .. CdG.Clock(math.max(0, Mail.GROUND - (GetTime() - l.at)))) end
        end
        for uid, a in pairs(Mail.active) do
            if time() - a.at > 900 then Mail.active[uid] = nil
            elseif a.front.map == map then
                local rt = Mail.Route(a.front, a.f, Mail.Stamp(a.v), a.v); local n = rt and rt[a.i]
                if n then add(n.x + 0.012, n.y - 0.02, 22, LETTER, CdG.FactionColor(a.f), nil, "Correo: " .. a.who, "Pasó por " .. n.name .. " " .. CdG.Ago(a.at) .. (rt[a.i + 1] and ". Va hacia " .. rt[a.i + 1].name .. "." or ".")) end
            end
        end
        local gx, gy = Mail.GhostPos()
        if gx and r.front.map == map then add(gx, gy, 18, GHOST, C.accent, nil, "Fantasma de " .. (r.ghost.who or "?"), "Su recorrido de " .. CdG.Clock(r.ghost.t)) end
    end
    if CdG.db and map and CdG.Mini and not route then
        for _, q in ipairs(CdG.Mini.Points(map)) do
            local size = q.radius and 2 * q.radius / (CdG.ZoneYards(map) or 1e9) * w or q.size
            add(q.x, q.y, size, q.radius and "" or q.tex, q.col or C.gold, q.num, q.name, q.text)
            local p = store.mail[used]
            if q.radius then p.icon:SetTexture(CdG.MEDIA .. "circle"); p.icon:SetTexCoord(0, 1, 0, 1); local k = q.col or C.gold; p.icon:SetVertexColor(k[1], k[2], k[3], 0.22) elseif not q.tex:find("Icons", 1, true) then p.icon:SetTexCoord(0, 1, 0, 1) end
            p:EnableMouse(not q.radius); p:SetFrameLevel(frame:GetFrameLevel() + (q.radius and 2 or 10)); p.special = true
        end
    end
    for i = used + 1, #(store.mail or {}) do store.mail[i]:Hide() end
    for i = dots + 1, #store.maildots do store.maildots[i]:Hide() end
end
local basePins = CdG.DrawActionPins
function CdG.DrawActionPins(store, frame, map, tt) if basePins then basePins(store, frame, map, tt) end Mail.DrawPins(store, frame, map, tt) end

-- ---------------------------------------------------------------------------
-- Minimapa: próximo sello, fantasma y cartas del suelo
-- ---------------------------------------------------------------------------
local OUT, IN = { [0] = 466.6667, 400, 333.3333, 266.6667, 200, 133.3333 }, { [0] = 300, 240, 180, 120, 80, 50 }
local mini = {}
local function mpin(i, tex, size) local p = mini[i]; if not p then p = CreateFrame("Frame", nil, Minimap); p:SetFrameLevel(Minimap:GetFrameLevel() + 6); p.t = p:CreateTexture(nil, "OVERLAY"); p.t:SetAllPoints(); p.t:SetTexCoord(0.08, 0.92, 0.08, 0.92); mini[i] = p end p.t:SetTexture(tex); if tex:find("Icons", 1, true) then p.t:SetTexCoord(0.08, 0.92, 0.08, 0.92) else p.t:SetTexCoord(0, 1, 0, 1) end p:SetWidth(size); p:SetHeight(size); return p end
local function minimap()
    local used, map, px, py = 0, Mail.Pos()
    local zw, zh = CdG.ZoneYards(map or "")
    if zw then
        local zoom = Minimap:GetZoom()
        local radius = (tonumber(GetCVar("minimapInsideZoom")) == zoom and tonumber(GetCVar("minimapZoom")) ~= zoom and IN[zoom] or OUT[zoom] or 466) / 2
        local half, a = Minimap:GetWidth() / 2, GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or 0
        local cs, sn = math.cos(a), math.sin(a)
        local function put(x, y, tex, size, always)
            local dx, dy = (x - px) * zw, (y - py) * zh
            dx, dy = dx * cs - dy * sn, dx * sn + dy * cs
            local d = math.sqrt(dx * dx + dy * dy); local far = d > radius * 0.92
            if far and not always then return end
            used = used + 1
            local p, k = mpin(used, tex, size), far and radius * 0.92 / d or 1
            p:ClearAllPoints(); p:SetPoint("CENTER", Minimap, "CENTER", dx * k / radius * half, -dy * k / radius * half); p:SetAlpha(tex == GHOST and 0.75 or 1); p:Show()
        end
        local tx, ty = Mail.Target(map); if tx then put(tx, ty, LETTER, 14, true) end
        for _, l in pairs(Mail.letters) do if l.front.map == map then put(l.x, l.y, LETTER, 16, true) end end
        local gx, gy = Mail.GhostPos(); if gx and Mail.run.front.map == map then put(gx, gy, GHOST, 13) end
        for _, q in ipairs(CdG.Mini.Points(map)) do if not q.radius then put(q.x, q.y, q.tex, q.mini or 13, q.main) end end
    end
    for i = used + 1, #mini do mini[i]:Hide() end
end

-- ---------------------------------------------------------------------------
-- En el mundo: WorldMarker dibuja lo que se le dé aquí (mismas tablas siempre, solo cambian sus datos)
-- ---------------------------------------------------------------------------
local next_, ghost = { id = "correo", kind = "correo", tex = CdG.SKIN .. "estandarte_n", main = true }, { id = "fantasma", kind = "correo", tex = GHOST, r = 5, alpha = 0.6 }
local ground = {}
--- Marcas del correo para este mapa: lista de { name, x, y, r, tex, col, main, alpha }
function CdG.ExtraFlags(map, out)
    local x, y, name, n = Mail.Target(map)
    if x then next_.x, next_.y, next_.name, next_.r, next_.col = x, y, name, n.r, C.gold; out[#out + 1] = next_ end
    local gx, gy = Mail.GhostPos()
    if gx and Mail.run.front.map == map then ghost.x, ghost.y, ghost.name, ghost.col = gx, gy, "Fantasma de " .. (Mail.run.ghost.who or "?"), C.accent; out[#out + 1] = ghost end
    for _, q in ipairs(CdG.Mini.Points(map)) do if not q.radius or q.main then out[#out + 1] = q end end
    local i = 0
    for _, l in pairs(Mail.letters) do
        if l.front.map == map then
            i = i + 1; local g = ground[i] or { id = "carta" .. i, kind = "correo", tex = LETTER, r = 15 }; ground[i] = g
            g.x, g.y, g.name, g.col = l.x, l.y, l.f == CdG.myFK and "Recoge la carta" or "Roba la carta", CdG.FactionColor(l.f); out[#out + 1] = g
        end
    end
end

local acc, slow = 0, 0
CreateFrame("Frame"):SetScript("OnUpdate", function(_, e)
    acc = acc + e; if acc < 0.06 then return end
    slow = slow + acc; acc = 0
    if not CdG.db or not CdG.myFK then return end
    if Mail.run or next(Mail.letters) or CdG.Mini.Busy() then
        minimap(); if slow > 0.1 then hud(); if slow > 1 then slow = 0; if WorldMapFrame:IsShown() then CdG.Changed() end end end
        Mail.shown = true
    elseif Mail.shown then Mail.shown = nil; hud(); minimap() end
end)

-- Sitios de las ventanas flotantes: JaidenUI+ los lee y los reparte para que nada se pise.
-- Cada uno: { id, nombre, ctx = "siempre"|"banda"|"jcj"|"mundo", w, h, marco(), esc(), leer(), poner(pos) }; pos = { punto, relativo, x, y } o nil (de serie)
do
	local E = _G.WargamesEstilo or {}; _G.WargamesEstilo = E; E.sitios = E.sitios or {}
	E.sitios.CampanasDeGuerra = function()
		if not CdG.db then return {} end
		local l = {}
		for _, s in ipairs({ { "captura", "Captura del punto", "hudpos", "CdGCaptureHUD", 310, 84, "TOP", 0, -120 }, { "evento", "Evento de guerra", "evhudpos", "CdGEventHUD", 310, 100, "TOP", 0, -200 },
			{ "frente", "Estado del frente", "fspos", "CdGFrontStatus", 330, 196, "TOP", 0, -212 }, { "correo", "Correo de guerra", "mailpos", "CdGCourierHUD", 290, 104, "TOP", 0, -210 },
			{ "ruta", "Flecha de ruta", "routepos", nil, 120, 96, "TOP", 0, -260 }, { "seguimiento", "Seguimiento del frente", "dockpos", "CdGBarDock", 260, 150, "TOPLEFT", 300, -200 } }) do
			local f = s[4] and _G[s[4]] or CdG.RouteFrame
			if f then l[#l + 1] = { id = s[1], nombre = s[2], ctx = "jcj", w = s[5], h = s[6], marco = function() return f end, esc = function() return CdG.db.scale or 1 end,
				leer = function() return CdG.db[s[3]] end, poner = function(p)
					CdG.db[s[3]] = p
					f:ClearAllPoints(); if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint(s[7], UIParent, s[7], s[8], s[9]) end
				end } end
		end
		return l
	end
end
