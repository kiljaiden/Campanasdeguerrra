-- ============================================================================
-- Campañas de Guerra 7 - Bandera y círculo del punto de captura en el mundo
-- La 3.3.5 no deja a los addons dibujar en el mundo ni les dice dónde está la
-- cámara, así que se proyecta en pantalla con una cámara estimada: detrás del
-- personaje, con el zoom que se va siguiendo y una inclinación ajustable.
-- El terreno se supone a la altura de tus pies. Es una guía, no una medida.
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local S = CdG.SKIN
local sin, cos, sqrt, max, min, floor, abs = math.sin, math.cos, math.sqrt, math.max, math.min, math.floor, math.abs
local function db() return CdG.db end

-- ---------------------------------------------------------------------------
-- Zoom de la cámara
-- ---------------------------------------------------------------------------
local function MaxZoom()
    local d, f = tonumber(GetCVar("cameraDistanceMax")) or 15, tonumber(GetCVar("cameraDistanceMaxFactor")) or 1
    return max(5, min(50, d * f))
end
local function Zoom() return min(MaxZoom(), (CdG.char and CdG.char.camdist) or 12) end
local function AddZoom(v) if CdG.char then CdG.char.camdist = max(0, min(MaxZoom(), Zoom() + v)) end end
hooksecurefunc("CameraZoomIn", function(v) AddZoom(-(tonumber(v) or 1)) end)
hooksecurefunc("CameraZoomOut", function(v) AddZoom(tonumber(v) or 1) end)

-- ---------------------------------------------------------------------------
-- Proyección: f = metros hacia delante, r = metros a la derecha, z = altura sobre tus pies
-- ---------------------------------------------------------------------------
local W, H, ct, st, dist, tanV, eye
local cur = 12
local function SetCamera(e)
    W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local want = Zoom()
    cur = cur + (want - cur) * min(1, e * 6)      -- el zoom del juego también es suave
    dist = cur
    local a = math.rad(db().campitch or 18)
    ct, st = cos(a), sin(a)
    eye = db().camheight or 2
    local asp = W / H
    tanV = 1 / sqrt(1 + asp * asp)                -- campo de visión del cliente: 90 grados en diagonal
end
local function Project(f, r, z)
    local vf, vz = f + dist * ct, (z or 0) - eye - dist * st
    local depth = vf * ct - vz * st
    local up = vf * st + vz * ct
    if depth < 0.6 then return nil, nil, depth end
    local k = H / 2 / tanV / depth
    return r * k, up * k, depth, k
end

-- ---------------------------------------------------------------------------
-- Estandartes
-- ---------------------------------------------------------------------------
local root = CreateFrame("Frame", "CdGWorldMarker", UIParent)
root:SetAllPoints(); root:SetFrameStrata("BACKGROUND"); root:SetFrameLevel(1)
root:Hide()
local flags = {}
local function Flag(i)
    local p = flags[i]
    if p then return p end
    p = CreateFrame("Frame", nil, root)
    p:SetFrameLevel(root:GetFrameLevel() + 3)
    p.beam = p:CreateTexture(nil, "BACKGROUND"); p.beam:SetTexture(S .. "haz"); p.beam:SetBlendMode("ADD"); p.beam:SetPoint("BOTTOM")
    p.base = p:CreateTexture(nil, "BACKGROUND"); p.base:SetTexture(S .. "halo"); p.base:SetBlendMode("ADD"); p.base:SetPoint("CENTER", p, "BOTTOM")
    p.flag = p:CreateTexture(nil, "ARTWORK"); p.flag:SetPoint("BOTTOM")
    p.name = p:CreateFontString(nil, "OVERLAY"); p.name:SetFont(CdG.FONT_BOLD, 13, "OUTLINE"); p.name:SetPoint("BOTTOM", p.flag, "TOP", 0, 15)
    p.info = p:CreateFontString(nil, "OVERLAY"); p.info:SetFont(CdG.FONT, 11, "OUTLINE"); p.info:SetPoint("TOP", p.name, "BOTTOM", 0, -1)
    flags[i] = p
    return p
end

local function DrawFlag(i, n, f, r, d, main)
    local p = Flag(i)
    local x, y, depth, k = Project(f, r, 0)
    local size = (db().flagsize or 1) * (main and 1 or 0.75) * (n.scale or 1)
    -- en metros mide unos 7; nunca más pequeño que legible ni más grande que molesto
    local h = k and max(58, min(190, k * 7)) * size or 70 * size
    local mx, top, low = W / 2 - 70, H / 2 - h - 60, -H / 2 + 150
    local edge = not x or abs(x) > mx
    if edge then
        -- fuera de la vista: al borde, del lado por el que conviene girar
        h = 70 * size
        x = (r >= 0 and 1 or -1) * mx
        y = max(-H * 0.12, min(H * 0.2, y or 0))
    end
    y = max(low, min(top, y))
    p:SetWidth(h / 2); p:SetHeight(h)
    p:ClearAllPoints(); p:SetPoint("BOTTOM", root, "CENTER", x, y)
    p.flag:SetWidth(h / 2); p.flag:SetHeight(h)
    local owner = n.tex and "x" or CdG.GetOwner(n.id)
    if p.owner ~= owner or p.node ~= n then
        p.owner, p.node = owner, n
        p.shown = nil
    end
    if p.shown ~= (n.tex or owner or "n") then
        p.shown = n.tex or owner or "n"
        p.flag:SetTexture(n.tex or S .. "estandarte_" .. (owner == "A" and "a" or (owner == "H" and "h" or "n")))
    end
    p.name:SetText(n.name)
    local icon = n.tex and not n.tex:find("estandarte", 1, true)
    if icon then p.flag:SetHeight(h / 2); if n.tex:find("Icons", 1, true) then p.flag:SetTexCoord(0.08, 0.92, 0.08, 0.92) else p.flag:SetTexCoord(0, 1, 0, 1) end else p.flag:SetTexCoord(0, 1, 0, 1) end
    local col = n.col or CdG.CaptureOn(n.id) and C.orange or CdG.FactionColor(owner)
    p.beam:SetVertexColor(col[1], col[2], col[3]); p.beam:SetWidth(h * 0.5); p.beam:SetHeight(h * 2.2)
    p.beam:SetAlpha((edge and 0) or 0.5 + 0.15 * sin(GetTime() * 2 + i))
    p.base:SetVertexColor(col[1], col[2], col[3]); p.base:SetWidth(h * 1.3); p.base:SetHeight(h * 0.35); p.base:SetAlpha(edge and 0 or 0.7)
    p.name:SetTextColor(rgba(main and C.gold or C.text))
    local cf, prog, total
    if not n.tex then cf, prog, total = CdG.CaptureOn(n.id) end
    p.info:SetText(format("%s%d m%s", edge and (r >= 0 and "gira a la derecha · " or "gira a la izquierda · ") or "", d,
        cf and format(" · |cffff8c1a%s|r", CdG.Clock(total - prog)) or ""))
    -- dentro del círculo no hace falta tapar la pantalla
    p:SetAlpha(n.alpha or d < n.r * 0.5 and 0.55 or (main and 1 or 0.8))
    p:Show()
end

-- ---------------------------------------------------------------------------
-- Círculo en el suelo
-- ---------------------------------------------------------------------------
local DOTS = 72
local dots = {}
local function Ground(n, f, r, inside)
    local owner = not n.tex and CdG.GetOwner(n.id)
    local col = n.col or CdG.CaptureOn(n.id) and C.orange or CdG.FactionColor(owner)
    local spin = GetTime() * 0.12
    for i = 1, DOTS do
        local t = dots[i]
        if not t then
            t = root:CreateTexture(nil, "ARTWORK"); t:SetBlendMode("ADD")
            t:SetTexture(i % 6 == 0 and S .. "rombo" or CdG.MEDIA .. "glow")
            dots[i] = t
        end
        local a = i / DOTS * 6.28319 + spin
        local x, y, depth, k = Project(f + cos(a) * n.r, r + sin(a) * n.r, 0)
        if x and abs(x) < W / 2 and abs(y) < H / 2 then
            local s = max(5, min(34, k * (i % 6 == 0 and 1.6 or 1.2)))
            t:SetWidth(s); t:SetHeight(s * (i % 6 == 0 and 0.75 or 0.6))
            t:ClearAllPoints(); t:SetPoint("CENTER", root, "CENTER", x, y)
            t:SetVertexColor(col[1], col[2], col[3], (inside and 1 or 0.8) * max(0.25, min(1, 70 / depth)))
            t:Show()
        else t:Hide() end
    end
end
local function NoGround() for _, t in ipairs(dots) do if t:IsShown() then t:Hide() end end end

-- ---------------------------------------------------------------------------
-- Qué se marca
-- ---------------------------------------------------------------------------
local list = {}
local function Collect(map, px, py)
    for i = #list, 1, -1 do list[i] = nil end
    local zw, zh = CdG.ZoneYards(map)
    local nodes = CdG.BY_MAP[map]
    if not zw or not nodes then return end
    local obj = CdG.current and CdG.NextObjective(CdG.current)
    local range = db().flagrange or 400
    for _, n in ipairs(nodes) do
        if CdG.WAR[n.kind] then
            local e, s = (n.x - px) * zw, (n.y - py) * zh
            local d = sqrt(e * e + s * s)
            if n == obj or d <= range then list[#list + 1] = { n = n, e = e, s = s, d = d, main = n == obj } end
        end
    end
    table.sort(list, function(a, b) return a.d < b.d end)
end

local slow = 1
local extra, kept = {}, {}          -- (8.2) marcas de otros módulos: el Correo de Guerra
local driver = CreateFrame("Frame")
driver:SetScript("OnUpdate", function(_, e)
    if not db() then root:Hide() return end
    local map, px, py = CdG.PlayerPos()
    for i = #extra, 1, -1 do extra[i] = nil end
    if map and CdG.ExtraFlags then CdG.ExtraFlags(map, extra) end
    local war = (db().flag or db().ground) and db().enabled
    if not war and #extra == 0 then root:Hide() return end
    if not map or WorldMapFrame:IsShown() or UnitOnTaxi("player") or GetMapInfo() ~= map or (CdG.WarTable and CdG.WarTable:IsShown()) then root:Hide() return end
    local x, y = GetPlayerMapPosition("player")
    if not x or (x == 0 and y == 0) then root:Hide() return end
    slow = slow + e
    if slow > 0.5 then slow = 0; Collect(map, x, y) end
    if (not war or #list == 0) and #extra == 0 then root:Hide() return end
    root:Show()
    SetCamera(e)
    local zw, zh = CdG.ZoneYards(map)
    if not zw then root:Hide() return end -- mapa sin medidas (continente, banda...)
    local a = GetPlayerFacing() or 0
    local ca, sa = cos(a), sin(a)
    local used, near = 0, nil
    for _, n in ipairs(extra) do
        local it = kept[n] or { n = n }; kept[n] = it
        local east, north = (n.x - x) * zw, -(n.y - y) * zh
        it.d = sqrt(east * east + north * north); it.f, it.r = north * ca - east * sa, east * ca + north * sa
        used = used + 1; DrawFlag(used, n, it.f, it.r, it.d, n.main)
        if n.main and not n.noring then near = it end
    end
    local first, own = used, near
    for i, it in ipairs(war and list or {}) do
        local east, north = (it.n.x - x) * zw, -(it.n.y - y) * zh
        it.d = sqrt(east * east + north * north)
        it.f, it.r = north * ca - east * sa, east * ca + north * sa
        -- la bandera del objetivo y la del punto más cercano; con «todas», hasta cinco
        if db().flag and (it.main or i == 1 or (db().flagall and used < first + 5)) then
            used = used + 1
            DrawFlag(used, it.n, it.f, it.r, it.d, it.main or #list == 1)
        end
        if not own and (not near or it.d - it.n.r < near.d - near.n.r) then near = it end
    end
    for i = used + 1, #flags do flags[i]:Hide() end
    if (db().ground or own) and near and near.d < near.n.r + 110 then Ground(near.n, near.f, near.r, near.d <= near.n.r) else NoGround() end
end)

function CdG.ToggleFlag()
    db().flag = not db().flag
    db().ground = db().flag
    CdG.Print(db().flag and "Bandera y círculo del punto activados." or "Bandera y círculo del punto ocultos.")
    if CdG.RefreshCommand then CdG.RefreshCommand() end
end
