-- ============================================================================
-- Campañas de Guerra 8.3 - Panel del minievento en marcha: tiempo, consejo, barra, botones y cartón del bingo
-- Cada minievento devuelve en hud(r): { big, bigcol, info, sub, tall, bar, col, icon, buttons = { { texto, función, ayuda } }, cells = { { icono, hecho, nombre } } }
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local Mini = CdG.Mini
local C, rgba = CdG.C, CdG.rgba

local h = CreateFrame("Frame", "CdGMiniHUD", UIParent)
h:SetWidth(330); h:SetHeight(100); h:SetPoint("TOP", UIParent, "TOP", 0, -190); h:SetMovable(true); h:EnableMouse(true); h:SetClampedToScreen(true); h:RegisterForDrag("LeftButton")
CdG.Ornate(h, 0.94); h:Hide()
h:SetScript("OnDragStart", h.StartMoving)
h:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); local p, _, rp, x, y = s:GetPoint(); CdG.db.minipos = { p, rp, x, y } end)
h.icon = h:CreateTexture(nil, "ARTWORK"); h.icon:SetWidth(36); h.icon:SetHeight(36); h.icon:SetPoint("TOPLEFT", 16, -15); h.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
h.name = CdG.Title(h, 14); h.name:SetPoint("TOPLEFT", h.icon, "TOPRIGHT", 9, 0); h.name:SetWidth(170); h.name:SetHeight(15); h.name:SetJustifyH("LEFT")
h.info = CdG.Text(h, 11); h.info:SetPoint("TOPLEFT", h.name, "BOTTOMLEFT", 0, -4); h.info:SetWidth(250); h.info:SetHeight(13); h.info:SetJustifyH("LEFT")
h.big = CdG.Title(h, 20); h.big:SetPoint("TOPRIGHT", -16, -13)
h.sub = CdG.Text(h, 10, "muted"); h.sub:SetPoint("TOPLEFT", 16, -56); h.sub:SetWidth(298); h.sub:SetJustifyH("LEFT"); h.sub:SetJustifyV("TOP")
h.bar = CdG.Progress(h, 8); h.bar:SetPoint("LEFT", 16, 0); h.bar:SetPoint("RIGHT", -16, 0)
h.btn = {}
for i = 1, 4 do local b = CdG.WarButton(h, "", nil, 72, 22); b:SetScript("OnClick", function(s) if s.fn then s.fn() end end); h.btn[i] = b end
h.cell = {}
for i = 1, 9 do
    local b = CreateFrame("Frame", nil, h); b:SetWidth(38); b:SetHeight(38); b:EnableMouse(true)
    b.t = b:CreateTexture(nil, "ARTWORK"); b.t:SetAllPoints(); b.t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.ok = b:CreateTexture(nil, "OVERLAY"); b.ok:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready"); b.ok:SetWidth(24); b.ok:SetHeight(24); b.ok:SetPoint("CENTER")
    b:SetScript("OnEnter", function(s) GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:AddLine(s.name or "", 1, 0.82, 0.3); GameTooltip:Show() end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    h.cell[i] = b
end
local quit = { "Dejarlo", function() Mini.Quit() end, "Sales del minievento sin premio." }

local function draw()
    local r = Mini.run
    if not r then if h:IsShown() then h:Hide() end return end
    if not h:IsShown() then local p = CdG.db.minipos; if p then h:ClearAllPoints(); h:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end h:SetScale(CdG.db.scale or 1); h:Show() end
    local q = r.e.hud(r)
    h.icon:SetTexture(q.icon or r.e.icon); h.name:SetText(r.e.name); h.info:SetText(q.info or ""); h.big:SetText(q.big or ""); h.big:SetTextColor(rgba(q.bigcol or C.gold))
    h.sub:SetText(q.sub or ""); h.sub:SetHeight(q.tall and 28 or 13)
    local y = q.tall and -88 or -72
    h.bar:ClearAllPoints(); h.bar:SetPoint("TOPLEFT", 16, y); h.bar:SetPoint("TOPRIGHT", -16, y); h.bar:SetValue(q.bar or 0, q.col or C.gold)
    y = y - 14
    for i, b in ipairs(h.cell) do
        local c = q.cells and q.cells[i]
        if c then b:ClearAllPoints(); b:SetPoint("TOPLEFT", 102 + ((i - 1) % 3) * 42, y - math.floor((i - 1) / 3) * 42); b.t:SetTexture(c[1]); b.t:SetDesaturated(c[2] and true or false); b.t:SetAlpha(c[2] and 0.6 or 1); if c[2] then b.ok:Show() else b.ok:Hide() end b.name = c[3]; b:Show() else b:Hide() end
    end
    if q.cells then y = y - 128 end
    local n = q.buttons and #q.buttons or 0
    local w = (298 - n * 4) / (n + 1)
    for i, b in ipairs(h.btn) do
        local d = i <= n and q.buttons[i] or i == n + 1 and quit
        if d then b:ClearAllPoints(); b:SetPoint("TOPLEFT", 16 + (i - 1) * (w + 4), y); b:SetWidth(w); b.label:SetText(d[1]); b.fn, b.tip = d[2], d[3]; b:Show() else b:Hide() end
    end
    h:SetHeight(-y + 36)
end
local acc = 0
CreateFrame("Frame"):SetScript("OnUpdate", function(_, e)
    acc = acc + e
    if not CdG.db or acc < 0.1 and not (Mini.run and Mini.run.e.fast) then return end
    acc = 0; draw()
end)
