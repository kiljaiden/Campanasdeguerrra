-- ============================================================================
-- Campañas de Guerra 8.2 - Tablero del campo: el rastreo completo
--   * Una tira de iconos con todos los puntos: de quién son, si están en disputa y cuánto queda, dañados o destruidos
--   * El marcador de cada campo: recursos, refuerzos, banderas, vehículos, quién ataca y el tiempo de la ronda
--   * Conquista del Invierno: talleres, torres, murallas, vehículos, control y resultado de cada batalla
-- Clic en un icono: contar en el campo cómo está ese punto.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Field, Bars = CdG.Field, CdG.Bars
local C = CdG.C
local part = {}
Field.parts[#Field.parts + 1] = part
local function mine() return UnitFactionGroup("player") == "Horde" and "horde" or "alliance" end
local SIDE = { alliance = "Alianza", horde = "Horda" }

-- ---------------------------------------------------------------------------
-- Marcador (se separa la lectura del dibujo para poder probarla)
-- ---------------------------------------------------------------------------
--- Interpreta una línea del marcador: bando («alliance», «horde» o nil), rótulo, dato, segundos.
function Field.ReadLine(text, icon)
    text, icon = text or "", (icon or ""):lower()
    local side = icon:find("alliance", 1, true) and "alliance" or icon:find("horde", 1, true) and "horde" or nil
    local h, m, s = text:match("(%d+):(%d%d):(%d%d)")
    if not h then h, m, s = 0, text:match("(%d+):(%d%d)") end
    local secs = m and tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(s) or nil
    local label = text:match("^%s*([^:%d]+):") or ""
    local value = not secs and (text:match("(%d+/%d+)") or text:match("(%d+)%D*$")) or nil
    return side, label, value, secs
end
local board = { side = {} }
Field.board = board
local function readScore()
    wipe(board.side); board.time, board.label, board.next, board.minutes = nil, nil, nil, nil
    for i = 1, GetNumWorldStateUI() do
        local _, state, text, icon = GetWorldStateUIInfo(i)
        if (state or 0) > 0 and text and text ~= "" then
            local side, label, value, secs = Field.ReadLine(text, icon)
            if secs then
                if text:lower():find("siguiente") or text:lower():find("next") then board.next = secs else board.time, board.label = secs, label end
            elseif side then
                local t = board.side[side] or {}; board.side[side] = t
                if value then t.label, t.value = label, value else t.role = text; if Field.map == "LakeWintergrasp" then board.owner = side end end
            elseif value and Field.map == "WarsongGulch" then board.minutes = tonumber(value) end
        end
    end
end

-- Conquista: la batalla acaba cuando el marcador deja de contar el tiempo de la batalla y pasa a contar hasta la siguiente
local fighting
local function winter()
    if board.owner then
        local d = Bars.DB(); d.winterOwner = d.winterOwner or {}; d.winterOwner[GetRealmName() or ""] = board.owner
    end
    if board.time then fighting = true
    elseif board.next and fighting then
        fighting = nil
        if board.owner then
            Field.Warn("Conquista del Invierno: gana la " .. SIDE[board.owner])
            Field.SaveResult(GetRealZoneText() or "?", board.owner == mine())
        end
    end
end
--- Quién tiene Conquista del Invierno, según la última vez que se vio.
function CdG.WinterOwner() local o = Bars.DB().winterOwner; o = o and o[GetRealmName() or ""]; return o and SIDE[o], o end

-- ---------------------------------------------------------------------------
-- La tira
-- ---------------------------------------------------------------------------
local strip, cells, PER = nil, {}, 12
local ORDER = { base = 1, taller = 2, torre = 3, cementerio = 4, mina = 5, puerta = 6, muralla = 7 }
local TINT = { alliance = { 0.25, 0.55, 1 }, horde = { 1, 0.25, 0.2 } }
local function describe(n)
    local s = n.state == "roto" and "destruido" or n.state == "dañado" and "dañado" or n.state == "disputa" and "en disputa, lo toma la " .. (SIDE[n.side] or "?") or n.side and "en manos de la " .. SIDE[n.side] or "sin dueño"
    local left = n.state == "disputa" and Bars:Left(n.name)
    if n.kind == "muralla" then s = s .. " (" .. Field.WallSide(n.x, n.y) .. ")" elseif n.kind == "puerta" and (n.note or "") ~= "" then s = s .. " (" .. n.note .. ")" end
    return s .. (left and ", quedan " .. CdG.Clock(left) or "")
end
Field.Describe = describe
local function cell(i)
    local c = cells[i]; if c then return c end
    c = CreateFrame("Button", nil, strip); c:SetWidth(20); c:SetHeight(20); cells[i] = c
    c:SetPoint("TOPLEFT", ((i - 1) % PER) * 22, -math.floor((i - 1) / PER) * 24)
    c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints(); c.bg:SetTexture(CdG.FLAT)
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetPoint("TOPLEFT", 1, -1); c.icon:SetPoint("BOTTOMRIGHT", -1, 1); c.icon:SetTexture(CdG.POI)
    c.t = c:CreateFontString(nil, "OVERLAY"); c.t:SetFont(CdG.FONT_BOLD, 10, "OUTLINE"); c.t:SetPoint("BOTTOM", 0, -4)
    c:SetScript("OnEnter", function(b) local n = b.n; if not n then return end GameTooltip:SetOwner(b, "ANCHOR_BOTTOMRIGHT"); GameTooltip:AddLine(n.name, 1, 0.82, 0.3); GameTooltip:AddLine(describe(n), 1, 1, 1, true); GameTooltip:AddLine("Clic: decirlo en el campo.", 0.6, 0.6, 0.6); GameTooltip:Show() end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    c:SetScript("OnClick", function(b)
        if not b.n or (strip.said and GetTime() - strip.said < 2) then return end
        strip.said = GetTime()
        SendChatMessage(b.n.name .. ": " .. describe(b.n) .. ".", Field.kind == "pvp" and "BATTLEGROUND" or GetNumRaidMembers() > 0 and "RAID" or GetNumPartyMembers() > 0 and "PARTY" or "SAY")
    end)
    return c
end
local list = {}
local function draw()
    local show = part.on and Bars.DB().board and CdG.BarDock:IsShown()
    wipe(list)
    if show then
        for _, n in pairs(Field.nodes) do
            -- las murallas y puertas enteras no se enseñan en Conquista: son más de veinte
            if ORDER[n.kind] and not (n.kind == "muralla" and n.state == nil) then list[#list + 1] = n end
        end
    end
    if #list == 0 then if strip then strip:Hide() end return end
    if not strip then strip = CreateFrame("Frame", "CdGBoard", UIParent); strip:SetWidth(PER * 22); strip:SetHeight(20) end
    strip:ClearAllPoints(); strip:SetPoint("TOPLEFT", CdG.BarDock, "BOTTOMLEFT", 0, CdGCallouts and CdGCallouts:IsShown() and -34 or -4); strip:Show()
    table.sort(list, function(a, b) if a.kind ~= b.kind then return ORDER[a.kind] < ORDER[b.kind] end if a.order ~= b.order then return a.order < b.order end return a.name < b.name end)
    for i, n in ipairs(list) do
        local c = cell(i); c.n = n
        CdG.PoiCoords(c.icon, n.icon); c.icon:SetAlpha(n.state == "roto" and 0.45 or 1)
        local col = TINT[n.side or ""]
        if col then c.bg:SetVertexColor(col[1], col[2], col[3], n.state == "disputa" and 0.25 + 0.35 * (GetTime() % 2 < 1 and 1 or 0) or 0.45) else c.bg:SetVertexColor(0, 0, 0, 0.5) end
        local left = n.state == "disputa" and Bars:Left(n.name)
        c.t:SetText(n.state == "roto" and "|cffff4040X|r" or n.state == "dañado" and "|cffffa020!|r" or left and math.ceil(left) or n.state == "disputa" and "?" or "")
        c:Show()
    end
    for i = #list + 1, #cells do cells[i]:Hide(); cells[i].n = nil end
end

-- ---------------------------------------------------------------------------
-- Líneas para el seguimiento
-- ---------------------------------------------------------------------------
--- Recuento por tipo: { nuestros, suyos, en disputa, rotos }
function Field.Tally(nodes, us, kinds)
    local a, b, d, x = 0, 0, 0, 0
    for _, n in pairs(nodes) do
        if kinds[n.kind] then
            if n.state == "roto" then x = x + 1 elseif n.state == "disputa" then d = d + 1 elseif n.side == us then a = a + 1 elseif n.side then b = b + 1 end
        end
    end
    return a, b, d, x
end
local function count(rows, icon, label, kinds)
    local a, b, d, x = Field.Tally(Field.nodes, mine(), kinds)
    if a + b + d + x == 0 then return end
    rows[#rows + 1] = { "Interface\\Icons\\" .. icon, label, a .. " - " .. b .. (d > 0 and " · " .. d .. " en disputa" or "") .. (x > 0 and " · " .. x .. (x == 1 and " rota" or " rotas") or ""), a > b and C.good or a < b and C.orange or C.text }
end
function part.rows(rows)
    if not part.on then return end
    local us, them = board.side[mine()], board.side[mine() == "horde" and "alliance" or "horde"]
    if us and us.role and us.role ~= "" then rows[#rows + 1] = { "Interface\\Icons\\Ability_Warrior_DefensiveStance", Field.map == "LakeWintergrasp" and "Conquista del Invierno" or "Nosotros", us.role, C.gold }
    elseif Field.map == "LakeWintergrasp" and board.owner then rows[#rows + 1] = { "Interface\\Icons\\INV_EssenceOfWintergrasp", "Conquista del Invierno", "de la " .. SIDE[board.owner], C.gold } end
    if us and them and us.value and them.value then
        local x, y = tonumber(us.value:match("^%d+")), tonumber(them.value:match("^%d+"))
        rows[#rows + 1] = { "Interface\\Icons\\INV_BannerPVP_0" .. (mine() == "horde" and 1 or 2), (us.label ~= "" and us.label or "Marcador"):gsub("^%s+", ""), us.value .. " - " .. them.value, x > y and C.good or x < y and C.orange or C.text }
    end
    if board.minutes then rows[#rows + 1] = { "Interface\\Icons\\INV_Misc_PocketWatch_01", "Tiempo restante", board.minutes .. " min", C.text } end
    local map = Field.map
    if map ~= "WarsongGulch" then
        if map == "AlteracValley" or map == "LakeWintergrasp" then count(rows, "INV_Misc_Statue_10", "Torres en pie", { torre = true }) end
        if map == "NetherstormArena" then count(rows, "INV_Misc_Statue_10", "Bases", { torre = true }) else count(rows, "INV_BannerPVP_01", "Bases", { base = true }) end
        count(rows, "INV_Misc_Gear_01", "Talleres", { taller = true })
        count(rows, "Spell_Holy_SenseUndead", "Cementerios", { cementerio = true })
        if map == "AlteracValley" then count(rows, "INV_Pick_02", "Minas", { mina = true }) end
        local hurt, down = 0, 0
        for _, n in pairs(Field.nodes) do if n.kind == "muralla" or n.kind == "puerta" then if n.state == "roto" then down = down + 1 elseif n.state then hurt = hurt + 1 end end end
        if hurt + down > 0 then rows[#rows + 1] = { "Interface\\Icons\\INV_Misc_Bomb_04", "Murallas y puertas", ("%d destruidas · %d dañadas"):format(down, hurt), C.orange } end
    end
end

-- ---------------------------------------------------------------------------
function part.enter(_, now) part.on = not now.off and not now.arena; fighting = nil; board.owner = nil end
function part.leave() part.on = nil; if strip then strip:Hide() end end
function part.second()
    if not part.on then return end
    readScore()
    if board.time then
        local left = Bars:Left("ronda")
        if not left or math.abs(left - board.time) > 3 then
            local wg = Field.map == "LakeWintergrasp"
            Bars:Start({ id = "ronda", text = wg and "Fin de la batalla" or board.label ~= "" and board.label or "Fin de la ronda", left = board.time, total = math.max(board.time, wg and 1800 or 600), color = "info2", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", field = true })
        end
    else Bars:Stop("ronda") end
    if Field.map == "LakeWintergrasp" then winter() end
    draw()
    CdG.DockUpdate()
end
