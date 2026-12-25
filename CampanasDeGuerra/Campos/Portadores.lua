-- ============================================================================
-- Campañas de Guerra 8.1 - Quién lleva la bandera (Garganta y Ojo de la Tormenta)
-- Un botón junto al marcador por cada portador: nombre con su clase, vida, tiempo que la lleva. Clic: seleccionarlo.
-- Ctrl + clic: decirlo en el campo. El nombre se busca en el marcador del campo, no en la frase, así vale en más idiomas.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Field, Bars = CdG.Field, CdG.Bars
local C = CdG.C
local me, max, min = UnitName("player"), math.max, math.min
local part, frames, two = {}, {}, false
Field.parts[#Field.parts + 1] = part
local SIDE = { alliance = { flag = "Interface\\WorldStateFrame\\HordeFlag", name = FACTION_ALLIANCE, line = 2 }, horde = { flag = "Interface\\WorldStateFrame\\AllianceFlag", name = FACTION_HORDE, line = 3 } }
local function other(s) return s == "horde" and "alliance" or "horde" end
local function mine() return UnitFactionGroup("player") == "Horde" and "horde" or "alliance" end

--- Busca en el marcador al jugador nombrado en el texto (el nombre más largo que aparezca). Devuelve nombre, clase y bando.
function Field.WhoIn(text)
    local best, class, side
    for i = 1, GetNumBattlefieldScores() do
        local n, _, _, _, _, faction, _, _, _, token = GetBattlefieldScore(i)
        n = n and n:match("^[^-]+")
        if n and text:find(n, 1, true) and (not best or #n > #best) then best, class, side = n, token, faction == 0 and "horde" or "alliance" end
    end
    return best, class, side
end

local function build(side)
    local f = CreateFrame("Button", "CdGCarrier" .. side, UIParent, "SecureActionButtonTemplate")
    f:SetWidth(170); f:SetHeight(20); f:SetFrameStrata("HIGH"); f:RegisterForClicks("LeftButtonUp")
    f:SetAttribute("type1", "macro"); f:SetAttribute("macrotext", "")
    f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetAllPoints()
    local c = side == "horde" and C.horde or C.alliance; CdG.Gradient(f.bg, "HORIZONTAL", c[1], c[2], c[3], 0.45, 0)
    f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetWidth(20); f.icon:SetHeight(20); f.icon:SetPoint("LEFT")
    f.name = CdG.Text(f, 13); f.name:SetPoint("LEFT", 24, 0); f.hp = CdG.Text(f, 11); f.hp:SetPoint("LEFT", f.name, "RIGHT", 6, 0)
    f.hl = f:CreateTexture(nil, "HIGHLIGHT"); f.hl:SetAllPoints(); f.hl:SetTexture(1, 1, 1, 0.12)
    f.side = side
    f:SetScript("PostClick", function(b) if b.who and IsControlKeyDown() then SendChatMessage(("Lleva la bandera (%s): %s%s"):format(SIDE[b.side].name, b.who, b.life and " · " .. b.life .. "% de vida" or ""), "BATTLEGROUND") end end)
    f:Hide(); return f
end
-- la parte protegida (sitio, a quién selecciona, mostrar) espera a salir de combate; mientras, se ve apagado
local function secure()
    for side, f in pairs(frames) do
        local on = part.on and (two or side == part.oneSide)
        if on then
            local line = _G["AlwaysUpFrame" .. (two and SIDE[side].line or 1)]
            local x = line and line:GetRight()
            f:ClearAllPoints()
            if x then f:SetPoint("LEFT", UIParent, "BOTTOMLEFT", (x + 34) * line:GetEffectiveScale() / UIParent:GetEffectiveScale(), (line:GetTop() + line:GetBottom()) / 2 * line:GetEffectiveScale() / UIParent:GetEffectiveScale() - (two and 0 or 22))
            else f:SetPoint("LEFT", UIParent, "TOP", 60, side == "horde" and -80 or -56) end
            f:SetAttribute("macrotext", f.who and "/targetexact " .. f.who or ""); f:SetAlpha(1); f:Show()
        else f:Hide() end
    end
end
local function show(side)
    local f = frames[side]
    if f.who then
        f.icon:SetTexture(SIDE[side].flag); f.icon:Show()
        local c = RAID_CLASS_COLORS[f.class or ""] or { r = 1, g = 1, b = 1 }
        f.name:SetText(f.who); f.name:SetTextColor(c.r, c.g, c.b); f.bg:Show()
    else f.icon:Hide(); f.name:SetText(""); f.hp:SetText(""); f.bg:Hide() end
    if InCombatLockdown() then f:SetAlpha(0.6) end
    Field.Safe(secure)
end
local function set(side, who, class)
    local f = frames[side]
    if f.who == who and (who == nil or f.class) then return end
    f.who, f.class, f.life, f.since, f.fresh = who, class, nil, who and GetTime(), nil
    if who and not two then part.oneSide = side; frames[other(side)].who = nil; show(other(side)) end
    show(side)
end

local function heard(text, side)
    if CdG.Hear("pick", text) then
        local who, class, from = Field.WhoIn(text)
        who = who or text:match("picked up by (.+)!") or text:gsub("^\194\161", ""):match("^(.+) ha %a+ la bandera") or text:match("^(.+) has taken")
        if who then set(from or side, who, class) end
    elseif CdG.Hear("drop", text) then
        for s, f in pairs(frames) do if f.who and text:find(f.who, 1, true) then return set(s) end end
        if two then set(other(side)) else set("alliance"); set("horde") end
    elseif CdG.Hear("cap", text) then
        set("alliance"); set("horde")
        Bars:Start({ id = "bandera", text = "Reaparece la bandera", left = two and 23 or 9, color = "info2", icon = mine() == "horde" and 44 or 43, field = true })
    end
end
function part.CHAT_MSG_BG_SYSTEM_ALLIANCE(text) if part.on then heard(text, "alliance") end end
function part.CHAT_MSG_BG_SYSTEM_HORDE(text) if part.on then heard(text, "horde") end end

function part.enter(_, now)
    if not now.flags or now.off then return end
    two = now.flags == "two"; part.on = true; part.oneSide = mine()
    Field.Safe(function()
        if not frames.alliance then frames.alliance, frames.horde = build("alliance"), build("horde") end
        for s, f in pairs(frames) do f.who = nil; show(s) end
        if two then
            -- si llegas tarde: el portador amigo se ve por su beneficio; el enemigo se pregunta
            local horde, ally = GetSpellInfo(23333), GetSpellInfo(23335)
            for i = 1, GetNumRaidMembers() do
                local u = "raid" .. i
                if UnitBuff(u, horde) or UnitBuff(u, ally) then set(mine(), (UnitName(u)), (select(2, UnitClass(u)))) end
            end
            SendAddonMessage("cap", "rcar", "BATTLEGROUND")
        end
    end)
end
function part.leave() part.on = nil; if frames.alliance then Field.Safe(secure) end end

function part.CHAT_MSG_ADDON(prefix, msg, _, from)
    if prefix ~= "cap" or from == me or not part.on or not two or not frames.alliance then return end
    local foe = frames[other(mine())]
    local hp = tonumber(msg)
    if hp then if foe.who then foe.life, foe.fresh = max(0, min(100, hp)), GetTime(); part.asked = GetTime() end
    elseif msg == "rcar" then if foe.who then SendAddonMessage("cap", foe.who, "WHISPER", from) end
    elseif not foe.who and msg ~= "r" and not msg:find("[@%d%s]") then local _, class = Field.WhoIn(msg); set(other(mine()), msg, class) end
end

-- cada segundo: vida (de los objetivos de la banda) y tiempo con la bandera
local function look(f, unit) if UnitName(unit) == f.who and UnitHealthMax(unit) > 0 then f.life, f.fresh = math.floor(100 * UnitHealth(unit) / UnitHealthMax(unit)), GetTime() return true end end
function part.second()
    if not part.on or not frames.alliance then return end
    for side, f in pairs(frames) do
        if f.who then
            local last, found = f.life, false
            for i = 1, GetNumRaidMembers() do
                found = look(f, side == mine() and "raid" .. i or "raid" .. i .. "target"); if found then break end
            end
            if found and side ~= mine() and two and GetTime() - (part.asked or 0) > 1.5 then part.asked = GetTime(); SendAddonMessage("cap", tostring(f.life), "BATTLEGROUND") end
            local old = not f.fresh or GetTime() - f.fresh > 6
            f.hp:SetText(((old or not f.life) and "|cff888888?%|r" or ((last and f.life < last) and "|cffff4040" or "|cffdddddd") .. f.life .. "%|r") .. "  |cffaaaaaa" .. CdG.Clock(GetTime() - f.since) .. "|r")
        end
    end
end
