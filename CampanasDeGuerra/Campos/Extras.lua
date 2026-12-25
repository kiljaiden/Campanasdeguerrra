-- ============================================================================
-- Campañas de Guerra 8.1 - Más cosas dentro del campo
--   * Cuántos sois por bando, encima de los emblemas del marcador
--   * Sanadores enemigos: se deducen de lo que curan; clic en la línea no hace falta, /cdg sanadores los dice en el campo
--   * Avisos rápidos: «Vienen 3 a Establos» con un botón
--   * Historial: victorias y derrotas de cada campo
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Field, Bars = CdG.Field, CdG.Bars
local C = CdG.C
local part = {}
Field.parts[#Field.parts + 1] = part
local mySide = function() return UnitFactionGroup("player") == "Horde" and 0 or 1 end

-- ---------------------------------------------------------------------------
-- Recuento y sanadores
-- ---------------------------------------------------------------------------
local CAN_HEAL = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }
local heal, count = {}, { [0] = 0, [1] = 0 }
Field.Healers = heal
--- ¿Es sanador? Clase que cura, ha curado algo serio y más del doble de lo que pega.
function Field.IsHealer(class, damage, healing) return CAN_HEAL[class or ""] and (healing or 0) > 15000 and healing > 2 * (damage or 0) and true or false end
local tags = {}
local function badge(i, n)
    local icon
    for k = i, i + 1 do local t = _G["AlwaysUpFrame" .. k .. "Icon"]; if t and (t:GetTexture() or "") ~= "" then icon = t; break end end      -- hay campos con una línea sin emblema delante
    if i == 2 and icon and tags[1] and tags[1].on == icon then icon = _G["AlwaysUpFrame3Icon"] end
    if not icon then return end
    local s = tags[i] or icon:GetParent():CreateFontString(nil, "OVERLAY"); tags[i] = s; s.on = icon
    s:SetParent(icon:GetParent()); s:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE"); s:ClearAllPoints(); s:SetPoint("CENTER", icon, "CENTER", -8, 8); s:SetText(n > 0 and n or "")
end
function part.UPDATE_BATTLEFIELD_SCORE()
    count[0], count[1] = 0, 0; wipe(heal)
    for i = 1, GetNumBattlefieldScores() do
        local n, _, _, _, _, side, _, _, _, class, dmg, hl = GetBattlefieldScore(i)
        if side == 0 or side == 1 then
            count[side] = count[side] + 1
            if side ~= mySide() and n and Field.IsHealer(class, dmg, hl) then heal[#heal + 1] = { n:match("^[^-]+"), class, hl } end
        end
    end
    table.sort(heal, function(a, b) return a[3] > b[3] end)
    if Field.kind == "pvp" then badge(1, count[1]); badge(2, count[0]) end
    part.Result()
end
function part.rows(rows)
    if Field.kind ~= "pvp" then return end
    local us, them = count[mySide()], count[1 - mySide()]
    if us + them > 0 then rows[#rows + 1] = { "Interface\\Icons\\INV_Misc_GroupNeedMore", "Jugadores: nosotros y ellos", us .. " - " .. them, us < them and C.orange or C.good } end
    if #heal > 0 and Bars.DB().healers then
        local t = {}
        for i = 1, math.min(3, #heal) do local c = RAID_CLASS_COLORS[heal[i][2]]; t[i] = ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, heal[i][1]) end
        rows[#rows + 1] = { "Interface\\Icons\\Spell_Holy_FlashHeal", "Curan: " .. table.concat(t, ", "), #heal > 3 and "+" .. (#heal - 3) or "", C.text }
    end
end
function Field.TellHealers()
    if Field.kind ~= "pvp" then return CdG.Print("Solo dentro de un campo de batalla.") end
    if #heal == 0 then return CdG.Print("Aún no se ve quién cura en el otro bando.") end
    local t = {}; for i = 1, math.min(5, #heal) do t[i] = heal[i][1] .. " (" .. (LOCALIZED_CLASS_NAMES_MALE[heal[i][2]] or "") .. ")" end
    SendChatMessage("Sanadores enemigos: " .. table.concat(t, ", "), "BATTLEGROUND")
end

-- ---------------------------------------------------------------------------
-- Historial
-- ---------------------------------------------------------------------------
local function book() CampanasDB.fieldlog = CampanasDB.fieldlog or {}; return CampanasDB.fieldlog end
local function entry(zone) local b = book()[zone] or { w = 0, l = 0, d = 0, honor = 0, best = 0 }; book()[zone] = b; return b end
--- Apunta un resultado que no sale en el marcador final (Conquista del Invierno).
function Field.SaveResult(zone, won) local b = entry(zone); if won then b.w = b.w + 1 else b.l = b.l + 1 end CdG.Print(zone .. ": " .. Field.Record(zone)) end
function part.Result()
    local w = GetBattlefieldWinner()
    if not w or part.saved or Field.kind ~= "pvp" then return end
    part.saved = true
    local zone = GetRealZoneText() or "?"
    local b = entry(zone)
    if w == mySide() then b.w = b.w + 1 elseif w == 0 or w == 1 then b.l = b.l + 1 else b.d = b.d + 1 end
    for i = 1, GetNumBattlefieldScores() do
        local n, kb, _, _, honor = GetBattlefieldScore(i)
        if n == UnitName("player") then b.honor = b.honor + math.floor(honor or 0); if (kb or 0) > (b.best or 0) then b.best = kb end end
    end
    CdG.Print(zone .. ": " .. Field.Record(zone))
end
--- «12 victorias, 5 derrotas (71 %) · 3400 de honor»
function Field.Record(zone)
    local b = CampanasDB and CampanasDB.fieldlog and CampanasDB.fieldlog[zone]; if not b then return end
    local n = b.w + b.l
    return ("%d victorias, %d derrotas%s · %d de honor · mejor marca: %d golpes de gracia"):format(b.w, b.l, n > 0 and (" (%d%%)"):format(100 * b.w / n) or "", b.honor, b.best or 0)
end

-- ---------------------------------------------------------------------------
-- Avisos rápidos
-- ---------------------------------------------------------------------------
local bar, last
--- Manda el aviso con el sitio en el que estás.
function Field.Call(what)
    if Field.kind ~= "pvp" then return CdG.Print("Los avisos rápidos son para los campos de batalla.") end
    if last and GetTime() - last < 2 then return end
    last = GetTime()
    local where = GetSubZoneText(); if (where or "") == "" then where = GetRealZoneText() end
    local n = tonumber(what)
    local text = n and ("¡Vienen %s a %s!"):format(n >= 5 and "5 o más" or n, where) or what == "ayuda" and ("¡Ayuda en %s!"):format(where) or what == "limpio" and ("%s: despejado."):format(where)
    if text then SendChatMessage(text, "BATTLEGROUND") end
end
local function callouts()
    if bar then return bar end
    bar = CreateFrame("Frame", "CdGCallouts", UIParent); bar:SetWidth(260); bar:SetHeight(28); bar:SetPoint("TOPLEFT", CdG.BarDock, "BOTTOMLEFT", 0, -2)
    local x = 0
    for _, b in ipairs({ { "1", "1", 28 }, { "2", "2", 28 }, { "3", "3", 28 }, { "4", "4", 28 }, { "5", "5+", 32 }, { "ayuda", "Ayuda", 56 }, { "limpio", "Limpio", 56 } }) do
        local w = CdG.WarButton(bar, b[2], nil, b[3], 24); w:SetPoint("LEFT", x, 0); x = x + b[3] + 1
        w:SetScript("OnClick", function() Field.Call(b[1]) end)
        w.tip = tonumber(b[1]) and "Avisa en el campo: vienen " .. b[2] .. " a donde estás." or b[1] == "ayuda" and "Pide ayuda donde estás." or "Di que tu zona está despejada."
    end
    return bar
end
function Field.Callouts() if Field.kind == "pvp" and Bars.DB().callouts and CdG.BarDock:IsShown() then callouts():Show() elseif bar then bar:Hide() end end

function part.enter() part.saved = nil; count[0], count[1] = 0, 0; wipe(heal); if Field.kind == "pvp" then RequestBattlefieldScoreData() end Field.Callouts() end
function part.leave() for _, s in pairs(tags) do s:SetText("") end wipe(heal); if bar then bar:Hide() end end
local n = 0
function part.second()
    n = n + 1
    Field.Callouts()
    if n % 5 == 0 and Field.kind == "pvp" and not (WorldStateScoreFrame and WorldStateScoreFrame:IsShown()) then RequestBattlefieldScoreData() end
end
