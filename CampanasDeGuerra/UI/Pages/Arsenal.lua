-- ============================================================================
-- Campañas de Guerra 8 - Arsenal de guerra
-- Las acciones que se pagan con monedas de guerra o que solo tiene el General,
-- agrupadas por para qué sirven, con su coste y por qué no se pueden usar ahora.
-- A la derecha: tus recursos, comprar Reforzar/Atacar y la Orden del General.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames
-- ============================================================================
local CdG = CdG
local C, rgba = CdG.C, CdG.rgba
local K, UI = CdG.K, CdG.UI
local FLAT = CdG.FLAT

local p = UI.Page({ key = "arsenal", group = "accion", order = 1, title = "Arsenal de guerra", icon = "Interface\\Icons\\INV_Misc_Bomb_05",
    sub = "Gasta tus monedas de guerra en ventajas para tu bando. Todo lo que hagas lo ven los demás jugadores con el addon.", tick = 1 })

-- cómo se reparten las acciones (las que no estén aquí van a «Otras»)
local GROUPS = {
    { "Mando y avisos", "Interface\\Icons\\INV_Sword_27", { "call", "general", "order", "report", "route", "flare" } },
    { "Ataque", "Interface\\Icons\\Ability_Warrior_Charge", { "assault", "banner", "bounty", "duel" } },
    { "Defensa", "Interface\\Icons\\Spell_Holy_DevotionAura", { "trap", "fortify", "oath" } },
    { "Economía", "Interface\\Icons\\INV_Misc_Coin_02", { "donate", "pay", "market" } },
}
local RW = 290
local CWD, CHT = 0, 74

local function Card(parent, a)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(CWD); b:SetHeight(CHT)
    CdG.Box(b)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetTexture(FLAT); b.hl:SetVertexColor(1, 1, 1, 0.04)
    b.side = b:CreateTexture(nil, "BORDER"); b.side:SetTexture(FLAT); b.side:SetWidth(2); b.side:SetPoint("TOPLEFT", 1, -1); b.side:SetPoint("BOTTOMLEFT", 1, 1)
    b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetWidth(40); b.ic:SetHeight(40); b.ic:SetPoint("TOPLEFT", 10, -10)
    b.ic:SetTexture(a.icon); b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.name = CdG.Text(b, 12, "gold"); b.name:SetPoint("TOPLEFT", b.ic, "TOPRIGHT", 9, -1); b.name:SetPoint("RIGHT", -60, 0); b.name:SetJustifyH("LEFT")
    b.cost = CdG.Text(b, 11); b.cost:SetPoint("TOPRIGHT", -9, -11); b.cost:SetJustifyH("RIGHT")
    b.desc = CdG.Text(b, 10, "muted"); b.desc:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -3); b.desc:SetPoint("RIGHT", -9, 0)
    b.desc:SetJustifyH("LEFT"); b.desc:SetHeight(26); b.desc:SetJustifyV("TOP")
    b.state = CdG.Text(b, 10); b.state:SetPoint("BOTTOMLEFT", 10, 7); b.state:SetPoint("RIGHT", -9, 0); b.state:SetJustifyH("LEFT")
    b.action = a
    b:SetScript("OnClick", function(self)
        if self.action.key == "order" and not CdG.ActionBlocked(self.action) then p:ShowOrders(); return end
        CdG.UseAction(self.action.key); UI.Refresh()
    end)
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(rgba(C.gold))
        local x = self.action
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(x.label and x.label() or x.name, C.gold[1], C.gold[2], C.gold[3])
        GameTooltip:AddLine(x.desc, 1, 1, 1, true)
        if x.cost and x.cost > 0 then GameTooltip:AddLine(format("Coste: %d monedas de guerra", x.cost), 0.98, 0.78, 0.3) end
        if x.cd then GameTooltip:AddLine("Enfriamiento: " .. CdG.Countdown(x.cd), 0.7, 0.7, 0.7) end
        local why = CdG.ActionBlocked(x)
        if why then GameTooltip:AddLine(why, 1, 0.4, 0.3, true) else GameTooltip:AddLine("Clic: usar", 0.36, 0.86, 0.48) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(rgba(C.border)); GameTooltip:Hide() end)
    return b
end

function p:build(f)
    -- columna izquierda: acciones por grupos, con desplazamiento
    local list = K.Card(f, "Acciones", "Interface\\Icons\\INV_Misc_Bomb_05")
    list:SetPoint("TOPLEFT"); list:SetPoint("BOTTOMLEFT"); list:SetWidth(UI.CW - RW - 10)
    local sc = K.Scroll(list.body); sc:SetPoint("TOPLEFT"); sc:SetPoint("BOTTOMRIGHT", -14, 0)
    local inner = UI.CW - RW - 10 - 20 - 16
    CWD = math.floor((inner - 8) / 2)
    self.cards = {}
    local used, y = {}, 0
    local groups = {}
    for _, g in ipairs(GROUPS) do groups[#groups + 1] = g end
    local rest = {}
    for _, a in ipairs(CdG.ACTIONS) do
        local found = false
        for _, g in ipairs(GROUPS) do for _, k in ipairs(g[3]) do if k == a.key then found = true end end end
        if not found then rest[#rest + 1] = a.key end
    end
    if #rest > 0 then groups[#groups + 1] = { "Otras", "Interface\\Icons\\INV_Misc_QuestionMark", rest } end
    for _, g in ipairs(groups) do
        local acts = {}
        for _, k in ipairs(g[3]) do if CdG.ACTIONS[k] and not used[k] then acts[#acts + 1] = CdG.ACTIONS[k]; used[k] = true end end
        if #acts > 0 then
            local h = CdG.Header(sc.child, g[1]); h:SetPoint("TOPLEFT", -6, -y); h:SetPoint("RIGHT", 6, 0)
            y = y + 22
            for i, a in ipairs(acts) do
                local c = Card(sc.child, a)
                c:SetPoint("TOPLEFT", ((i - 1) % 2) * (CWD + 8), -y - math.floor((i - 1) / 2) * (CHT + 8))
                self.cards[#self.cards + 1] = c
            end
            y = y + math.ceil(#acts / 2) * (CHT + 8) + 8
        end
    end
    sc:SetChildHeight(y)
    self.scroll, self.scrollH = sc, y

    -- columna derecha: recursos
    local res = K.Card(f, "Tus recursos", "Interface\\Icons\\INV_Misc_Coin_02")
    res:SetPoint("TOPRIGHT"); res:SetWidth(RW); res:SetHeight(208)
    local b = res.body
    self.coins = K.Stat(b, "Monedas de guerra", 130); self.coins:SetPoint("TOPLEFT")
    self.wood = K.Stat(b, "Madera", 120); self.wood:SetPoint("TOPLEFT", 140, 0)
    self.coinBar = CdG.Progress(b, 6); self.coinBar:SetPoint("TOPLEFT", 0, -46); self.coinBar:SetPoint("RIGHT")
    self.how = CdG.Text(b, 10, "muted"); self.how:SetPoint("TOPLEFT", 0, -58); self.how:SetPoint("RIGHT"); self.how:SetJustifyH("LEFT")
    self.how:SetText("Monedas: controlar minas, minar mineral dentro de ellas y abatir enemigos. Madera: aserraderos.")
    self.reinf = CdG.WarButton(b, "Reforzar", "Interface\\Icons\\Spell_Holy_DevotionAura", RW - 20, 28); self.reinf:SetPoint("TOPLEFT", 0, -96)
    self.reinf.tip = format("Cuesta %d monedas. La próxima captura enemiga en tu punto propio más cercano tardará un minuto más (máx. 3 refuerzos).", CdG.COST)
    self.reinf:SetScript("OnClick", function() CdG.BuyReinforce(); UI.Refresh() end)
    self.attack = CdG.WarButton(b, "Atacar", "Interface\\Icons\\Ability_Warrior_Charge", RW - 20, 28); self.attack:SetPoint("TOPLEFT", 0, -128)
    self.attack.tip = format("Cuesta %d monedas. Tu próxima captura será un minuto más corta.", CdG.COST)
    self.attack:SetScript("OnClick", function() CdG.BuyAttack(); UI.Refresh() end)

    -- Orden del General
    local ord = K.Card(f, "Orden del General", "Interface\\Icons\\Ability_Warrior_CommandingShout")
    ord:SetPoint("TOPLEFT", res, "BOTTOMLEFT", 0, -10); ord:SetPoint("BOTTOMRIGHT")
    self.ordInfo = CdG.Text(ord.body, 11); self.ordInfo:SetPoint("TOPLEFT"); self.ordInfo:SetPoint("RIGHT"); self.ordInfo:SetJustifyH("LEFT")
    local ol = CreateFrame("Frame", nil, ord.body); ol:SetPoint("TOPLEFT", 0, -62); ol:SetPoint("BOTTOMRIGHT", 0, 34)
    self.orders = K.Rows(ol, 12, 22, 2)
    self.orders.onClick = function(d)
        if d.node then CdG.IssueOrder(d.node); self.picking = nil; UI.Refresh() end
    end
    self.ordBtn = CdG.WarButton(ord.body, "Elegir punto", "Interface\\Icons\\Ability_Warrior_CommandingShout", RW - 20, 26)
    self.ordBtn:SetPoint("BOTTOMLEFT")
    self.ordBtn:SetScript("OnClick", function() if self.picking then self.picking = nil else self:ShowOrders() end; UI.Refresh() end)
    self.ord = ord
end

function p:ShowOrders() self.picking = true; UI.Refresh() end
function p:open(what) if what == "order" then self.picking = true end end
function p:close() self.picking = nil end

function p:refresh()
    local ch = CdG.char
    self.coins:Set(format("%d / %d", ch.coins, CdG.MAX_COINS), C.gold)
    self.wood:Set(tostring(ch.wood or 0), C.lumber)
    self.coinBar:SetValue(ch.coins / CdG.MAX_COINS, C.gold)
    self.reinf:SetLabel(format("Reforzar  ·  %d monedas", CdG.COST)); self.reinf:SetEnabledLook(ch.coins >= CdG.COST)
    self.attack:SetLabel(ch.attack and "Ataque preparado" or format("Atacar  ·  %d monedas", CdG.COST))
    self.attack:SetEnabledLook(ch.coins >= CdG.COST and not ch.attack)
    for _, b in ipairs(self.cards) do
        local a = b.action
        b.name:SetText(a.label and a.label() or a.name)
        b.cost:SetText(a.cost and a.cost > 0 and format("|cffffcc55%d|r |TInterface\\Icons\\INV_Misc_Coin_02:12:12:0:0:64:64:5:59:5:59|t", a.cost) or "|cff5cdc7aGratis|r")
        b.desc:SetText(a.desc)
        local why = CdG.ActionBlocked(a)
        b.ic:SetDesaturated(why and true or false)
        b:SetBackdropColor(rgba(C.card))
        b:SetBackdropBorderColor(rgba(C.border))
        if why then
            b.state:SetText(why); b.state:SetTextColor(rgba(C.muted)); b.side:SetVertexColor(C.border[1], C.border[2], C.border[3], 1)
            b.name:SetTextColor(rgba(C.muted))
        else
            b.state:SetText("Listo · clic para usar"); b.state:SetTextColor(rgba(C.good)); b.side:SetVertexColor(rgba(C.good))
            b.name:SetTextColor(rgba(C.gold))
        end
    end
    -- orden
    local oa = CdG.ACTIONS.order
    local why = CdG.ActionBlocked(oa)
    local curN, cur = nil, nil
    if CdG.current then curN, cur = CdG.OrderFor(CdG.current) end
    local curTxt = curN and format("Orden vigente: |cffffcc55%s|r (de %s, %s).", curN.name, cur.who or "?", CdG.Ago(cur.t)) or ""
    if why then
        self.picking = nil
        self.ordInfo:SetText((why or "") .. "\n" .. curTxt .. "\n|cff999999Toma el mando de un frente (acción «Tomar el mando») para dar órdenes.|r")
        self.ordBtn:SetEnabledLook(false)
    else
        self.ordInfo:SetText(self.picking and "Elige el punto que tu bando debe atacar:" or ("Puedes marcar el punto que tu bando debe atacar durante 10 minutos.\n" .. curTxt))
        self.ordBtn:SetEnabledLook(true)
    end
    self.ordBtn:SetLabel(self.picking and "Cancelar" or "Elegir punto")
    local rows = {}
    if self.picking then
        for _, n in ipairs(CdG.OrderTargets()) do
            rows[#rows + 1] = { node = n, owner = (CdG.GetOwner(n.id)), name = n.name, right = CdG.KIND[n.kind].label, color = C.muted,
                tip = { n.name, "Clic: ordenar el ataque a este punto." } }
        end
        if #rows == 0 then self.ordInfo:SetText("No hay ningún punto atacable ahora mismo en este frente.") end
    end
    self.orders:Fill(rows)
end

function p.badge()
    if not CdG.char then return end
    if CdG.char.coins >= CdG.MAX_COINS then return "|cffffcc55lleno|r" end
end
