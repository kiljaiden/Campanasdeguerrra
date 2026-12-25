-- ============================================================================
-- Campañas de Guerra 8 - JcJ: lo que no es ventana
--   * Filas de la lista de seguimiento (CdG.PvPRows) y qué secciones se siguen
--   * Colas: apuntarse a campos de batalla desde cualquier sitio y marcar arena (CdG.Queue)
--   * Aviso de 1 minuto de Conquista del Invierno
--   * Tecla H y botón del minimapa: abren «Campos y arenas» del Cuartel de Guerra
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Q -- colas de JcJ (se rellena más abajo)
local C, rgba = CdG.C, CdG.rgba

local function db() return CdG.db end
local function now() return time() end

local CATS = {
    { key = "bg",     label = "Campos de batalla", icon = "Interface\\Icons\\Achievement_BG_winWSG" },
    { key = "arena",  label = "Arena",             icon = "Interface\\Icons\\Achievement_Arena_2v2_7" },
    { key = "timers", label = "Temporizadores",    icon = "Interface\\Icons\\INV_Misc_PocketWatch_01" },
    { key = "fronts", label = "Frentes de guerra", icon = "Interface\\Icons\\INV_BannerPVP_02" },
    { key = "events", label = "Minieventos",       icon = "Interface\\Icons\\Ability_Warrior_BattleShout" },
}
local TRACK_DEFAULT = { bg = true, arena = false, timers = true, fronts = true, events = true }

local TRACK_TMP = {}
local function track()
    local d = db()
    if not d then   -- (7.1) antes de cargar las opciones guardadas (al crear la ventana)
        for k, v in pairs(TRACK_DEFAULT) do if TRACK_TMP[k] == nil then TRACK_TMP[k] = v end end
        return TRACK_TMP
    end
    d.pvptrack = d.pvptrack or {}
    for k, v in pairs(TRACK_DEFAULT) do if d.pvptrack[k] == nil then d.pvptrack[k] = v end end
    return d.pvptrack
end
function CdG.PvPTrack() return track() end
CdG.PVP_CATS = CATS
local function notes() if not db() then return {} end; db().pvpnotes = db().pvpnotes or {}; return db().pvpnotes end
function CdG.PvPNotes() return notes() end
local function groups() if not db() then return {} end; db().arenagroups = db().arenagroups or {}; return db().arenagroups end

function CdG.WGWait() return GetWintergraspWaitTime and GetWintergraspWaitTime() or nil end
local function WGWait()
    if not GetWintergraspWaitTime then return nil end
    return GetWintergraspWaitTime()
end

-- ---------------------------------------------------------------------------
-- Filas de la lista de seguimiento: { icon, texto, segundos | texto, color }
-- ---------------------------------------------------------------------------
-- la lista enseña ya Conquista del Invierno y las colas: las barras no las repiten (Campos\Campos.lua). Dentro de un campo, sí
function CdG.TrackerShowsTimers()
    local _, kind = IsInInstance()
    return db() and kind ~= "pvp" and kind ~= "arena" and CdG.db.pvptracker ~= false and track().timers and true or false
end
-- aviso de "falta 1 minuto" de la Conquista del Invierno
local wgWarned, wgAcc = nil, 0
CreateFrame("Frame"):SetScript("OnUpdate", function(_, el)
    wgAcc = wgAcc + el; if wgAcc < 1 then return end; wgAcc = 0
    if not CdG.Bars.DB().winter or IsInInstance() then return end
    local w = WGWait()
    if w and w > 58 and w < 61 then
        if not wgWarned then
            wgWarned = true
            CdG.Field.Warn("Conquista del Invierno empieza en 1 minuto")
        end
    elseif not w or w > 120 then wgWarned = nil end
end)
function CdG.PvPRows()
    local rows = {}
    if not db() then return rows end
    local T, t = track(), now()
    local _, itype = IsInInstance()
    -- (7.2) dentro de un campo de batalla o arena solo cuenta lo de ahí: nada de frentes, minieventos ni Conquista
    if itype == "pvp" or itype == "arena" then
        local run = GetBattlefieldInstanceRunTime and (GetBattlefieldInstanceRunTime() or 0) / 1000 or 0
        rows[#rows + 1] = { itype == "arena" and "Interface\\Icons\\Achievement_Arena_2v2_7" or "Interface\\Icons\\Achievement_BG_winWSG",
            GetRealZoneText() or "Campo de batalla", run > 0 and ("en curso " .. CdG.Clock(run)) or "esperando", C.gold }
        local note = notes()[GetRealZoneText() or ""]
        if note and note ~= "" then
            rows[#rows + 1] = { "Interface\\Icons\\INV_Misc_Note_01", CdG.Cut(note:match("^[^\n]+") or note, 40), "", C.gold }
        end
        CdG.Field.Rows(rows)
        return rows
    end
    if T.timers then
        local w = WGWait()
        if w and w > 0 then rows[#rows + 1] = { "Interface\\Icons\\INV_Misc_Rune_07", CdG.WinterOwner() and "Conquista (" .. CdG.WinterOwner() .. ")" or "Conquista del Invierno", w, C.text }
        elseif w == nil and GetWintergraspWaitTime then rows[#rows + 1] = { "Interface\\Icons\\INV_Misc_Rune_07", "Conquista del Invierno", "¡En curso!", C.orange } end
        for i = 1, (MAX_BATTLEFIELD_QUEUES or 3) do
            local status, name = GetBattlefieldStatus(i)
            if status == "queued" then
                local waited = (GetBattlefieldTimeWaited(i) or 0) / 1000
                rows[#rows + 1] = { "Interface\\Icons\\Ability_Warrior_Charge", "Cola: " .. (name or "?"), "esperas " .. CdG.Clock(waited), C.muted }
            elseif status == "confirm" then
                rows[#rows + 1] = { "Interface\\Icons\\Ability_Warrior_Charge", "¡Entrar!: " .. (name or "?"), (GetBattlefieldPortExpiration(i) or 0), C.good }
            end
        end
    end
    if CdG.Field.map then CdG.Field.Rows(rows) end        -- Conquista del Invierno se juega en el mundo abierto
    if T.bg and itype == "pvp" then
        local note = notes()[GetRealZoneText() or ""]
        if note and note ~= "" then
            local first = note:match("^[^\n]+") or note
            rows[#rows + 1] = { "Interface\\Icons\\INV_Misc_Note_01", CdG.Cut(first, 40), "", C.gold }
        end
    end
    if T.fronts and CdG.FeaturedList then
        for _, e in ipairs(CdG.FeaturedList()) do
            if e.state == "war" or e.state == "counter" then
                local col = e.state == "counter" and C.orange or C.good
                rows[#rows + 1] = { e.bonus and e.bonus.icon or "Interface\\Icons\\INV_BannerPVP_02", e.front.short or e.front.name, (e.finish or t) - t, col }
            end
        end
    end
    if T.events and CdG.Courier then
        local fr, ends = CdG.Courier.Urgent(t)
        if fr then rows[#rows + 1] = { CdG.Courier.LETTER, "Correo urgente: " .. (fr.short or fr.name), ends - t, C.gold } end
    end
    if T.events and CdG.Mini then
        local pick, ord
        for _, e in ipairs(CdG.Mini.list) do if e.sched then local s = CdG.Mini.Clock(e, t); local k = s.active and s.start - 1e6 or s.start; if not ord or k < ord then pick, ord = e, k end end end
        if pick then local s = CdG.Mini.Clock(pick, t); rows[#rows + 1] = { pick.icon, (s.active and "" or "Próximo: ") .. pick.name .. ": " .. (s.front.short or s.front.name), (s.active and s.finish or s.start) - t, s.active and C.good or C.muted } end
    end
    if T.events and CdG.CapitalEventAt then
        local ev, _, start, finish, active = CdG.CapitalEventAt()
        if active then rows[#rows + 1] = { "Interface\\Icons\\Ability_Warrior_BattleShout", ev.title, finish - t, C.gold }
        else
            local nx = CdG.CapitalSchedule(2)[2]
            if nx then rows[#rows + 1] = { "Interface\\Icons\\Ability_Warrior_BattleShout", "Próximo: " .. nx.ev.title, nx.start - t, C.muted } end
        end
        local op, _, os, of, oa = CdG.WorldOpAt()
        if oa then rows[#rows + 1] = { op.icon or "Interface\\Icons\\INV_Misc_Map02", op.title, of - t, C.gold }
        else rows[#rows + 1] = { op.icon or "Interface\\Icons\\INV_Misc_Map02", "Operación: " .. op.title, (os + CdG.OP_CYCLE) - t, C.muted } end
        local _ = start
    end
    if T.arena and GetArenaTeam then
        for i = 1, 3 do
            local name, size, rating = GetArenaTeam(i)
            if name then rows[#rows + 1] = { "Interface\\Icons\\Achievement_Arena_2v2_7", format("%dc%d · %s", size, size, name), tostring(rating), C.gold } end
        end
    end
    return rows
end


-- ---------------------------------------------------------------------------
-- Colas
-- ---------------------------------------------------------------------------
Q = { pendingBG = nil, arena = nil } -- declarada arriba: el panel de campos (más arriba) también la usa
CdG.Queue = Q
local MAXQ = MAX_BATTLEFIELD_QUEUES or 3

function Q.Status()
    local out = {}
    for i = 1, MAXQ do
        local status, name = GetBattlefieldStatus(i)
        if status and status ~= "none" and name then out[#out + 1] = { idx = i, status = status, name = name } end
    end
    return out
end
function Q.StatusOf(name)
    for _, s in ipairs(Q.Status()) do if s.name == name then return s.status end end
end
function Q.StatusText()
    local parts = {}
    for _, s in ipairs(Q.Status()) do
        local st = s.status == "queued" and "|cffffd100en cola|r" or s.status == "confirm" and "|cff55ff55¡entrar!|r"
            or s.status == "active" and "|cff55ff55dentro|r" or s.status
        parts[#parts + 1] = s.name .. ": " .. st
    end
    if Q.arena then
        parts[#parts + 1] = format("|cffffcc55Arena %dc%d %s marcada|r (habla con un maestro de batalla de arena)",
            Q.arena.size, Q.arena.size, Q.arena.rated and "puntuada" or "escaramuza")
    end
    return #parts > 0 and table.concat(parts, "   ·   ") or "|cff888888No estás en ninguna cola.|r"
end
function Q.LeaveAll()
    for _, s in ipairs(Q.Status()) do if s.status == "queued" then AcceptBattlefieldPort(s.idx) end end
    Q.arena = nil
    CdG.Print("Has salido de todas las colas.")
end
local function GroupOK() return (GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0) and IsPartyLeader() end

function Q.JoinBG(name, asGroup)
    local idx
    for i = 1, (GetNumBattlegroundTypes and GetNumBattlegroundTypes() or 0) do
        local n, canEnter = GetBattlegroundInfo(i)
        if n == name then
            if not canEnter then CdG.Print("No puedes entrar en " .. n .. " con tu nivel.") return end
            idx = i
        end
    end
    if not idx then CdG.Print("No encuentro ese campo de batalla.") return end
    if asGroup and not GroupOK() then CdG.Print("Para apuntar al grupo tienes que ser el líder.") return end
    if Q.StatusOf(name) == "queued" then CdG.Print("Ya estás en cola para " .. name .. ".") return end
    Q.pendingBG = { idx = idx, group = asGroup, name = name, t = GetTime() }
    RequestBattlegroundInstanceInfo(idx)
end

-- cuando el juego devuelve la lista del campo pedido, entra en el primero disponible
local qev = CreateFrame("Frame")
qev:RegisterEvent("PVPQUEUE_ANYWHERE_SHOW")
qev:RegisterEvent("BATTLEFIELDS_SHOW")
qev:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
qev:SetScript("OnEvent", function(_, event)
    if event == "PVPQUEUE_ANYWHERE_SHOW" then
        local p = Q.pendingBG
        if p and GetTime() - p.t < 10 then
            Q.pendingBG = nil
            JoinBattlefield(0, p.group and 1 or nil)
            CdG.Print(format("Apuntado%s a |cffffcc55%s|r.", p.group and " con tu grupo" or "", p.name))
        end
    elseif event == "BATTLEFIELDS_SHOW" then
        local a = Q.arena
        if a and IsBattlefieldArena and IsBattlefieldArena() then
            Q.arena = nil
            local b = ({ [2] = 1, [3] = 2, [5] = 3 })[a.size]
            if a.rated then JoinBattlefield(b, 1, 1)
            elseif a.group and GroupOK() then JoinBattlefield(b, 1)
            else JoinBattlefield(b) end
            if ArenaFrame then HideUIPanel(ArenaFrame) end
            CdG.Print(format("Apuntado a arena |cffffcc55%dc%d %s|r.", a.size, a.size, a.rated and "puntuada" or "escaramuza"))
        end
    end
    if CdG.UI and CdG.UI.current and CdG.UI.current.key == "pvp" then CdG.UI.Refresh() end
end)

function Q.MarkArena(size, rated, asGroup)
    if rated and not GroupOK() then CdG.Print("Para la arena puntuada tienes que ser el líder de un grupo de tu equipo.") return end
    Q.arena = { size = size, rated = rated, group = asGroup }
    -- si ya estás hablando con el maestro de arena, entra ya
    if ArenaFrame and ArenaFrame:IsShown() then
        qev:GetScript("OnEvent")(qev, "BATTLEFIELDS_SHOW")
    else
        CdG.Print(format("Arena %dc%d %s marcada: habla con un maestro de batalla de arena (Dalaran, capitales) y entrarás en cola sola.",
            size, size, rated and "puntuada" or "escaramuza"))
    end
end

function CdG.ArenaGroups() return groups() end
function CdG.GroupLeaderOK() return GroupOK() end

-- ---------------------------------------------------------------------------
-- Tecla H: abre «Campos y arenas» del Cuartel en lugar de la ventana JcJ de Blizzard
-- (la ventana clásica sigue a mano: botón en la página y clic derecho en el botón del minimapa)
-- ---------------------------------------------------------------------------
local function KeyOn() return not CdG.db or CdG.db.pvpkey ~= false end
local classicOnce = false
function CdG.OpenClassicPvP()
    if CdG.UI and CdG.UI.main then CdG.UI.main:Hide() end
    if PVPParentFrame then classicOnce = true; ShowUIPanel(PVPParentFrame); classicOnce = false end
end
if TogglePVPFrame then
    hooksecurefunc("TogglePVPFrame", function()
        if classicOnce or not KeyOn() or not PVPParentFrame or not PVPParentFrame:IsShown() then return end
        HideUIPanel(PVPParentFrame)
        CdG.UI.Toggle("pvp")
    end)
end
if PVPParentFrame then
    local back = CreateFrame("Button", "CdGPvPBackButton", PVPParentFrame, "UIPanelButtonTemplate")
    back:SetWidth(130); back:SetHeight(22)
    back:SetPoint("TOPRIGHT", PVPParentFrame, "TOPRIGHT", -40, -40)
    back:SetText("Cuartel de Guerra")
    back:SetFrameLevel(PVPParentFrame:GetFrameLevel() + 10)
    back:SetScript("OnClick", function() HideUIPanel(PVPParentFrame); CdG.UI.Open("pvp") end)
end

-- botón propio del minimapa (espadas)
local pb = CreateFrame("Button", "CdGPvPMinimapButton", Minimap)
pb:SetWidth(31); pb:SetHeight(31)
pb:SetFrameStrata("MEDIUM"); pb:SetFrameLevel(8)
pb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
pb:RegisterForDrag("LeftButton")
pb:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local pbIcon = pb:CreateTexture(nil, "BACKGROUND")
pbIcon:SetWidth(20); pbIcon:SetHeight(20); pbIcon:SetPoint("CENTER", -1, 1)
pbIcon:SetTexture("Interface\\Icons\\Ability_DualWield"); pbIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
local pbBorder = pb:CreateTexture(nil, "OVERLAY")
pbBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
pbBorder:SetWidth(53); pbBorder:SetHeight(53); pbBorder:SetPoint("TOPLEFT")
local function PlacePB()
    local a = math.rad((CampanasDB and CampanasDB.mmpvpangle) or 235)
    pb:ClearAllPoints()
    pb:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
end
function CdG.UpdatePvPButton()
    PlacePB()
    if CdG.db and CdG.db.pvpbutton == false then pb:Hide() else pb:Show() end
end
pb:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local s = Minimap:GetEffectiveScale()
        CampanasDB = CampanasDB or {}
        CampanasDB.mmpvpangle = math.deg(math.atan2(cy / s - my, cx / s - mx))
        PlacePB()
    end)
end)
pb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
pb:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
        if PVPParentFrame and PVPParentFrame:IsShown() then HideUIPanel(PVPParentFrame) else CdG.OpenClassicPvP() end
    else
        CdG.UI.Toggle("pvp")
    end
end)
pb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Campos y arenas", 0.95, 0.78, 0.40)
    GameTooltip:AddLine("Clic: Cuartel de Guerra, Campos y arenas (también con la tecla H)", 1, 1, 1, true)
    GameTooltip:AddLine("Clic derecho: ventana JcJ clásica de Blizzard", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Arrastrar: mover el botón", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end)
pb:SetScript("OnLeave", function() GameTooltip:Hide() end)
local pbEv = CreateFrame("Frame")
pbEv:RegisterEvent("PLAYER_LOGIN")
pbEv:SetScript("OnEvent", function() CdG.UpdatePvPButton() end)
PlacePB()

SLASH_CDGJCJ1 = "/jcj"
SlashCmdList.CDGJCJ = function() CdG.UI.Toggle("pvp") end
